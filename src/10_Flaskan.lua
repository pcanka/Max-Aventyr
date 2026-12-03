-- One formatter is used by Drazzo, Roffel and shared PARTY messages.
-- Keep authored dialogue unchanged, including the six user-provided lines.
local function flaskDisplayBody(target,line)
 if type(line)~='string' then return line end
 -- Party lines have no automatic addressee: do not prefix either character.
 if target=='Party' then return line end
 if line=='Men snälla Max - Hur Svårt ska det vara?' or line=='Jag trodde mer om dig' or line=='Tro inte att det du känner nu kommer vara kvar när du kommer hem' then return line end
 if target~='Drazzo' and target~='Roffel' then return line end
 -- An already addressed line must not become "Drazzo, Drazzo, ...".
 if line:sub(1,#target+1)==target..',' or line:sub(1,#target+1)==target..' ' or line:sub(1,#target+1)==target..':' then return line end
 return target..', '..line
end
local function privateLine(target,kind,n)
 if not active() or not db.flaskan or (target~='Party' and identity('player')~=target) or not flaskLines[kind] or not flaskLines[kind][n] then return end
 if target=='Party' and not partyChatAllowed() then return end
 if solo then solo.chat[#solo.chat+1]=target..': '..flaskDisplayBody(target,flaskLines[kind][n]); return end
 if DEFAULT_CHAT_FRAME then
  if target=='Party' then DEFAULT_CHAT_FRAME:AddMessage('[Party] [Flaskan]: '..flaskDisplayBody(target,flaskLines[kind][n]),.67,.67,1)
  else DEFAULT_CHAT_FRAME:AddMessage('[Whisper] [Flaskan]: '..flaskDisplayBody(target,flaskLines[kind][n]),1,.5,1) end
 end
end
-- Topic-aware, bounded shuffle: keep every authored line and its wire index intact.
-- The history belongs to Drazzo's session only; no new saved or synced state.
local flaskRecent={}
local flaskThemeWords={
 {'personal',{'jeansen','städa','dataspel','känslor','skit ska skit','nej','ge upp'}},
 {'navigation',{'kart','lokalsinn','vilse','genväg','riktning','väg tillbaka','hitta hem','omväg'}},
 {'healing',{'healer','heala','healern','heal','återuppliv','spirit healer'}},
 {'shield',{'sköld','shield','block','defensive','armor','rustning','tank','tanka'}},
 {'bubble',{'bubb','divine shield','odödlig'}},
 {'faith',{'ljuset','helig','välsign','blessing','bön','aura','paladin','kaplan'}},
 {'pulling',{'pull','charge','aggro','threat','taunt','patrull','stridsplan'}},
 {'dungeon',{'dungeon','boss','loot','kista','raid','instance'}},
 {'graveyard',{'kyrkogård','grav','spirit','döda','död','lik','wipe','golvet'}},
 {'economy',{'reparat','repair','kostnad','koppar','guld','pengar'}},
 {'leveling',{'level','xp','talent','rank','stats'}},
 {'quest',{'quest','uppdrag','questlog'}},
 {'rogue',{'stealth','rogue','gank','pickpocket','gift'}},
 {'factions',{'horde','alliance','ironforge','stormwind'}},
 {'tactics',{'hjärn','förnuft','plan','beslut','strategi','kompetens','omdöm'}},
}
local function flaskTheme(line)
 if type(line)~='string' then return 'other' end
 local text=line:lower()
 for _,rule in ipairs(flaskThemeWords) do
  for _,word in ipairs(rule[2]) do if text:find(word,1,true) then return rule[1] end end
 end
 return 'other'
end
local function flaskPick(kind)
 local pool=flaskLines[kind]; if not pool or #pool==0 then return end
 local bag=flaskBags[kind]
 if not bag or #bag==0 then bag={}; for i=1,#pool do bag[i]=i end; flaskBags[kind]=bag end
 local best,bestScore
 for position,index in ipairs(bag) do
  local line=pool[index]
  local topic=flaskTheme(line)
  local score=math.random() -- Random tiebreaker; never hard-code a repeated order.
  for age=1,#flaskRecent do
   local prior=flaskRecent[#flaskRecent-age+1]
   if prior.line==line then score=score-(age<=5 and 250 or 90) end
   -- Avoid similar themes across Paladin, Warrior and shared Party lines.
   if topic~='other' and topic==prior.topic then
    score=score-((age<=2 and 28) or (age<=4 and 11) or 3)
   end
  end
  if score>(bestScore or -math.huge) then best,bestScore=position,score end
 end
 local index=table.remove(bag,best)
 flaskLast[kind]=index
 flaskRecent[#flaskRecent+1]={line=pool[index],topic=flaskTheme(pool[index])}
 if #flaskRecent>8 then table.remove(flaskRecent,1) end
 return index
end
local function flask(kind,manual,target)
 if not active() or not db.flaskan or (not manual and flaskCooldown>0) then return end
 if not flaskHost() then
  if kind=='death' or kind=='level' or kind=='run' or manual then flaskSend('F16:R:'..kind..':'..(manual and '1' or '0')) end
  return
 end
 target=target or 'Drazzo'
 if target=='Party' and not partyChatAllowed() then return end
 if target=='Roffel' and not peerUnit() then return end
 if target~='Party' and kind=='general' then kind=target=='Drazzo' and 'paladin' or 'warrior' end
 if target=='Roffel' and kind=='death' and math.random(100)<=35 then kind='warriorDeath' end
 local pool=flaskLines[kind]; if not pool then return end
 local n=flaskPick(kind)
 if target=='Drazzo' or target=='Party' then privateLine(target,kind,n) end
 if target=='Roffel' or target=='Party' then flaskSend('F193:'..target..':'..kind..':'..n) end
 flaskCooldown=90
end
local refresh, send
local function flaskReceive(m,sender)
 if not solo and (not IsInGroup() or IsInRaid()) then return end
 local class=senderClass(sender)
 if not class then return end
 local state,chat=m:match('^P17:([01]):([01])$'); if not state then state=m:match('^P17:([01])$') end
 if state then
  if class=='PALADIN' and not flaskHost() then receivedHost=true; if chat then db.partyHumor=chat=='1' end; db.active=state=='1'; if db.active then db.startLevel=db.startLevel or (solo and 32 or number(UnitLevel('player'))) end; refresh() end
  return
 end
 if m=='P17:Q' then if class=='WARRIOR' and flaskHost() then flaskSend('P17:'..(db.active and '1' or '0')..':'..(db.partyHumor and '1' or '0')) end; return end
 if not active() then return end
 local target,kind,n=m:match('^F193:(%a+):(%a+):(%d+)$')
 if target then if class=='PALADIN' and not flaskHost() then privateLine(target,kind,tonumber(n)) end; return end
 local who,screen,line=m:match('^H16:([%a ]+):([01]):(.+)$')
 if who then
  if class=='PALADIN' and not flaskHost() and (who=='Innkeeper' or who=='Bromli Hearthbrew') then
   local pools=(who=='Innkeeper' or who=='Bromli Hearthbrew') and tavernLines or flaskLines
   for _,pool in pairs(pools) do for _,text in ipairs(pool) do if text==line then if partyChatAllowed() then db.innLast=line end; localLine(who,line,screen=='1'); return end end end
  end
  return
 end
 local latest=m:match('^IL111:(.+)$'); if latest then if class=='PALADIN' and not flaskHost() and partyChatAllowed() then for _,pool in pairs(tavernLines) do for _,text in ipairs(pool) do if text==latest then db.innLast=latest; return end end end end; return end
 local ik=m:match('^I16:R:(%a+)$')
 if ik then
  if class=='WARRIOR' and flaskHost() and (ik=='general' or (db.active and (ik=='death' or ik=='run' or ik=='level'))) then innkeeper(ik,false) end
  return
 end
 local k,manual=m:match('^F16:R:(%a+):([01])$')
 if db.flaskan and class=='WARRIOR' and flaskHost() and k and (k=='death' or k=='level' or k=='run' or (k=='general' and manual=='1')) then flask(k,manual=='1','Roffel') end
end
local function flaskRandom()
 local target='Drazzo'
 if peerUnit() then local roll=math.random(100); target=roll<=35 and 'Drazzo' or (roll<=70 and 'Roffel' or 'Party') end
 flask('general',false,target)
end
