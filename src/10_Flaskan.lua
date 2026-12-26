-- Flaskan, the troll rogue. Every client chooses and shows its own remarks
-- locally, so personal remarks never depend on the network. The only message
-- sent is the lead's occasional shared "Party" remark, which both players see.
-- The address of a remark: my own name for personal ones, none for shared ones.
local function flaskDisplayBody(target,line)
 if type(line)~='string' then return line end
 if target=='Party' then return line end
 if line=='Men snälla Max - Hur Svårt ska det vara?' or line=='Jag trodde mer om dig' or line=='Tro inte att det du känner nu kommer vara kvar när du kommer hem' then return line end
 -- An already addressed line must not become "Drazzo, Drazzo, ...".
 if line:sub(1,#target+1)==target..',' or line:sub(1,#target+1)==target..' ' or line:sub(1,#target+1)==target..':' then return line end
 return target..', '..line
end
local function privateLine(target,kind,n)
 local line=flaskLines[kind] and flaskLines[kind][n]
 if not line or not active() or not db.flaskan then return end
 if target=='Party' and not partyChatAllowed() then return end
 local body=flaskDisplayBody(target,line)
 if solo then solo.chat[#solo.chat+1]=target..': '..body; return end
 if DEFAULT_CHAT_FRAME then
  if target=='Party' then DEFAULT_CHAT_FRAME:AddMessage('[Party] [Flaskan]: '..body,.67,.67,1)
  else DEFAULT_CHAT_FRAME:AddMessage('[Whisper] [Flaskan]: '..body,1,.5,1) end
 end
end
-- Topic-aware, bounded shuffle: keep every authored line and its wire index intact.
-- The history belongs to this session only; no new saved or synced state.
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
-- Pick a line index from a pool. `names` lists who may be named in it, so a
-- remark aimed at Roffel is never shown to anyone else.
local function flaskPick(kind,names)
 local pool=flaskLines[kind]; if not pool or #pool==0 then return end
 names=names or nameSet(false)
 local bag={}
 for _,index in ipairs(flaskBags[kind] or {}) do if pool[index] and lineAllowed(pool[index],names) then bag[#bag+1]=index end end
 if #bag==0 then for i=1,#pool do if lineAllowed(pool[i],names) then bag[#bag+1]=i end end end
 flaskBags[kind]=bag
 if #bag==0 then return end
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
-- Which pool a personal remark comes from: class-specific ones for paladins and
-- warriors, singular "solo" wording when nobody else is in the group.
local function flaskPoolFor(kind)
 local duo=partyChatAllowed()
 if kind=='general' then
  local _,cl=identity('player')
  if cl=='PALADIN' then return 'paladin' elseif cl=='WARRIOR' then return 'warrior' end
  return duo and 'general' or 'soloGeneral'
 end
 if duo then return kind end
 return 'solo'..kind:sub(1,1):upper()..kind:sub(2)
end
-- kind: general | death | level | run. target: 'Self' (default) or 'Party'.
local function flask(kind,manual,target)
 if not active() or not db.flaskan or (not manual and flaskCooldown>0) then return end
 local me=myName() or 'You'
 if target=='Party' then
  if not partyChatAllowed() or not isLead() then return end
  local n=flaskPick('general',nameSet(true)); if not n then return end
  privateLine('Party','general',n)
  flaskSend('F193:Party:general:'..n)
 else
  local pool=flaskPoolFor(kind)
  if me=='Roffel' and kind=='death' and math.random(100)<=35 then pool='warriorDeath' end
  local n=flaskPick(pool); if not n then return end
  privateLine(me,pool,n)
 end
 flaskCooldown=90
end
-- The timed remark: mostly personal; the lead sometimes adds a shared one.
local function flaskRandom()
 local target='Self'
 if partyChatAllowed() and isLead() and math.random(100)<=30 then target='Party' end
 flask('general',false,target)
end
