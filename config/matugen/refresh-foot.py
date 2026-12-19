"""Apply Matugen's Foot palette to this user's open Foot terminals."""
import os
import re
from datetime import datetime
from pathlib import Path

theme = Path.home() / ".config/foot/theme.ini"
colors = dict(re.findall(r"^(\w+)=([0-9a-fA-F]{6})$", theme.read_text(), re.M))
keys = [f"{group}{n}" for group in ("regular", "bright") for n in range(8)]
codes = [f"4;{i};#{colors[key]}" for i, key in enumerate(keys)]
codes += ["10;#" + colors["foreground"], "11;#" + colors["background"]]
payload = "".join(f"\033]{code}\033\\" for code in codes).encode()

# Foot's children have a controlling terminal even when fdinfo is inaccessible.
uid = os.getuid()
feet = set()
children = []
for proc in Path("/proc").glob("[0-9]*"):
    try:
        if proc.stat().st_uid != uid:
            continue
        pid = int(proc.name)
        if (proc / "comm").read_bytes().strip() == b"foot":
            feet.add(pid)
        fields = (proc / "stat").read_bytes().rsplit(b") ", 1)[1].split()
        parent, tty = int(fields[1]), int(fields[4])
        if tty > 0:
            children.append((parent, tty))
    except (OSError, ValueError, IndexError):
        continue

targets = {tty for parent, tty in children if parent in feet}
updated = 0
for device in Path("/dev/pts").glob("[0-9]*"):
    try:
        info = device.stat()
        if info.st_uid != uid or info.st_rdev not in targets:
            continue
        fd = os.open(device, os.O_WRONLY | os.O_NOCTTY | os.O_NONBLOCK)
        try:
            if os.fstat(fd).st_rdev == info.st_rdev and os.write(fd, payload) == len(payload):
                updated += 1
        finally:
            os.close(fd)
    except OSError:
        continue

cache = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "matugen"
cache.mkdir(parents=True, exist_ok=True)
(cache / "foot-refresh.log").write_text(
    f"{datetime.now():%F %T} foot={len(feet)} terminals={len(targets)} updated={updated}\n"
)
