local eventStatus={}
-- In-game self test: simulated characters only, no network, no saved changes.
-- The upvalue budget of one Lua 5.1 function is 60; tests that need more belong
-- in tests/*.lua (offline, two simulated clients).
local function soloTests()
 local out={'SOLO TEST MODE - simulated characters','No network messages or saved changes.'}
 local oldDB,oldUI,oldPartner,oldBags,oldLast,oldCooldown,oldView,oldPage=db,ui,partner,flaskBags,flaskLast,flaskCooldown,view,page
 local oldJoke,oldLastJoke,oldSync=jokeBags,lastJoke,syncVersionOK
 local function test(name,fn) local ok,err=pcall(fn); out[#out+1]=(ok and 'PASS ' or 'FAIL ')..name..(ok and '' or ': '..tostring(err)) end
 local function fresh() return {goals={},history={},ach={},timers={},innTimers={},meals={},mealSent={},jokeBags={},lastJoke={},flaskBags={},flaskLast={},active=true,localPause=false,flaskan=true,reminders=true,startLevel=32,deaths=0,quests=0,bosses=0,runs=0,epics=0,side=0,blames=0,goalsDone=0,goalSeq=0,challenge=0,playtime=0,partyHumor=true,innCooldown=0} end
 local function duo(me,mycls,peer,peercls) solo={me={name=me,class=mycls,level=32},peer=peer and {name=peer,class=peercls,level=32} or nil,count=2,tx={},chat={}} end
 duo('Drazzo','PALADIN','Roffel','WARRIOR'); ui=nil; db=fresh(); partner=nil; flaskBags,flaskLast,flaskCooldown={},{},0; jokeBags,lastJoke=db.jokeBags,db.lastJoke; view,page=1,1
 local ok,err=pcall(function()
  test('Any character is "me"; the default partner is Roffel the Warrior',function()
   duo('Bob','MAGE',nil); assert(myName()=='Bob' and not peerUnit() and isLead() and not partyChatAllowed())
   duo('Drazzo','PALADIN','Roffel','WARRIOR'); assert(peerUnit()=='party1' and partyChatAllowed() and partnerName()=='Roffel')
   duo('Drazzo','PALADIN','Roffel','PALADIN'); assert(not peerUnit())
  end)
  test('Chosen partner replaces the default; none turns duo features off',function()
   db.partner={name='Alice'}; duo('Drazzo','PALADIN','Roffel','WARRIOR'); assert(not peerUnit() and not partyChatAllowed())
   duo('Drazzo','PALADIN','Alice Smith','MAGE'); assert(peerUnit()=='party1' and partyChatAllowed())
   db.partner={off=true}; assert(not peerUnit() and not partnerName()); db.partner=nil
  end)
  test('Sender names in any format: partner, self, or a stranger',function()
   duo('Drazzo','PALADIN','Roffel','WARRIOR')
   for _,s in ipairs({'Roffel','Roffel-Forever','Roffel Toffel','Roffel-Toffel','Roffel Toffel-Forever','roffel'}) do assert(senderRole(s)=='partner',s) end
   for _,s in ipairs({'Drazzo','Drazzo-Forever','Drazzo Oathkeeper','Drazzo-Oathkeeper'}) do assert(senderRole(s)=='self',s) end
   assert(senderRole('Xyzzy')=='partner'); solo.count=3; assert(not senderRole('Xyzzy') and not fromPartner('Roffel')); solo.count=2
  end)
  test('The lead is the same on both sides',function()
   duo('Drazzo','PALADIN','Roffel','WARRIOR'); assert(isLead()); duo('Roffel','WARRIOR','Drazzo','PALADIN'); assert(not isLead())
  end)
  test('Goals: add, duplicate, done counter, remove, suggestions',function()
   assert(addGoal('Arathi Highlands','quest',32)); assert(not addGoal('arathi highlands','quest',32)); assert(not addGoal('X','bad',5)); assert(not addGoal('X','quest',99))
   local g=db.goals[1]; assert(setGoalDone(g,true) and db.goalsDone==1 and not setGoalDone(g,true)); assert(#goalList(1)==0 and #goalList(2)==1)
   assert(setGoalDone(g,false) and db.goalsDone==0); local open,done=goalCounts(); assert(open==1 and done==0)
   local s=suggestGoals('dungeon',3); assert(#s==3 and s[1][2]=='dungeon'); assert(removeGoal(g) and #db.goals==0)
   for i=1,MAX_GOALS do assert(addGoal('Zone '..i,'quest',30)) end; assert(not addGoal('One too many','quest',30))
   setGoalDone(db.goals[1],true); assert(addGoal('Room made','quest',30)); db.goals={}; db.goalsDone=0
  end)
  test('Remarks name only people who may see them',function()
   assert(not lineAllowed('Roffel, hej',{Drazzo=true})); assert(lineAllowed('Roffel, hej',{Roffel=true})); assert(lineAllowed('Drazzo och Roffel',{Drazzo=true,Roffel=true}))
   assert(not lineAllowed('Men snälla Max',{Drazzo=true})); assert(lineAllowed('Men snälla Max',{Roffel=true,Max=true})); assert(lineAllowed('Maxima hastighet',{Drazzo=true}))
   duo('Roffel','WARRIOR','Drazzo','PALADIN'); local names=nameSet(false); assert(names.Roffel and names.Max and not names.Drazzo)
   duo('Bob','MAGE',nil); names=nameSet(false); assert(names.Bob and not names.Max and not names.Roffel); duo('Bob','MAGE','Roffel','WARRIOR'); names=nameSet(true); assert(names.Bob and names.Roffel and names.Max)
  end)
  test('Flaskan wording: singular alone, plural in a duo, class pools kept',function()
   duo('Bob','MAGE',nil); assert(flaskPoolFor('death')=='soloDeath' and flaskPoolFor('general')=='soloGeneral')
   duo('Bob','MAGE','Roffel','WARRIOR'); assert(flaskPoolFor('death')=='death' and flaskPoolFor('general')=='general')
   duo('Drazzo','PALADIN','Roffel','WARRIOR'); assert(flaskPoolFor('general')=='paladin'); duo('Roffel','WARRIOR','Drazzo','PALADIN'); assert(flaskPoolFor('general')=='warrior')
   for _,k in ipairs({'soloGeneral','soloDeath','soloRun','soloLevel'}) do assert(#flaskLines[k]>=5) end
  end)
  test('Flaskan addresses and protected lines',function()
   assert(flaskDisplayBody('Drazzo','Drazzo, du behöver inte välsigna varje sten.')=='Drazzo, du behöver inte välsigna varje sten.')
   assert(flaskDisplayBody('Bob','Din hammare har sett bättre dagar.')=='Bob, Din hammare har sett bättre dagar.')
   assert(flaskDisplayBody('Roffel','Jag trodde mer om dig')=='Jag trodde mer om dig'); assert(flaskDisplayBody('Party','Ge upp')=='Ge upp')
   local function has(kind,line) for _,v in ipairs(flaskLines[kind]) do if v==line then return true end end return false end
   assert(has('warrior','Nej') and has('warrior','Sätt på dig jeansen och börja städa!') and not has('paladin','Nej') and has('general','Ge upp') and has('soloGeneral','Ge upp'))
  end)
  test('Flaskan theme-aware rotation and bounded history',function()
   local originalPool,oldB,oldH,oldL=flaskLines.general,flaskBags,flaskRecent,flaskLast
   local ok,err=pcall(function()
    assert(flaskTheme('Din hammare har ingen karta.')=='navigation' and flaskTheme('Roffel håller hårt i sin sköld.')=='shield' and flaskTheme('Ge upp')=='personal')
    flaskLines.general={'Var är kartan nu?','Din sköld såg bättre dagar.'}; flaskBags,flaskLast,flaskRecent={},{},{{line='Det här handlar om kartan.',topic='navigation'}}
    local a=flaskPick('general'); assert(a==2 and #flaskRecent==2); local b=flaskPick('general'); assert(b==1 and #flaskBags.general==0)
    for i=1,20 do assert(flaskPick('general')); assert(#flaskRecent<=8) end
   end)
   flaskLines.general=originalPool; flaskBags,flaskRecent,flaskLast=oldB,oldH,oldL; assert(ok,err)
  end)
  test('Personal Flaskan remarks never touch the network; shared ones come from the lead',function()
   duo('Drazzo','PALADIN','Roffel','WARRIOR'); flaskCooldown=0; flask('general',true); assert(#solo.tx==0 and #solo.chat==1 and solo.chat[1]:find('^Drazzo: '))
   flask('general',true,'Party'); assert(#solo.tx==1 and solo.tx[1]:match('^F193:Party:general:%d+$') and #solo.chat==2)
   duo('Roffel','WARRIOR','Drazzo','PALADIN'); flask('general',true,'Party'); assert(#solo.tx==0 and #solo.chat==0)
   syncVersionOK=true; receiveAddon('F193:Party:general:1','Drazzo-Forever'); assert(#solo.chat==1 and solo.chat[1]:find('^Party: ')); receiveAddon('F193:Party:general:1','Roffel'); assert(#solo.chat==1)
   syncVersionOK=false; receiveAddon('F193:Party:general:1','Drazzo'); assert(#solo.chat==1)
  end)
  test('Alone, every remark and innkeeper line is local',function()
   duo('Bob','MAGE',nil); flaskCooldown=0; flask('death',false); assert(#solo.chat==1 and #solo.tx==0)
   local ob,ol=jokeBags,lastJoke; jokeBags,lastJoke={},{}; db.innCooldown=0; assert(innkeeper('general')); assert(#solo.chat==2 and #solo.tx==0); jokeBags,lastJoke=ob,ol
  end)
  test('Privacy: party chat only in a duo; a third player blocks it',function()
   duo('Drazzo','PALADIN','Roffel','WARRIOR'); local sent=0; solo.publicSend=function(line,channel) assert(channel=='PARTY' and line:find('[Innkeeper]',1,true)); sent=sent+1 end
   deliver('Innkeeper',tavernLines.general[1],false); assert(sent==1); solo.count=3; deliver('Innkeeper',tavernLines.general[2],false); assert(sent==1 and #solo.chat==1); solo.raid=true; solo.count=2; assert(not partyChatAllowed())
  end)
  test('Partner stats and messages need a matching version',function()
   duo('Drazzo','PALADIN','Roffel','WARRIOR'); syncVersionOK=false; receiveAddon('1:35:2:10:1:3:2','Roffel'); assert(not partner)
   receiveAddon('V119:0.0.1','Roffel'); assert(not syncVersionOK); receiveAddon('V119:'..VERSION,'Roffel'); assert(syncVersionOK)
   receiveAddon('1:35:2:10:1:3:2','Roffel'); assert(partner and partner.level==35 and partner.goals==3); solo.count=3; receiveAddon('1:99:2:10:1:3:2','Roffel'); assert(partner.level==35); solo.count=2; partner=nil
  end)
  test('Bartender: cooldown, relay from the partner, manual lines',function()
   duo('Drazzo','PALADIN','Roffel','WARRIOR'); local sent=0; solo.publicSend=function() sent=sent+1 end; local ob,ol=jokeBags,lastJoke; jokeBags,lastJoke={},{}
   local ok,err=pcall(function()
    db.innCooldown=0; assert(innkeeper('general')); assert(not innkeeper('run')); assert(sent==1); db.innTimers={general=1,ale=1000,water=1000,reminder=1000}; db.innCooldown=0; innTick(2); assert(sent==2); db.reminders=false; innTick(2000); assert(sent==2); db.reminders=true
    duo('Roffel','WARRIOR','Drazzo','PALADIN'); assert(not innkeeper('death')); assert(solo.tx[#solo.tx]=='I16:R:death'); assert(innkeeper('general',false,true) and #solo.chat==1)
   end)
   jokeBags,lastJoke=ob,ol; assert(ok,err)
  end)
  test('Bartender phrase diversity and name filter',function() local ob,ol=jokeBags,lastJoke; jokeBags,lastJoke={},{}; duo('Bob','MAGE',nil); local ok,err=pcall(function() for k,pool in pairs(tavernLines) do local seen={}; local allowed=0; for i=1,#pool do if lineAllowed(pool[i],nameSet(false)) then allowed=allowed+1 end end; for i=1,allowed do local line=pickJoke(k); assert(not seen[line]); seen[line]=true; assert(#line<200 and not line:find('Roffel',1,true) and not line:find('Drazzo',1,true)) end end end); jokeBags,lastJoke=ob,ol; assert(ok,err) end)
  test('Meal validation and daily deduplication',function() assert(parseMeal('12:30')==750 and not parseMeal('24:00') and not parseMeal('12:60')); duo('Drazzo','PALADIN','Roffel','WARRIOR'); db.meals={enabled=true}; db.mealSent={}; db.innCooldown=0; local ob,ol=jokeBags,lastJoke; jokeBags,lastJoke={},{}; mealTick({year=2026,yday=338,hour=12,min=30}); assert(db.mealSent.lunch==2026338); db.innCooldown=0; mealTick({year=2026,yday=338,hour=12,min=31}); assert(db.innCooldown==0); mealTick({year=2026,yday=338,hour=18,min=20}); assert(not db.mealSent.dinner); jokeBags,lastJoke=ob,ol end)
  test('Dungeon completion: counted once, completes a matching goal',function()
   duo('Bob','MAGE',nil); db.reminders=false; db.flaskan=false; db.runs=0; assert(addGoal('Scarlet Monastery: Library','dungeon',33)); assert(addGoal("Krol'dok Stronghold",'dungeon',40))
   dungeonVisit('123','Scarlet Monastery'); db.dungeonWing='library'; assert(dungeonComplete('manual',100)); assert(not dungeonComplete('lfg',101)); assert(db.runs==1 and db.goals[1].done and not db.goals[2].done and db.goalsDone==1)
   dungeonVisit(nil); assert(not dungeonComplete('lfg',102)); dungeonVisit('123','Scarlet Monastery'); assert(dungeonComplete('manual',200)); assert(db.runs==2 and not db.goals[2].done); db.goals={}
  end)
  test('Final encounter matching and prompt',function() assert(dungeonFinal('City of Dalaran','Shade of the Archmage')); assert(not dungeonFinal('City of Dalaran','Fel Ancient')); assert(not dungeonFinal('Unknown','Shade of the Archmage')); assert(dungeonFinal('Scarlet Monastery','High Inquisitor Whitemane')); assert(dungeonFinal('The Drowned City',"Min’loth the Serpent")); assert(dungeonFinal("Krol'dok Stronghold",'Overseer Mugg')); duo('Bob','MAGE',nil); dungeonVisit('finaltest','City of Dalaran'); assert(not dungeonBoss('City of Dalaran','Fel Ancient') and not db.dungeonPrompt); assert(dungeonBoss('City of Dalaran','Shade of the Archmage')); assert(not dungeonBoss('City of Dalaran','Shade of the Archmage')) end)
  test('Popup runs for any player; stale answers are ignored',function() duo('Bob','MAGE',nil); dungeonVisit('456','City of Dalaran'); dungeonBoss('City of Dalaran','Shade of the Archmage'); dungeonPopupTick(); local v=solo.popup; assert(v==db.dungeonVisitSerial); assert(dungeonAnswer(v,false)); dungeonBoss('City of Dalaran','Shade of the Archmage'); dungeonPopupTick(); assert(dungeonAnswer(v,true)); assert(not dungeonAnswer(v,true)); dungeonVisit('789','City of Dalaran'); dungeonBoss('City of Dalaran','Shade of the Archmage'); assert(not dungeonAnswer(v,true)) end)
 end)
 db,ui,partner,flaskBags,flaskLast,flaskCooldown,view,page=oldDB,oldUI,oldPartner,oldBags,oldLast,oldCooldown,oldView,oldPage; jokeBags,lastJoke,syncVersionOK=oldJoke,oldLastJoke,oldSync; solo=nil
 if not ok then out[#out+1]='FAIL harness: '..tostring(err) end
 out[#out+1]='Live network, disk persistence and real events: NOT TESTED'
 return table.concat(out,'\n')
end
local function diagnostics()
 local open,done=goalCounts()
 local out={'Brotherhood '..VERSION,'Player: '..tostring(myName()),'Partner: '..tostring(partnerLabel() or 'none')..' (group unit: '..tostring(peerUnit())..')','Lead: '..tostring(isLead()),'Duo verified (two-player group with partner): '..tostring(partyChatAllowed()),'Active: '..tostring(active()),'Peer addon version: '..tostring(syncPeerVersion or 'pending'),'Version compatible: '..tostring(syncVersionOK),'Goals: '..open..' open, '..done..' done','Save schema: '..tostring(db.schema)}
 out[#out+1]='Send budget: '..math.floor(sendBudget)..' / 10, waiting: '..#sendPending
 if GetBuildInfo then local v,b,_,toc=GetBuildInfo(); out[#out+1]='Client: '..tostring(v)..' / '..tostring(b)..' / '..tostring(toc) end
 for _,k in ipairs({'UnitFullName','UnitClass','SendChatMessage','CreateFrame','GetTime'}) do out[#out+1]=k..': '..type(_G[k]) end
 out[#out+1]='Addon send API: '..type((C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage)
 if UnitName then for _,u in ipairs({'player','party1'}) do local n,r=UnitName(u); local f,l=nil,nil; if UnitFullName then f,l=UnitFullName(u) end; out[#out+1]='Name format '..u..': UnitName='..tostring(n)..' / '..tostring(r)..'; UnitFullName='..tostring(f)..' / '..tostring(l) end end
 for k,v in pairs(eventStatus) do out[#out+1]=k..': '..tostring(v) end
 out[#out+1]='Disk persistence: requires logout/relogin test'
 out[#out+1]='Recent communication (SENDER lines show how names arrive on this client):'; for _,v in ipairs(log) do out[#out+1]=v end
 return table.concat(out,'\n')
end
