mod documents;
use argon2::{
    Argon2, PasswordHash, PasswordHasher, PasswordVerifier,
    password_hash::{SaltString, rand_core::OsRng},
};
use axum::{
    Json, Router,
    extract::{DefaultBodyLimit, State},
    http::{HeaderMap, StatusCode, header},
    response::{IntoResponse, Response},
    routing::{get, post},
};
use base64::{Engine as _, engine::general_purpose::URL_SAFE_NO_PAD};
use rand::RngCore;
use serde::{Deserialize, Serialize};
use serde_json::{Value, json};
use sha2::{Digest, Sha256};
use sqlx::{
    SqlitePool,
    sqlite::{SqliteConnectOptions, SqliteJournalMode, SqlitePoolOptions, SqliteSynchronous},
};
use std::{
    collections::{HashMap, VecDeque},
    env,
    str::FromStr,
    sync::{Arc, Mutex},
    time::{Duration, Instant, SystemTime, UNIX_EPOCH},
};
use tokio::sync::Semaphore;
use tower_http::set_header::SetResponseHeaderLayer;
use uuid::Uuid;

#[derive(Clone)]
struct App {
    db: SqlitePool,
    password_slots: Arc<Semaphore>,
    attempts: Arc<Mutex<HashMap<String, VecDeque<Instant>>>>,
}
fn throttle(app: &App, email: &str) -> Result<()> {
    let mut attempts = app.attempts.lock().map_err(internal)?;
    let t = Instant::now();
    attempts.retain(|_, q| {
        while q
            .front()
            .is_some_and(|v| t.duration_since(*v) >= Duration::from_secs(60))
        {
            q.pop_front();
        }
        !q.is_empty()
    });
    if attempts.len() >= 10000 && !attempts.contains_key(&hash(email)) {
        return Err(Error(StatusCode::TOO_MANY_REQUESTS, "try_later"));
    }
    for (key, limit) in [("global".to_owned(), 120), (hash(email), 8)] {
        let q = attempts.entry(key).or_default();
        if q.len() >= limit {
            return Err(Error(StatusCode::TOO_MANY_REQUESTS, "try_later"));
        }
        q.push_back(t);
    }
    Ok(())
}
struct Error(StatusCode, &'static str);
impl IntoResponse for Error {
    fn into_response(self) -> Response {
        (self.0, Json(json!({"error": self.1}))).into_response()
    }
}
type Result<T> = std::result::Result<T, Error>;
fn bad() -> Error {
    Error(StatusCode::BAD_REQUEST, "invalid_request")
}
fn auth() -> Error {
    Error(StatusCode::UNAUTHORIZED, "invalid_credentials")
}
fn forbidden() -> Error {
    Error(StatusCode::FORBIDDEN, "forbidden")
}
fn conflict() -> Error {
    Error(StatusCode::CONFLICT, "conflict")
}
fn internal(_: impl std::fmt::Display) -> Error {
    Error(StatusCode::SERVICE_UNAVAILABLE, "service_unavailable")
}
fn now() -> i64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_secs() as i64
}
fn hash(s: &str) -> String {
    format!("{:x}", Sha256::digest(s.as_bytes()))
}
fn secret() -> String {
    let mut b = [0u8; 32];
    rand::rngs::OsRng.fill_bytes(&mut b);
    URL_SAFE_NO_PAD.encode(b)
}
fn id() -> String {
    Uuid::new_v4().to_string()
}
fn valid_id(s: &str) -> bool {
    !s.is_empty()
        && s.len() <= 128
        && s.bytes()
            .all(|b| b.is_ascii_alphanumeric() || b"_-".contains(&b))
}
fn email(s: &str) -> Result<String> {
    let s = s.trim().to_lowercase();
    if s.len() > 254 || !s.contains('@') || s.contains(char::is_whitespace) {
        return Err(bad());
    }
    Ok(s)
}
fn password(s: &str) -> Result<()> {
    if s.len() < 12 || s.len() > 1024 {
        return Err(Error(
            StatusCode::BAD_REQUEST,
            "password_must_be_12_to_1024_bytes",
        ));
    }
    Ok(())
}
async fn password_hash(app: &App, pw: String) -> Result<String> {
    let permit = app
        .password_slots
        .clone()
        .try_acquire_owned()
        .map_err(|_| Error(StatusCode::TOO_MANY_REQUESTS, "try_later"))?;
    tokio::task::spawn_blocking(move || {
        let _permit = permit;
        let salt = SaltString::generate(&mut OsRng);
        Argon2::default()
            .hash_password(pw.as_bytes(), &salt)
            .map(|v| v.to_string())
            .map_err(internal)
    })
    .await
    .map_err(internal)?
}
async fn verify(app: &App, pw: String, stored: String) -> Result<bool> {
    let permit = app
        .password_slots
        .clone()
        .try_acquire_owned()
        .map_err(|_| Error(StatusCode::TOO_MANY_REQUESTS, "try_later"))?;
    tokio::task::spawn_blocking(move || {
        let _permit = permit;
        Ok(PasswordHash::new(&stored)
            .ok()
            .is_some_and(|h| Argon2::default().verify_password(pw.as_bytes(), &h).is_ok()))
    })
    .await
    .map_err(internal)?
}
#[derive(Deserialize)]
struct Credentials {
    email: String,
    password: String,
}
#[derive(Serialize)]
struct Session {
    user: Value,
    access_token: String,
    recovery_code: Option<String>,
}
async fn session(
    app: &App,
    uid: &str,
    email: &str,
    recovery_code: Option<String>,
) -> Result<Json<Session>> {
    let token = secret();
    sqlx::query("INSERT INTO sessions(token_hash,user_id,expires_at) VALUES(?,?,?)")
        .bind(hash(&token))
        .bind(uid)
        .bind(now() + 30 * 86400)
        .execute(&app.db)
        .await
        .map_err(internal)?;
    Ok(Json(Session {
        user: json!({"id":uid,"email":email}),
        access_token: token,
        recovery_code,
    }))
}
async fn register(State(app): State<App>, Json(c): Json<Credentials>) -> Result<Json<Session>> {
    let email = email(&c.email)?;
    throttle(&app, &email)?;
    password(&c.password)?;
    let pw = password_hash(&app, c.password).await?;
    let uid = id();
    let recovery = secret();
    let result =
        sqlx::query("INSERT INTO users(id,email,password_hash,recovery_hash) VALUES(?,?,?,?)")
            .bind(&uid)
            .bind(&email)
            .bind(pw)
            .bind(hash(&recovery))
            .execute(&app.db)
            .await;
    if let Err(e) = result {
        return if e
            .as_database_error()
            .is_some_and(|e| e.is_unique_violation())
        {
            Err(conflict())
        } else {
            Err(internal(e))
        };
    }
    session(&app, &uid, &email, Some(recovery)).await
}
async fn login(State(app): State<App>, Json(c): Json<Credentials>) -> Result<Json<Session>> {
    let email = email(&c.email)?;
    throttle(&app, &email)?;
    if c.password.len() > 1024 {
        return Err(auth());
    }
    let row: Option<(String, String)> =
        sqlx::query_as("SELECT id,password_hash FROM users WHERE email=?")
            .bind(&email)
            .fetch_optional(&app.db)
            .await
            .map_err(internal)?;
    let Some((uid, pw)) = row else {
        return Err(auth());
    };
    if !verify(&app, c.password, pw).await? {
        return Err(auth());
    }
    session(&app, &uid, &email, None).await
}
#[derive(Deserialize)]
struct Claim {
    email: String,
    password: String,
    recovery_code: String,
}
async fn claim(State(app): State<App>, Json(c): Json<Claim>) -> Result<Json<Session>> {
    let email = email(&c.email)?;
    throttle(&app, &email)?;
    password(&c.password)?;
    if c.recovery_code.len() != 43 {
        return Err(auth());
    }
    let pw = password_hash(&app, c.password).await?;
    let recovery = secret();
    let uid: Option<String> = sqlx::query_scalar(
        "UPDATE users SET password_hash=?,recovery_hash=? WHERE email=? AND recovery_hash=? AND password_hash='!' RETURNING id"
    ).bind(pw).bind(hash(&recovery)).bind(&email).bind(hash(&c.recovery_code))
        .fetch_optional(&app.db).await.map_err(internal)?;
    let Some(uid) = uid else {
        return Err(auth());
    };
    session(&app, &uid, &email, Some(recovery)).await
}

