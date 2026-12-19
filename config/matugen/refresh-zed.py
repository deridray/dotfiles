"""Publish the generated Matugen palette through Zed's live settings."""
import json
import re
from pathlib import Path

zed = Path.home() / ".config/zed"
settings = zed / "settings.json"
theme = json.loads((zed / "themes/Matugen.json").read_text())["themes"][0]["style"]
# Horizon syntax and diagnostics are static. Only mirror wallpaper-dependent fields.
dynamic = {key: value for key, value in theme.items()
           if key == "players" or (isinstance(value, str) and value.startswith("#")
           and not key.startswith(("terminal.ansi.", "vim.")))}
original = settings.read_text()
source = original
match = re.search(r'(?m)^  "theme_overrides"\s*:\s*\{', source)
if not match:
    if '"theme_overrides"' in source:
        raise ValueError("Unrecognized Zed theme override layout")
    start = source.index("{") + 1
    source = source[:start] + '\n  "theme_overrides": {},' + source[start:]
    match = re.search(r'(?m)^  "theme_overrides"\s*:\s*\{', source)
start = match.end()
entry = re.match(r'\s*"Matugen"\s*:\s*', source[start:])
body = json.dumps(dynamic, indent=2).replace("\n", "\n    ")
if entry:
    start += entry.end()
    _, end = json.JSONDecoder().raw_decode(source, start)
    updated = source[:start] + body + source[end:]
else:
    if '"Matugen":' in source:
        raise ValueError("Existing Matugen override needs merging")
    updated = source[:start] + '\n    "Matugen": ' + body + ',\n  ' + source[start:]
if updated != original and settings.read_text() == original:
    settings.write_text(updated)
