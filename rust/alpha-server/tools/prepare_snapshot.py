"""Prepare the supported Supabase snapshot for a fresh Alpha Finance import.

Input is a JSON object mapping source table names to arrays of rows. The
output contains financial data. Store it securely and remove it after import.
"""
import argparse
import datetime
import json
import os


def millis(value):
    stamp = datetime.datetime.fromisoformat(value.replace("Z", "+00:00"))
    if stamp.tzinfo is None:
        raise ValueError("Timestamp must include a timezone")
    return int(stamp.timestamp() * 1000)


def prepare(source):
    supported = {"users", "workspaces", "workspace_members", "accounts"}
    for table, rows in source.items():
        if not isinstance(rows, list) or any(not isinstance(r, dict) or "id" not in r for r in rows):
            raise ValueError(f"Invalid rows in {table}")
        if table not in supported and rows:
            raise ValueError(f"Nonempty table {table} needs an explicit mapping")
    users = source["users"]
    workspaces = source["workspaces"]
    members = [{
        "id": m["id"], "workspaceId": m["workspace_id"],
        "authUserId": m["user_id"], "name": m["name"], "role": m["role"].lower()
    } for m in source["workspace_members"]]
    for w in workspaces:
        if w.get("deleted_at"):
            raise ValueError("Deleted workspaces need an explicit mapping")
        if not any(m["workspaceId"] == w["id"] and m["authUserId"] == w["created_by"] for m in members):
            members.append({"id": "mem_" + w["id"].replace("-", "")[:24],
                            "workspaceId": w["id"], "authUserId": w["created_by"],
                            "name": "Owner", "role": "owner"})
    normalized = [{
        "id": w["id"], "name": w["name"], "type": w["type"], "currency": w["currency"],
        "fyStartMonth": w["fy_start_month"], "createdAt": millis(w["created_at"]),
        "updatedAt": millis(w["updated_at"]), "syncState": "SYNCED"
    } for w in workspaces]
    records = []
    for a in source["accounts"]:
        if a.get("deleted_at"):
            raise ValueError("Deleted accounts need an explicit mapping")
        member = next(m for m in members if m["workspaceId"] == a["workspace_id"]
                      and m["authUserId"] == a["owner_user_id"])
        shared = []
        for uid in a.get("shared_with_user_ids") or []:
            shared.append(next((m["id"] for m in members if m["workspaceId"] == a["workspace_id"]
                                and m["authUserId"] == uid), uid))
        row = {
            "id": a["id"], "workspaceId": a["workspace_id"], "name": a["name"], "type": a["type"],
            "institution": a.get("institution") or "", "lastFourDigits": a.get("last_four_digits") or "",
            "creditLimitPaise": a.get("credit_limit_paise") or 0, "isDefaultCash": a["is_default_cash"],
            "isActive": a["is_active"], "ownerMemberId": member["id"], "visibility": a["visibility"],
            "sharedWithCsv": ",".join(shared), "updatedAt": millis(a["updated_at"]), "syncState": "SYNCED"
        }
        records.append({"kind": "accounts", "ownerId": a["owner_user_id"], "data": row, "lines": []})
    return {"users": users, "workspaces": normalized, "members": members, "records": records, "archive": source}


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("snapshot")
    parser.add_argument("output")
    args = parser.parse_args()
    with open(args.snapshot, encoding="utf-8") as f:
        result = prepare(json.load(f))
    fd = os.open(args.output, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        json.dump(result, f, separators=(",", ":"), ensure_ascii=False)
