use super::*;
use chacha20poly1305::{
    ChaCha20Poly1305, KeyInit, Nonce,
    aead::{Aead, Payload},
};

const CHUNK: usize = 256 * 1024;

#[derive(Deserialize)]
pub struct DocumentRequest {
    access_token: Option<String>,
    action: String,
    id: Option<String>,
    workspace_id: Option<String>,
    metadata: Option<Value>,
    index: Option<usize>,
    data: Option<String>,
}

async fn owner(app: &App, id: &str, uid: &str) -> Result<(String, i64, String, i64)> {
    sqlx::query_as("SELECT metadata,size,sha256,complete FROM documents d WHERE id=? AND owner_id=? AND EXISTS(SELECT 1 FROM members m WHERE m.workspace_id=d.workspace_id AND m.user_id=d.owner_id)")
        .bind(id).bind(uid).fetch_optional(&app.db).await.map_err(internal)?.ok_or_else(forbidden)
}

fn cipher() -> Result<ChaCha20Poly1305> {
    static KEY: std::sync::OnceLock<(String, [u8; 32])> = std::sync::OnceLock::new();
    let path = env::var("DOCUMENT_KEY_PATH").map_err(internal)?;
    if let Some((cached_path, cached_key)) = KEY.get()
        && cached_path == &path
    {
        return ChaCha20Poly1305::new_from_slice(cached_key).map_err(internal);
    }
    let bytes = std::fs::read(&path).map_err(internal)?;
    if bytes.len() != 32 {
        return Err(internal("invalid document encryption key"));
    }
    let mut key = [0u8; 32];
    key.copy_from_slice(&bytes);
    let _ = KEY.set((path, key));
    ChaCha20Poly1305::new_from_slice(&key).map_err(internal)
}