#[derive(Deserialize)]
struct Import {
    migration_key: Option<String>,
    users: Vec<Value>,
    workspaces: Vec<Value>,
    members: Vec<Value>,
    records: Vec<Value>,
    archive: Value,
}
async fn import_legacy(
    State(app): State<App>,
    headers: HeaderMap,
    Json(input): Json<Import>,
) -> Result<Json<Value>> {
    let key = env::var("ALPHA_MIGRATION_KEY").map_err(|_| forbidden())?;
    let supplied = input
        .migration_key
        .as_deref()
        .or_else(|| headers.get("x-migration-key").and_then(|v| v.to_str().ok()))
        .unwrap_or("");
    let a = hash(&key);
    let b = hash(supplied);
    if key.len() < 32 || a.bytes().zip(b.bytes()).fold(0u8, |x, (a, b)| x | (a ^ b)) != 0 {
        return Err(forbidden());
    }
    if input.users.is_empty() || input.users.len() > 10000 || input.workspaces.len() > 10000 {
        return Err(bad());
    }
    let mut tx = app.db.begin().await.map_err(internal)?;
    let occupied: bool = sqlx::query_scalar("SELECT EXISTS(SELECT 1 FROM users)")
        .fetch_one(&mut *tx)
        .await
        .map_err(internal)?;
    if occupied {
        return Err(conflict());
    }
    let mut claims = Vec::new();
    for u in input.users {
        let uid = field(&u, "id")?;
        if !valid_id(uid) {
            return Err(bad());
        }
        let mail = email(field(&u, "email")?)?;
        let code = secret();
        sqlx::query("INSERT INTO users(id,email,password_hash,recovery_hash) VALUES(?,?,'!',?)")
            .bind(uid)
            .bind(mail)
            .bind(hash(&code))
            .execute(&mut *tx)
            .await
            .map_err(internal)?;
        claims.push(json!({"id":uid,"claim_code":code}));
    }
    for w in input.workspaces {
        let wid = field(&w, "id")?;
        if !valid_id(wid) {
            return Err(bad());
        }
        sqlx::query("INSERT INTO workspaces(id,data,updated_at) VALUES(?,?,?)")
            .bind(wid)
            .bind(w.to_string())
            .bind(timestamp(&w)?)
            .execute(&mut *tx)
            .await
            .map_err(internal)?;
    }
    for m in input.members {
        let role = field(&m, "role")?;
        if !matches!(role, "owner" | "admin" | "editor" | "viewer") {
            return Err(bad());
        }
        sqlx::query(
            "INSERT INTO members(workspace_id,user_id,member_id,name,role) VALUES(?,?,?,?,?)",
        )
        .bind(field(&m, "workspaceId")?)
        .bind(field(&m, "authUserId")?)
        .bind(field(&m, "id")?)
        .bind(field(&m, "name")?)
        .bind(role)
        .execute(&mut *tx)
        .await
        .map_err(internal)?;
    }
    for r in input.records {
        let kind = field(&r, "kind")?;
        if !kind_ok(kind) {
            return Err(bad());
        }
        let row = &r["data"];
        let rid = field(row, "id")?;
        let wid = field(row, "workspaceId")?;
        if !valid_id(rid) || !valid_id(wid) {
            return Err(bad());
        }
        let lines = r["lines"].as_array().ok_or_else(bad)?;
        if kind == "entries" {
            validate_lines(lines, rid)?;
        }
        let vis = visibility(row)?;
        let shared = row["sharedWithCsv"].as_str().unwrap_or("");
        sqlx::query("INSERT INTO records(workspace_id,kind,id,owner_id,visibility,shared,updated_at,data) VALUES(?,?,?,?,?,?,?,?)")
            .bind(wid).bind(kind).bind(rid).bind(field(&r,"ownerId")?).bind(vis).bind(shared)
            .bind(timestamp(row)?).bind(json!({"row":row,"lines":lines}).to_string())
            .execute(&mut *tx).await.map_err(internal)?;
    }
    let tables = input.archive.as_object().ok_or_else(bad)?;
    for (table, rows) in tables {
        if !valid_id(table) {
            return Err(bad());
        }
        for row in rows.as_array().ok_or_else(bad)? {
            let rid = field(row, "id")?;
            if !valid_id(rid) {
                return Err(bad());
            }
            sqlx::query("INSERT INTO legacy_archive(table_name,id,data) VALUES(?,?,?)")
                .bind(table)
                .bind(rid)
                .bind(row.to_string())
                .execute(&mut *tx)
                .await
                .map_err(internal)?;
        }
    }
    tx.commit().await.map_err(internal)?;
    Ok(Json(json!({"claims":claims})))
}
fn token<'a>(headers: &'a HeaderMap, supplied: Option<&'a str>) -> Result<&'a str> {
    supplied
        .filter(|s| s.len() == 43)
        .or_else(|| {
            headers
                .get(header::AUTHORIZATION)
                .and_then(|v| v.to_str().ok())
                .and_then(|v| v.strip_prefix("Bearer "))
                .filter(|s| s.len() == 43)
        })
        .ok_or_else(auth)
}
async fn identity(
    app: &App,
    headers: &HeaderMap,
    supplied: Option<&str>,
) -> Result<(String, String)> {
    sqlx::query_as("SELECT u.id,u.email FROM sessions s JOIN users u ON u.id=s.user_id WHERE s.token_hash=? AND s.expires_at>?")
        .bind(hash(token(headers, supplied)?)).bind(now()).fetch_optional(&app.db).await.map_err(internal)?.ok_or_else(auth)
}
async fn me(State(app): State<App>, headers: HeaderMap) -> Result<Json<Value>> {
    let (uid, email) = identity(&app, &headers, None).await?;
    Ok(Json(json!({"id":uid,"email":email})))
}
#[derive(Deserialize)]
struct Logout {
    access_token: Option<String>,
    all: bool,
}
async fn logout(
    State(app): State<App>,
    headers: HeaderMap,
    Json(input): Json<Logout>,
) -> Result<Json<Value>> {
    let (uid, _) = identity(&app, &headers, input.access_token.as_deref()).await?;
    if input.all {
        sqlx::query("DELETE FROM sessions WHERE user_id=?")
            .bind(uid)
            .execute(&app.db)
            .await
            .map_err(internal)?;
    } else {
        sqlx::query("DELETE FROM sessions WHERE token_hash=?")
            .bind(hash(token(&headers, input.access_token.as_deref())?))
            .execute(&app.db)
            .await
            .map_err(internal)?;
    }
    Ok(Json(json!({"ok":true})))
}
#[derive(Deserialize)]
struct DeleteAccount {
    access_token: Option<String>,
    confirm: String,
}
async fn delete_account(
    State(app): State<App>,
    headers: HeaderMap,
    Json(input): Json<DeleteAccount>,
) -> Result<Json<Value>> {
    let (uid, _) = identity(&app, &headers, input.access_token.as_deref()).await?;
    if input.confirm != "DELETE" {
        return Err(bad());
    }
    let mut tx = app.db.begin().await.map_err(internal)?;
    let shared: bool = sqlx::query_scalar(
        "SELECT EXISTS(SELECT 1 FROM members a JOIN members b ON a.workspace_id=b.workspace_id AND a.user_id<>b.user_id WHERE a.user_id=?)")
        .bind(&uid).fetch_one(&mut *tx).await.map_err(internal)?;
    if shared {
        return Err(conflict());
    }
    sqlx::query("DELETE FROM legacy_archive WHERE (table_name='users' AND id=?) OR (table_name='workspaces' AND id IN (SELECT workspace_id FROM members WHERE user_id=?)) OR json_extract(data,'$.workspace_id') IN (SELECT workspace_id FROM members WHERE user_id=?)")
        .bind(&uid).bind(&uid).bind(&uid).execute(&mut *tx).await.map_err(internal)?;
    sqlx::query(
        "DELETE FROM workspaces WHERE id IN (SELECT workspace_id FROM members WHERE user_id=?)",
    )
    .bind(&uid)
    .execute(&mut *tx)
    .await
    .map_err(internal)?;
    sqlx::query("DELETE FROM records WHERE owner_id=?")
        .bind(&uid)
        .execute(&mut *tx)
        .await
        .map_err(internal)?;
    sqlx::query("DELETE FROM users WHERE id=?")
        .bind(uid)
        .execute(&mut *tx)
        .await
        .map_err(internal)?;
    tx.commit().await.map_err(internal)?;
    Ok(Json(json!({"deleted":true})))
}
#[derive(Deserialize)]
struct Recover {
    email: String,
    recovery_code: String,
    password: String,
}
async fn recover(State(app): State<App>, Json(r): Json<Recover>) -> Result<Json<Value>> {
    password(&r.password)?;
    if r.recovery_code.len() != 43 {
        return Err(auth());
    }
    let email = email(&r.email)?;
    throttle(&app, &email)?;
    let uid: Option<String> =
        sqlx::query_scalar("SELECT id FROM users WHERE email=? AND recovery_hash=?")
            .bind(email)
            .bind(hash(&r.recovery_code))
            .fetch_optional(&app.db)
            .await
            .map_err(internal)?;
    let Some(uid) = uid else {
        return Err(auth());
    };
    let pw = password_hash(&app, r.password).await?;
    let mut tx = app.db.begin().await.map_err(internal)?;
    sqlx::query("UPDATE users SET password_hash=? WHERE id=?")
        .bind(pw)
        .bind(&uid)
        .execute(&mut *tx)
        .await
        .map_err(internal)?;
    sqlx::query("DELETE FROM sessions WHERE user_id=?")
        .bind(uid)
        .execute(&mut *tx)
        .await
        .map_err(internal)?;
    tx.commit().await.map_err(internal)?;
    Ok(Json(json!({"ok":true})))
}

