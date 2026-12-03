local receivedHost=false
local syncVersionOK,syncPeerVersion,syncWarned=false,nil,false
local log={}
local function trace(t) log[#log+1]=t; if #log>80 then table.remove(log,1) end end
local function active() return db and db.active and not db.localPause and (flaskHost() or (identity('player')=='Roffel' and receivedHost and peerUnit() and (solo or IsInGroup()))) end
-- Addon-message budget. The server gives each prefix a burst of 10 messages and
-- regains 1 per second; a send over budget fails with AddonMessageThrottle and
-- the message is lost (warcraft.wiki.gg: C_ChatInfo.SendAddonMessage). The
-- addon keeps the same budget: a message within it goes out at once, as before;
-- the rest wait in a short FIFO that sendPump() drains as budget returns, ahead
-- of snapshot rows. A throttle result puts the message back at the front.
-- SEND_COST keeps a 0.1 margin for clock jitter between client and server, so a
-- message sent with less than 1.1 left waits up to 0.1 s (for example the 10th
-- of a burst sent in a single frame).
local sendBudget,sendPending,SEND_COST=10,{},1.1
local function lastValue(...) local n=select('#',...); if n>0 then return (select(n,...)) end end
-- Current clients return Enum.SendAddonMessageResult (some as the last value), older ones a boolean.
local function sendOutcome(ok,...) if ok then return true,lastValue(...) end; return false,(...) end
local function transmit(payload)
 sendBudget=sendBudget-1
 local ok,result=sendOutcome(pcall((C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage,PREFIX,payload,'PARTY'))
 trace('TX '..payload:sub(1,24)..' '..tostring(ok)..(result~=nil and ' '..tostring(result) or ''))
 local throttle=Enum and Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.AddonMessageThrottle or 3
 if ok and result==throttle then sendBudget=0; return false,'throttled' end
 if not ok or result==false or (type(result)=='number' and result~=0) then trace('SEND FAILED '..tostring(result)); return false,'send failed' end
 return true,result
end
local function flaskSend(payload)
 if solo then solo.tx[#solo.tx+1]=payload; return true end
 if not IsInGroup() or IsInRaid() or not ((C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage) then return end
 if #sendPending>0 or sendBudget<SEND_COST then
  if #sendPending>=80 then trace('QUEUE FULL '..payload:sub(1,24)); return false,'queue full' end
  sendPending[#sendPending+1]=payload; return true
 end
 local ok,err=transmit(payload); if err=='throttled' then table.insert(sendPending,1,payload) end; return ok,err
end
-- Called every frame: regain budget and send waiting messages while it lasts.
local function sendPump(elapsed)
 sendBudget=math.min(10,sendBudget+elapsed)
 while sendBudget>=SEND_COST and #sendPending>0 do
  if not IsInGroup() or IsInRaid() then sendPending={}; return end
  local payload=table.remove(sendPending,1)
  if select(2,transmit(payload))=='throttled' then table.insert(sendPending,1,payload); return end
 end
end
-- The bulk snapshot stream only sends when nothing else is waiting and the
-- budget allows it, so state and dialogue messages always go first.
local function sendReady() return #sendPending==0 and sendBudget>=SEND_COST end
local function localLine(who,line,screen)
 if not partyChatAllowed() then
  if screen and not solo then if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage('[Innkeeper] '..line,1,.8,.3) end; if UIErrorsFrame then UIErrorsFrame:AddMessage(line,1,.8,.3,1) end end
  return
 end
 if solo then solo.chat[#solo.chat+1]='Innkeeper: '..line; return end
 if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage('[Party] ['..who..']: '..line,.67,.67,1) end
 if screen and UIErrorsFrame then UIErrorsFrame:AddMessage(line,1,.8,.3,1) end
end
local function deliver(who,line,screen)
 -- Public chat is opt-in; never retry a possibly delivered public message.
 if not partyChatAllowed() then localLine(who,line,screen); return end
 if db.partyHumor then
  local fn=solo and solo.publicSend or (not solo and ((C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage))
  if fn then
   local ok,result=pcall(fn,'['..who..'] '..line,'PARTY')
   if ok and result~=false then if who=='Bromli Hearthbrew' then flaskSend('IL111:'..line) end; return end
  end
 end
 localLine(who,line,screen)
 flaskSend('H16:'..who..':'..(screen and '1' or '0')..':'..line)
end
