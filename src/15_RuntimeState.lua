local function update() achievements(); refresh(); end
local function setActive(value)
 if not flaskHost() then msg('Paladin controls campaign pause.'); return end
 local first=value and not db.startLevel; db.active=value; flaskSend('P17:'..(value and '1' or '0')..':'..(db.partyHumor and '1' or '0')); if value then db.localPause=false; db.startLevel=db.startLevel or level(); if first then innkeeper('welcome',false) end end; update()
end
local function saveRuntime()
 db.day=day; db.timers={tavern=tavernElapsed,flask=flaskElapsed,next=flaskNext,cooldown=flaskCooldown}
end

local function dungeonVisit(key)
 if db.dungeonKey~=key then
  db.dungeonKey=key; db.dungeonCounted=false; db.dungeonPending=false; db.dungeonPrompt=false
  db.dungeonVisitSerial=number(db.dungeonVisitSerial)+1
  if not solo and StaticPopup_Hide then StaticPopup_Hide('BROTHERHOOD_DUNGEON') end
 end
end
local function dungeonComplete(source,now)
 if not flaskHost() or not active() or not db.dungeonKey or db.dungeonCounted then return false end
 db.runs=db.runs+1; db.dungeonCounted=true; db.dungeonPending=false; db.dungeonPrompt=false
 if not solo and StaticPopup_Hide then StaticPopup_Hide('BROTHERHOOD_DUNGEON') end
 innkeeper('run',false); flask('run',false); if not solo then send(); update() end; return true
end
local function dungeonLocation()
 if not GetInstanceInfo then return end
 local name,kind,_,_,_,_,_,id=GetInstanceInfo(); if not safe(name) or not safe(kind) or not safe(id) then return end; if kind=='party' then dungeonVisit(tostring((id and id~=0) and id or name)) else dungeonVisit(nil) end
end
local function dungeonBoss(instance,boss)
 if not dungeonFinal(instance,boss) then return false end
 if flaskHost() and active() and db.dungeonKey and not db.dungeonCounted and not db.dungeonPending then db.dungeonPending=true; db.dungeonPrompt=true; return true end
 return false
end
local function dungeonAnswer(visit,yes)
 if not flaskHost() or not active() or not db.dungeonKey or visit~=db.dungeonVisitSerial or not db.dungeonPending then return false end
 db.dungeonPrompt=false; db.dungeonPending=false
 if yes then return dungeonComplete('manual') end
 return true
end
local function dungeonPopupTick()
 if not flaskHost() or not active() then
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
local function dungeonSyncRuns(sender,r)
 if not flaskHost() and trustedClass(sender)=='PALADIN' then db.runs=r; return true end
 return false
end
