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

-- H3 control: a normal 11-row campaign under the server throttle goes out
-- exactly as before: 13 snapshot messages, one per 0.5 s tick, none rejected.
S.small_campaign_timing=function()
 STUB.server.burst=10
 login(); db.active=true
 STUB.run(15); local before=#STUB.sent
 local ok,err=STUB.run(8)
 check('runs cleanly',function() assert(ok,err) end)
 check('11-row snapshot keeps its pace (13 messages, 0.5 s apart, none throttled)',function()
  local at={}; for i=before+1,#STUB.sent do if STUB.sent[i]:find('^[BRE]191|') then at[#at+1]=STUB.sentAt[i] end end
  assert(#at==13,#at); assert(STUB.throttled==0,STUB.throttled)
  for i=2,#at do assert(math.abs(at[i]-at[i-1]-0.5)<0.01,'gap '..(at[i]-at[i-1])) end
 end)
end

-- H3: the largest possible campaign (41 rows) under the server throttle arrives
-- complete, no send is ever rejected, and the heartbeat keeps going.
S.throttle_budget=function()
 STUB.server.burst=10
 login(); db.active=true
 for i=1,30 do db.extra[i]={name='Extra zone '..i,day=1,level=33,kind='quest'} end; rebuildMissions()
 local ok,err=STUB.run(80)
 check('runs cleanly',function() assert(ok,err) end)
 check('no send exceeds the server budget',function() assert(STUB.throttled==0,STUB.throttled..' rejected') end)
 check('the 41-row snapshot arrives complete',function()
  local rows,ended={},false
  for _,m in ipairs(STUB.sent) do
   local ix=m:match('^R191|1|(%d+)|'); if ix then rows[tonumber(ix)]=true end
   if m=='E191|1' then ended=true end
  end
  for i=1,41 do assert(rows[i],'row '..i..' missing') end; assert(ended,'end marker missing')
 end)
 check('heartbeats still go out during the transfer',function() assert(STUB.sentCount('^P17:')>=5,STUB.sentCount('^P17:')) end)
end

-- H3: the server throttles harder than the local budget assumes. Rejected
-- messages are retried in order instead of being lost.
S.throttle_retry=function()
 STUB.server.burst=3
 login()
 for i=1,8 do flaskSend('F193:Roffel:warrior:'..i) end
 local ok,err=STUB.run(12)
 check('runs cleanly',function() assert(ok,err) end)
 check('all 8 messages arrive, in order',function()
  local got={}; for _,m in ipairs(STUB.sent) do local n=m:match('^F193:Roffel:warrior:(%d+)$'); if n then got[#got+1]=tonumber(n) end end
  assert(#got==8,#got..' of 8 arrived'); for i=1,8 do assert(got[i]==i,'out of order') end
 end)
end

S[STUB.scenario]()
STUB.report()
