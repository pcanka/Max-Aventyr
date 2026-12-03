-- Offline stability scenarios, appended after Core.lua in the same chunk so
-- they can reach the addon's file-level locals (db, ui, log, Flaskan timers).
-- Each scenario runs in a fresh Lua state, selected by STUB.scenario.
-- Not shipped with the addon. See tests/README.md.
local S={}
local check=STUB.check
local function login() STUB.fire('ADDON_LOADED','Brotherhood'); STUB.fire('PLAYER_LOGIN') end

-- Control: a normal session with the window open runs without any error.
S.normal_session=function()
 login()
 check('login is clean',function() assert(STUB.count('Event error')==0,'login reported an error'); assert(STUB.count('loaded. /bh')==1) end)
 check('window starts hidden',function() assert(ui and not ui:IsShown()) end)
 SlashCmdList.BROTHERHOOD('')
 check('/bh opens the window',function() assert(ui:IsShown()) end)
 db.active=true
 local ok,err=STUB.run(61)
 check('a minute of play runs cleanly with the window open',function() assert(ok,err); assert(STUB.count('Update error')==0) end)
 check('playtime and heartbeat behave normally',function()
  assert(db.playtime>60.5 and db.playtime<61.5,db.playtime); assert(STUB.sentCount('^P17:')>=4,STUB.sentCount('^P17:'))
 end)
 SlashCmdList.BROTHERHOOD('')
 check('/bh closes the window',function() assert(not ui:IsShown()) end)
end

-- C1: a heartbeat step that keeps failing must not escape OnUpdate, and must
-- not starve the steps after it (playtime, achievements).
S.heartbeat_fault=function()
 login(); db.active=true; db.quests=5
 check('login is clean',function() assert(STUB.count('Event error')==0) end)
 IsInGroup=function() error('stub: IsInGroup failed') end
 local ok,err=STUB.run(40)
 check('no error escapes OnUpdate while send() fails',function() assert(ok,err) end)
 check('playtime keeps accruing',function() assert(db.playtime>39.5 and db.playtime<40.5,db.playtime) end)
 check('achievements still run on the failing heartbeat',function() assert(db.ach.tier_quests1==true) end)
 check('failure is logged and reported once',function()
  assert(STUB.has(log,'IsInGroup failed'),'missing from Diagnostics log'); assert(STUB.count('Update error')==1,STUB.count('Update error'))
 end)
end

-- C1: a corrupt saved value makes refresh() and achievements() fail on every
-- run. The session must keep going and the chat notice must stay rate-limited.
S.corrupt_saved_value=function()
 BrotherhoodDB={schema=1,active=true,startLevel='corrupt'}
 login()
 check('a complete window is kept when its first refresh fails',function() assert(ui~=nil) end)
 ui:Show()
 local ok,err=STUB.run(130)
 check('no error escapes OnUpdate while refresh() fails every tick',function() assert(ok,err) end)
 check('playtime keeps accruing',function() assert(db.playtime>129.5,db.playtime) end)
 check('sync heartbeat keeps sending',function() assert(STUB.sentCount('^P17:')>=8,STUB.sentCount('^P17:')) end)
 check('chat notice at most once a minute',function() local n=STUB.count('Update error'); assert(n>=1 and n<=3,n) end)
end

-- C1: a failing Flaskan remark must restart its timer, not retry every frame.
S.flaskan_timer_fault=function()
 login(); db.active=true; db.flaskan=true
 local unitName=UnitName
 UnitName=function(u) if u:find('^party') then error('stub: party lookup failed') end; return unitName(u) end
 flaskElapsed=flaskNext; flaskCooldown=0
 local ok,err=STUB.run(0.1)
 check('no error escapes OnUpdate when a Flaskan remark fails',function() assert(ok,err) end)
 check('Flaskan timer restarts instead of retrying every frame',function() assert(flaskElapsed<1,flaskElapsed) end)
end

-- H1: the UI fails half-way through construction (a template the client does
-- not provide). The half-built window must not survive to fail every refresh.
S.partial_ui_build=function()
 STUB.failTemplate='UIPanelScrollFrameTemplate'
 login()
 check('build failure is reported exactly as before',function() assert(STUB.count('Event error; see Diagnostics.')==1) end)
 check('half-built window and launcher are discarded',function()
  assert(ui==nil,'ui still set'); assert(not BrotherhoodWindow:IsShown(),'window visible'); assert(not BrotherhoodLauncher:IsShown(),'launcher visible')
 end)
 db.active=true
 local ok,err=STUB.run(30)
 check('OnUpdate runs cleanly without the UI',function() assert(ok,err); assert(STUB.count('Update error')==0) end)
 check('slash command is safe without the UI',function() assert(pcall(SlashCmdList.BROTHERHOOD,'')) end)
 STUB.fire('PLAYER_DEAD')
 check('tracking continues without the UI',function() assert(db.deaths==1); assert(STUB.count('Event error')==1) end)
end

S[STUB.scenario]()
STUB.report()
