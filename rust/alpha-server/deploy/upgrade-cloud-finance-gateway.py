"""One-time Alpha Cloud gateway upgrade. Replace SHA256_PLACEHOLDER before upload.

Run as the Cloud service user. Keeps a backup and restores it if the new
gateway fails its local health check. Does not modify cloud databases.
"""
import hashlib
import os
import shutil
import signal
import subprocess
import time
import urllib.error
import urllib.request
from pathlib import Path

HOME = Path.home()
ROOT = HOME / "cloudhub"
BIN = ROOT / "alpha-cloud"
PID = ROOT / "data/cloudhub.pid"
SOURCE = Path("/storage/emulated/0/CloudHub/alpha-cloud-finance-gateway")
EXPECTED = "SHA256_PLACEHOLDER"


def digest(path):
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def status(path):
    try:
        with urllib.request.urlopen("http://127.0.0.1:8090" + path, timeout=2) as response:
            return response.status
    except urllib.error.HTTPError as e:
        return e.code
    except OSError:
        return 0


def alive(pid):
    try:
        stat = Path(f"/proc/{pid}/stat").read_text()
        return stat.rsplit(")", 1)[1].strip().split()[0] != "Z"
    except OSError:
        return False


def launch():
    env = os.environ.copy()
    env["CLOUDHUB_CONFIG"] = str(ROOT / "configs/cloudhub.json")
    env["ALPHA_CLOUD_HOME"] = str(ROOT)
    log = (ROOT / "logs/cloudhub.log").open("ab", buffering=0)
    try:
        proc = subprocess.Popen([str(BIN)], cwd=ROOT, env=env, stdin=subprocess.DEVNULL,
                                stdout=log, stderr=log, start_new_session=True)
    finally:
        log.close()
    tmp = PID.with_suffix(".new")
    tmp.write_text(str(proc.pid))
    os.replace(tmp, PID)
    return proc


def main():
    if not BIN.is_file() or not SOURCE.is_file() or digest(SOURCE) != EXPECTED:
        raise RuntimeError("Binary verification failed")
    old_pid = int(PID.read_text().strip())
    if not os.path.samefile(f"/proc/{old_pid}/exe", BIN):
        raise RuntimeError("Cloud PID does not match the expected executable")
    old_exe = os.stat(f"/proc/{old_pid}/exe")
    backup = ROOT / f"alpha-cloud.finance-backup-{int(time.time())}"
    shutil.copy2(BIN, backup)
    candidate = ROOT / "alpha-cloud.finance-new"
    shutil.copyfile(SOURCE, candidate)
    candidate.chmod(0o700)
    if digest(candidate) != EXPECTED:
        raise RuntimeError("Copied binary verification failed")
    os.replace(candidate, BIN)
    new = None
    try:
        os.kill(old_pid, signal.SIGTERM)
        for _ in range(50):
            if not alive(old_pid):
                break
            time.sleep(0.2)
        else:
            # Graceful shutdown can wait indefinitely for SSE connections.
            # Force-stop only the verified old process after its listener closes.
            current = os.stat(f"/proc/{old_pid}/exe")
            if (current.st_dev, current.st_ino) != (old_exe.st_dev, old_exe.st_ino) or status("/api/health") != 0:
                raise RuntimeError("Original Cloud process is still serving")
            os.kill(old_pid, signal.SIGKILL)
            for _ in range(50):
                if not alive(old_pid):
                    break
                time.sleep(0.2)
            else:
                raise RuntimeError("Original Cloud process did not stop")
        # The watchdog may already have started the replacement.
        if status("/api/health") == 200 and status("/api/finance/v1/health") == 401:
            print("Finance gateway upgrade verified by watchdog", flush=True)
            return
        new = launch()
        for _ in range(150):
            if new.poll() is not None:
                break
            if status("/api/health") == 200 and status("/api/finance/v1/health") == 401:
                print("Finance gateway upgrade verified", flush=True)
                return
            time.sleep(0.2)
        raise RuntimeError("New Cloud service failed verification")
    except Exception:
        if new is not None and new.poll() is None:
            new.terminate()
            try:
                new.wait(timeout=10)
            except subprocess.TimeoutExpired:
                new.kill()
                new.wait()
        restore = ROOT / "alpha-cloud.finance-restore"
        shutil.copy2(backup, restore)
        os.replace(restore, BIN)
        if not alive(old_pid):
            launch()
        raise


if __name__ == "__main__":
    main()
