cd /opt/yuanshen/app/Miao-Yunzai
/opt/yuanshen/node/bin/node <<'JS'
const WS=require('ws'), cfg=require('../private.json')
const s=new WS('ws://127.0.0.1:3001',{headers:{Authorization:'Bearer '+cfg.token}})
s.on('error',e=>{console.log('not ready',e.code);process.exit(1)})
s.on('open',()=>s.send(JSON.stringify({action:'get_status',params:{},echo:'health'})))
s.on('message',raw=>{let m=JSON.parse(raw);if(m.echo==='health'){console.log('online',m.data?.online,'good',m.data?.good);process.exit(0)}})
setTimeout(()=>process.exit(2),4500)
JS
