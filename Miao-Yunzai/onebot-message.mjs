export function fromOneBot(message) {
  if (typeof message === 'string') return [{type:'text', text:message}]
  return message.map(({type,data}) => ({...data,type}))
}

// Swap only the two Genshin refresh commands, leaving the upstream plugin intact.
export function routeProfile(message) {
  const text = message.filter(m => m.type === 'text').map(m => m.text).join('').trim()
  const match = /^[#＃](原神)?(米游社)?更新面板\s*(\d{9,10})?$/.exec(text)
  if (!match) return message
  const command = '#' + (match[1] || '') + (match[2] ? '' : '米游社') + '更新面板' + (match[3] || '')
  let first = true
  return message.flatMap(part => {
    if (part.type !== 'text') return [part]
    if (!first) return []
    first = false
    return [{type:'text', text:command}]
  })
}

// Yunzai and Guoba attach optional preview metadata to the returned object.
export function makeForwardMsg(nodes) {
  return {type:'forward', data:{}, nodes}
}

function segments(msg) {
  const result=[]
  for (const item of [msg].flat(Infinity)) {
    if (typeof item === 'string' || item?.type === 'text') {
      result.push({type:'text',data:{text:String(item.text ?? item).replace('或尝试使用【#米游社更新面板】','或尝试使用【#更新面板】')}})
    } else if (item?.type === 'at') {
      result.push({type:'at',data:{qq:String(item.qq)}})
    } else if (item?.type === 'face') {
      result.push({type:'face',data:{id:String(item.id)}})
    } else if (['image','record','video'].includes(item?.type)) {
      const file=Buffer.isBuffer(item.file) ? 'base64://'+item.file.toString('base64') : item.file
      if (typeof file === 'string') result.push({type:item.type,data:{file}})
    }
  }
  return result
}

export function sendTo(socket,target) {
  const chat=target.group_id ? 'group' : 'private'
  return async msg=>{
    const forward=Array.isArray(msg) && msg.length===1 ? msg[0] : msg
    if (forward?.nodes) {
      const messages=forward.nodes.map(node=>({type:'node',data:{
        user_id:String(node.user_id),nickname:node.nickname || 'Bot',content:segments(node.message)
      }}))
      socket.send(JSON.stringify({action:'send_'+chat+'_forward_msg',params:{...target,messages}}))
    } else {
      const message=segments(msg)
      if(!message.length)return false
      socket.send(JSON.stringify({action:'send_'+chat+'_msg',params:{...target,message}}))
    }
    return true
  }
}