pub async fn handle(
    State(app): State<App>,
    headers: HeaderMap,
    Json(input): Json<DocumentRequest>,
) -> Result<Json<Value>> {
    let (uid, _) = identity(&app, &headers, input.access_token.as_deref()).await?;
    match input.action.as_str() {
        "ocr_start" => {
            let did = input.id.as_deref().ok_or_else(bad)?;
            let (metadata, _, _, complete) = owner(&app, did, &uid).await?;
            if complete != 1 {
                return Err(bad());
            }
            let meta: Value = serde_json::from_str(&metadata).map_err(internal)?;
            let name = field(&meta, "name")?.to_lowercase();
            if ![".jpg", ".jpeg", ".png", ".webp", ".tiff", ".tif", ".bmp"]
                .iter()
                .any(|ext| name.ends_with(ext))
            {
                return Err(Error(
                    StatusCode::BAD_REQUEST,
                    "cloud_ocr_requires_a_receipt_image",
                ));
            }
            let slots = ocr_slots();
            let permit = slots
                .try_acquire_owned()
                .map_err(|_| Error(StatusCode::TOO_MANY_REQUESTS, "cloud_ocr_busy"))?;
            let queued = sqlx::query("INSERT INTO document_ocr_jobs(document_id,status,updated_at) VALUES(?,'running',?) ON CONFLICT(document_id) DO UPDATE SET status='running',error='',updated_at=excluded.updated_at WHERE document_ocr_jobs.status='failed'")
                .bind(did).bind(now()).execute(&app.db).await.map_err(internal)?;
            if queued.rows_affected() > 0 {
                let app = app.clone();
                let did = did.to_owned();
                tokio::spawn(async move {
                    let _permit = permit;
                    let result = run_ocr(&app, &did).await;
                    let (status, text, error) = match result {
                        Ok(text) => ("complete", text, ""),
                        Err(_) => (
                            "failed",
                            String::new(),
                            "The private OCR worker could not read this image. Retry or review it locally.",
                        ),
                    };
                    let _ = sqlx::query("UPDATE document_ocr_jobs SET status=?,text=?,error=?,updated_at=? WHERE document_id=?")
                        .bind(status).bind(text).bind(error).bind(now()).bind(did).execute(&app.db).await;
                });
            }
            Ok(Json(json!({"ok":true})))
        }
        "ocr_status" => {
            let did = input.id.as_deref().ok_or_else(bad)?;
            owner(&app, did, &uid).await?;
            let row: Option<(String, String, String)> = sqlx::query_as(
                "SELECT status,text,error FROM document_ocr_jobs WHERE document_id=?",
            )
            .bind(did)
            .fetch_optional(&app.db)
            .await
            .map_err(internal)?;
            let Some((status, text, error)) = row else {
                return Err(bad());
            };
            Ok(Json(json!({"status":status,"text":text,"error":error})))
        }
        "list" => {
            let rows: Vec<(String, String, String, i64)> = sqlx::query_as(
                "SELECT id,workspace_id,metadata,created_at FROM documents d WHERE owner_id=? AND complete=1 AND EXISTS(SELECT 1 FROM members m WHERE m.workspace_id=d.workspace_id AND m.user_id=d.owner_id) ORDER BY created_at DESC LIMIT 10000")
                .bind(&uid).fetch_all(&app.db).await.map_err(internal)?;
            let mut docs = Vec::new();
            for (id, wid, meta, created) in rows {
                docs.push(json!({"id":id,"workspace_id":wid,"metadata":serde_json::from_str::<Value>(&meta).map_err(internal)?,"created_at":created}));
            }
            Ok(Json(json!({"documents":docs})))
        }
        "init" => {
            let wid = input.workspace_id.as_deref().ok_or_else(bad)?;
            let allowed: bool = sqlx::query_scalar("SELECT EXISTS(SELECT 1 FROM members WHERE workspace_id=? AND user_id=? AND role<>'viewer')")
                .bind(wid).bind(&uid).fetch_one(&app.db).await.map_err(internal)?;
            if !allowed {
                return Err(forbidden());
            }
            let meta = input.metadata.ok_or_else(bad)?;
            let size = meta["size"].as_i64().ok_or_else(bad)?;
            let sha = field(&meta, "sha256")?;
            let name = field(&meta, "name")?;
            if size <= 0
                || size > 25 * 1024 * 1024
                || sha.len() != 64
                || !sha.bytes().all(|b| b.is_ascii_hexdigit())
                || name.len() > 255
                || meta.to_string().len() > 32768
            {
                return Err(bad());
            }
            let did = id();
            sqlx::query("INSERT INTO documents(id,workspace_id,owner_id,metadata,size,sha256,created_at) VALUES(?,?,?,?,?,?,?) ON CONFLICT(workspace_id,owner_id,sha256) DO UPDATE SET metadata=excluded.metadata WHERE documents.size=excluded.size")
                .bind(&did).bind(wid).bind(&uid).bind(meta.to_string()).bind(size).bind(sha).bind(now())
                .execute(&app.db).await.map_err(internal)?;
            let (did, complete): (String,i64) = sqlx::query_as("SELECT id,complete FROM documents WHERE workspace_id=? AND owner_id=? AND sha256=?")
                .bind(wid).bind(&uid).bind(sha).fetch_one(&app.db).await.map_err(internal)?;
            let received: Vec<i64> =
                sqlx::query_scalar("SELECT chunk_index FROM document_chunks WHERE document_id=?")
                    .bind(&did)
                    .fetch_all(&app.db)
                    .await
                    .map_err(internal)?;
            Ok(Json(
                json!({"id":did,"complete":complete==1,"received":received,"chunk_size":CHUNK}),
            ))
        }
        "put" => {
            let did = input.id.as_deref().ok_or_else(bad)?;
            let (_, size, _, complete) = owner(&app, did, &uid).await?;
            if complete == 1 {
                return Ok(Json(json!({"ok":true})));
            }
            let index = input.index.ok_or_else(bad)?;
            if index >= (size as usize).div_ceil(CHUNK) {
                return Err(bad());
            }
            let data = input.data.as_deref().ok_or_else(bad)?;
            if data.len() > CHUNK * 2 {
                return Err(bad());
            }
            let raw = URL_SAFE_NO_PAD.decode(data).map_err(|_| bad())?;
            let expected = CHUNK.min(size as usize - index * CHUNK);
            if raw.len() != expected {
                return Err(bad());
            }
            let mut nonce = [0u8; 12];
            rand::rngs::OsRng.fill_bytes(&mut nonce);
            let aad = format!("{did}:{index}");
            let encrypted = cipher()?
                .encrypt(
                    Nonce::from_slice(&nonce),
                    Payload {
                        msg: &raw,
                        aad: aad.as_bytes(),
                    },
                )
                .map_err(|_| internal("encryption"))?;
            let mut blob = nonce.to_vec();
            blob.extend(encrypted);
            sqlx::query("INSERT INTO document_chunks(document_id,chunk_index,encrypted) SELECT ?,?,? WHERE EXISTS(SELECT 1 FROM documents WHERE id=? AND complete=0) ON CONFLICT(document_id,chunk_index) DO NOTHING")
                .bind(did).bind(index as i64).bind(blob).bind(did).execute(&app.db).await.map_err(internal)?;
            if read_chunk(&app, did, index).await? != raw {
                return Err(conflict());
            }
            Ok(Json(json!({"ok":true})))
        }
        "get" => {
            let did = input.id.as_deref().ok_or_else(bad)?;
            let (_, size, _, complete) = owner(&app, did, &uid).await?;
            let index = input.index.ok_or_else(bad)?;
            if complete != 1 || index >= (size as usize).div_ceil(CHUNK) {
                return Err(bad());
            }
            let raw = read_chunk(&app, did, index).await?;
            Ok(Json(json!({"data":URL_SAFE_NO_PAD.encode(raw)})))
        }
        "finalize" => {
            let did = input.id.as_deref().ok_or_else(bad)?;
            let (_, size, sha, _) = owner(&app, did, &uid).await?;
            let mut hasher = Sha256::new();
            let mut count = 0usize;
            for index in 0..(size as usize).div_ceil(CHUNK) {
                let raw = read_chunk(&app, did, index).await?;
                count += raw.len();
                hasher.update(raw);
            }
            if count != size as usize || format!("{:x}", hasher.finalize()) != sha {
                return Err(bad());
            }
            sqlx::query("UPDATE documents SET complete=1 WHERE id=?")
                .bind(did)
                .execute(&app.db)
                .await
                .map_err(internal)?;
            Ok(Json(json!({"ok":true})))
        }
        "delete" => {
            let did = input.id.as_deref().ok_or_else(bad)?;
            owner(&app, did, &uid).await?;
            sqlx::query("DELETE FROM documents WHERE id=? AND owner_id=?")
                .bind(did)
                .bind(uid)
                .execute(&app.db)
                .await
                .map_err(internal)?;
            Ok(Json(json!({"ok":true})))
        }
        _ => Err(bad()),
    }
}

