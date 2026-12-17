#!/usr/bin/env python3
import json, os, subprocess, sys
from pathlib import Path
EXTS={".jpg",".jpeg",".png",".webp",".bmp",".gif"}
def expand(s): return Path(os.path.expandvars(os.path.expanduser(s))).resolve()
def main():
    action=sys.argv[1]
    if action=="list":
        directory=expand(sys.argv[2])
        files=sorted((p for p in directory.iterdir() if p.is_file() and p.suffix.lower() in EXTS), key=lambda p:p.name.lower()) if directory.is_dir() else []
        print(json.dumps([{"name":p.name,"path":str(p)} for p in files]))
    elif action=="set":
        provider,path=sys.argv[2:4]
        if provider=="awww":
            subprocess.run(["awww","img",path,"--transition-type","grow","--transition-step","160","--transition-duration","0.8","--transition-pos","center"],check=True)
        elif provider=="hyprpaper":
            subprocess.run(["hyprctl","hyprpaper","preload",path],check=True)
            subprocess.run(["hyprctl","hyprpaper","wallpaper",f", {path}"],check=True)
        elif provider=="mpvpaper":
            output=subprocess.check_output(["wlr-randr"],text=True).splitlines()
            monitor=next((line.strip().split()[0] for line in output if line and not line[0].isspace()),"")
            subprocess.run(["mpvpaper","-o","no-audio loop-file=inf",monitor,path],check=True)
        else: raise SystemExit("unknown provider")
        subprocess.run(["matugen","image",path,"-m","dark","-t","scheme-tonal-spot","--source-color-index","0"],check=True)
if __name__=="__main__": main()
