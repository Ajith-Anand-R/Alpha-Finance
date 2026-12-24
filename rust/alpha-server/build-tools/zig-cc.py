import subprocess
import sys
import tempfile
import re
from pathlib import Path

args = [arg for arg in sys.argv[1:] if not arg.startswith("--target=")
        and arg not in ("-Wl,--fix-cortex-a53-843419", "-nostartfiles")
        and not re.search(r"[\\/](?:crt1|crti|crtbegin|crtend|crtn)\.o$", arg.strip('"'))]
temporary = []
try:
    for i, arg in enumerate(args):
        if arg.startswith("@"):
            source = Path(arg[1:].strip('"'))
            content = source.read_text(encoding="utf-8-sig")
            content = content.replace("-Wl,--fix-cortex-a53-843419", "")
            # Zig supplies its own musl startup objects.
            content = re.sub(r'"[^"\n]*[\\/](?:crt1|crti|crtbegin|crtend|crtn)\.o"', '', content)
            content = "\n".join(line for line in content.splitlines()
                                if not re.search(r"[\\/](?:crt1|crti|crtbegin|crtend|crtn)\.o$", line.strip().strip('"')))
            content = content.replace('"-nostartfiles"', '').replace('-nostartfiles', '')
            with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", suffix=".rsp", delete=False) as out:
                out.write(content)
                temporary.append(Path(out.name))
            args[i] = "@" + str(temporary[-1])
    status = subprocess.call([sys.executable, "-m", "ziglang", "cc", "-target", "aarch64-linux-musl", *args])
finally:
    for path in temporary:
        path.unlink(missing_ok=True)
sys.exit(status)
