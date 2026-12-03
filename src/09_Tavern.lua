local lastInn={}
local innRanges={general={720,1200},ale={2100,3300},water={2700,3600},reminder={3600,5400}}
local function innSchedule(kind) local r=innRanges[kind]; return math.random(r[1],r[2]) end
innkeeper=function(kind,screen,preview)
 if not active() or db.reminders==false or not tavernLines[kind] or not partyChatAllowed() then return end
 if not flaskHost() then if kind=='death' or kind=='run' or kind=='level' then flaskSend('I16:R:'..kind) end; return end
 if (db.innCooldown or 0)>0 or (not solo and InCombatLockdown and InCombatLockdown()) then return end
 local line=pickJoke(kind); db.innCooldown=180; db.innLast=line; deliver('Bromli Hearthbrew',line,false); return true
end
local function innTick(elapsed)
 if not flaskHost() or db.reminders==false then return end
 db.innCooldown=math.max(0,(db.innCooldown or 0)-elapsed)
 for _,kind in ipairs({'reminder','water','ale','general'}) do
  db.innTimers[kind]=(type(db.innTimers[kind])=='number' and db.innTimers[kind] or innSchedule(kind))-elapsed
  if db.innTimers[kind]<=0 then db.innTimers[kind]=innSchedule(kind); innkeeper(kind,false) end
 end
end

local function mealTick(clock)
 if not active() or not flaskHost() or not db.meals or not db.meals.enabled or not partyChatAllowed() then return end
 local now=clock or (date and date('*t')); if not now then return end
 local stamp=now.year*1000+now.yday; db.mealSent=db.mealSent or {}
 for _,kind in ipairs({'lunch','dinner'}) do
  local target=db.meals[kind] or (kind=='lunch' and 750 or 1080); local delta=now.hour*60+now.min-target
  if delta>=0 and delta<15 and db.mealSent[kind]~=stamp and innkeeper(kind,false) then db.mealSent[kind]=stamp end
 end
end
local function parseMeal(s) local h,m=s:match('^(%d%d):(%d%d)$'); h,m=tonumber(h),tonumber(m); if h and m and h<24 and m<60 then return h*60+m end end
