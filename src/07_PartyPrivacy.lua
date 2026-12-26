local flaskBags, flaskLast = {}, {}
local flaskElapsed, flaskNext, flaskCooldown = 0, math.random(720,1500), 0
-- Offline test harness state; nil in the game. Shape: {me={name,class,level}, peer={name,class,level}|nil, count, raid, tx, chat}.
local solo
-- Name (first word, original case) and class of a unit. No character names are
-- built in: whoever is logged in is "me".
local function identity(unit)
 if solo then
  local u=(unit=='player' and solo.me) or (unit=='party1' and solo.peer) or nil
  if u then return u.name,u.class end
  return
 end
 if not UnitName or not UnitClass then return end
 local display=UnitName(unit); local _,cl=UnitClass(unit)
 if not safe(display) or not safe(cl) or type(display)~='string' or display=='' then return end
 return display:match('^[^%s%-]+'),cl
end
local function myName() return (identity('player')) end
-- The default duo is Drazzo (Paladin) and Roffel (Warrior, played by Max): each is the
-- other's default partner, and any other character defaults to Roffel. Another
-- partner is chosen with /bh partner <name>; /bh partner none turns duo features off.
local DEFAULT_ROFFEL={name='Roffel',owner='Max',class='WARRIOR',default=true}
local DEFAULT_DRAZZO={name='Drazzo',class='PALADIN',default=true}
local function partnerConfig()
 local p=db and db.partner
 if type(p)=='table' then
  if p.off then return nil end
  if validName(p.name) then return p end
 end
 return nickKey(myName() or '')=='roffel' and DEFAULT_DRAZZO or DEFAULT_ROFFEL
end
local function partnerName() local p=partnerConfig(); return p and p.name end
local function partnerLabel()
 local p=partnerConfig(); if not p then return nil end
 return p.owner and (p.name..' ('..p.owner..')') or p.name
end
-- The group unit that is my chosen partner, if any.
local function peerUnit()
 local p=partnerConfig(); if not p then return end
 local want=nickKey(p.name)
 for i=1,4 do
  local u='party'..i
  local n,cl=identity(u)
  if n and nickKey(n)==want and (not p.class or cl==p.class) then return u end
 end
end
-- Fail closed: duo features (party humor, shared remarks, addon messages) need
-- a party of exactly two with the chosen partner in it.
local function partyChatAllowed()
 if solo then return (solo.count or 2)==2 and not solo.raid and peerUnit()~=nil end
 local ok,allowed=pcall(function()
  if not IsInGroup or not IsInRaid or not GetNumGroupMembers then return false end
  local grouped,raid,count=IsInGroup(),IsInRaid(),GetNumGroupMembers()
  return safe(grouped) and safe(raid) and safe(count) and grouped==true and raid==false and count==2 and identity('player')~=nil and peerUnit()~=nil
 end)
 return ok and allowed==true
end
-- Who speaks for the pair so shared remarks are not doubled: the name that
-- sorts first. Alone, or without a verified duo, I speak for myself.
local function isLead()
 if not partyChatAllowed() then return true end
 return (nickKey(myName() or '') or '')<=(nickKey(partnerName() or '') or '')
end
local log={}
local function trace(t) log[#log+1]=t; if #log>80 then table.remove(log,1) end end
-- Who sent an addon message? In a verified duo the only other sender is my
-- partner, so an unfamiliar name format (realm suffix, surname, dash) never
-- breaks sync. Each distinct sender string is logged once for Diagnostics.
local seenSenders={}
local function senderRole(sender)
 if type(sender)~='string' or not safe(sender) or sender=='' then return end
 local c,me,pn=collapse(sender),collapse(myName() or ''),collapse(partnerName() or '')
 local meMatch=me~='' and c:sub(1,#me)==me
 local pnMatch=pn~='' and c:sub(1,#pn)==pn
 local role,how
 if meMatch and (not pnMatch or #me>=#pn) then role='self'
 elseif pnMatch then role='partner'
 elseif partyChatAllowed() then role,how='partner','fallback' end
 if not seenSenders[sender] and #log<80 then seenSenders[sender]=true; trace('SENDER '..sender..' = '..tostring(role)..(how and ' ('..how..')' or '')) end
 return role
end
local function fromPartner(sender) return partyChatAllowed() and senderRole(sender)=='partner' end
local syncVersionOK,syncPeerVersion,syncWarned=false,nil,false
-- Addon-message budget. The server gives each prefix a burst of 10 messages and
-- regains 1 per second; a send over budget fails with AddonMessageThrottle and
-- the message is lost (warcraft.wiki.gg: C_ChatInfo.SendAddonMessage). The
-- addon keeps the same budget: a message within it goes out at once, as before;
-- the rest wait in a short FIFO that sendPump() drains as budget returns.
-- A throttle result puts the message back at the front.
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
