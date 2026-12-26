local f=CreateFrame('Frame')
local function event(e) local ok=pcall(f.RegisterEvent,f,e); eventStatus[e]=ok; if not ok then msg('Event unavailable: '..e) end end
for _,e in ipairs({'ADDON_LOADED','PLAYER_LOGIN','PLAYER_LEVEL_UP','PLAYER_DEAD','QUEST_TURNED_IN','GROUP_ROSTER_UPDATE','CHAT_MSG_ADDON','UNIT_LEVEL','ENCOUNTER_END','PLAYER_ENTERING_WORLD','ZONE_CHANGED_NEW_AREA','PLAYER_LOGOUT'}) do event(e) end
local tick,heartbeat=0,0
-- Fault containment. OnUpdate runs every frame for the whole session, so an
-- uncaught error here would repeat every frame and abort the remaining timers
-- of that frame (sync queue, heartbeat, playtime, meals, achievements, Flaskan).
-- Each periodic step runs protected; the work, its order and timing are
-- unchanged. fault() is the xpcall message handler, so it runs where the error
-- happened: each distinct error goes once to WoW's error handler, with the real
-- stack, so scriptErrors and BugSack still show it. Diagnostics log lines are
-- rate-limited per error (each distinct error at most every 30 s, any error at
-- most every 2 s), and the chat notice appears at most once a minute.
local faultSeen,faultCount,faultClock,faultNext,faultNotice={},0,0,0,0
local function fault(err)
 err=tostring(err)
 local last=faultSeen[err]
 if faultClock<faultNext or (last and faultClock-last<30) then return err end
 if not last then
  if faultCount>=50 then faultSeen,faultCount={},0 end
  faultCount=faultCount+1
  local handler=geterrorhandler and geterrorhandler(); if handler then pcall(handler,err) end
 end
 faultSeen[err]=faultClock; faultNext=faultClock+2; trace('ERROR '..err)
 if faultClock>=faultNotice then faultNotice=faultClock+60; msg('Update error; see Diagnostics.') end
 return err
end
-- Lua 5.1's xpcall passes no arguments, so the step and its one argument are
-- handed over in upvalues instead of a new closure every frame.
local guardFn,guardArg
local function guarded() return guardFn(guardArg) end
local function guard(fn,arg) guardFn,guardArg=fn,arg; xpcall(guarded,fault) end
local function onUpdate(elapsed)
 tick=tick+elapsed; heartbeat=heartbeat+elapsed
 guard(sendPump,elapsed)
 if tick>=0.5 then tick=0; guard(dungeonPopupTick); if ui and ui:IsShown() then guard(refresh) end end
 if heartbeat>=15 then heartbeat=0; guard(send) end
 if not active() then return end
 db.playtime=db.playtime+elapsed
 if heartbeat==0 then guard(mealTick) end; guard(innTick,elapsed)
 if heartbeat==0 then guard(achievements) end
 flaskCooldown=math.max(0,flaskCooldown-elapsed)
 if db.flaskan then
  flaskElapsed=flaskElapsed+elapsed
  -- Every client runs its own timer. It restarts even if the remark fails, so a fault cannot retry every frame.
  if flaskElapsed>=flaskNext and flaskCooldown==0 and not (InCombatLockdown and InCombatLockdown()) then guard(flaskRandom); flaskElapsed=0; flaskNext=math.random(720,1500) end
 end
end
f:SetScript('OnUpdate',function(_,elapsed)
 if not db then return end
 faultClock=faultClock+elapsed
 guard(onUpdate,elapsed)
end)
-- A window that fails half-way through construction would stay on screen and
-- fail again on every refresh, event and slash command for the whole session.
-- Discard it so tracking, sync, dialogue and the /bh commands keep working
-- without the UI. Diagnostics lives in the window, so the error is printed in
-- chat once (and again by /bh), then re-raised so it is reported as before.
-- Only construction counts: a complete window whose first refresh() fails is
-- kept, as before.
local uiError
local function buildSafely()
 local ok,err=pcall(build)
 if not ok then
  if ui then pcall(ui.Hide,ui) end
  if BrotherhoodLauncher then pcall(BrotherhoodLauncher.Hide,BrotherhoodLauncher) end
  ui=nil; uiError=tostring(err)
  msg('The window could not be built; /bh commands still work. Error: '..uiError)
  error(err,0)
 end
 refresh()
end
local function handleEvent(_,e,...)
 if e=='ADDON_LOADED' then if (...)=='Brotherhood' then init() end; return end
 if not db then return end
 if e=='PLAYER_ENTERING_WORLD' or e=='ZONE_CHANGED_NEW_AREA' then dungeonLocation() end
 if e=='PLAYER_LOGOUT' then saveRuntime(); return end
 if e=='PLAYER_LOGIN' then
  local reg=(C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix) or RegisterAddonMessagePrefix; if reg then local ok,result=pcall(reg,PREFIX); trace('Prefix registration: '..tostring(ok)..' / '..tostring(result)) end
  if db.active then db.startLevel=db.startLevel or level() end; buildSafely(); update(); if partyChatAllowed() then flaskSend('V119:'..VERSION) end; msg('v'..VERSION..' loaded. /bh'); return
 end
 if e=='GROUP_ROSTER_UPDATE' then partner=nil; syncVersionOK=false; syncPeerVersion=nil; syncWarned=false; sendPending={}; update(); if partyChatAllowed() then flaskSend('V119:'..VERSION) end; return end
 if e=='CHAT_MSG_ADDON' then
  local p,m,c,s=...; if not(safe(p) and safe(m) and safe(c) and safe(s)) or p~=PREFIX or c~='PARTY' or type(m)~='string' or type(s)~='string' or #m>240 then return end
  if not IsInGroup() or IsInRaid() then return end
  trace('RX '..m:sub(1,24)); receiveAddon(m,s); return
 end
 if e=='UNIT_LEVEL' then local unit=(...); if unit~='player' and unit~=peerUnit() then return end end
 if active() and e=='ENCOUNTER_END' then
  local id,boss,_,_,success=...; if safe(id) and safe(success) and success==1 then db.bosses=db.bosses+1; dungeonLocation(); local instance=GetInstanceInfo and GetInstanceInfo(); if safe(boss) and safe(instance) then dungeonBoss(instance,boss) end end
 end
 if active() then if e=='PLAYER_DEAD'  then db.deaths=db.deaths+1; innkeeper('death',false); flask('death',false) elseif e=='QUEST_TURNED_IN' then db.quests=db.quests+1 end end
 if active() and e=='PLAYER_LEVEL_UP' then innkeeper('level',false); flask('level',false) end
 update()
