CREATE TABLE documents (
 id TEXT PRIMARY KEY,
 workspace_id TEXT NOT NULL REFERENCES workspaces(id) ON DELETE CASCADE,
 owner_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 metadata TEXT NOT NULL,
 size INTEGER NOT NULL CHECK(size > 0 AND size <= 26214400),
 sha256 TEXT NOT NULL,
 complete INTEGER NOT NULL DEFAULT 0,
 created_at INTEGER NOT NULL,
 UNIQUE(workspace_id,owner_id,sha256)
);
CREATE TABLE document_chunks (
 document_id TEXT NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
 chunk_index INTEGER NOT NULL,
 encrypted BLOB NOT NULL,
 PRIMARY KEY(document_id,chunk_index)
);
