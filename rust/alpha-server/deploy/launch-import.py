import os
from pathlib import Path

directory = Path.home() / ".alpha-finance"
directory.mkdir(mode=0o700, exist_ok=True)
os.environ["DATABASE_URL"] = "sqlite://" + str(directory / "finance.db")
os.environ["BACKUP_DIR"] = str(directory / "backups")
os.environ["DOCUMENT_KEY_PATH"] = str(directory / "document-key.bin")
os.environ["BIND_ADDR"] = "127.0.0.1:9102"
os.environ["OMP_THREAD_LIMIT"] = "2"
binary = str(directory / "server-import")
os.execv(binary, [binary])
