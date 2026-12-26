-- The addon counts whenever it is switched on; there is no host to wait for.
local function active() return db and db.active==true and not db.localPause end
-- Local-only display: these lines never reach another player.
local function localLine(who,line,screen)
 if solo then solo.chat[#solo.chat+1]=who..': '..line; return end
 if DEFAULT_CHAT_FRAME then
  if partyChatAllowed() then DEFAULT_CHAT_FRAME:AddMessage('[Party] ['..who..']: '..line,.67,.67,1)
  else DEFAULT_CHAT_FRAME:AddMessage('['..who..'] '..line,1,.8,.3) end
 end
 if screen and UIErrorsFrame then UIErrorsFrame:AddMessage(line,1,.8,.3,1) end
end
-- Real PARTY chat is used only in a verified two-person group with my partner,
-- and only when party chat is switched on. Never retry a possibly delivered
-- public message. Without the partner, the line is shown to me alone.
local function deliver(who,line,screen)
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
