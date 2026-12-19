from pathlib import Path
from subprocess import check_output
from zipfile import ZipFile, ZIP_DEFLATED
import re

folder = Path.home() / ".config/telegram"
palette = (folder / "colors.tdesktop-theme").read_text()
surface = re.search(r"^windowBg:\s*(#[0-9a-fA-F]{6});", palette, re.M)[1]
background = check_output(["magick", "-size", "512x512", "xc:" + surface, "-strip", "png24:-"])
target = folder / "Matugen.tdesktop-theme"
temp = target.with_suffix(".tmp")
with ZipFile(temp, "w", ZIP_DEFLATED) as archive:
    archive.writestr("colors.tdesktop-theme", palette)
    archive.writestr("background.png", background)
temp.replace(target)
