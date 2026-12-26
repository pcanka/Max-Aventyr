-- Partner exchange. Everything here is optional extra: counting, remarks and the
-- goal list all work without it. Only my chosen partner, alone with me in a
-- party of two, is ever listened to.
send=function()
 if not partyChatAllowed() then return end
 flaskSend('V119:'..VERSION)
 if not syncVersionOK and not solo then return end
 flaskSend(table.concat({'1',level(),db.deaths,db.quests,db.bosses,db.goalsDone,db.runs},':'))
end
update=function() achievements(); refresh() end
local function setActive(value)
 local first=value and not db.startLevel
 db.active=value and true or false
 if value then db.localPause=false; db.startLevel=db.startLevel or level(); if first then innkeeper('welcome',false) end end
 update()
end
local function knownLine(pools,line) for _,pool in pairs(pools) do for _,text in ipairs(pool) do if text==line then return true end end end; return false end
-- Handle one addon message from the group. `sender` is checked before anything else.
local function receiveAddon(m,sender)
 if not fromPartner(sender) then return end
 local v=m:match('^V119:(%d+%.%d+%.%d+)$')
 if v then
  local prev=syncVersionOK
  syncPeerVersion=v; syncVersionOK=v==VERSION
  if not syncVersionOK and not syncWarned then syncWarned=true; msg('Version mismatch: '..VERSION..' vs '..v..'. Duo features paused.') end
  if syncVersionOK and not prev then send() end
  return
 end
 if not syncVersionOK then return end
 -- The lead's shared remark, shown on both screens.
 local kind,n=m:match('^F193:Party:(%a+):(%d+)$')
 if kind then if not isLead() and kind=='general' then privateLine('Party',kind,tonumber(n)) end; return end
 -- The lead's innkeeper line, delivered locally because party chat is off.
 local who,screen,line=m:match('^H16:([%a ]+):([01]):(.+)$')
 if who then
  if not isLead() and (who=='Innkeeper' or who=='Bromli Hearthbrew') and knownLine(tavernLines,line) then db.innLast=line; localLine(who,line,screen=='1') end
  return
 end
 local latest=m:match('^IL111:(.+)$')
 if latest then if not isLead() and knownLine(tavernLines,latest) then db.innLast=latest end; return end
 -- The partner's death, dungeon or level-up, for the lead's innkeeper to comment on.
 local ik=m:match('^I16:R:(%a+)$')
 if ik then if isLead() and active() and (ik=='death' or ik=='run' or ik=='level') then innkeeper(ik,false) end; return end
 local l,d,q,b,goals,r=m:match('^1:(%d+):(%d+):(%d+):(%d+):(%d+):(%d+)$')
 if not l then return end
 l,d,q,b,goals,r=tonumber(l),tonumber(d),tonumber(q),tonumber(b),tonumber(goals),tonumber(r)
 if l>100 or goals>10000 or d>100000 or q>100000 or b>100000 or r>100000 then return end
 local u=peerUnit(); local name=u and identity(u) or partnerName()
 partner={name=name,level=l,deaths=d,quests=q,bosses=b,goals=goals,runs=r}; achievements(); refresh()
end
-- /bh partner <name> | max | none. Only the first name matters; the match ignores case and surnames.
local function setPartner(text)
 text=(text or ''):match('^%s*(.-)%s*$'); local k=text:lower()
 if k=='' then msg('Partner: '..(partnerLabel() or 'none (solo mode)')..'. Use /bh partner <name>, /bh partner max or /bh partner none.'); return end
 if k=='max' or k=='roffel' then db.partner=nil
 elseif k=='none' or k=='solo' or k=='off' then db.partner={off=true}
 else
  local name=text:match('^[^%s%-|]+')
  if not name or #name>24 or not validName(name) then msg('Enter a single character name, for example /bh partner Bob'); return end
  db.partner={name=name:sub(1,1):upper()..name:sub(2)}
 end
 partner=nil; syncVersionOK=false; syncPeerVersion=nil; syncWarned=false; sendPending={}
 msg('Partner: '..(partnerLabel() or 'none (solo mode)'))
 if partyChatAllowed() then flaskSend('V119:'..VERSION) end
 update()
end
