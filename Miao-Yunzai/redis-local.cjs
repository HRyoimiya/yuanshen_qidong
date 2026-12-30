const client=require('redis').createClient({url:'redis://127.0.0.1:16389',socket:{reconnectStrategy:false,connectTimeout:2000}})
client.on('error',()=>{})
setTimeout(()=>process.exit(1),5000)
;(async()=>{
 try {await client.connect()} catch(e){process.exit(e.code==='ECONNREFUSED'?2:1)}
 const {dir}=await client.configGet('dir')
 if(!['/cygdrive/e/yuanshen/data/redis','e:/yuanshen/data/redis'].includes(dir.replaceAll('\\','/').toLowerCase()))process.exit(1)
 if(process.argv[2]==='stop'){
   await client.sendCommand(['SHUTDOWN','SAVE']).catch(()=>{})
 } else console.log(await client.ping())
 process.exit(0)
})().catch(()=>process.exit(1))
