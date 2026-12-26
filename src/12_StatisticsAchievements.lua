-- Display-only titles; persistent achievement keys and thresholds never change.
local achievementTitles={
 quests={'Ink-Stained Adventurer','The Quest Log Grows','Errand Runner Supreme','Azeroth Delivery Service','No Quest Left Unturned'},
 runs={'First Dungeon, First Regret','The Door Is Behind Us','Dungeon Habit','Professional Door Kickers','Keys to the Kingdom'},
 bosses={'Bosses Have Feelings Too','Unscheduled Retirement','The Boss Problem','Raid Boss Nightmares','Legendary Pest Control'},
 levels={'Growing Pains','Talent Point Collector','The Long Road','Veteran of Bad Decisions','The Unreasonable Grind'},
 epics={'Shiny Object Syndrome','Inventory Full of Hope','The Loot Tax','Treasure Magnet','The Goblin Approves'},
 hours={'One More Quest','The Hearth Burns Late','Where Did the Evening Go?','The Innkeeper Knows Your Name','A Very Long Weekend'},
 goalsDone={'First Goal Reached','Goal Getter','The List Gets Shorter','Adventure Planner','Always Another Horizon'},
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
 if key=='duo' then return (myName() or 'You')..' & '..(partnerName() or 'partner') end
 return myName() or 'Your character'
end
local function achievementNotice(key,name)
 return 'Achievement unlocked ['..achievementOwner(key)..']: '..name
end
local function achievementMilestone(kind,goal)
 if kind=='hours' then return tostring(goal)..'h' end
  return tostring(goal)
end
local function unlock(k,name,condition)
 if condition and not db.ach[k] then
  db.ach[k]=true
  msg(achievementNotice(k,name))
  if UIErrorsFrame then UIErrorsFrame:AddMessage('Achievement ['..achievementOwner(k)..']: '..name,1,.8,.3,1) end
 end
end
local tiers={{'Quests','quests',{5,10,25,50,100}},{'Dungeons','runs',{1,3,5,10,15}},{'Bosses','bosses',{5,10,25,50,75}},{'Levels','levels',{1,3,5,10,15}},{'Rare loot','epics',{1,3,5,10,15}},{'Play hours','hours',{1,3,5,10,20}},{'Goals','goalsDone',{1,3,5,10,25}},{'Side quests','side',{1,3,5,8,10}},{'Deaths','deaths',{1,3,5,10,20}}}
local function tierValue(k) if k=='levels' then return math.max(0,actualLevel('player')-(db.startLevel or actualLevel('player'))) elseif k=='hours' then return math.floor(number(db.playtime)/3600) end; return number(db[k]) end
local function achievements()
 if not active() then return end
 if not solo then for _,t in ipairs(tiers) do for i,n in ipairs(t[3]) do unlock('tier_'..t[2]..i,achievementTitle(t[2],i)..' ('..achievementMilestone(t[2],n)..')',tierValue(t[2])>=n) end end end
 unlock('floor','The Floor Inspector',number(db.deaths)>=10)
 unlock('goblin','Loot Goblin',number(db.epics)>=1)
 unlock('forty','Forty and Still Questionable',level()>=40)
 unlock('quest','Quest Log Enthusiast',number(db.quests)>=30)
 unlock('side','Detour Connoisseur',number(db.side)>=3)
 unlock('duo','Two Legends, One Brain Cell',level()>=40 and peerLevel()>=40)
end
