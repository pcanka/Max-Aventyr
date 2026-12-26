local innkeeper
local lastInn={}
local innRanges={general={720,1200},ale={2100,3300},water={2700,3600},reminder={3600,5400}}
local function innSchedule(kind) local r=innRanges[kind]; return math.random(r[1],r[2]) end
-- Names a remark may mention: me, my partner when grouped with them, and Max
-- (who plays Roffel). A line that names someone else is never shown.
local function nameSet(withPartner)
 local names={}; local me=myName(); if me then names[me]=true end
 local p=partnerConfig()
 if withPartner and p then names[p.name]=true end
 if names.Roffel then names.Max=true end
 return names
end
local namedPeople={'Drazzo','Roffel','Max'}
local function lineAllowed(line,names)
 for _,who in ipairs(namedPeople) do
  if line:find('%f[%w]'..who..'%f[%W]') and not names[who] then return false end
 end
 return true
end
local function pickJoke(kind)
 local pool=tavernLines[kind]; local names=nameSet(partyChatAllowed())
 local bag={}; for _,i in ipairs(jokeBags[kind] or {}) do if pool[i] and lineAllowed(pool[i],names) then bag[#bag+1]=i end end
 if #bag==0 then for i=1,#pool do if lineAllowed(pool[i],names) then bag[#bag+1]=i end end end
 jokeBags[kind]=bag
 local i=math.random(#bag)
 -- Avoid repeating the same opening word where alternatives remain.
 local previous=pool[lastJoke[kind] or 0]
 if previous then
  local opening=previous:match('^%S+')
  for offset=0,#bag-1 do local candidate=(i+offset-1)%#bag+1; if pool[bag[candidate]]:match('^%S+')~=opening then i=candidate; break end end
 end
 if #bag>1 and bag[i]==lastJoke[kind] then i=i%#bag+1 end
 local index=table.remove(bag,i); lastJoke[kind]=index; return pool[index]
end
-- The lead (or a player on their own) speaks. A partner's events are relayed to
-- the lead so the pair gets one voice, not two.
innkeeper=function(kind,screen,manual)
 if not active() or not tavernLines[kind] then return end
 if not manual and db.reminders==false then return end
 if not isLead() then
  if manual then localLine('Bromli Hearthbrew',pickJoke(kind),screen); return true end
  if kind=='death' or kind=='run' or kind=='level' then flaskSend('I16:R:'..kind) end
  return
 end
 if not manual and ((db.innCooldown or 0)>0 or (not solo and InCombatLockdown and InCombatLockdown())) then return end
 local line=pickJoke(kind); db.innCooldown=180; db.innLast=line; deliver('Bromli Hearthbrew',line,screen); return true
end
local function innTick(elapsed)
 if not isLead() or db.reminders==false then return end
 db.innCooldown=math.max(0,(db.innCooldown or 0)-elapsed)
 for _,kind in ipairs({'reminder','water','ale','general'}) do
  db.innTimers[kind]=(type(db.innTimers[kind])=='number' and db.innTimers[kind] or innSchedule(kind))-elapsed
  if db.innTimers[kind]<=0 then db.innTimers[kind]=innSchedule(kind); innkeeper(kind,false) end
 end
end
local function mealTick(clock)
 if not active() or not isLead() or not db.meals or not db.meals.enabled then return end
 local now=clock or (date and date('*t')); if not now then return end
 local stamp=now.year*1000+now.yday; db.mealSent=db.mealSent or {}
 for _,kind in ipairs({'lunch','dinner'}) do
  local target=db.meals[kind] or (kind=='lunch' and 750 or 1080); local delta=now.hour*60+now.min-target
  if delta>=0 and delta<15 and db.mealSent[kind]~=stamp and innkeeper(kind,false) then db.mealSent[kind]=stamp end
 end
end
local function parseMeal(s) local h,m=s:match('^(%d%d):(%d%d)$'); h,m=tonumber(h),tonumber(m); if h and m and h<24 and m<60 then return h*60+m end end
