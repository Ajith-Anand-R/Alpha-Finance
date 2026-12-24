import hashlib
import os
import shutil
import sys

home = os.path.expanduser("~/.alpha-finance")
os.makedirs(home, mode=0o700, exist_ok=True)
dest = home + "/server"
expected = "c86806063e1f5e705e77f211f771a463c49e89ae0c3e3b49426502a6069d883c"

def digest(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1048576), b""):
            h.update(chunk)
    return h.hexdigest()

if not os.path.isfile(dest) or digest(dest) != expected:
    found = None
    for root, dirs, files in os.walk("/storage/emulated/0/CloudHub"):
        if root.count("/") > 12:
            dirs[:] = []
            continue
        if "alpha-finance-server-v5" in files:
            path = os.path.join(root, "alpha-finance-server-v5")
            if digest(path) == expected:
                found = path
                break
    if not found:
        sys.exit("Verified Alpha Finance binary not found")
    shutil.copyfile(found, dest)
os.chmod(dest, 0o700)
os.environ["DATABASE_URL"] = "sqlite://" + home + "/finance.db"
os.environ["BACKUP_DIR"] = home + "/backups"
os.environ["BIND_ADDR"] = "127.0.0.1:9102"
os.execv(dest, [dest])


