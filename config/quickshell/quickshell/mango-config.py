#!/usr/bin/env python3
"""Read and update Mango appearance settings without moving existing config lines."""
import json
import re
import sys
from pathlib import Path

ROOT = Path.home() / ".config/mango/conf.d"
APPEARANCE = ROOT / "appearance.toml"
RULES = ROOT / "windowrules.toml"
KEYS = {
    "blur", "blur_layer", "focused_opacity", "unfocused_opacity",
    "border_radius", "shadows", "layer_shadows", "animations",
    "layer_animations", "animation_duration_open", "animation_duration_close",
}
def read_values():
    values = {}
    if APPEARANCE.exists():
        for line in APPEARANCE.read_text().splitlines():
            match = re.match(r"^\s*([A-Za-z0-9_]+)\s*=\s*([^#]+)", line)
            if match and match.group(1) in KEYS:
                values[match.group(1)] = match.group(2).strip()
    return values

def update_key(key, value):
    if key not in KEYS:
        raise SystemExit("unsupported Mango setting")
    text = APPEARANCE.read_text()
    lines = text.splitlines(keepends=True)
    matches = [i for i, line in enumerate(lines)
               if re.match(rf"^\s*{re.escape(key)}\s*=", line)]
    # Mango reads the last active definition, so update that same line.
    if matches:
        i = matches[-1]
        ending = "\n" if lines[i].endswith("\n") else ""
        comment = ""
        if "#" in lines[i]:
            comment = " #" + lines[i].split("#", 1)[1].rstrip("\n")
        lines[i] = f"{key}={value}{comment}{ending}"
    else:
        anchor = next((i for i, line in enumerate(lines) if line.strip() == "#Opacity"), len(lines))
        lines.insert(anchor, f"{key}={value}\n")
    APPEARANCE.write_text("".join(lines))

def main():
    action = sys.argv[1] if len(sys.argv) > 1 else "get"
    if action == "get":
        print(json.dumps(read_values()))
    elif action == "set" and len(sys.argv) == 4:
        update_key(sys.argv[2], sys.argv[3])
    elif action == "get-rules":
        print(RULES.read_text() if RULES.exists() else "", end="")
    elif action == "rules":
        RULES.write_text(sys.stdin.read())
    else:
        raise SystemExit("usage: mango-config.py get | set KEY VALUE | get-rules | rules")
if __name__ == "__main__":
    main()
