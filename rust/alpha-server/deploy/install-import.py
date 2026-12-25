import hashlib
import os
import shutil
import sqlite3
import time
from pathlib import Path

directory = Path.home() / ".alpha-finance"
candidate = directory / "server-import.new"
expected = (directory / "server-import.sha256").read_text().strip()
if hashlib.sha256(candidate.read_bytes()).hexdigest() != expected:
    raise RuntimeError("Finance release checksum failed")
database = directory / "finance.db"
with sqlite3.connect(database) as connection:
    with sqlite3.connect(directory / f"finance-before-import-{int(time.time())}.db") as backup:
        connection.backup(backup)
candidate.chmod(0o700)
os.replace(candidate, directory / "server-import")
cloud_db = Path.home() / "cloudhub/data/cloudhub.db"
with sqlite3.connect(cloud_db, timeout=10) as connection:
    with sqlite3.connect(directory / f"cloud-before-import-{int(time.time())}.db") as backup:
        connection.backup(backup)
    row = connection.execute("SELECT command FROM apps WHERE id=? AND name=? AND port=?",
                             ("cb0f064f0e", "Alpha Finance", 9102)).fetchone()
    if not row:
        raise RuntimeError("Expected Finance registration was not found")
    (directory / "previous-launch-command.txt").write_text(row[0])
    command = "python3 " + str(directory / "launch-import.py")
    connection.execute("UPDATE apps SET command=?,autostart=1 WHERE id=? AND name=? AND port=?",
                       (command, "cb0f064f0e", "Alpha Finance", 9102))
print("Finance binary verified, databases backed up, launch command updated")
