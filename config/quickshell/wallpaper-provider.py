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
        print(json.dumps([{"name":p.name,"path":str(p),"url":p.as_uri()} for p in files]))
    elif action=="set":
        path=sys.argv[2]
        subprocess.run(["awww","img",path,"--transition-type","grow","--transition-fps","240","--transition-step","160","--transition-duration","0.8","--transition-pos","center"],check=True)
        result=subprocess.run(["matugen","image",path,"-m","dark","-t","scheme-tonal-spot","--source-color-index","0"])
        return 0 if result.returncode==0 else 2
if __name__=="__main__": sys.exit(main())
