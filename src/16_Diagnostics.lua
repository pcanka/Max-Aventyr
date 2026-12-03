local eventStatus={}
local function soloTests()
 local out={'SOLO TEST MODE - simulated Roffel','No network messages or campaign changes.'}
 local oldDB,oldM,oldUI,oldIncoming,oldHost=db,missions,ui,incoming,receivedHost
 local oldAck,oldSerial=snapshotAck,snapshotSerial
 local oldBags,oldLast,oldCooldown=flaskBags,flaskLast,flaskCooldown
 local function test(name,fn) local ok,err=pcall(fn); out[#out+1]=(ok and 'PASS ' or 'FAIL ')..name..(ok and '' or ': '..tostring(err)) end
 local function fresh() return {route={},extra={},done={},skipped={},ach={},active=false,localPause=false,flaskan=true,startLevel=32} end
 solo={player='Drazzo',tx={},chat={}}; ui=nil; db=fresh(); rebuildMissions(); incoming=nil; flaskBags={}; flaskLast={}
 local ok,err=pcall(function()
  test('Forever identity, full surnames and fail-closed class checks',function()
   local n,c=identityFromNames('Drazzo Oathkeeper','Drazzo','Oathkeeper','PALADIN'); assert(n=='Drazzo' and c=='PALADIN')
   n,c=identityFromNames('Roffel Toffel','Roffel','Toffel','WARRIOR'); assert(n=='Roffel' and c=='WARRIOR')
   assert(not identityFromNames('Drazzo Oathkeeper','Drazzo','Oathkeeper','WARRIOR'))
   assert(not identityFromNames('Drazzovich Oathkeeper','Drazzo','Oathkeeper','PALADIN'))
   assert(not identityFromNames('Roffel Toffel Jr','Roffel','Toffel','WARRIOR'))
   assert(not identityFromNames('Drazzo Oathkeeper','Another','Oathkeeper','PALADIN'))
  end)
  test('Flaskan address formatting: Drazzo, Roffel and Party',function()
   assert(flaskDisplayBody('Drazzo','Drazzo, du behöver inte välsigna varje sten.')=='Drazzo, du behöver inte välsigna varje sten.')
   assert(flaskDisplayBody('Drazzo','Drazzo, om Ljuset visar vägen')=='Drazzo, om Ljuset visar vägen')
   assert(flaskDisplayBody('Roffel','Roffel, har din sköld en nödbroms?')=='Roffel, har din sköld en nödbroms?')
   assert(flaskDisplayBody('Drazzo','Din hammare har sett bättre dagar.')=='Drazzo, Din hammare har sett bättre dagar.')
   assert(flaskDisplayBody('Roffel','Nej')=='Roffel, Nej')
   assert(flaskDisplayBody('Roffel','Ge upp')=='Roffel, Ge upp')
   assert(flaskDisplayBody('Drazzo','Roffel, den där skölden')=='Drazzo, Roffel, den där skölden')
   assert(flaskDisplayBody('Party','Ge upp')=='Ge upp')
   assert(flaskDisplayBody('Party','Drazzo, vi har sett bättre dagar.')=='Drazzo, vi har sett bättre dagar.')
   assert(flaskDisplayBody('Party','Roffel, lägg ner skölden.')=='Roffel, lägg ner skölden.')
   assert(flaskDisplayBody('Party','Ni kallar det en plan.')=='Ni kallar det en plan.')
  end)
  test('Achievements have unique titles and correct local/duo audience',function()
   local seen={}
   for _,tier in ipairs(tiers) do
    for i=1,5 do local title=achievementTitle(tier[2],i); assert(type(title)=='string' and #title>6); assert(not seen[title]); seen[title]=true end
   end
   solo.player='Drazzo'
   assert(achievementOwner('tier_hours1')=='Drazzo')
   assert(achievementNotice('tier_hours1',achievementTitle('hours',1)):find('[Drazzo]',1,true))
   assert(achievementOwner('tier_campaignPct1')=='Drazzo & Roffel')
   assert(achievementOwner('duo')=='Drazzo & Roffel')
   solo.player='Roffel'
   assert(achievementOwner('tier_hours1')=='Roffel')
   assert(achievementOwner('tier_deaths1')=='Roffel')
   assert(achievementOwner('campaign')=='Drazzo & Roffel')
   solo.player='Drazzo'
  end)
  test('Flaskan no repeated word-swapping templates and protected lines intact',function()
   local function has(kind,line) for _,v in ipairs(flaskLines[kind]) do if v==line then return true end end return false end
   assert(not has('paladin','Din mana är inte en ersättning för kartan.'))
   assert(not has('paladin','Din hammare är inte en ersättning för kartan.'))
   assert(not has('warrior','Din yxa har bättre rykte än du.'))
   assert(not has('general','En kobold har mer koll på nästa pull.'))
   for _,kind in ipairs({'paladin','warrior','general','death','run','level'}) do assert(#flaskLines[kind]>=9) end
   assert(has('warrior','Nej') and has('warrior','Sätt på dig jeansen och börja städa!'))
   assert(has('general','Ge upp') and has('paladin','Ge upp') and has('warrior','Ge upp'))
  end)
  test('Flaskan theme-aware rotation and bounded history',function()
   local originalPool=flaskLines.general
   local oldBags,oldHistory,oldLast=flaskBags,flaskRecent,flaskLast
   local ok,err=pcall(function()
    assert(flaskTheme('Din hammare har ingen karta.')=='navigation')
    assert(flaskTheme('Roffel håller hårt i sin sköld.')=='shield')
    assert(flaskTheme('Ge upp')=='personal')
    flaskLines.general={'Var är kartan nu?','Din sköld såg bättre dagar.'}
    flaskBags,flaskLast,flaskRecent={},{},{{line='Det här handlar om kartan.',topic='navigation'}}
    local a=flaskPick('general'); assert(a==2)
    assert(#flaskRecent==2 and flaskRecent[#flaskRecent].topic=='shield')
    local b=flaskPick('general'); assert(b==1 and a~=b)
    assert(#flaskBags.general==0)
    -- Same line cannot be selected immediately after a shuffle reset
    -- when a different line is still eligible.
    local c=flaskPick('general'); assert(c==2)
    for i=1,20 do assert(flaskPick('general')); assert(#flaskRecent<=8) end
   end)
   flaskLines.general=originalPool
   flaskBags,flaskRecent,flaskLast=oldBags,oldHistory,oldLast
   assert(ok,err)
  end)
  test('Flaskan thematic guard across targets without touching dialogue',function()
   local words={'Din hammare har sett bättre dagar.','Kartan har mer erfarenhet än ni.','Du har mer rage än en goblin med fel växel.'}
   assert(flaskTheme(words[1])=='other')
   assert(flaskTheme(words[2])=='navigation')
   assert(flaskTheme(words[3])=='other')
   assert(flaskLines.warrior and flaskLines.paladin and flaskLines.general)
  end)
  test('User-supplied Flaskan dialogue exact and targeted',function()
   local protected={"Nej","Sätt på dig jeansen och börja städa!","Skit ska skit ha","Sluta försöka lösa alla NPC:ers problem och bekräfta deras känslor istället!","När ska du sluta spela dataspel?"}
   local function has(kind,line) for _,v in ipairs(flaskLines[kind]) do if v==line then return true end end return false end
   for _,line in ipairs(protected) do assert(has('warrior',line)); assert(not has('paladin',line)); assert(not has('general',line)) end
   assert(has('general','Ge upp') and has('warrior','Ge upp') and has('paladin','Ge upp'))
   assert(not has('warrior','"Nej"') and not has('general','"Ge upp"'))
  end)
  test('Drazzo host / Roffel partner',function() assert(flaskHost() and peerUnit()=='party1') end)
  test('Base campaign / skip / extra',function() assert(totalPoints()==2050); db.done.fri_arathi=true; assert(score()==100); db.skipped.fri_arathi=true; assert(score()==0); db.extra[1]={name='Test dungeon',day=1,level=32}; rebuildMissions(); assert(#missions==12 and totalPoints()==2100) end)
  local lines=snapshot(); solo.player='Roffel'; db=fresh(); rebuildMissions(); receivedHost=false
  test('Roffel cannot host or start alone',function() assert(not flaskHost() and not active()) end)
  test('Incomplete snapshot rejected',function() receiveSnapshot('B191|77|'..#lines,'Drazzo'); receiveSnapshot('R191|77|1|'..lines[1],'Drazzo'); receiveSnapshot('E191|77','Drazzo'); assert(#missions==11) end)
  test('Complete snapshot and ACK',function() receiveSnapshot('B191|78|'..#lines,'Drazzo'); for i,line in ipairs(lines) do receiveSnapshot('R191|78|'..i..'|'..line,'Drazzo') end; receiveSnapshot('E191|78','Drazzo'); assert(#missions==12 and db.skipped.fri_arathi and solo.tx[#solo.tx]=='A191|78') end)
  test('Host resume / pause',function() flaskReceive('P17:1:0','Drazzo'); assert(active()); flaskReceive('P17:0:0','Drazzo'); assert(not active()); flaskReceive('P17:1:0','Drazzo') end)
  test('Private whisper routing / party',function() local n=#solo.chat; flaskReceive('F193:Drazzo:general:1','Drazzo'); assert(#solo.chat==n); flaskReceive('F193:Roffel:warrior:1','Drazzo'); assert(#solo.chat==n+1); flaskReceive('F193:Party:general:1','Drazzo'); assert(#solo.chat==n+2); flaskReceive('F193:Party:general:1','Stranger'); assert(#solo.chat==n+2) end)
  test('Drazzo private / party outgoing',function() solo.player='Drazzo'; local n=#solo.tx; flask('general',true,'Roffel'); assert(#solo.tx==n+1 and solo.tx[n+1]:match('^F193:Roffel:')); flask('general',true,'Party'); assert(solo.tx[n+2]:match('^F193:Party:')) end)
  test('Privacy: group of three blocks outgoing party humor',function() solo.count=3; local n,c=#solo.tx,#solo.chat; flask('general',true,'Party'); deliver('Innkeeper',tavernLines.general[1],false); assert(#solo.tx==n and #solo.chat==c); flask('general',true,'Roffel'); assert(#solo.tx==n+1) end)
  test('Privacy: incoming party blocked, whisper allowed',function() solo.player='Roffel'; local c=#solo.chat; flaskReceive('F193:Party:general:1','Drazzo'); flaskReceive('H16:Innkeeper:0:'..tavernLines.general[1],'Drazzo'); assert(#solo.chat==c); flaskReceive('F193:Roffel:warrior:1','Drazzo'); assert(#solo.chat==c+1) end)
  test('Privacy: resumes at two, blocks raids and solo',function() solo.count=2; assert(partyChatAllowed()); local c=#solo.chat; flaskReceive('F193:Party:general:1','Drazzo'); assert(#solo.chat==c+1); solo.raid=true; assert(not partyChatAllowed()); solo.raid=false; solo.count=1; assert(not partyChatAllowed()); solo.count=2 end)

  test('Bartender phrase diversity',function() local oldB,oldL=jokeBags,lastJoke; jokeBags,lastJoke={},{}; local ok,err=pcall(function() for k,pool in pairs(tavernLines) do local seen={}; for i=1,#pool do local line=pickJoke(k); assert(not seen[line]); seen[line]=true; assert(#line<200) end end end); jokeBags,lastJoke=oldB,oldL; assert(ok,err) end)
  test('Zone snapshot type',function() solo.player='Drazzo'; db.extra[2]={name='Test zone',day=1,level=33,kind='quest'}; rebuildMissions(); local lines=snapshot(); solo.player='Roffel'; receiveSnapshot('B191|99|'..#lines,'Drazzo'); for i,line in ipairs(lines) do receiveSnapshot('R191|99|'..i..'|'..line,'Drazzo') end; receiveSnapshot('E191|99','Drazzo'); assert(db.extra[2].kind=='quest' and missionKind(missions[#missions])=='quest') end)
  test('Bartender real PARTY routing and privacy',function() solo.player='Drazzo'; solo.count=2; db.partyHumor=true; local sent=0; solo.publicSend=function(line,channel) assert(channel=='PARTY' and line:find('[Innkeeper]',1,true)); sent=sent+1 end; deliver('Innkeeper',tavernLines.general[1],false); assert(sent==1); solo.count=3; deliver('Innkeeper',tavernLines.general[2],false); assert(sent==1); solo.count=2; solo.publicSend=nil end)
  test('Cozy innkeeper cooldown and privacy',function() solo.player='Drazzo'; solo.count=2; db.active=true; db.localPause=false; db.reminders=true; db.innCooldown=0; db.innTimers={}; db.partyHumor=true; local sent=0; local ob,ol=jokeBags,lastJoke; jokeBags,lastJoke={},{}; solo.publicSend=function(line,channel) assert(channel=='PARTY' and line:find('[Bromli Hearthbrew]',1,true)); sent=sent+1 end; local ok,err=pcall(function() assert(innkeeper('general')); assert(not innkeeper('run')); assert(sent==1); db.innCooldown=0; solo.count=3; assert(not innkeeper('general')); solo.count=2; db.innTimers={general=1,ale=1000,water=1000,reminder=1000}; innTick(2); assert(sent==2); db.reminders=false; innTick(2000); assert(sent==2) end); jokeBags,lastJoke=ob,ol; solo.publicSend=nil; assert(ok,err) end)
  test('Campaign day mask and preserved completion',function() solo.player='Drazzo'; db.disabledDays={[3]=true}; db.extra={}; db.done={}; db.skipped={}; rebuildMissions(); assert(totalPoints()==1450); local lines,_,mask=snapshot(); assert(mask==4); solo.player='Roffel'; receiveSnapshot('B191|100|'..#lines..'|'..mask,'Drazzo'); for i,line in ipairs(lines) do receiveSnapshot('R191|100|'..i..'|'..line,'Drazzo') end; receiveSnapshot('E191|100','Drazzo'); assert(not dayEnabled(3) and totalPoints()==1450); db.disabledDays={} end)
  test('Meal validation and daily deduplication',function() assert(parseMeal('12:30')==750 and not parseMeal('24:00') and not parseMeal('12:60')); solo.player='Drazzo'; db.active=true; db.reminders=true; db.meals={enabled=true}; db.mealSent={}; db.innCooldown=0; local ob,ol=jokeBags,lastJoke; jokeBags,lastJoke={},{}; mealTick({year=2026,yday=338,hour=12,min=30}); assert(db.mealSent.lunch==2026338); db.innCooldown=0; mealTick({year=2026,yday=338,hour=12,min=31}); assert(db.innCooldown==0); mealTick({year=2026,yday=338,hour=18,min=20}); assert(not db.mealSent.dinner); jokeBags,lastJoke=ob,ol end)
  test('Dungeon completion deduplication',function() solo.player='Drazzo'; db.active=true; db.reminders=false; db.flaskan=false; db.runs=0; dungeonVisit('123'); assert(dungeonComplete('manual',100)); assert(not dungeonComplete('lfg',101)); assert(db.runs==1); dungeonVisit(nil); assert(not dungeonComplete('lfg',102)); dungeonVisit('123'); assert(dungeonComplete('manual',200)); assert(not dungeonComplete('manual',201)); assert(db.runs==2) end)
  test('Final encounter matching',function() assert(dungeonFinal('City of Dalaran','Shade of the Archmage')); assert(not dungeonFinal('City of Dalaran','Fel Ancient')); assert(not dungeonFinal('Unknown','Shade of the Archmage')); assert(not dungeonFinal('Scarlet Monastery: Cathedral','Herod')); assert(not dungeonFinal('Scarlet Monastery','Scarlet Commander Mograine')); assert(dungeonFinal('Scarlet Monastery','High Inquisitor Whitemane')); assert(dungeonFinal('The Drowned City',"Min’loth the Serpent")); assert(dungeonFinal("Krol'dok Stronghold",'Overseer Mugg')); solo.player='Drazzo'; dungeonVisit('finaltest'); assert(not dungeonBoss('City of Dalaran','Fel Ancient')); assert(not db.dungeonPrompt); assert(dungeonBoss('City of Dalaran','Shade of the Archmage')); assert(not dungeonBoss('City of Dalaran','Shade of the Archmage')) end)
  test('Host-only background popup and stale answer',function() solo.player='Drazzo'; db.active=true; dungeonVisit('456'); dungeonBoss("City of Dalaran","Shade of the Archmage"); dungeonPopupTick(); local v=solo.popup; assert(v==db.dungeonVisitSerial); assert(dungeonAnswer(v,false)); assert(not db.dungeonPrompt); dungeonBoss("City of Dalaran","Shade of the Archmage"); dungeonPopupTick(); assert(dungeonAnswer(v,true)); assert(not dungeonAnswer(v,true)); dungeonVisit('789'); dungeonBoss("City of Dalaran","Shade of the Archmage"); assert(not dungeonAnswer(v,true)); solo.player='Roffel'; solo.popup=nil; dungeonPopupTick(); assert(not solo.popup and not dungeonComplete('manual')); assert(not dungeonSyncRuns('Stranger',99)); assert(dungeonSyncRuns('Drazzo',7) and db.runs==7) end)

 end)
 db,missions,ui,incoming,receivedHost=oldDB,oldM,oldUI,oldIncoming,oldHost; snapshotAck,snapshotSerial=oldAck,oldSerial; flaskBags,flaskLast,flaskCooldown=oldBags,oldLast,oldCooldown; solo=nil
 if not ok then out[#out+1]='FAIL harness: '..tostring(err) end
 out[#out+1]='Live network, disk persistence and real events: NOT TESTED'
 return table.concat(out,'\n')
end
local function diagnostics()
 local out={'Brotherhood '..VERSION,'Host: '..tostring(flaskHost()),'Party chat allowed: '..tostring(partyChatAllowed()),'Active: '..tostring(active()),'Host status received: '..tostring(receivedHost),'Peer addon version: '..tostring(syncPeerVersion or 'pending'),'Version compatible: '..tostring(syncVersionOK),'Campaign rows: '..#missions,'Points: '..score()..' / '..totalPoints(),'Save schema: '..tostring(db.schema),'Snapshot ACK: '..tostring(snapshotAck)..' / '..snapshotSerial,'Queued messages: '..#snapshotQueue}
 out[#out+1]='Send budget: '..math.floor(sendBudget)..' / 10, waiting: '..#sendPending
 if GetBuildInfo then local v,b,_,toc=GetBuildInfo(); out[#out+1]='Client: '..tostring(v)..' / '..tostring(b)..' / '..tostring(toc) end
 for _,k in ipairs({'UnitFullName','UnitClass','SendChatMessage','CreateFrame','GetTime'}) do out[#out+1]=k..': '..type(_G[k]) end
 out[#out+1]='Addon send API: '..type((C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage)
 for k,v in pairs(eventStatus) do out[#out+1]=k..': '..tostring(v) end
 out[#out+1]='Self check points: '..tostring(score()>=0 and score()<=totalPoints())
 out[#out+1]='Disk persistence: requires logout/relogin test'
 out[#out+1]='Recent communication:'; for _,v in ipairs(log) do out[#out+1]=v end
 return table.concat(out,'\n')
end
