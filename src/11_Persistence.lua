-- Levels, the adventure goal list, save-file normalisation and migration.
local function actualLevel(unit)
 if solo then local u=unit=='player' and solo.me or solo.peer; return u and u.level or 32 end
 return math.max(0,number(UnitLevel(unit)))
end
local function level() return db.levelOverride or actualLevel('player') end
local function peerLevel() return db.peerOverride or (partner and partner.level>0 and partner.level) or (peerUnit() and actualLevel(peerUnit())) or 0 end
-- The level new goals should suit: the lower of the pair when the partner is here.
local function groupLevel()
 local mine,theirs=level(),peerLevel()
 if partyChatAllowed() and theirs>0 then return math.min(mine,theirs) end
 return mine
end
-- ADVENTURE GOALS: an open-ended list of zones and dungeons, saved per character.
local MAX_GOALS=60
local function goalCounts() local open,done=0,0; for _,g in ipairs(db.goals) do if g.done then done=done+1 else open=open+1 end end; return open,done end
local function addGoal(name,kind,lev)
 if not validName(name) or (kind~='quest' and kind~='dungeon') or type(lev)~='number' or lev<1 or lev>60 then return false,'invalid' end
 for _,g in ipairs(db.goals) do if not g.done and g.name:lower()==name:lower() then return false,'duplicate' end end
 if #db.goals>=MAX_GOALS then
  -- Make room by dropping the oldest completed goal.
  for i,g in ipairs(db.goals) do if g.done then table.remove(db.goals,i); break end end
  if #db.goals>=MAX_GOALS then return false,'full' end
 end
 db.goalSeq=number(db.goalSeq)+1
 db.goals[#db.goals+1]={id=db.goalSeq,name=name,kind=kind,level=math.floor(lev),done=false}
 return true
end
local function setGoalDone(g,done)
 done=done and true or false
 if g.done==done then return false end
 g.done=done; g.doneAt=done and date and date('%Y-%m-%d') or nil
 db.goalsDone=math.max(0,number(db.goalsDone)+(done and 1 or -1))
 return true
end
local function removeGoal(g) for i,x in ipairs(db.goals) do if x==g then table.remove(db.goals,i); return true end end; return false end
-- View 1 lists open goals in the order added; view 2 lists completed goals, newest first.
local function goalList(v)
 local out={}
 for _,g in ipairs(db.goals) do if (v==2)==(g.done==true) then out[#out+1]=g end end
 if v==2 then local r={}; for i=#out,1,-1 do r[#r+1]=out[i] end; out=r end
 return out
end
-- Catalog entries not already on the open list, nearest to the group level first.
local function suggestGoals(kind,limit)
 local open={}; for _,g in ipairs(db.goals) do if not g.done then open[g.name:lower()]=true end end
 local low=groupLevel(); local out={}
 for _,c in ipairs(catalog) do if (not kind or c[2]==kind) and not open[c[1]:lower()] then out[#out+1]=c end end
 table.sort(out,function(a,b) local da,dbb=math.abs(a[3]-low),math.abs(b[3]-low); if da~=dbb then return da<dbb end; return a[1]<b[1] end)
 if limit then while #out>limit do table.remove(out) end end
 return out
end
-- The Friday-Sunday LAN campaign was retired in 1.13. Keep a short record of it.
local lanPoints={fri_arathi=100,fri_dalaran=250,fri_stv=150,fri_sm=200,sat_desolace=100,sat_drowned=250,sat_river=150,sat_sm=250,sun_badlands=100,sun_krol=250,sun_uld=250}
local function archiveLan()
 local done,points=0,0
 for k,v in pairs(type(db.done)=='table' and db.done or {}) do
  if v==true and not (type(db.skipped)=='table' and db.skipped[k]) then done=done+1; points=points+(lanPoints[k] or (type(k)=='string' and k:find('^extra') and 150) or 0) end
 end
 if done>0 or number(db.deaths)>0 or number(db.quests)>0 then
  db.history[#db.history+1]={title='LAN 4-6 Dec 2026',text=('%d campaign missions done, %d points'):format(done,points)}
 end
end
local function init()
 BrotherhoodDB=type(BrotherhoodDB)=='table' and BrotherhoodDB or {}
 db=BrotherhoodDB
 if db.schema and db.schema~=1 then msg('Unsupported save schema; addon disabled.'); db=nil; return end
 db.schema=1
 for _,k in ipairs({'jokeBags','lastJoke','flaskBags','flaskLast','ach','goals','history','innTimers','timers','meals','mealSent'}) do if type(db[k])~='table' then db[k]={} end end
 for i=#db.goals,1,-1 do
  local g=db.goals[i]
  if type(g)~='table' or not validName(g.name) or (g.kind~='quest' and g.kind~='dungeon') or type(g.level)~='number' or g.level<1 or g.level>60 then table.remove(db.goals,i) else g.done=g.done==true end
 end
 for i=#db.history,1,-1 do local h=db.history[i]; if type(h)~='table' or not validName(h.title) or type(h.text)~='string' then table.remove(db.history,i) end end
 -- Partner: nil means the default duo (Roffel / Max). Only the name is kept.
 local p=db.partner
 if type(p)=='table' and p.off then db.partner={off=true}
 elseif type(p)=='table' and validName(p.name) then db.partner={name=p.name}
 else db.partner=nil end
 for _,k in ipairs({'deaths','quests','bosses','runs','epics','side','challenge','blames','goalsDone','goalSeq'}) do db[k]=math.max(0,math.floor(number(db[k]))) end
 for _,k in ipairs({'toast','water','food','breaks','lastBreakRuns','lastBreakDeaths'}) do db[k]=math.max(0,math.floor(number(db[k]))) end
 if not db.v113 then
  -- First start of 1.13: archive the LAN campaign and switch to everyday play.
  archiveLan(); db.active=true; db.localPause=false; db.v113=true
 end
 if not db.content110 then db.jokeBags={}; db.lastJoke={}; db.flaskBags={}; db.flaskLast={}; db.partyHumor=true; db.content110=true end
 if not db.content113 then db.flaskBags={}; db.flaskLast={}; db.content113=true end
 db.innCooldown=math.max(0,number(db.innCooldown)); db.reminders=db.reminders~=false; db.flaskan=db.flaskan~=false
 for _,k in ipairs({'levelOverride','peerOverride'}) do local n=number(db[k]); db[k]=(n>=1 and n<=60) and math.floor(n) or nil end
 db.localPause=db.localPause==true
 db.playtime=math.max(0,number(db.playtime)); db.startLevel=db.startLevel or nil
 tavernElapsed=number(db.timers.tavern); flaskElapsed=number(db.timers.flask); flaskNext=number(db.timers.next); if flaskNext<720 then flaskNext=math.random(720,1500) end; flaskCooldown=number(db.timers.cooldown)
 jokeBags=db.jokeBags; lastJoke=db.lastJoke; flaskBags=db.flaskBags; flaskLast=db.flaskLast
 view=1; page=1
 db.challenge=math.min(#challenges,db.challenge); db.active=db.active==true
end
