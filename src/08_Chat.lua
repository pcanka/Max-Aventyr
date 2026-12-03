local receivedHost=false
local log={}
local function trace(t) log[#log+1]=t; if #log>80 then table.remove(log,1) end end
local function active() return db and db.active and not db.localPause and (flaskHost() or (identity('player')=='Roffel' and receivedHost and peerUnit() and (solo or IsInGroup()))) end
local function flaskSend(payload)
 if solo then solo.tx[#solo.tx+1]=payload; return true end
 if not IsInGroup() or IsInRaid() or not ((C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage) then return end
 local ok,err=pcall((C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage,PREFIX,payload,'PARTY'); trace('TX '..payload:sub(1,24)..' '..tostring(ok)); return ok,err
end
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