end
f:SetScript('OnEvent',function(...) local ok,err=pcall(handleEvent,...); if not ok then trace('ERROR '..tostring(err)); msg('Event error; see Diagnostics.') end end)
SLASH_BROTHERHOOD1='/bh'; SLASH_BROTHERHOOD2='/brotherhood'
SlashCmdList.BROTHERHOOD=function(input)
 -- Nothing to act on before login. Without a window (build failed), every
 -- command still works; the window commands print the build error instead.
 if not db or not (ui or uiError) then return end
 local raw=(input or ''):match('^%s*(.-)%s*$'); local cmd=raw:lower()
 if cmd=='help' then msg('/bh | /bh pause | /bh start | /bh partner <name|max|none> | /bh goals | /bh goal add quest|dungeon <name> [level] | /bh goal done|remove <number> | /bh sync | /bh status | /bh undo bosses/runs/epics/blames | /bh reset confirm | /bh tavern | /bh reminders | /bh joke | /bh flaskan | /bh complete | /bh meals on/off | /bh meal lunch 12:30')
 elseif cmd=='flaskan' then flask('general',true)
 elseif cmd=='joke' then innkeeper('general',false,true)
 elseif cmd=='tavern' then if ui then refresh(); ui:Show() else msg('Window unavailable: '..uiError) end
 elseif cmd=='reminders' then db.reminders=not db.reminders; refresh(); msg(db.reminders and 'Reminders enabled.' or 'Reminders disabled.')
 elseif cmd=='complete' then if not dungeonComplete('manual') then msg('No uncounted dungeon visit.') end
 elseif cmd=='meals on' or cmd=='meals off' then if isLead() then db.meals.enabled=cmd=='meals on'; msg('Meal reminders '..(db.meals.enabled and 'enabled' or 'disabled')) end
 elseif cmd:match('^meal ') then local k,t=cmd:match('^meal (%a+) (%d%d:%d%d)$'); local n=t and parseMeal(t); if isLead() and n and (k=='lunch' or k=='dinner') then db.meals[k]=n; msg(k..' set to '..t) else msg('/bh meal lunch 12:30 or /bh meal dinner 18:00') end
 elseif cmd=='partner' or cmd:match('^partner ') then setPartner(raw:sub(8))
 elseif cmd=='goals' then
  local open=goalList(1); if #open==0 then msg('No open goals. /bh goal add quest|dungeon <name> [level]') end
  for i,g in ipairs(open) do msg(i..'. '..g.name..' [Lv '..g.level..'+] '..(g.kind=='dungeon' and 'dungeon' or 'quests')) end
 elseif cmd:match('^goal add ') then
  local kind,rest=raw:sub(10):match('^(%a+)%s+(.+)$'); kind=kind and kind:lower()
  local name,lev=rest and rest:match('^(.-)%s+(%d+)$'); if not name then name,lev=rest,groupLevel() end
  local ok,why=addGoal(name,kind,tonumber(lev)); msg(ok and ('Goal added: '..name) or ('Could not add goal ('..tostring(why)..'). Use /bh goal add quest|dungeon <name> [level]')); if ok then update() end
 elseif cmd:match('^goal done %d+$') or cmd:match('^goal remove %d+$') then
  local g=goalList(1)[tonumber(cmd:match('%d+$'))]
  if not g then msg('No such goal. See /bh goals.') elseif cmd:match('^goal done') then setGoalDone(g,true); msg('Goal completed: '..g.name); update() else removeGoal(g); msg('Goal removed: '..g.name); update() end
 elseif cmd=='start'  then setActive(true)
 elseif cmd=='pause' then setActive(false)
 elseif cmd=='sync' then send()
 elseif cmd=='status' then local v,b,_,toc=GetBuildInfo(); msg(('Game %s build %s interface %s; schema %s'):format(v,b,toc,db.schema)); msg('Auto: level, death, quest; boss events when supported. Manual fallback available.'); msg('Partner: '..(partnerLabel() or 'none (solo mode)')..(partyChatAllowed() and ' - in group' or ' - not in a two-player group')..(partner and (', addon data from '..partner.name) or ''))
 elseif cmd=='reset confirm' then BrotherhoodDB=nil; init(); partner=nil; tavernElapsed=0; flaskElapsed=0; flaskCooldown=0; lastInn={}; page=1; update(); send(); msg('Adventure reset.')
 elseif cmd:match('^undo ') then if not active() then return end; local k=cmd:sub(6); if k=='bosses' or k=='runs' or k=='epics' or k=='blames' then db[k]=math.max(0,db[k]-1); update() end
 else if not ui then msg('Window unavailable: '..uiError) elseif ui:IsShown() then ui:Hide() else refresh(); ui:Show() end end
end
