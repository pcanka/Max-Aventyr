local flaskBags, flaskLast = {}, {}
local flaskElapsed, flaskNext, flaskCooldown = 0, math.random(720,1500), 0
local solo
-- Forever: UnitName("player") = "Drazzo Oathkeeper" while
-- UnitFullName("player") returns "Drazzo", "Oathkeeper".
local function identityFromNames(display,first,last,cl)
 if not safe(display) or not safe(first) or not safe(last) or not safe(cl) then return end
 local expected=(first=='Drazzo' and cl=='PALADIN') and 'Drazzo' or ((first=='Roffel' and cl=='WARRIOR') and 'Roffel' or nil)
 if expected and (display==first or (type(last)=='string' and last~='' and display==first..' '..last)) then return expected,cl end
end
local function identity(unit)
 if solo then if unit=='player' then return solo.player,solo.player=='Drazzo' and 'PALADIN' or 'WARRIOR' elseif unit=='party1' then return solo.player=='Drazzo' and 'Roffel' or 'Drazzo',solo.player=='Drazzo' and 'WARRIOR' or 'PALADIN' end; return end
 if not UnitName or not UnitClass or not UnitFullName then return end
 local display=UnitName(unit); local first,last=UnitFullName(unit); local _,cl=UnitClass(unit)
 return identityFromNames(display,first,last,cl)
end
-- Match only a verified party member's exact sender forms, never a prefix.
local function senderMatchesUnit(sender,unit)
 if type(sender)~='string' or not identity(unit) then return false end
 local display=UnitName(unit); local first,last=UnitFullName(unit)
 if not safe(display) or not safe(first) or not safe(last) then return false end
 if sender==first or sender==display then return true end
 if type(last)=='string' and last~='' and (sender==first..'-'..last or sender==display..'-'..last) then return true end
 if GetRealmName then
  local realm=GetRealmName()
  if safe(realm) and type(realm)=='string' and realm~='' then
   realm=realm:gsub(' ','')
   if sender==first..'-'..realm or sender==display..'-'..realm then return true end
  end
 end
 return false
end
local function flaskHost() return identity('player')=='Drazzo' end
local function peerName() return flaskHost() and 'Roffel' or 'Drazzo' end
local function peerUnit()
 for i=1,4 do local u='party'..i; if identity(u)==peerName() then return u end end
end
-- Fail closed: only a verified two-person party may display party humor.
local function partyChatAllowed()
 if solo then return (solo.count or 2)==2 and not solo.raid and peerUnit()~=nil end
 local ok,allowed=pcall(function()
  if not IsInGroup or not IsInRaid or not GetNumGroupMembers then return false end
  local grouped,raid,count=IsInGroup(),IsInRaid(),GetNumGroupMembers()
  return safe(grouped) and safe(raid) and safe(count) and grouped==true and raid==false and count==2 and identity('player')~=nil and peerUnit()~=nil
 end)
 return ok and allowed==true
end
local function senderClass(sender)
 if solo then if sender==peerName() then return sender=='Drazzo' and 'PALADIN' or 'WARRIOR' end; return end
 local u=peerUnit(); if not u then return end
 if senderMatchesUnit(sender,u) then local _,cl=identity(u); return cl end
end
