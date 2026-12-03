local function score() local s=0; for _,m in ipairs(missions) do if dayEnabled(m[2]) and db.done[m[1]] and not db.skipped[m[1]] then s=s+m[5] end end; return s end
local function actualLevel(unit) if solo then return 32 end; return math.max(0,number(UnitLevel(unit))) end
local function level() return db.levelOverride or actualLevel('player') end
local function peerLevel() return db.peerOverride or (partner and partner.level>0 and partner.level) or (peerUnit() and actualLevel(peerUnit())) or 0 end
-- Display-only titles; persistent achievement keys and thresholds never change.
local achievementTitles={
 quests={'Ink-Stained Adventurer','The Quest Log Grows','Errand Runner Supreme','Azeroth Delivery Service','No Quest Left Unturned'},
 runs={'First Dungeon, First Regret','The Door Is Behind Us','Dungeon Habit','Professional Door Kickers','Keys to the Kingdom'},
 bosses={'Bosses Have Feelings Too','Unscheduled Retirement','The Boss Problem','Raid Boss Nightmares','Legendary Pest Control'},
 levels={'Growing Pains','Talent Point Collector','The Long Road','Veteran of Bad Decisions','The Unreasonable Grind'},
 epics={'Shiny Object Syndrome','Inventory Full of Hope','The Loot Tax','Treasure Magnet','The Goblin Approves'},
 hours={'One More Quest','The Hearth Burns Late','Where Did the Evening Go?','The Innkeeper Knows Your Name','A Very Long Weekend'},
 campaignPct={'The First Footsteps','A Map Full of Trouble','Halfway to Glory','Almost Legendary','The Brotherhood Endures'},
 side={'A Curious Detour','Main Quest? What Main Quest?','Side Quest Specialist','Master of Distractions','Every Road Leads Somewhere'},
 deaths={'A Brief Visit to the Spirit Healer','Frequent Ghost Miles','The Floor Remembers','Graveyard Regular','Immortal, Eventually'}
}
local function achievementTitle(kind,index)
 local pool=achievementTitles[kind]
 return pool and pool[index] or (kind..' '..tostring(index))
end
-- Per-character counters produce LOCAL notices with that character's name.
-- Only cooperative campaign objectives are labelled as a duo; never send
-- achievement chat messages to PARTY or pretend a partner earned a solo one.
local function achievementOwner(key)
 if key=='duo' or key=='campaign' or key:match('^tier_campaignPct%d+') then return 'Drazzo & Roffel' end
 return identity('player') or 'Your character'
end
local function achievementNotice(key,name)
 return 'Achievement unlocked ['..achievementOwner(key)..']: '..name
end
local function achievementMilestone(kind,goal)
 if kind=='hours' then return tostring(goal)..'h' end
 if kind=='campaignPct' then return tostring(goal)..'%' end
 return tostring(goal)
end
local function unlock(k,name,condition)
 if condition and not db.ach[k] then
  db.ach[k]=true
  msg(achievementNotice(k,name))
  if UIErrorsFrame then UIErrorsFrame:AddMessage('Achievement ['..achievementOwner(k)..']: '..name,1,.8,.3,1) end
 end
end
local tiers={{'Quests','quests',{5,10,25,50,100}},{'Dungeons','runs',{1,3,5,10,15}},{'Bosses','bosses',{5,10,25,50,75}},{'Levels','levels',{1,3,5,10,15}},{'Rare loot','epics',{1,3,5,10,15}},{'Play hours','hours',{1,3,5,10,20}},{'Campaign %','campaignPct',{10,25,50,75,100}},{'Side quests','side',{1,3,5,8,10}},{'Deaths','deaths',{1,3,5,10,20}}}
local function tierValue(k) if k=='levels' then return math.max(0,actualLevel('player')-(db.startLevel or actualLevel('player'))) elseif k=='hours' then return math.floor(number(db.playtime)/3600) elseif k=='campaignPct' then return totalPoints()>0 and math.floor(score()/totalPoints()*100) or 0 end; return number(db[k]) end
local function achievements()
 if not active() then return end
 if not solo then for _,t in ipairs(tiers) do for i,n in ipairs(t[3]) do unlock('tier_'..t[2]..i,achievementTitle(t[2],i)..' ('..achievementMilestone(t[2],n)..')',tierValue(t[2])>=n) end end end
 unlock('floor','The Floor Inspector',number(db.deaths)>=10)
 unlock('goblin','Loot Goblin',number(db.epics)>=1)
 unlock('forty','Forty and Still Questionable',level()>=40)
 unlock('quest','Quest Log Enthusiast',number(db.quests)>=30)
 unlock('side','Detour Connoisseur',number(db.side)>=3)
 unlock('duo','Two Legends, One Brain Cell',level()>=40 and peerLevel()>=40)
 unlock('campaign','The Weekend Survivors',totalPoints()>0 and score()==totalPoints())
end
