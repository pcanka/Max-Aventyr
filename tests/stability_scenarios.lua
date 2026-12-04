-- Offline stability scenarios, appended after Core.lua in the same chunk so
-- they can reach the addon's file-level locals (db, ui, log, Flaskan timers).
-- Each scenario runs in a fresh Lua state, selected by STUB.scenario.
-- Not shipped with the addon. See tests/README.md.
local S={}
local check=STUB.check
local function login() STUB.fire('ADDON_LOADED','Brotherhood'); STUB.fire('PLAYER_LOGIN'); syncVersionOK=true end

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
 check("failure reaches WoW's error handler once, with the stack of the failing call",function()
  assert(#STUB.errors==1,#STUB.errors..' handler calls'); assert(STUB.errors[1].err:find('IsInGroup failed',1,true),STUB.errors[1].err)
  assert(STUB.errors[1].stack:find('IsInGroup',1,true),'handler ran after the stack was gone')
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
-- not provide). The half-built window must not survive to fail every refresh,
-- and the /bh commands must keep working without it.
S.partial_ui_build=function()
 STUB.failTemplate='UIPanelScrollFrameTemplate'
 login()
 check('build failure is reported as before',function() assert(STUB.count('Event error; see Diagnostics.')==1) end)
 check('the build error is shown in chat once',function()
  assert(STUB.count('The window could not be built')==1); assert(STUB.count('template unavailable: UIPanelScrollFrameTemplate')==1)
 end)
 check('half-built window and launcher are discarded',function()
  assert(ui==nil,'ui still set'); assert(not BrotherhoodWindow:IsShown(),'window visible'); assert(not BrotherhoodLauncher:IsShown(),'launcher visible')
 end)
 local function slash(cmd) return pcall(SlashCmdList.BROTHERHOOD,cmd) end
 local prints=#STUB.prints
 check('/bh help still prints the command list',function() assert(slash('help')); assert(#STUB.prints==prints+1 and STUB.count('/bh reset confirm')==1) end)
 check('/bh start still starts the campaign',function() assert(slash('start')); assert(db.active==true) end)
 local ok,err=STUB.run(30)
 check('OnUpdate runs cleanly without the UI',function() assert(ok,err); assert(STUB.count('Update error')==0) end)
 -- A state message goes out at once or waits for budget; count both.
 local function states() local n=STUB.sentCount('^P17:'); for _,m in ipairs(sendPending or {}) do if m:find('^P17:') then n=n+1 end end; return n end
 local before=states()
 check('/bh sync still sends the state',function() assert(slash('sync')); assert(states()==before+1,states()-before) end)
 check('/bh and /bh tavern explain why there is no window',function()
  assert(slash('')); assert(slash('tavern')); assert(STUB.count('Window unavailable: ')==2); assert(STUB.count('template unavailable')==3)
 end)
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

-- H3: the server's view of time is delayed by up to 80 ms of network jitter,
-- alternating, which shortens every other gap it sees. Waiting messages drain
-- frame by frame, the moment budget returns, so this is where the 0.1 margin
-- matters: with SEND_COST=1 this scenario gets rejections (checked by hand).
S.throttle_jitter=function()
 STUB.server.burst=10; STUB.server.jitter=function(n) return n%2==1 and 0.08 or 0 end
 login()
 for i=1,30 do flaskSend('F193:Roffel:warrior:'..i) end
 local ok,err=STUB.run(30)
 check('runs cleanly',function() assert(ok,err) end)
 check('no send is rejected despite the jitter',function() assert(STUB.throttled==0,STUB.throttled..' rejected') end)
 check('all 30 messages arrive, in order',function()
  local got={}; for _,m in ipairs(STUB.sent) do local n=m:match('^F193:Roffel:warrior:(%d+)$'); if n then got[#got+1]=tonumber(n) end end
  assert(#got==30,#got..' of 30 arrived'); for i=1,30 do assert(got[i]==i,'out of order') end
 end)
end

-- H3: every return shape of the send API. Only a throttle result (3, possibly
-- as the last value) is retried; success, old boolean results and no result
-- are not, exactly as an untouched send would behave.
S.send_results=function()
 login()
 local function try(name,reply,retried)
  STUB.server.reply=reply; sendPending={}; sendBudget=10
  flaskSend('F193:Roffel:warrior:1')
  check(name,function() assert((#sendPending==1)==retried,#sendPending..' waiting') end)
 end
 try('result 0 (success) is not retried',function() return 0 end,false)
 try('result 3 (throttled) is retried',function() return 3 end,true)
 try('throttle as the last value (nil, 3) is retried',function() return nil,3 end,true)
 try('old client true is not retried',function() return true end,false)
 try('old client false is not retried',function() return false end,false)
 try('no return value is not retried',function() end,false)
end

-- H3 queue edges: the 10th message of a one-frame burst, the 40-entry cap, and
-- a roster change while messages are waiting.
S.send_queue_edges=function()
 STUB.server.burst=10
 login()
 local function arrived()
  local got={}; for _,m in ipairs(STUB.sent) do local n=m:match('^F193:Roffel:warrior:(%d+)$'); if n then got[#got+1]=tonumber(n) end end; return got
 end
 for i=1,10 do flaskSend('F193:Roffel:warrior:'..i) end
 check('a login version ping uses one token; next 10 messages are throttled fairly',function()
  assert(#arrived()==8,#arrived()); local ok,err=STUB.run(1.2); assert(ok,err)
  assert(#arrived()==10,#arrived()); assert(STUB.sentAt[#STUB.sent]-STUB.sentAt[1]<=1.21); assert(STUB.throttled==0)
 end)
 STUB.run(12); STUB.sent={}; STUB.sentAt={}
 for i=1,60 do flaskSend('F193:Roffel:warrior:'..i) end
 check('the queue stays bounded without dropping routine messages',function() assert(#sendPending<=80,#sendPending) end)
 local ok,err=STUB.run(80)
 check('all sixty messages arrive in original order',function()
  assert(ok,err); local got=arrived(); assert(#got==60,#got..' arrived')
  for i=1,60 do assert(got[i]==i,'position '..i) end
  assert(STUB.throttled==0,STUB.throttled)
 end)
 STUB.run(12); STUB.sent={}; STUB.sentAt={}
 -- The snapshot stream may be using budget by now, so count what went at once.
 for i=1,20 do flaskSend('F193:Roffel:warrior:'..i) end
 local immediate=#arrived()
 GetNumGroupMembers=function() return 3 end
 STUB.units.party2={name='Stranger Danger',first='Stranger',last='Danger',class='MAGE',level=30}
 STUB.fire('GROUP_ROSTER_UPDATE')
 STUB.run(15)
 check('a roster change discards waiting messages',function()
  assert(immediate<20,'nothing was waiting'); assert(#sendPending==0,#sendPending); assert(#arrived()==immediate,(#arrived()-immediate)..' sent to the new group')
 end)
end

-- C1 rate limiter: three errors in every frame for 10 minutes. Each must be
-- logged regularly (none starved), sent to the error handler once, and the
-- Diagnostics log must not be flooded. Drives fault() directly, frame by frame.
S.fault_rate_limit=function()
 login()
 local lines={}
 local logged=trace; trace=function(t) if t:find('^ERROR ') then local k=t:match('ERROR (%a)$') or '?'; lines[k]=(lines[k] or 0)+1 end; logged(t) end
 for _=1,6000 do faultClock=faultClock+0.1; fault('A'); fault('B'); fault('C') end
 check('no error is starved: each is logged about every 30 s',function()
  for _,k in ipairs({'A','B','C'}) do assert((lines[k] or 0)>=19 and (lines[k] or 0)<=21,k..' logged '..tostring(lines[k])) end
 end)
 check("each distinct error reaches WoW's error handler once",function() assert(#STUB.errors==3,#STUB.errors) end)
 check('chat notice at most once a minute',function() local n=STUB.count('Update error'); assert(n>=10 and n<=11,n) end)
 local before=#STUB.errors
 for i=1,1200 do faultClock=faultClock+0.1; fault('varying '..i) end
 check('errors with changing text: at most one log line every 2 s, bounded memory',function()
  assert(lines['?']>=55 and lines['?']<=61,lines['?']); assert(faultCount<=50,faultCount); assert(#STUB.errors-before==lines['?'])
 end)
 geterrorhandler=function() return function() error('handler broke') end end
 check('a failing error handler cannot break fault()',function() assert(pcall(fault,'D')) end)
end

S.version_and_dialogue=function()
 login()
 check('release version 1.12.10 is set',function() assert(VERSION=='1.12.10') end)
 check('Max authored death and general dialogue is exact',function()
  assert(flaskLines.warriorDeath[1]=='Men snälla Max - Hur Svårt ska det vara?')
  assert(flaskLines.warriorDeath[2]=='Jag trodde mer om dig')
  assert(flaskLines.warrior[#flaskLines.warrior]=='Tro inte att det du känner nu kommer vara kvar när du kommer hem')
 end)
 check('Max remarks are never addressed twice',function()
  assert(flaskDisplayBody('Roffel',flaskLines.warriorDeath[1])==flaskLines.warriorDeath[1])
 end)
 STUB.fire('CHAT_MSG_ADDON',PREFIX,'V119:1.12.8','PARTY','Roffel')
 check('version mismatch blocks sync',function() assert(not syncVersionOK and syncPeerVersion=='1.12.8') end)
 STUB.fire('CHAT_MSG_ADDON',PREFIX,'V119:1.12.10','PARTY','Roffel')
 check('matching version enables sync',function() assert(syncVersionOK and syncPeerVersion=='1.12.10') end)
 STUB.fire('GROUP_ROSTER_UPDATE')
 check('roster change resets negotiated compatibility',function() assert(syncVersionOK==false) end)
end
-- LAN hotfix: exact full-name UnitFullName results must work for both peers.
S.forever_full_names=function()
 login()
 check('split names remain valid',function() assert(identity('player')=='Drazzo' and identity('party1')=='Roffel') end)
 check('full-name Drazzo and Roffel are accepted',function()
  STUB.units.player.first='Drazzo Oathkeeper'; STUB.units.player.last=nil
  STUB.units.party1.first='Roffel Toffel'; STUB.units.party1.last=nil
  assert(identity('player')=='Drazzo' and identity('party1')=='Roffel')
  assert(peerUnit()=='party1' and partyChatAllowed())
 end)
 check('addon sender short name and realm suffix are accepted',function()
  assert(senderClass('Roffel')=='WARRIOR')
  assert(senderClass('Roffel Toffel')=='WARRIOR')
  assert(senderClass('Roffel-Forever')=='WARRIOR')
  assert(not senderClass('Roffelicious') and not senderClass('Stranger'))
 end)
 check('Max as local warrior recognizes Drazzo and accepts host status',function()
  STUB.units.player={name='Roffel Toffel',first='Roffel Toffel',class='WARRIOR',level=32}
  STUB.units.party1={name='Drazzo Oathkeeper',first='Drazzo Oathkeeper',class='PALADIN',level=32}
  assert(identity('player')=='Roffel' and identity('party1')=='Drazzo')
  assert(peerUnit()=='party1' and partyChatAllowed())
  assert(senderClass('Drazzo')=='PALADIN' and senderClass('Drazzo Oathkeeper')=='PALADIN')
  assert(senderClass('Drazzo-Forever')=='PALADIN')
  assert(not active())
  STUB.fire('CHAT_MSG_ADDON',PREFIX,'V119:1.12.10','PARTY','Drazzo')
  STUB.fire('CHAT_MSG_ADDON',PREFIX,'P17:1:0','PARTY','Drazzo')
  assert(receivedHost and active())
  SlashCmdList.BROTHERHOOD('flaskan')
  local found=false
  for _,m in ipairs(STUB.sent) do if m=='F16:R:general:1' then found=true end end
  for _,m in ipairs(sendPending) do if m=='F16:R:general:1' then found=true end end
  assert(found,'Max manual taunt request missing')
 end)
 check('spoofed names and wrong classes fail closed',function()
  assert(not identityFromNames('Roffelicious Toffel','Roffelicious Toffel',nil,'WARRIOR'))
  assert(not identityFromNames('Roffel Toffel','Roffel Toffel',nil,'PALADIN'))
  assert(not identityFromNames('Drazzo Oathkeeper','Drazzo Oathkeeper',nil,'WARRIOR'))
  assert(not identityFromNames('Roffel Toffel','Roffel Toffel Jr',nil,'WARRIOR'))
 end)
end

S[STUB.scenario]()
STUB.report()
