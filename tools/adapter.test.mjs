import assert from "node:assert/strict"
import test from "node:test"
import { fromOneBot, routeProfile, sendTo, makeForwardMsg } from "../Miao-Yunzai/onebot-message.mjs"

test("Genshin service mapping and optional mentions", () => {
  for (const [text, expected] of [
    ["#更新面板", "#米游社更新面板"],
    ["#米游社更新面板", "#更新面板"],
    ["#原神更新面板 123456789", "#原神米游社更新面板123456789"],
    ["#星铁更新面板", "#星铁更新面板"],
    ["#面板帮助", "#面板帮助"]
  ]) {
    assert.equal(routeProfile(fromOneBot(text))[0].text, expected)
    const segments = [{type:"at", data:{qq:"12345"}},{type:"text", data:{text}}]
    const result = routeProfile(fromOneBot(segments))
    assert.equal(result[0].qq, "12345")
    assert.equal(result[1].text, expected)
  }
})
test("Group and private replies go to their own chat", async () => {
  const socket={send(raw){this.last=JSON.parse(raw)}}
  for (const [kind, target] of [["private",{user_id:10001}],["group",{group_id:10002}]]) {
    const reply = sendTo(socket, target)
    await reply(["ok",{type:"image",file:Buffer.from("test")}])
    assert.equal(socket.last.action,"send_"+kind+"_msg")
    const {message,...recipient}=socket.last.params
    assert.deepEqual(recipient,target)
    assert.equal(message[1].data.file,"base64://dGVzdA==")
    await reply(makeForwardMsg([{user_id:10003,message:"ok"}]))
    assert.equal(socket.last.action,"send_"+kind+"_forward_msg")
  }
})
