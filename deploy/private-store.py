#!/usr/bin/env python3
"""Centralize runtime state without copying it to the Git worktree."""
import argparse
import os
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--root",type=Path,default=Path("/opt/yuanshen"))
parser.add_argument("--check",action="store_true")
args=parser.parse_args()
base=args.root.resolve(strict=True)
private=base/"private"
bot=base/"app/Miao-Yunzai"
pairs={
    base/"app/private.json":"bot/private.json",
    bot/"config/config":"bot/config",
    bot/"data":"bot/data",
    bot/"logs":"bot/logs",
    bot/"temp":"bot/temp",
    base/"app/logs":"bot/test-output",
    base/"store":"bot/redis",
    base/"nap/config":"napcat/config",
    base/"nap/qq":"napcat/qq",
    base/"app/NapCat":"archive/napcat-initial",
    base/"app/data":"archive/redis-initial",
}
for plugin,dirs in {"genshin":["config"],"guoba-plugin":["config","data"],"xiaoyao-cvs-plugin":["config","data"],"miao-plugin":["config/cfg.js","config/character.js","config/profile.js","config/gacha.js","config/help.js"]}.items():
    for item in dirs:
        pairs[bot/"plugins"/plugin/item]="bot/plugins/"+plugin+"/"+item
if private.is_symlink() or (private.exists() and not private.is_dir()):
    raise SystemExit("Unexpected private directory")
pending=[]
for source,rel in pairs.items():
    target=private/rel
    if source.is_symlink() and source.resolve(strict=True)==target:
        continue
    if not source.exists() and not target.exists():
        continue
    if source.is_symlink() or target.exists() or target.is_symlink():
        raise SystemExit("Conflicting path: "+rel)
    if source.resolve()!=source or target.resolve()!=target or source.stat().st_dev!=base.stat().st_dev:
        raise SystemExit("Incompatible path: "+rel)
    pending.append((source,target))
print("Paths to relocate:",len(pending))
if args.check or not pending:
    raise SystemExit(0)
os.umask(0o077)
uid=(base/"app").stat().st_uid
gid=(base/"app").stat().st_gid
private.mkdir(exist_ok=True)
os.chown(private,0,gid)
private.chmod(0o710)
moved=[]
try:
    for src,dest in pending:
        dest.parent.mkdir(parents=True,exist_ok=True)
        parent=dest.parent
        if dest.is_relative_to(private/"bot"):
            while parent!=private:
                os.chown(parent,uid,gid)
                parent.chmod(0o700)
                parent=parent.parent
        src.rename(dest)
        moved.append((src,dest))
        src.symlink_to(dest,target_is_directory=dest.is_dir())
        dest.chmod(0o700 if dest.is_dir() else 0o600)
except BaseException:
    for src,dest in reversed(moved):
        if src.is_symlink() and src.readlink()==dest:
            src.unlink()
        dest.rename(src)
    raise
print("Private storage ready")
