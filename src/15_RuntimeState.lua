local function saveRuntime()
 db.timers={tavern=tavernElapsed,flask=flaskElapsed,next=flaskNext,cooldown=flaskCooldown}
end
local function dungeonVisit(key,name)
 if db.dungeonKey~=key then
  db.dungeonKey=key; db.dungeonCounted=false; db.dungeonPending=false; db.dungeonPrompt=false; db.dungeonWing=nil
  db.dungeonVisitSerial=number(db.dungeonVisitSerial)+1
  if not solo and StaticPopup_Hide then StaticPopup_Hide('BROTHERHOOD_DUNGEON') end
 end
 db.dungeonName=key and name or nil
end
-- A finished dungeon completes the first open dungeon goal it matches by name
-- (either name may contain the other, so "Scarlet Monastery" fits a wing goal).
local function dungeonGoal()
 local inst=dungeonNormalize(db.dungeonName); if not inst or inst=='' then return end
 local wing=db.dungeonWing
 local fallback
 for _,g in ipairs(db.goals) do
  if g.kind=='dungeon' and not g.done then
   local goal=g.name:lower()
   if goal:find(inst,1,true) or inst:find(goal,1,true) then
    if wing and goal:find(wing,1,true) then return g end
    fallback=fallback or g
   end
  end
 end
 return fallback
end
local function dungeonComplete(source,now)
 if not active() or not db.dungeonKey or db.dungeonCounted then return false end
 db.runs=db.runs+1; db.dungeonCounted=true; db.dungeonPending=false; db.dungeonPrompt=false
 if not solo and StaticPopup_Hide then StaticPopup_Hide('BROTHERHOOD_DUNGEON') end
 local goal=dungeonGoal()
 if goal and setGoalDone(goal,true) then msg('Goal completed: '..goal.name) end
 innkeeper('run',false); flask('run',false); if not solo then send(); update() end; return true
end
local function dungeonLocation()
 if not GetInstanceInfo then return end
 local name,kind,_,_,_,_,_,id=GetInstanceInfo(); if not safe(name) or not safe(kind) or not safe(id) then return end
 if kind=='party' then dungeonVisit(tostring((id and id~=0) and id or name),name) else dungeonVisit(nil) end
end
local function dungeonBoss(instance,boss)
 local wing=dungeonFinal(instance,boss)
 if not wing then return false end
 if active() and db.dungeonKey and not db.dungeonCounted and not db.dungeonPending then db.dungeonPending=true; db.dungeonPrompt=true; db.dungeonWing=wing; return true end
 return false
end
local function dungeonAnswer(visit,yes)
 if not active() or not db.dungeonKey or visit~=db.dungeonVisitSerial or not db.dungeonPending then return false end
 db.dungeonPrompt=false; db.dungeonPending=false
 if yes then return dungeonComplete('manual') end
 return true
end
local function dungeonPopupTick()
 if not active() then
  if not solo and StaticPopup_Visible and StaticPopup_Visible('BROTHERHOOD_DUNGEON') and StaticPopup_Hide then StaticPopup_Hide('BROTHERHOOD_DUNGEON') end
  return
 end
 if not db.dungeonPrompt or not db.dungeonPending or db.dungeonCounted or not db.dungeonKey or (InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat('player')) then return end
 if solo then solo.popup=db.dungeonVisitSerial; db.dungeonPrompt=false; return end
 if not StaticPopupDialogs or not StaticPopup_Show then return end
 StaticPopupDialogs.BROTHERHOOD_DUNGEON={text='Dungeon completed? Final encounter defeated. Register this run?',button1='Complete dungeon',button2='Keep adventuring',timeout=0,whileDead=false,hideOnEscape=true,OnAccept=function(_,data) dungeonAnswer(data,true) end,OnCancel=function(_,data) dungeonAnswer(data,false) end}
 local shown=StaticPopup_Show('BROTHERHOOD_DUNGEON',nil,nil,db.dungeonVisitSerial)
 if shown then db.dungeonPrompt=false end
end
