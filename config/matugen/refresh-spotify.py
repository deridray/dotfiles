"""Sync Ziro after Matugen writes color.ini, without starting Spotify."""
import configparser
import fcntl
import os
from pathlib import Path
import re
import subprocess
from datetime import datetime

home = Path.home()
config = home / ".config/spicetify"
cache = Path(os.environ.get("XDG_CACHE_HOME") or home / ".cache") / "matugen"
cache.mkdir(parents=True, exist_ok=True)
cli = home / ".spicetify/spicetify"
theme = config / "Themes/Ziro"


def sync(log):
    settings = configparser.ConfigParser(interpolation=None, strict=False)
    settings.read(config / "config-xpui.ini")
    if settings["Setting"]["current_theme"] != "Ziro":
        return
    xpui = Path(settings["Setting"]["spotify_path"]) / "Apps/xpui"
    colors = configparser.ConfigParser()
    colors.read(theme / "color.ini")
    palette = colors["matugen"]

    def installed():
        index = xpui / "index.html"
        return index.exists() and "theme.js" in index.read_text()

    def matches():
        css = xpui / "colors.css"
        if not css.exists():
            return False
        values = dict(re.findall(r"--spice-([\w-]+):\s*#([\da-fA-F]{6});", css.read_text()))
        return all(values.get(k, "").lower() == palette[k].lower() for k in ("main", "button", "text", "sidebar"))

    for action in (["refresh", "apply"] if installed() else ["apply"]):
        print(action, palette["button"], file=log, flush=True)
        result = subprocess.run([cli, action, "--no-restart"], stdout=log, stderr=subprocess.STDOUT)
        if result.returncode == 0 and installed() and matches():
            print("Installed palette and theme script reference verified", file=log)
            return
    raise RuntimeError("Spotify theme update failed. Check " + str(log.name))


with (cache / "spotify-refresh.lock").open("w") as lock:
    fcntl.flock(lock, fcntl.LOCK_EX)
    with (cache / "spotify-refresh.log").open("w") as log:
        print(datetime.now().isoformat(), file=log)
        try:
            sync(log)
        except Exception as error:
            print(error, file=log)
            raise
