#!/usr/bin/env python3
"""Initialize a fresh /opt/yuanshen installation. Never replace existing credentials."""
import argparse, json, os, secrets, re
from pathlib import Path

p=argparse.ArgumentParser()
p.add_argument("--root", type=Path, default=Path("/opt/yuanshen"))
p.add_argument("--owner", required=True, help="Administrator QQ number")
p.add_argument("--gateway", required=True, help="IPv4 gateway of the private Docker network")
args=p.parse_args()
from ipaddress import IPv4Address
gateway=str(IPv4Address(args.gateway))
if not re.fullmatch(r"[1-9][0-9]{4,14}",args.owner):
    p.error("Invalid QQ number")
os.umask(0o077)
root=args.root.resolve()
app=root/"app"
miao=app/"Miao-Yunzai"
cfg=miao/"config/config"
nap=root/"nap/config"
for folder in (app/"logs",cfg,miao/"logs",miao/"temp",root/"store",root/"nap/qq",nap):
    folder.mkdir(parents=True,exist_ok=True)

def write(path,data):
    path.parent.mkdir(exist_ok=True,parents=True)
    if path.exists():
        print("Keeping",path)
        return
    with path.open("x",encoding="utf-8") as f:
        f.write(data if isinstance(data,str) else json.dumps(data,indent=2))

write(app/"private.json",{"token":secrets.token_hex(32)})
token=json.loads((app/"private.json").read_text())["token"]
if not token:
    raise ValueError("Missing OneBot token")
write(nap/"onebot11.json",{"network":{"websocketServers":[{"name":"miao-local","enable":True,"host":"0.0.0.0","port":3001,"messagePostFormat":"array","reportSelfMessage":False,"token":token}]}})
write(nap/"napcat.json",{})
write(nap/"webui.json",{"host":"0.0.0.0","port":6099,"token":secrets.token_hex(24),"accessControlMode":"whitelist","ipWhitelist":["127.0.0.1",gateway]})
write(cfg/"redis.yaml","host: 127.0.0.1\nport: 16389\ndb: 0\n")
write(cfg/"bot.yaml","skip_login: false\nchromium_path: '/opt/yuanshen/chrome/opt/google/chrome/chrome'\n")
write(cfg/"other.yaml","autoFriend: 0\nautoQuit: 0\ndisablePrivate: false\nmasterQQ: ["+args.owner+"]\nwhiteGroup: []\nwhiteQQ: []\nblackQQ: []\nblackGroup: []\n")
guoba=miao/"plugins/guoba-plugin"
settings=(guoba/"defSet/application.yaml").read_text(encoding="utf-8")
settings=settings.replace("  host: auto","  host: 127.0.0.1")
settings=re.sub(r"(?m)^  secret:.*$","  secret: "+secrets.token_hex(32),settings)
write(guoba/"config/application.yaml",settings)