async fn read_chunk(app: &App, did: &str, index: usize) -> Result<Vec<u8>> {
    let blob: Vec<u8> = sqlx::query_scalar(
        "SELECT encrypted FROM document_chunks WHERE document_id=? AND chunk_index=?",
    )
    .bind(did)
    .bind(index as i64)
    .fetch_optional(&app.db)
    .await
    .map_err(internal)?
    .ok_or_else(bad)?;
    if blob.len() < 28 {
        return Err(internal("corrupt chunk"));
    }
    let aad = format!("{did}:{index}");
    cipher()?
        .decrypt(
            Nonce::from_slice(&blob[..12]),
            Payload {
                msg: &blob[12..],
                aad: aad.as_bytes(),
            },
        )
        .map_err(|_| internal("corrupt chunk"))
}

pub fn initialize_key() -> std::result::Result<(), Box<dyn std::error::Error>> {
    use std::io::Write;
    let Ok(path) = env::var("DOCUMENT_KEY_PATH") else {
        return Ok(());
    };
    if let Some(parent) = std::path::Path::new(&path).parent() {
        for item in std::fs::read_dir(parent)? {
            let item = item?;
            let name = item.file_name().to_string_lossy().into_owned();
            if let Some(uuid) = name
                .strip_prefix("ocr-")
                .and_then(|s| s.strip_suffix(".image"))
            {
                if Uuid::parse_str(uuid).is_ok() && item.file_type()?.is_file() {
                    std::fs::remove_file(item.path())?;
                }
            }
        }
    }
    if std::path::Path::new(&path).exists() {
        if std::fs::read(&path)?.len() != 32 {
            return Err("Invalid document encryption key".into());
        }
        return Ok(());
    }
    let mut options = std::fs::OpenOptions::new();
    options.write(true).create_new(true);
    #[cfg(unix)]
    {
        use std::os::unix::fs::OpenOptionsExt;
        options.mode(0o600);
    }
    let mut output = options.open(&path)?;
    let mut key = [0u8; 32];
    rand::rngs::OsRng.fill_bytes(&mut key);
    output.write_all(&key)?;
    output.sync_all()?;
    Ok(())
}

