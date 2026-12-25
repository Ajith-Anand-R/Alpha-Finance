CREATE TABLE document_ocr_jobs (
 document_id TEXT PRIMARY KEY REFERENCES documents(id) ON DELETE CASCADE,
 status TEXT NOT NULL,
 text TEXT NOT NULL DEFAULT '',
 error TEXT NOT NULL DEFAULT '',
 updated_at INTEGER NOT NULL
);
