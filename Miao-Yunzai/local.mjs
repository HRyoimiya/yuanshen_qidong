import { routeProfile, fromOneBot, sendTo, makeForwardMsg } from './onebot-message.mjs'
import path from 'node:path'
import { readFileSync, writeFileSync, existsSync } from 'node:fs'
import { WebSocket, WebSocketServer } from 'ws'
import assert from 'node:assert/strict'

const test = process.argv.includes('--test-bot')
const config = '../private.json'
const {token}=test ? {token:'test'} : existsSync(config) ? JSON.parse(readFileSync(config)) : {}
if (!token) {
  console.error('请检查 private.json 中的 OneBot 令牌。')
  process.exit(1)
}
const wait=setTimeout(()=>{console.error('初始化或测试超时');process.exit(1)},90000)
// Only the NapCat process skips ICQQ. Leave app.js and its configuration independent.
const {default:cfg}=await import('./lib/config/config.js')
cfg.getConfig('bot').skip_login=true
const {default:Yunzai}=await import('./lib/bot.js')
await Yunzai.run()
// ICQQ locks pickUser on its client instance.
global.Bot=Object.create(Bot,{pickUser:{writable:true}})
const {default:loader}=await import('./lib/plugins/loader.js')
const host='127.0.0.1'
const mock=test ? new WebSocketServer({host,port:0}) : null
if (mock) {
  await new Promise(r=>mock.once('listening',r))
  mock.on('connection',(s,req)=>{
    assert.equal(req.headers.authorization,'Bearer test')
    const sample={post_type:'message',message_type:'private',sub_type:'friend',user_id:100001,self_id:100002,sender:{nickname:'测试'},message:[{type:'text',data:{text:'#面板帮助'}}]}
    const addressed=text=>[{type:'at',data:{qq:String(sample.self_id)}},{type:'text',data:{text:' '+text}}]
    const cases=[sample,{...sample,user_id:12345,sub_type:'other'},
      {...sample,message_type:'group',sub_type:'normal',group_id:567890,user_id:12345,message:'#喵喵帮助'},
      {...sample,message_type:'group',sub_type:'normal',group_id:567891,message:addressed('#面板帮助')}]
    for(const patch of [{user_id:100002},{message_type:'notice'},{message_type:'group'}])s.send(JSON.stringify({...sample,...patch}))
    s.send(JSON.stringify(cases[0]))
    s.on('message',raw=>{
      const {action,params}=JSON.parse(raw)
      const expected=cases[handled-1]
      assert.equal(action,'send_'+expected.message_type+'_msg')
      assert.equal(params.user_id,expected.group_id?undefined:expected.user_id)
      assert.equal(params.group_id,expected.group_id)
      const pic=params.message.find(v=>v.type==='image')
      if(!pic) {console.error(params.message);process.exit(1)}
      const image=pic.data.file.startsWith('file://')
        ? readFileSync(path.resolve(pic.data.file.slice(7)))
        : Buffer.from(pic.data.file.slice(9),'base64')
      assert.ok(image.length>1000)
      writeFileSync('../logs/panel'+handled+'.'+(image[0]===137?'png':'jpg'),image)
      console.log('PASS: OneBot mock -> image',handled,image.length)
      if(handled<cases.length){
        setTimeout(()=>s.send(JSON.stringify(cases[handled])),1200)
        return
      }
      setTimeout(()=>process.exit(0),500)
    })
  })
}
let handled=0
function connect(){
  const socket=new WebSocket('ws://'+host+':'+(mock?.address().port||3001),{headers:{Authorization:'Bearer '+token},followRedirects:false,handshakeTimeout:5000})
  socket.on('open',()=>{
    Bot.pickUser=id=>({user_id:Number(id),sendMsg:sendTo(socket,{user_id:Number(id)}),makeForwardMsg})
    console.log('OneBot WebSocket 已连接')
  })
  socket.on('error',e=>console.warn('OneBot 连接失败',e.code||'请检查令牌'))
  socket.on('close',()=>{if(!test)setTimeout(connect,5000)})
  socket.on('message',async raw=>{
    try {
      const e=JSON.parse(raw)
      if(e.status==='failed')console.warn('OneBot 发送失败',e.retcode)
      const group=e.message_type==='group'
      if(e.post_type!=='message'||(!group&&e.message_type!=='private'))return
      const valid=id=>/^[1-9]\d{0,14}$/.test(String(id))
      if(!valid(e.user_id)||!valid(e.self_id)||String(e.user_id)===String(e.self_id))return
      if(group&&!valid(e.group_id))return
      const target=group?{group_id:Number(e.group_id)}:{user_id:Number(e.user_id)}
      if(!group)delete e.group_id
      e.user_id=Number(e.user_id)
      e.isMaster=false
      if(test)assert.ok(++handled<=4)
      Bot.uin=Number(e.self_id)
      Bot[e.self_id]=Bot
      e.message=routeProfile(fromOneBot(e.message))
      e.raw_message=e.message.filter(m=>m.type==='text').map(m=>m.text).join('')
      e.reply=sendTo(socket,target)
      if(group)e.group={...target,name:e.group_name||String(target.group_id),pickMember:id=>({info:Number(id)===e.user_id?e.sender:{}}),sendMsg:e.reply,makeForwardMsg}
      else e.friend={nickname:e.sender?.nickname,sendMsg:e.reply,makeForwardMsg}
      await loader.deal(e)
    }catch(err){console.error(err);if(test)process.exit(1)}
  })
}
if(!test)clearTimeout(wait)
connect()