fn ocr_slots() -> Arc<Semaphore> {
    static SLOTS: std::sync::OnceLock<Arc<Semaphore>> = std::sync::OnceLock::new();
    SLOTS.get_or_init(|| Arc::new(Semaphore::new(1))).clone()
}

async fn run_ocr(app: &App, did: &str) -> Result<String> {
    use tokio::io::AsyncReadExt;
    let size: i64 = sqlx::query_scalar("SELECT size FROM documents WHERE id=? AND complete=1")
        .bind(did)
        .fetch_one(&app.db)
        .await
        .map_err(internal)?;
    let key_path = env::var("DOCUMENT_KEY_PATH").map_err(internal)?;
    let directory = std::path::Path::new(&key_path).parent().ok_or_else(bad)?;
    let path = directory.join(format!("ocr-{}.image", id()));
    let work = async {
        use std::io::Write;
        let mut options = std::fs::OpenOptions::new();
        options.write(true).create_new(true);
        #[cfg(unix)]
        {
            use std::os::unix::fs::OpenOptionsExt;
            options.mode(0o600);
        }
        let mut file = options.open(&path).map_err(internal)?;
        for index in 0..(size as usize).div_ceil(CHUNK) {
            file.write_all(&read_chunk(app, did, index).await?)
                .map_err(internal)?;
        }
        drop(file);
        let program = env::var("OCR_TESSERACT").unwrap_or_else(|_| "tesseract".into());
        let mut command = tokio::process::Command::new(program);
        command
            .arg(&path)
            .args([
                "stdout",
                "-l",
                "eng+tam",
                "--psm",
                "6",
                "-c",
                "preserve_interword_spaces=1",
            ])
            .stdin(std::process::Stdio::null())
            .stderr(std::process::Stdio::null())
            .stdout(std::process::Stdio::piped())
            .kill_on_drop(true);
        let mut child = command.spawn().map_err(internal)?;
        let output = child.stdout.take().ok_or_else(bad)?;
        let mut text = Vec::new();
        output
            .take(1_000_001)
            .read_to_end(&mut text)
            .await
            .map_err(internal)?;
        if text.len() > 1_000_000 {
            return Err(bad());
        }
        let status = child.wait().await.map_err(internal)?;
        if !status.success() {
            return Err(internal("ocr failed"));
        }
        String::from_utf8(text).map_err(internal)
    };
    let result = tokio::time::timeout(Duration::from_secs(120), work)
        .await
        .map_err(|_| internal("ocr timeout"))
        .and_then(|r| r);
    let _ = std::fs::remove_file(&path);
    result
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn chunked_upload_round_trip_enforces_checksum_and_owner_isolation() {
        let dir = std::env::temp_dir().join(format!("af-doc-test-{}", Uuid::new_v4()));
        std::fs::create_dir_all(&dir).unwrap();
        let key_path = dir.join("document-key.bin");
        std::fs::write(&key_path, [42u8; 32]).unwrap();
        unsafe {
            env::set_var("DOCUMENT_KEY_PATH", &key_path);
        }

        let db = SqlitePoolOptions::new()
            .max_connections(1)
            .connect("sqlite::memory:")
            .await
            .unwrap();
        sqlx::migrate!().run(&db).await.unwrap();
        for user in ["owner_a", "other_b"] {
            sqlx::query(
                "INSERT INTO users(id,email,password_hash,recovery_hash) VALUES(?,?,'!','x')",
            )
            .bind(user)
            .bind(format!("{user}@example.invalid"))
            .execute(&db)
            .await
            .unwrap();
        }
        sqlx::query("INSERT INTO workspaces(id,data,updated_at) VALUES('ws1','{}',0)")
            .execute(&db)
            .await
            .unwrap();
        for user in ["owner_a", "other_b"] {
            sqlx::query(
                "INSERT INTO members(workspace_id,user_id,member_id,name,role) VALUES('ws1',?,?,?,'owner')",
            )
            .bind(user)
            .bind(user)
            .bind(user)
            .execute(&db)
            .await
            .unwrap();
        }
        let tok_a = secret();
        let tok_b = secret();
        for (tok, uid) in [(&tok_a, "owner_a"), (&tok_b, "other_b")] {
            sqlx::query("INSERT INTO sessions(token_hash,user_id,expires_at) VALUES(?,?,?)")
                .bind(hash(tok))
                .bind(uid)
                .bind(now() + 300)
                .execute(&db)
                .await
                .unwrap();
        }
        let app = App {
            db,
            password_slots: Arc::new(Semaphore::new(2)),
            attempts: Arc::new(Mutex::new(HashMap::new())),
        };

        let payload = b"Saravana Stores Milk 2 x 64.00 = 128.00".to_vec();
        let sha = format!("{:x}", Sha256::digest(&payload));

        // Owner initializes upload
        let init_res = handle(
            State(app.clone()),
            HeaderMap::new(),
            Json(DocumentRequest {
                access_token: Some(tok_a.clone()),
                action: "init".into(),
                id: None,
                workspace_id: Some("ws1".into()),
                metadata: Some(json!({"name": "saravana.txt", "size": payload.len(), "sha256": sha})),
                index: None,
                data: None,
            }),
        )
        .await
        .ok()
        .unwrap()
        .0;
        let doc_id = init_res["id"].as_str().unwrap().to_owned();

        // Finalizing before chunk upload must fail
        assert!(
            handle(
                State(app.clone()),
                HeaderMap::new(),
                Json(DocumentRequest {
                    access_token: Some(tok_a.clone()),
                    action: "finalize".into(),
                    id: Some(doc_id.clone()),
                    workspace_id: None,
                    metadata: None,
                    index: None,
                    data: None,
                }),
            )
            .await
            .is_err()
        );

        // Upload chunk & finalize
        assert!(
            handle(
                State(app.clone()),
                HeaderMap::new(),
                Json(DocumentRequest {
                    access_token: Some(tok_a.clone()),
                    action: "put".into(),
                    id: Some(doc_id.clone()),
                    workspace_id: None,
                    metadata: None,
                    index: Some(0),
                    data: Some(URL_SAFE_NO_PAD.encode(&payload)),
                }),
            )
            .await
            .is_ok()
        );
        assert!(
            handle(
                State(app.clone()),
                HeaderMap::new(),
                Json(DocumentRequest {
                    access_token: Some(tok_a.clone()),
                    action: "finalize".into(),
                    id: Some(doc_id.clone()),
                    workspace_id: None,
                    metadata: None,
                    index: None,
                    data: None,
                }),
            )
            .await
            .is_ok()
        );

        // Other member (even workspace owner!) cannot read or delete owner_a's original
        assert!(
            handle(
                State(app.clone()),
                HeaderMap::new(),
                Json(DocumentRequest {
                    access_token: Some(tok_b.clone()),
                    action: "get".into(),
                    id: Some(doc_id.clone()),
                    workspace_id: None,
                    metadata: None,
                    index: Some(0),
                    data: None,
                }),
            )
            .await
            .is_err()
        );
        assert!(
            handle(
                State(app.clone()),
                HeaderMap::new(),
                Json(DocumentRequest {
                    access_token: Some(tok_b),
                    action: "delete".into(),
                    id: Some(doc_id.clone()),
                    workspace_id: None,
                    metadata: None,
                    index: None,
                    data: None,
                }),
            )
            .await
            .is_err()
        );

        // Owner downloads exact bytes back
        let got = handle(
            State(app.clone()),
            HeaderMap::new(),
            Json(DocumentRequest {
                access_token: Some(tok_a.clone()),
                action: "get".into(),
                id: Some(doc_id.clone()),
                workspace_id: None,
                metadata: None,
                index: Some(0),
                data: None,
            }),
        )
        .await
        .ok()
        .unwrap()
        .0;
        let decoded = URL_SAFE_NO_PAD
            .decode(got["data"].as_str().unwrap())
            .unwrap();
        assert_eq!(decoded, payload);

        // Owner deletes document
        assert!(
            handle(
                State(app),
                HeaderMap::new(),
                Json(DocumentRequest {
                    access_token: Some(tok_a),
                    action: "delete".into(),
                    id: Some(doc_id),
                    workspace_id: None,
                    metadata: None,
                    index: None,
                    data: None,
                }),
            )
            .await
            .is_ok()
        );
        let _ = std::fs::remove_dir_all(&dir);
    }
}
