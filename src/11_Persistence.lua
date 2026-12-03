local function init()
 BrotherhoodDB=type(BrotherhoodDB)=='table' and BrotherhoodDB or {}
 db=BrotherhoodDB
 if db.schema and db.schema~=1 then msg('Unsupported save schema; addon disabled.'); db=nil; return end
 for _,k in ipairs({'route','extra','skipped','jokeBags','lastJoke','flaskBags','flaskLast'}) do if type(db[k])~='table' then db[k]={} end end; for i=#db.extra,1,-1 do local r=db.extra[i]; if type(r)~='table' or not validName(r.name) or type(r.day)~='number' or r.day<1 or r.day>3 or type(r.level)~='number' or r.level<1 or r.level>60 then table.remove(db.extra,i) end end; for k,r in pairs(db.route) do if type(r)~='table' or not validName(r.name) or type(r.level)~='number' or r.level<1 or r.level>60 or type(r.desc)~='string' then db.route[k]=nil end end; rebuildMissions(); db.schema=1; db.disabledDays=type(db.disabledDays)=="table" and db.disabledDays or {}; db.meals=type(db.meals)=="table" and db.meals or {}; db.mealSent=type(db.mealSent)=="table" and db.mealSent or {}; if not db.content112 then db.jokeBags={}; db.lastJoke={}; db.innLast=nil; db.content112=true end; db.done=type(db.done)=='table' and db.done or {}; db.ach=type(db.ach)=='table' and db.ach or {}
 for _,k in ipairs({'deaths','quests','bosses','runs','epics','side','challenge','blames'}) do db[k]=math.max(0,math.floor(number(db[k]))) end
 for _,k in ipairs({'toast','water','food','breaks','lastBreakRuns','lastBreakDeaths'}) do db[k]=math.max(0,math.floor(number(db[k]))) end
 if not db.content110 then db.jokeBags={}; db.lastJoke={}; db.flaskBags={}; db.flaskLast={}; db.partyHumor=true; db.content110=true end; if not db.content111 then db.jokeBags={}; db.lastJoke={}; db.content111=true end; db.innTimers=type(db.innTimers)=='table' and db.innTimers or {}; db.innCooldown=math.max(0,number(db.innCooldown)); db.reminders=db.reminders~=false; db.flaskan=db.flaskan~=false
 for _,k in ipairs({'levelOverride','peerOverride'}) do local n=number(db[k]); db[k]=(n>=1 and n<=60) and math.floor(n) or nil end
 db.localPause=db.localPause==true
 db.playtime=math.max(0,number(db.playtime)); db.startLevel=db.startLevel or nil
 db.timers=type(db.timers)=='table' and db.timers or {}
 tavernElapsed=number(db.timers.tavern); flaskElapsed=number(db.timers.flask); flaskNext=number(db.timers.next); if flaskNext<720 then flaskNext=math.random(720,1500) end; flaskCooldown=number(db.timers.cooldown)
 db.jokeBags=db.jokeBags or {}; db.lastJoke=db.lastJoke or {}; db.flaskBags=db.flaskBags or {}; db.flaskLast=db.flaskLast or {}
 jokeBags=db.jokeBags; lastJoke=db.lastJoke; flaskBags=db.flaskBags; flaskLast=db.flaskLast
 day=math.max(1,math.min(3,math.floor(number(db.day))))
 db.challenge=math.min(#challenges,db.challenge); db.active=db.active==true
end