#[derive(Deserialize)]
struct NewWorkspace {
    data: Value,
    member_id: String,
    member_name: String,
}
#[derive(Deserialize)]
struct Change {
    kind: String,
    data: Value,
    #[serde(default)]
    lines: Vec<Value>,
}
#[derive(Deserialize)]
struct Sync {
    access_token: Option<String>,
    workspaces: Vec<NewWorkspace>,
    changes: Vec<Change>,
}
fn field<'a>(v: &'a Value, k: &str) -> Result<&'a str> {
    v.get(k).and_then(Value::as_str).ok_or_else(bad)
}
fn timestamp(v: &Value) -> Result<i64> {
    let n = v["updatedAt"].as_i64().ok_or_else(bad)?;
    if n < 0 || n > (now() + 300) * 1000 {
        return Err(bad());
    }
    Ok(n)
}
fn kind_ok(k: &str) -> bool {
    matches!(
        k,
        "accounts" | "entries" | "budgets" | "goals" | "bills" | "investments"
    )
}
fn visibility(v: &Value) -> Result<&str> {
    let s = v["visibility"].as_str().unwrap_or("FULLY_SHARED");
    if !matches!(
        s,
        "FULLY_SHARED" | "PRIVATE" | "SELECTIVE" | "AMOUNT_ONLY" | "SUMMARY_ONLY"
    ) {
        return Err(bad());
    }
    Ok(s)
}
fn validate_lines(lines: &[Value], entry: &str) -> Result<()> {
    if lines.len() < 2 || lines.len() > 1000 {
        return Err(bad());
    }
    let (mut dr, mut cr) = (0i64, 0i64);
    let mut ids = std::collections::HashSet::new();
    for l in lines {
        let lid = field(l, "id")?;
        if !valid_id(lid)
            || !ids.insert(lid)
            || field(l, "entryId")? != entry
            || !valid_id(field(l, "accountId")?)
        {
            return Err(bad());
        }
        let d = l["debitPaise"].as_i64().unwrap_or(0);
        let c = l["creditPaise"].as_i64().unwrap_or(0);
        if d < 0 || c < 0 || (d == 0) == (c == 0) {
            return Err(bad());
        }
        dr = dr.checked_add(d).ok_or_else(bad)?;
        cr = cr.checked_add(c).ok_or_else(bad)?;
    }
    if dr == 0 || dr != cr {
        return Err(bad());
    }
    Ok(())
}
fn can_read(owner: &str, vis: &str, shared: &str, uid: &str, member: &str) -> bool {
    owner == uid
        || vis == "FULLY_SHARED"
        || (vis == "SELECTIVE" && shared.split(',').any(|s| s == member || s == uid))
}
fn can_view(owner: &str, vis: &str, shared: &str, uid: &str, member: &str) -> bool {
    vis == "AMOUNT_ONLY" || can_read(owner, vis, shared, uid, member)
}
fn redact_amount_only(kind: &str, value: &mut Value) {
    let row = &mut value["row"];
    match kind {
        "accounts" => {
            row["name"] = json!("Private Account");
            row["institution"] = json!("");
            row["lastFourDigits"] = json!("");
        }
        "investments" => {
            row["name"] = json!("Private Holding");
            row["symbolOrFolio"] = json!("");
        }
        "entries" => {
            row.as_object_mut()
                .map(|row| row.remove("receiptBreakdown"));
            row["title"] = json!("Private Item");
            for key in [
                "merchant",
                "referenceId",
                "notes",
                "tagsCsv",
                "contentFingerprint",
            ] {
                row[key] = json!("");
            }
            row["memberId"] = Value::Null;
            row["linkedEntryId"] = Value::Null;
            if let Some(lines) = value["lines"].as_array_mut() {
                for line in lines {
                    line["category"] = json!("");
                    line["memo"] = json!("");
                    line["memberId"] = Value::Null;
                }
            }
        }
        _ => {}
    }
}
async fn sync(
    State(app): State<App>,
    headers: HeaderMap,
    Json(input): Json<Sync>,
) -> Result<Json<Value>> {
    let (uid, _) = identity(&app, &headers, input.access_token.as_deref()).await?;
    if input.workspaces.len() > 1000 || input.changes.len() > 100000 {
        return Err(bad());
    }
    let mut tx = app.db.begin().await.map_err(internal)?;
    for w in input.workspaces {
        let wid = field(&w.data, "id")?;
        if !valid_id(wid) || !valid_id(&w.member_id) || w.member_name.len() > 200 {
            return Err(bad());
        }
        let t = timestamp(&w.data)?;
        let exists: bool = sqlx::query_scalar("SELECT EXISTS(SELECT 1 FROM workspaces WHERE id=?)")
            .bind(wid)
            .fetch_one(&mut *tx)
            .await
            .map_err(internal)?;
        if exists {
            let role: Option<String> =
                sqlx::query_scalar("SELECT role FROM members WHERE workspace_id=? AND user_id=?")
                    .bind(wid)
                    .bind(&uid)
                    .fetch_optional(&mut *tx)
                    .await
                    .map_err(internal)?;
            if matches!(role.as_deref(), Some("owner" | "admin")) {
                sqlx::query(
                    "UPDATE workspaces SET data=?,updated_at=? WHERE id=? AND updated_at<?",
                )
                .bind(w.data.to_string())
                .bind(t)
                .bind(wid)
                .bind(t)
                .execute(&mut *tx)
                .await
                .map_err(internal)?;
            }
            continue;
        }
        sqlx::query("INSERT INTO workspaces(id,data,updated_at) VALUES(?,?,?)")
            .bind(wid)
            .bind(w.data.to_string())
            .bind(t)
            .execute(&mut *tx)
            .await
            .map_err(internal)?;
        sqlx::query(
            "INSERT INTO members(workspace_id,user_id,member_id,name,role) VALUES(?,?,?,?,'owner')",
        )
        .bind(wid)
        .bind(&uid)
        .bind(w.member_id)
        .bind(w.member_name)
        .execute(&mut *tx)
        .await
        .map_err(internal)?;
    }
    let mut pushed = 0;
    // Accounts precede journal entries so account references can be checked.
    let mut changes = input.changes;
    changes.sort_by_key(|c| {
        if c.kind == "accounts" {
            0
        } else if c.kind == "entries" {
            2
        } else {
            1
        }
    });
    for mut c in changes {
        if !kind_ok(&c.kind) {
            return Err(bad());
        }
        let wid = field(&c.data, "workspaceId")?.to_owned();
        let rid = field(&c.data, "id")?.to_owned();
        if !valid_id(&wid) || !valid_id(&rid) {
            return Err(bad());
        }
        let t = timestamp(&c.data)?;
        let member: Option<(String, String)> =
            sqlx::query_as("SELECT member_id,role FROM members WHERE workspace_id=? AND user_id=?")
                .bind(&wid)
                .bind(&uid)
                .fetch_optional(&mut *tx)
                .await
                .map_err(internal)?;
        let Some((mid, role)) = member else {
            return Err(forbidden());
        };
        if role == "viewer" {
            return Err(forbidden());
        }
        let old: Option<(String, i64)> = sqlx::query_as(
            "SELECT owner_id,updated_at FROM records WHERE workspace_id=? AND kind=? AND id=?",
        )
        .bind(&wid)
        .bind(&c.kind)
        .bind(&rid)
        .fetch_optional(&mut *tx)
        .await
        .map_err(internal)?;
        if let Some((owner, updated)) = &old {
            if *updated >= t {
                continue;
            }
            if owner != &uid && !matches!(c.kind.as_str(), "budgets" | "goals" | "bills") {
                return Err(forbidden());
            }
        }
        let vis = visibility(&c.data)?.to_owned();
        let shared = c.data["sharedWithCsv"].as_str().unwrap_or("").to_owned();
        if shared.len() > 8192 {
            return Err(bad());
        }
        if c.kind == "entries" {
            let receipt = c.data.get("receiptBreakdown").filter(|v| !v.is_null());
            if let Some(receipt) = receipt {
                if field(receipt, "entryId")? != rid || receipt.to_string().len() > 2 * 1024 * 1024
                {
                    return Err(bad());
                }
                if receipt["grandTotalPaise"].as_i64().is_none_or(|v| v <= 0) {
                    return Err(bad());
                }
            }
            validate_lines(&c.lines, &rid)?;
            if let Some(receipt) = receipt {
                let debit = c
                    .lines
                    .iter()
                    .try_fold(0i64, |sum, line| {
                        sum.checked_add(line["debitPaise"].as_i64().unwrap_or(0))
                    })
                    .ok_or_else(bad)?;
                if receipt["grandTotalPaise"].as_i64() != Some(debit) {
                    return Err(bad());
                }
            }
            for l in &c.lines {
                let aid = field(l, "accountId")?;
                let account: Option<(String,String,String)> = sqlx::query_as(
                    "SELECT owner_id,visibility,shared FROM records WHERE workspace_id=? AND kind='accounts' AND id=?")
                    .bind(&wid).bind(aid).fetch_optional(&mut *tx).await.map_err(internal)?;
                if !account.is_some_and(|(o, v, s)| can_read(&o, &v, &s, &uid, &mid)) {
                    return Err(bad());
                }
            }
        } else if !c.lines.is_empty() {
            return Err(bad());
        }
        // Ownership is always assigned from the authenticated membership.
        c.data["ownerMemberId"] = json!(mid);
        c.data["syncState"] = json!("SYNCED");
        let data = json!({"row":c.data,"lines":c.lines}).to_string();
        sqlx::query("INSERT INTO records(workspace_id,kind,id,owner_id,visibility,shared,updated_at,data) VALUES(?,?,?,?,?,?,?,?) ON CONFLICT(workspace_id,kind,id) DO UPDATE SET visibility=excluded.visibility,shared=excluded.shared,updated_at=excluded.updated_at,data=excluded.data")
            .bind(wid).bind(c.kind).bind(rid).bind(&uid).bind(vis).bind(shared).bind(t).bind(data)
            .execute(&mut *tx).await.map_err(internal)?;
        pushed += 1;
    }
    let ws: Vec<(String,String,String,String)> = sqlx::query_as(
        "SELECT w.data,m.workspace_id,m.member_id,m.role FROM workspaces w JOIN members m ON m.workspace_id=w.id WHERE m.user_id=?")
        .bind(&uid).fetch_all(&mut *tx).await.map_err(internal)?;
    let mut workspaces = Vec::new();
    let mut members = Vec::new();
    let mut records = Vec::new();
    let mut summaries = Vec::new();
    for (data, wid, mid, _) in ws {
        let totals: Vec<(String, i64, i64, i64)> = sqlx::query_as(
            "SELECT strftime('%Y-%m', json_extract(r.data,'$.row.timestampMillis') / 1000, 'unixepoch') AS month,
              SUM(CASE WHEN json_extract(r.data,'$.row.kind')='income' THEN COALESCE(json_extract(l.value,'$.creditPaise'),0) ELSE 0 END),
              SUM(CASE WHEN json_extract(r.data,'$.row.kind')='expense' THEN COALESCE(json_extract(l.value,'$.debitPaise'),0)
                       WHEN json_extract(r.data,'$.row.kind')='refund' THEN -COALESCE(json_extract(l.value,'$.creditPaise'),0) ELSE 0 END),
              COUNT(DISTINCT r.id)
             FROM records r, json_each(r.data,'$.lines') l
             WHERE r.workspace_id=? AND r.kind='entries' AND r.visibility='SUMMARY_ONLY' AND r.owner_id<>?
               AND COALESCE(json_extract(r.data,'$.row.isDeleted'),0)=0
               AND strftime('%Y-%m', json_extract(r.data,'$.row.timestampMillis') / 1000, 'unixepoch') IS NOT NULL
             GROUP BY month ORDER BY month DESC"
        ).bind(&wid).bind(&uid).fetch_all(&mut *tx).await.map_err(internal)?;
        for (month, income, expense, count) in totals {
            summaries.push(json!({"workspaceId":wid,"monthUtc":month,"incomePaise":income,"expensePaise":expense,"entryCount":count}));
        }
        workspaces.push(serde_json::from_str::<Value>(&data).map_err(internal)?);
        let ms: Vec<(String, String, String, String, String)> = sqlx::query_as(
            "SELECT user_id,member_id,name,role,profile FROM members WHERE workspace_id=?",
        )
        .bind(&wid)
        .fetch_all(&mut *tx)
        .await
        .map_err(internal)?;
        for (user, member, name, role, profile) in ms {
            let mut m = json!({"id":member,"workspaceId":wid,"authUserId":user,"name":name,"role":role,"isActive":true,"updatedAt":now()*1000,"syncState":"SYNCED","relationship":"Member","colorHex":"#0E7C66","monthlyAllowancePaise":0});
            let profile: Value = serde_json::from_str(&profile).map_err(internal)?;
            for key in [
                "isActive",
                "relationship",
                "colorHex",
                "monthlyAllowancePaise",
            ] {
                if let Some(value) = profile.get(key) {
                    m[key] = value.clone();
                }
            }
            members.push(m);
        }
        let rows: Vec<(String, String, String, String, String)> = sqlx::query_as(
            "SELECT kind,owner_id,visibility,shared,data FROM records WHERE workspace_id=?",
        )
        .bind(&wid)
        .fetch_all(&mut *tx)
        .await
        .map_err(internal)?;
        let mut visible_accounts = std::collections::HashSet::new();
        for (kind, owner, vis, shared, data) in &rows {
            if kind == "accounts" && can_view(owner, vis, shared, &uid, &mid) {
                let v: Value = serde_json::from_str(data).map_err(internal)?;
                if let Some(id) = v["row"]["id"].as_str() {
                    visible_accounts.insert(id.to_owned());
                }
            }
        }
        for (kind, owner, vis, shared, data) in rows {
            if !can_view(&owner, &vis, &shared, &uid, &mid) {
                continue;
            }
            let mut v: Value = serde_json::from_str(&data).map_err(internal)?;
            if kind == "entries"
                && v["lines"].as_array().is_none_or(|ls| {
                    ls.iter().any(|l| {
                        !l["accountId"]
                            .as_str()
                            .is_some_and(|id| visible_accounts.contains(id))
                    })
                })
            {
                continue;
            }
            if owner != uid && vis == "AMOUNT_ONLY" {
                redact_amount_only(&kind, &mut v);
            }
            records.push(json!({"kind":kind,"data":v["row"],"lines":v["lines"]}));
        }
    }
    tx.commit().await.map_err(internal)?;
    Ok(Json(
        json!({"pushed":pushed,"workspaces":workspaces,"members":members,"records":records,"summaries":summaries}),
    ))
}

