#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
for i in {1..30}; do
  if bash ys-status.sh 2>/dev/null | grep -q 'online true'; then echo '机器人 QQ 已在线'; exit 0; fi
  if docker exec ys-napcat test -s /app/napcat/cache/qrcode.png 2>/dev/null; then
    docker exec ys-napcat cat /app/napcat/cache/qrcode.png | python3 -c '
from PIL import Image,ImageOps
import itertools,math,sys
im=Image.open(sys.stdin.buffer).convert("L").point(lambda x:255 if x>127 else 0)
n=0
for y in range(im.height):
    for _,run in itertools.groupby(im.crop((0,y,im.width,y+1)).getdata()):
        n=math.gcd(n,len(list(run)))
im=ImageOps.expand(im.resize((im.width//n,im.height//n),0),border=4,fill=255)
for y in range(0,im.height,2):
    line=""
    for x in range(im.width):
        a=im.getpixel((x,y))>0
        b=y+1>=im.height or im.getpixel((x,y+1))>0
        line+=" ▀▄█"[int(a)+2*int(b)]
    print("\033[97;40m"+line+"\033[0m")
'
    echo '请在手机 QQ 确认登录。二维码过期后等 NapCat 刷新，再运行 sudo bash deploy/qr.sh。'
    exit 0
  fi
  sleep 2
done
echo '尚未生成二维码，请先检查容器状态。' >&2
exit 1