#[derive(Deserialize)]
struct Invite {
    access_token: Option<String>,
    workspace_id: String,
    role: String,
}
async fn invite(
    State(app): State<App>,
    headers: HeaderMap,
    Json(i): Json<Invite>,
) -> Result<Json<Value>> {
    let (uid, _) = identity(&app, &headers, i.access_token.as_deref()).await?;
    if !matches!(i.role.as_str(), "editor" | "viewer" | "admin") {
        return Err(bad());
    }
    let role: Option<String> =
        sqlx::query_scalar("SELECT role FROM members WHERE workspace_id=? AND user_id=?")
            .bind(&i.workspace_id)
            .bind(uid)
            .fetch_optional(&app.db)
            .await
            .map_err(internal)?;
    if role.as_deref() != Some("owner") {
        return Err(forbidden());
    }
    let code = secret();
    sqlx::query("INSERT INTO invites(token_hash,workspace_id,role,expires_at) VALUES(?,?,?,?)")
        .bind(hash(&code))
        .bind(i.workspace_id)
        .bind(i.role)
        .bind(now() + 86400)
        .execute(&app.db)
        .await
        .map_err(internal)?;
    Ok(Json(json!({"code":code})))
}
#[derive(Deserialize)]
struct Accept {
    access_token: Option<String>,
    code: String,
    name: String,
}
#[derive(Deserialize)]
struct RevokeInvite {
    access_token: Option<String>,
    workspace_id: String,
    code: String,
}
async fn revoke_invite(
    State(app): State<App>,
    headers: HeaderMap,
    Json(i): Json<RevokeInvite>,
) -> Result<Json<Value>> {
    let (uid, _) = identity(&app, &headers, i.access_token.as_deref()).await?;
    if i.code.len() != 43 {
        return Err(bad());
    }
    let role: Option<String> =
        sqlx::query_scalar("SELECT role FROM members WHERE workspace_id=? AND user_id=?")
            .bind(&i.workspace_id)
            .bind(uid)
            .fetch_optional(&app.db)
            .await
            .map_err(internal)?;
    if role.as_deref() != Some("owner") {
        return Err(forbidden());
    }
    let result = sqlx::query("DELETE FROM invites WHERE workspace_id=? AND token_hash=?")
        .bind(i.workspace_id)
        .bind(hash(&i.code))
        .execute(&app.db)
        .await
        .map_err(internal)?;
    Ok(Json(json!({"revoked":result.rows_affected() == 1})))
}
async fn accept(
    State(app): State<App>,
    headers: HeaderMap,
    Json(i): Json<Accept>,
) -> Result<Json<Value>> {
    let (uid, _) = identity(&app, &headers, i.access_token.as_deref()).await?;
    if i.name.is_empty() || i.name.len() > 200 || i.code.len() != 43 {
        return Err(bad());
    }
    let mut tx = app.db.begin().await.map_err(internal)?;
    let row: Option<(String, String)> = sqlx::query_as(
        "DELETE FROM invites WHERE token_hash=? AND expires_at>? RETURNING workspace_id,role",
    )
    .bind(hash(&i.code))
    .bind(now())
    .fetch_optional(&mut *tx)
    .await
    .map_err(internal)?;
    let Some((wid, role)) = row else {
        return Err(bad());
    };
    sqlx::query("INSERT INTO members(workspace_id,user_id,member_id,name,role) VALUES(?,?,?,?,?)")
        .bind(&wid)
        .bind(uid)
        .bind(id())
        .bind(i.name)
        .bind(&role)
        .execute(&mut *tx)
        .await
        .map_err(internal)?;
    tx.commit().await.map_err(internal)?;
    Ok(Json(json!({"workspace_id":wid,"role":role})))
}
async fn health(State(app): State<App>) -> Result<Json<Value>> {
    sqlx::query("SELECT 1 FROM users LIMIT 0")
        .execute(&app.db)
        .await
        .map_err(internal)?;
    Ok(Json(
        json!({"service":"alpha-finance","version":1,"status":"ready"}),
    ))
}
async fn backups(db: SqlitePool, directory: String) {
    loop {
        let result: std::result::Result<(), Box<dyn std::error::Error + Send + std::marker::Sync>> =
            async {
                std::fs::create_dir_all(&directory)?;
                if let Ok(key_path) = env::var("DOCUMENT_KEY_PATH") {
                    let src = std::path::Path::new(&key_path);
                    let key_backup = std::path::Path::new(&directory).join("document-key.bin");
                    if src.exists() && !key_backup.exists() {
                        let tmp = std::path::Path::new(&directory).join("document-key.bin.tmp");
                        std::fs::copy(src, &tmp)?;
                        #[cfg(unix)]
                        {
                            use std::os::unix::fs::PermissionsExt;
                            std::fs::set_permissions(
                                &tmp,
                                std::fs::Permissions::from_mode(0o600),
                            )?;
                        }
                        std::fs::rename(&tmp, &key_backup)?;
                    }
                }
                let target =
                    std::path::Path::new(&directory).join(format!("finance-{}.db", now() / 86400));
                if !target.exists() {
                    let path = target.to_string_lossy().into_owned();
                    if let Err(e) = sqlx::query("VACUUM INTO ?").bind(&path).execute(&db).await {
                        let _ = std::fs::remove_file(&target);
                        return Err(e.into());
                    }
                    tracing::info!("Daily database backup completed");
                }
                let mut files: Vec<_> = std::fs::read_dir(&directory)?
                    .filter_map(|e| e.ok())
                    .filter(|e| {
                        let n = e.file_name().to_string_lossy().into_owned();
                        n.strip_prefix("finance-")
                            .and_then(|s| s.strip_suffix(".db"))
                            .is_some_and(|s| s.parse::<i64>().is_ok())
                    })
                    .map(|e| e.path())
                    .collect();
                files.sort();
                while files.len() > 7 {
                    std::fs::remove_file(files.remove(0))?;
                }
                Ok(())
            }
            .await;
        if let Err(e) = result {
            tracing::warn!("Database backup failed: {e}");
        }
        tokio::time::sleep(Duration::from_secs(3600)).await;
    }
}
#[tokio::main]
async fn main() -> std::result::Result<(), Box<dyn std::error::Error>> {
    documents::initialize_key()?;
    tracing_subscriber::fmt().with_env_filter("info").init();
    let path = env::var("DATABASE_URL").unwrap_or_else(|_| "sqlite://alpha-finance.db".into());
    let opts = SqliteConnectOptions::from_str(&path)?
        .create_if_missing(true)
        .foreign_keys(true)
        .journal_mode(SqliteJournalMode::Wal)
        .synchronous(SqliteSynchronous::Full)
        .busy_timeout(Duration::from_secs(10));
    let db = SqlitePoolOptions::new()
        .max_connections(5)
        .connect_with(opts)
        .await?;
    sqlx::migrate!().run(&db).await?;
    sqlx::query("UPDATE document_ocr_jobs SET status='failed',error='OCR was interrupted by a server restart. Retry.',updated_at=? WHERE status='running'")
        .bind(now()).execute(&db).await?;
    if let Ok(directory) = env::var("BACKUP_DIR") {
        tokio::spawn(backups(db.clone(), directory));
    }
    let app = App {
        db,
        password_slots: Arc::new(Semaphore::new(2)),
        attempts: Arc::new(Mutex::new(HashMap::new())),
    };
    let router = Router::new()
        .route("/api/alpha-finance/v1/health", get(health))
        .route("/api/alpha-finance/v1/documents", post(documents::handle))
        .route("/api/alpha-finance/v1/auth/register", post(register))
        .route("/api/alpha-finance/v1/auth/login", post(login))
        .route("/api/alpha-finance/v1/auth/claim", post(claim))
        .route("/api/alpha-finance/v1/admin/import", post(import_legacy))
        .route("/api/alpha-finance/v1/auth/recover", post(recover))
        .route("/api/alpha-finance/v1/auth/me", get(me))
        .route("/api/alpha-finance/v1/auth/logout", post(logout))
        .route("/api/alpha-finance/v1/auth/delete", post(delete_account))
        .route("/api/alpha-finance/v1/sync", post(sync))
        .route("/api/alpha-finance/v1/invites", post(invite))
        .route("/api/alpha-finance/v1/invites/accept", post(accept))
        .route("/api/alpha-finance/v1/invites/revoke", post(revoke_invite))
        .layer(DefaultBodyLimit::max(16 * 1024 * 1024))
        .layer(SetResponseHeaderLayer::overriding(
            header::CACHE_CONTROL,
            axum::http::HeaderValue::from_static("no-store"),
        ))
        .layer(SetResponseHeaderLayer::overriding(
            header::X_CONTENT_TYPE_OPTIONS,
            axum::http::HeaderValue::from_static("nosniff"),
        ))
        .with_state(app);
    let addr = env::var("BIND_ADDR").unwrap_or_else(|_| "127.0.0.1:9102".into());
    let listener = tokio::net::TcpListener::bind(&addr).await?;
    tracing::info!(%addr, "Alpha Finance listening");
    axum::serve(listener, router)
        .with_graceful_shutdown(async {
            let _ = tokio::signal::ctrl_c().await;
        })
        .await?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn privacy_and_balance() {
        assert!(!can_read("a", "PRIVATE", "", "b", "m"));
        assert!(can_read("a", "SELECTIVE", "m", "b", "m"));
        let lines = vec![
            json!({"id":"l1","entryId":"e","accountId":"a","debitPaise":100,"creditPaise":0}),
            json!({"id":"l2","entryId":"e","accountId":"b","debitPaise":0,"creditPaise":100}),
        ];
        assert!(validate_lines(&lines, "e").is_ok());
        assert!(validate_lines(&lines, "other").is_err());
    }
    #[test]
    fn amount_only_projection_removes_identifiers() {
        assert!(can_view("a", "AMOUNT_ONLY", "", "b", "m"));
        assert!(!can_read("a", "AMOUNT_ONLY", "", "b", "m"));
        assert!(!can_view("a", "SUMMARY_ONLY", "", "b", "m"));
        let mut value = json!({"row":{"title":"Secret","merchant":"Shop","notes":"Note","receiptBreakdown":{"entryId":"e","grandTotalPaise":100}},
            "lines":[{"memo":"Secret","category":"Private","memberId":"m","debitPaise":100}]});
        redact_amount_only("entries", &mut value);
        assert_eq!(value["row"]["title"], "Private Item");
        assert_eq!(value["row"]["merchant"], "");
        assert!(value["row"].get("receiptBreakdown").is_none());
        assert_eq!(value["lines"][0]["memo"], "");
        assert_eq!(value["lines"][0]["debitPaise"], 100);
    }
    #[tokio::test]
    async fn migrated_identity_can_be_claimed_only_once() {
        let db = SqlitePoolOptions::new()
            .max_connections(1)
            .connect("sqlite::memory:")
            .await
            .unwrap();
        sqlx::migrate!().run(&db).await.unwrap();
        let code = secret();
        sqlx::query("INSERT INTO users(id,email,password_hash,recovery_hash) VALUES('legacy','test@example.invalid','!',?)")
            .bind(hash(&code)).execute(&db).await.unwrap();
        let app = App {
            db,
            password_slots: Arc::new(Semaphore::new(2)),
            attempts: Arc::new(Mutex::new(HashMap::new())),
        };
        let request = || Claim {
            email: "test@example.invalid".into(),
            password: "a sufficiently long password".into(),
            recovery_code: code.clone(),
        };
        let session = claim(State(app.clone()), Json(request()))
            .await
            .ok()
            .unwrap()
            .0;
        assert_eq!(session.user["id"], "legacy");
        assert!(session.recovery_code.is_some());
        assert!(claim(State(app.clone()), Json(request())).await.is_err());
        assert_eq!(
            identity(&app, &HeaderMap::new(), Some(&session.access_token))
                .await
                .ok()
                .unwrap()
                .0,
            "legacy"
        );
    }
    #[tokio::test]
    async fn summary_only_entries_return_totals_without_rows() {
        let db = SqlitePoolOptions::new()
            .max_connections(1)
            .connect("sqlite::memory:")
            .await
            .unwrap();
        sqlx::migrate!().run(&db).await.unwrap();
        for user in ["a", "b"] {
            sqlx::query(
                "INSERT INTO users(id,email,password_hash,recovery_hash) VALUES(?,?,'!','x')",
            )
            .bind(user)
            .bind(format!("{user}@example.invalid"))
            .execute(&db)
            .await
            .unwrap();
        }
        sqlx::query("INSERT INTO workspaces(id,data,updated_at) VALUES('w','{}',0)")
            .execute(&db)
            .await
            .unwrap();
        for user in ["a", "b"] {
            sqlx::query("INSERT INTO members(workspace_id,user_id,member_id,name,role) VALUES('w',?,?,?,'owner')")
                .bind(user).bind(user).bind(user).execute(&db).await.unwrap();
        }
        let data = json!({"row":{"id":"e","kind":"expense","timestampMillis":1700000000000i64,"isDeleted":false},
            "lines":[{"debitPaise":123,"creditPaise":0},{"debitPaise":0,"creditPaise":123}]});
        sqlx::query("INSERT INTO records(workspace_id,kind,id,owner_id,visibility,shared,updated_at,data) VALUES('w','entries','e','a','SUMMARY_ONLY','',0,?)")
            .bind(data.to_string()).execute(&db).await.unwrap();
        let token = secret();
        sqlx::query("INSERT INTO sessions(token_hash,user_id,expires_at) VALUES(?,'b',?)")
            .bind(hash(&token))
            .bind(now() + 60)
            .execute(&db)
            .await
            .unwrap();
        let app = App {
            db,
            password_slots: Arc::new(Semaphore::new(2)),
            attempts: Arc::new(Mutex::new(HashMap::new())),
        };
        let response = sync(
            State(app),
            HeaderMap::new(),
            Json(Sync {
                access_token: Some(token),
                workspaces: vec![],
                changes: vec![],
            }),
        )
        .await
        .ok()
        .unwrap()
        .0;
        assert_eq!(response["records"].as_array().unwrap().len(), 0);
        assert_eq!(response["summaries"][0]["expensePaise"], 123);
        assert_eq!(response["summaries"][0]["entryCount"], 1);
    }
    #[tokio::test]
    async fn sync_accepts_null_receipt_and_rejects_mismatched_total() {
        let db = SqlitePoolOptions::new()
            .max_connections(1)
            .connect("sqlite::memory:")
            .await
            .unwrap();
        sqlx::migrate!().run(&db).await.unwrap();
        sqlx::query(
            "INSERT INTO users(id,email,password_hash,recovery_hash) VALUES('u','u@example.invalid','!','x')",
        )
        .execute(&db)
        .await
        .unwrap();
        sqlx::query("INSERT INTO workspaces(id,data,updated_at) VALUES('ws','{}',0)")
            .execute(&db)
            .await
            .unwrap();
        sqlx::query(
            "INSERT INTO members(workspace_id,user_id,member_id,name,role) VALUES('ws','u','m','U','owner')",
        )
        .execute(&db)
        .await
        .unwrap();
        let token = secret();
        sqlx::query("INSERT INTO sessions(token_hash,user_id,expires_at) VALUES(?,'u',?)")
            .bind(hash(&token))
            .bind(now() + 60)
            .execute(&db)
            .await
            .unwrap();
        let app = App {
            db,
            password_slots: Arc::new(Semaphore::new(2)),
            attempts: Arc::new(Mutex::new(HashMap::new())),
        };
        let make_sync = |receipt: Value| {
            let lines = vec![
                json!({"id":"l1","entryId":"e1","accountId":"a_exp","debitPaise":500,"creditPaise":0}),
                json!({"id":"l2","entryId":"e1","accountId":"a_bank","debitPaise":0,"creditPaise":500}),
            ];
            Sync {
                access_token: Some(token.clone()),
                workspaces: vec![],
                changes: vec![
                    Change {
                        kind: "accounts".into(),
                        data: json!({"id":"a_exp","workspaceId":"ws","updatedAt":10,"visibility":"FULLY_SHARED"}),
                        lines: vec![],
                    },
                    Change {
                        kind: "accounts".into(),
                        data: json!({"id":"a_bank","workspaceId":"ws","updatedAt":10,"visibility":"FULLY_SHARED"}),
                        lines: vec![],
                    },
                    Change {
                        kind: "entries".into(),
                        data: json!({"id":"e1","workspaceId":"ws","updatedAt":10,"visibility":"PRIVATE","receiptBreakdown":receipt}),
                        lines,
                    },
                ],
            }
        };
        assert!(sync(State(app.clone()), HeaderMap::new(), Json(make_sync(json!({"entryId":"e1","grandTotalPaise":999})))).await.is_err());
        assert!(sync(State(app), HeaderMap::new(), Json(make_sync(Value::Null))).await.is_ok());
    }
}
