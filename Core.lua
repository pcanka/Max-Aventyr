local VERSION = '1.12.10'
local missions = {
 {'fri_arathi',1,'Arathi Highlands','10 quests / Stromgarde',100,32},
 {'fri_dalaran',1,'City of Dalaran','Clear dungeon',250,32},
 {'fri_stv',1,'Stranglethorn Vale','Nesingwary hunting quests',150,32},
 {'fri_sm',1,'Scarlet Monastery','Graveyard + Library',200,33},
 {'sat_desolace',2,'Desolace','10 quests',100,35},
 {'sat_drowned',2,'The Drowned City','Clear dungeon',250,35},
 {'sat_river',2,'Riverglades','Explore and quest',150,36},
 {'sat_sm',2,'Scarlet Monastery','Armory + Cathedral',250,38},
 {'sun_badlands',3,'Badlands','10 quests',100,39},
 {'sun_krol',3,"Krol'dok Stronghold",'Clear dungeon',250,40},
 {'sun_uld',3,'Uldaman / Razorfen Downs','Clear either dungeon',250,40},
}
local baseMissions=missions
local catalog={
 {'Arathi Highlands','quest',32},{'Stranglethorn Vale','quest',32},{'Desolace','quest',34},{'Dustwallow Marsh','quest',35},{'Badlands','quest',38},{'Swamp of Sorrows','quest',38},{'Feralas','quest',40},{'Tanaris','quest',40},
 {'City of Dalaran','dungeon',32},{'Scarlet Monastery: Graveyard','dungeon',30},{'Scarlet Monastery: Library','dungeon',33},{'Scarlet Monastery: Armory','dungeon',36},{'Scarlet Monastery: Cathedral','dungeon',38},{'Razorfen Kraul','dungeon',30},{'Razorfen Downs','dungeon',40},{'Uldaman','dungeon',40},{'The Drowned City','dungeon',35},{"Krol'dok Stronghold",'dungeon',40},{'Gnomeregan','dungeon',30},{'Maraudon','dungeon',45}}
for _,z in ipairs({{'Wetlands','quest',25},{'Ashenvale','quest',25},{'Thousand Needles','quest',30},{'The Hinterlands','quest',45},{'Searing Gorge','quest',46},{'Un\'Goro Crater','quest',50},{'Felwood','quest',50},{'Western Plaguelands','quest',53},{'Winterspring','quest',55},{'Riverglades','quest',36}}) do catalog[#catalog+1]=z end
local function missionKind(m) return (m[1]:find('_sm') or m[4]:find('dungeon')) and 'dungeon' or 'quest' end
local function validName(n) return type(n)=='string' and #n>0 and #n<=70 and not n:find('[%c|]') end
local challenges={'Kill an elite as a duo','Finish a dungeon without either dying','Find a rare mob','Help a stranger with a quest','Both upgrade one gear slot','Take a screenshot together','Survive a five-mob pull','Visit a dungeon new to both of you'}
local db, ui, day = nil,nil,1
local rows, stats, partner = {},{},nil
local page=1
local function rebuildMissions()
 missions={}
 for _,m in ipairs(baseMissions) do local r=db.route[m[1]]; missions[#missions+1]=r and {m[1],m[2],r.name,r.desc,m[5],r.level} or m end
 for i,r in ipairs(db.extra) do missions[#missions+1]={"extra"..i,r.day,r.name,r.kind=="quest" and "Complete quests" or "Clear dungeon",150,r.level} end
end
local function dayEnabled(d) return not db.disabledDays or not db.disabledDays[d] end
local function totalPoints() local n=0; for _,m in ipairs(missions) do if dayEnabled(m[2]) and not db.skipped[m[1]] then n=n+m[5] end end; return n end
local tavernElapsed=0
local tavernLines={
general={"I once sold a map to a gnome who insisted north was a matter of opinion.","Roffel, I've seen fortress gates smaller than that shield of yours.","Drazzo, the Light guides yer hammer, but keep a map handy all the same.","The snow outside Ironforge makes the hearth feel twice as warm.","A gryphon stole my lunch once. Never trust a bird with a saddle.","The bells of Stormwind sound lovely from a quiet table by the window.","Two adventurers came through last winter with a bag of candles and no boots. Never did ask why.","If ye find a quiet hill in Arathi, stop and admire the view for me.","The best treasure I ever found was a friend who paid his share of the inn bill.","A dwarf measures a journey in stories, not miles.","I keep a spare chair by the fire for travelers who have lost their way.","The old road through Loch Modan still smells of pine after rain.","A paladin and a warrior walk into an inn. For once, the furniture survives.","Some nights the forge sings louder than the musicians.","Never challenge a gnome to explain a simple invention before supper.","The harbor at Menethil is a fine place to watch the evening settle.","A good shield and a good friend are worth keeping close.","I reckon the murlocs have a language. Mostly complaints, by the sound of it.","The moon over Elwynn looks like a silver coin nobody can spend.","My grandfather claimed he could smell trouble through solid rock. Usually it was my cooking.","There is a little magic in a road that neither of ye has traveled before.","The finest armor in Ironforge cannot keep a lonely heart warm.","I polished the brass lanterns today. Even an old inn deserves a little glory.","A goblin offered to improve my fireplace. I declined on behalf of the roof.","When the road gets rough, remember who is walking beside ye.","I heard a bard rhyme Khaz Modan with a frying pan. He was paid in soup.","The rain in the Wetlands has a way of finding every hole in yer boots.","Somewhere in Azeroth a merchant is still waiting for his missing crate.","A quiet evening and a full hearth are victories of their own.","If the loot is poor, at least the tale might be rich.","The old miners tell the best stories when nobody asks them to.","A fine morning for adventure, or for staying under a very fine blanket.","I have never seen a quest reward as useful as a friend who knows the way home.","The mountain wind sounds fierce until ye hear it from inside a warm inn.","A traveling mage once froze my stew. He called it innovation.","May the road rise gently beneath yer boots today.","There is no shame in taking the scenic route, unless ye promised to lead.","I saved ye a table where the firelight catches the stone walls.","The Alliance has many banners, but friendship needs none.","Somewhere a kobold is having a very serious discussion about candles."},
ale={"Whatever is in yer tankards, here's to good company.","The cellar smells of oak and the kitchen of fresh bread tonight.","A fine ale is best enjoyed slowly beside a good tale.","I've set out mugs and a pitcher of water by the hearth.","The inn is quiet enough to hear the fire crackle. That's a rare luxury.","A toast to friendship needs no particular drink.","The brewer in Kharanos taught me patience. Mostly by making me wait.","There is room at my table for tea, ale, or a simple cup of water."},
water={"Fresh water from the well, lads. The road is dusty today.","Even a dwarf needs something other than ale now and then.","A clear spring is a welcome sight after a long march.","I've left a pitcher of water beside the bread.","Take a sip of water when ye find a quiet moment.","A little water does wonders for a weary traveler."},
reminder={"Rest those legs when ye reach a safe spot, lads.","Even the finest forge needs time to cool.","Take a moment away from the road and loosen those shoulders.","The world will still be here after a short rest.","A chair by the hearth is not a defeat.","Stretch a little before the next adventure, friends."},
death={"The Spirit Healer knows the way back. Keep yer spirits up.","Every good tale has a troublesome chapter.","A stumble is not the end of the road.","Dust off the armor and take a moment to regroup.","I've seen heroes fall and rise again with better plans.","No need to hurry back into trouble, lads."},
run={"By Magni's beard, that's a tale for the hearth!","Well fought, lads. The inn has a table waiting.","Another dark corner of Azeroth is a little brighter today.","That victory deserves a good story, not just a tally.","The shield held and the hammer struck true. Splendid work.","May the next road be a little less crowded with monsters."},
level={"A little wiser and a little stronger. Well earned!","Another chapter in the tale of the Brotherhood.","The old masters would be proud of that progress.","Keep learning, lads. Even a veteran has much to discover.","May the Light guide the next step of yer journey.","A new milestone! Remember the road that brought ye here."},
welcome={"Welcome, lads! The hearth is warm and the road awaits.","I've saved a table for the Brotherhood. Bring back a good tale.","A fresh chapter begins. Travel well, friends.","Good to see ye both. May yer boots stay dry and yer spirits high."},
lunch={"The midday stew is ready. Find a safe spot and have something to eat.","Fresh bread is on the table, lads. Even heroes need lunch.","The sun is high and the kitchen is open. Time for a bite."},
dinner={"The roast is ready and the lanterns are lit. Supper awaits.","Set aside the swords for a meal when ye can, friends.","I've kept a warm supper by the hearth. Azeroth can wait a little."},
}
local jokeBags, lastJoke = {}, {}
local function pickJoke(kind)
 local pool=tavernLines[kind]; local bag=jokeBags[kind]
 if not bag or #bag==0 then
  bag={}; for i=1,#pool do bag[i]=i end; jokeBags[kind]=bag
 end
 local i=math.random(#bag)
 -- Avoid repeating the same opening word where alternatives remain.
 local previous=pool[lastJoke[kind] or 0]; if previous then local opening=previous:match("^%S+"); for offset=0,#bag-1 do local candidate=(i+offset-1)%#bag+1; if pool[bag[candidate]]:match("^%S+")~=opening then i=candidate; break end end end
 if #bag>1 and bag[i]==lastJoke[kind] then i=i%#bag+1 end
 local index=table.remove(bag,i); lastJoke[kind]=index; return pool[index]
end
local PREFIX='Brotherhood111'
local function safe(v) return not (issecretvalue and issecretvalue(v)) end
local function number(v) return safe(v) and type(v)=='number' and v==v and math.abs(v)<math.huge and v or 0 end
local function msg(s) print('|cffffd477Max Äventyr:|r '..s) end
local innkeeper
local flaskLines={
 general={"Alliance underrättelsetjänst: två misstänkta, inga tecken på intelligens.","Kallar ni det där en leveling-rutt? Jag kallar det bevismaterial.","Jag hade gankat er, men naturen verkar sköta det själv.","Två Alliance-hjältar och en gemensam hjärncell på cooldown.","Kartan har mer erfarenhet än ni.","Stormwind vill ha tillbaka sina träningsdockor.","Jag har sett murlocs med bättre samarbete.","Min stealth är frivillig. Er kompetens verkar också vara det.","Horde tackar er för att ni får oss att framstå som organiserade.","Er strategi är en ovanligt komplicerad kapitulation.","Jag skulle kunna pickpocketa era hjärnor och ändå ha tomma väskor.","Till och med mitt gift har bättre talent build.","Har ni en plan eller bara matchande reparationskostnader?","Alliance skickade sina bästa. De måste ha varit upptagna.","Jag campar er inte. Jag kvalitetssäkrar.","Er questlogg ser ut som en lista över ursäkter."},
 death={"Ett lik till? Farmar ni reputation med kyrkogården?","Jag behövde inte ens lämna stealth.","Golvet tillhör numera Horde.","Er spirit healer borde få OB-tillägg.","Tänk att förlora en duell mot miljön.","Release Spirit. Äntligen en knapp ni behärskar.","Jag tänkte avsluta jobbet, men någon hann före.","Er reparatör är den riktiga raidbossen."},
 run={"Fem personer och ett mirakel. Imponerande.","Bar healern er eller hade ni en skottkärra?","Till och med ett blindt troll hittar ut ur en dungeon till slut.","Grattis till segern över möblemanget.","Bossen dog väl av skam.","Loot införskaffat. Kompetens fortfarande restnoterad."},
 level={"Level up! Mobsen måste ha blivit snällare.","Fler talent points, samma tveksamma beslut.","Er level steg. Mina förväntningar gjorde det inte.","Till och med en trasig klocka får XP med er speltid."},
 warrior={"Fin sköld, dvärg. Blockar den kritik också?","Du genererar fantastisk threat. Mest hos din egen grupp.","Korta ben, långa reparationsräkningar.","Du pullar som en rogue utan stealth.","Protection warrior? Vem skyddar healern från dig?","Den där skölden får bära ett tungt emotionellt ansvar."},
 paladin={"Bubbla igen, glitterpojken. Jag kan vänta.","Ljuset ringde. Det vill byta representant.","Blessings för allt utom damage, tydligen.","Divine Shield: Alliance officiella ursäktsknapp.","Din rotation innehåller fler böner än attacker.","Så mycket heligt ljus och ändå ser du inte patrullen."},
}

-- Individually authored, non-template dialogue. Keep all six user-provided lines verbatim.
for _,line in ipairs({"Roffel, har din sköld en nödbroms eller är det bara full fart?","Det är fascinerande hur du hittar varenda patrull utan karta.","Din taunt fungerar. Tyvärr gör din nyfikenhet det också.","Du är inte vilse. Du har bara pullat fel kontinent.","Den där bossen såg dig komma och började skriva sitt testamente.","En tank ska hålla aggro, inte hålla föreläsning för kobolder.","Roffel, varje trappa är en raidmekanik när du har så korta ben.","Du har så mycket armor att konsekvenserna studsar mot dig.","Din charge är snabbare än gruppens samlade omdöme.","Jag älskar när du säger 'bara en till' och healern börjar gråta."}) do flaskLines.warrior[#flaskLines.warrior+1]=line end
for _,line in ipairs({"Drazzo, du behöver inte välsigna varje sten du snubblar på.","Jag har sett mer övertygande mirakel från en trasig hearthstone.","Din bubbla är den enda som fortfarande tror på dig.","Drazzo, om Ljuset visar vägen borde du be om pengarna tillbaka.","Du ser så andäktig ut när du missar din interrupt.","Din hammare har en tydligare livsplan än du.","Att ropa 'For the Light' ersätter inte att läsa bossmekaniken.","Drazzo, dina blessings är längre än din koncentrationsförmåga.","En paladin med karta hade varit farligare. Synd.","Din aura säger hjälte. Din repair bill säger annat."}) do flaskLines.paladin[#flaskLines.paladin+1]=line end
for _,line in ipairs({"Ni kallar det en plan. Jag kallar det ett grupparbete utan vuxen.","En av er har sköld, den andra har bubbla. Ingen har lokalsinne.","Jag följer efter för att se om ni råkar upptäcka en ny gravplats.","Två hjältar, en questmarkör och tre helt olika riktningar.","När ni säger 'snabb dungeon' räknar jag om min pension."}) do flaskLines.general[#flaskLines.general+1]=line end
for _,line in ipairs({"Jag hörde spirit healern sucka innan ni ens dog.","Ni tog genvägen via kyrkogården igen?","Det där var inte en wipe. Det var en demonstration."}) do flaskLines.death[#flaskLines.death+1]=line end
for _,line in ipairs({"Bossen är död. Nu kan ni sluta diskutera vem som hade aggro.","Ni klarade det. Jag begär en oberoende granskning.","Jag skulle applådera, men då måste jag ta fram händerna ur stealth."}) do flaskLines.run[#flaskLines.run+1]=line end
for _,line in ipairs({"Ännu en level. Snart kanske ni får låsa upp sunt förnuft.","Siffran blev större. Frågetecknen kvarstår."}) do flaskLines.level[#flaskLines.level+1]=line end
for _,line in ipairs({"Nej","Sätt på dig jeansen och börja städa!","Skit ska skit ha","Sluta försöka lösa alla NPC:ers problem och bekräfta deras känslor istället!","När ska du sluta spela dataspel?"}) do flaskLines.warrior[#flaskLines.warrior+1]=line end
for _,kind in ipairs({'paladin','warrior','general'}) do flaskLines[kind][#flaskLines[kind]+1]='Ge upp' end

-- Unique authored taunts replace the old noun-swapping template loops.
for _,line in ipairs({"Din hammare har en bättre träffprocent mot golvet än mot fiender.","Paladin? Jag trodde du var en vandrande välsignelsemaskin.","Varje gång du bubblar någonstans börjar en rogue applådera.","Du ber Ljuset om hjälp. Ljuset har satt telefonen på ljudlös.","Du försöker vinna argument med en tvåhandsklubba.","En helig krigare med så många ursäkter borde börja samla på skrifter.","Drazzo, det finns enklare sätt att bli odödlig än att springa vilse.","Din mana tog slut innan jag hann hitta ett skämt.","Din bästa rotation är att blunda och hoppas på en crit.","Att kalla dig riddare är modigt av den som utfärdade titeln.","Jag respekterar din hängivenhet till att göra saker på det svåra sättet.","Du har varit i fler kyrkor än bossrum.","Drazzo, jag hörde att din bubbla begärde semester.","Du är en ret paladin. Det är nästan en varningstext.","Ditt största mirakel är att gruppen fortfarande följer efter dig."}) do flaskLines.paladin[#flaskLines.paladin+1]=line end
for _,line in ipairs({"Det finns inga dåliga pulls, bara Roffels experiment.","Roffel, när någon säger 'vänta' verkar du höra 'charge'.","Den där skölden hade valt en annan ägare om den kunde.","Du har mer rage än en goblin med fel växel.","Roffel, du är det enda jag känner som kan tanka en trappa.","Varför går du runt fällorna när du kan testa dem med ansiktet?","Din defensive stance ser mest ut som en förhandlingsposition.","Vem behöver en dungeon guide när man kan följa reparationsnotan?","Du blockerar allt utom förnuftiga förslag.","Din charge förtjänar en varningsskylt i varje zon.","Om bossen har en plan vet jag vem som kommer förstöra den först.","Roffel, en shield wall hjälper inte mot dåliga beslut.","Ditt rustningsvärde är imponerande. Ditt omdöme är obundet loot.","Varje gång du pullar blir healern äldre.","En bra tank skyddar gruppen. Du ger den karaktärsutveckling."}) do flaskLines.warrior[#flaskLines.warrior+1]=line end
for _,line in ipairs({"Jag har sett bättre beslutsfattande hos en förvirrad murloc.","Ni två kan förvandla en genväg till en heldagsutflykt.","Det här är mindre ett äventyr och mer en försäkringsfråga.","Ni delar på en karta och missförstår ändå varsin halva.","Jag var på väg att förolämpa er, men stridsloggen hann före.","Hade jag haft en kopparslant för varje omväg hade jag köpt Ironforge.","En av er springer först. Den andre ber om ursäkt till ljuset.","Era reparationskostnader borde räknas som ett eget yrke.","Jag har aldrig sett två hjältar vara så övertygade och så fel samtidigt.","En rogue behöver stealth. Ni behöver en ansvarig vuxen."}) do flaskLines.general[#flaskLines.general+1]=line end
for _,line in ipairs({"Spirit healern har börjat känna igen era steg.","Det där var en ovanligt snabb väg tillbaka till graven.","Jag tänkte fråga hur det gick, men gravstenen svarade.","Ni borde åtminstone få rabatt på återupplivning.","Det här var mindre dramatik och mer rutin."}) do flaskLines.death[#flaskLines.death+1]=line end
for _,line in ipairs({"Är ni säkra på att bossen inte gav upp av utmattning?","Ut ur dungeonen kom ni. Hur många genvägar tog ni via väggen?","Ni tog lootet och lämnade allt sunt förnuft kvar hos bossen.","Grattis. Nu börjar den svåra delen: att hitta hem.","Jag hade inte vågat satsa ens ett kopparmynt på den där segern."}) do flaskLines.run[#flaskLines.run+1]=line end
for _,line in ipairs({"En level till och ändå behövs ingen extra hjärncell.","Statistiken förbättras snabbare än era beslut.","Det är imponerande hur mycket XP misstag kan ge.","Ännu ett steg mot toppen. Samma karta upp och ner.","Grattis till framgången. Den såg ut att ske av misstag."}) do flaskLines.level[#flaskLines.level+1]=line end
-- Three exact Max/Roffel-only lines. Keep legacy indices unchanged.
flaskLines.warriorDeath={"Men snälla Max - Hur Svårt ska det vara?","Jag trodde mer om dig"}
flaskLines.warrior[#flaskLines.warrior+1]="Tro inte att det du känner nu kommer vara kvar när du kommer hem"
local flaskBags, flaskLast = {}, {}
local flaskElapsed, flaskNext, flaskCooldown = 0, math.random(720,1500), 0
local solo
-- Forever clients expose two observed UnitFullName formats:
-- ("Roffel", "Toffel") or ("Roffel Toffel", nil).
-- Only exact known full names with their expected classes are trusted.
local function identityFromNames(display,first,last,cl)
 if not safe(display) or not safe(first) or not safe(last) or not safe(cl) then return end
 local nickname,surname
 if cl=='PALADIN' then nickname,surname='Drazzo','Oathkeeper'
 elseif cl=='WARRIOR' then nickname,surname='Roffel','Toffel'
 else return end
 local full=nickname..' '..surname
 if display~=nickname and display~=full then return end
 if first==nickname and (display==nickname or (display==full and last==surname)) then return nickname,cl end
 if display==full and first==full and (last==nil or last=='') then return nickname,cl end
end
local function identity(unit)
 if solo then if unit=='player' then return solo.player,solo.player=='Drazzo' and 'PALADIN' or 'WARRIOR' elseif unit=='party1' then return solo.player=='Drazzo' and 'Roffel' or 'Drazzo',solo.player=='Drazzo' and 'WARRIOR' or 'PALADIN' end; return end
 if not UnitName or not UnitClass or not UnitFullName then return end
 local display=UnitName(unit); local first,last=UnitFullName(unit); local _,cl=UnitClass(unit)
 return identityFromNames(display,first,last,cl)
end
-- Match only exact sender forms of the verified peer; never a name prefix.
-- Some clients send just the nickname even though UnitFullName returns full name.
local function senderMatchesUnit(sender,unit)
 if type(sender)~='string' then return false end
 local nickname=identity(unit); if not nickname then return false end
 local display=UnitName(unit); local first,last=UnitFullName(unit)
 if not safe(display) or not safe(first) or not safe(last) then return false end
 if sender==nickname or sender==display then return true end
 if type(last)=='string' and last~='' and sender==nickname..'-'..last then return true end
 if GetRealmName then
  local realm=GetRealmName()
  if safe(realm) and type(realm)=='string' and realm~='' then
   realm=realm:gsub(' ','')
   if sender==nickname..'-'..realm or sender==display..'-'..realm then return true end
  end
 end
 return false
end
local function flaskHost() return identity('player')=='Drazzo' end
local function peerName() return flaskHost() and 'Roffel' or 'Drazzo' end
local function peerUnit()
 for i=1,4 do local u='party'..i; if identity(u)==peerName() then return u end end
end
-- Fail closed: only a verified two-person party may display party humor.
local function partyChatAllowed()
 if solo then return (solo.count or 2)==2 and not solo.raid and peerUnit()~=nil end
 local ok,allowed=pcall(function()
  if not IsInGroup or not IsInRaid or not GetNumGroupMembers then return false end
  local grouped,raid,count=IsInGroup(),IsInRaid(),GetNumGroupMembers()
  return safe(grouped) and safe(raid) and safe(count) and grouped==true and raid==false and count==2 and identity('player')~=nil and peerUnit()~=nil
 end)
 return ok and allowed==true
end
local function senderClass(sender)
 if solo then if sender==peerName() then return sender=='Drazzo' and 'PALADIN' or 'WARRIOR' end; return end
 local u=peerUnit(); if not u then return end
 if senderMatchesUnit(sender,u) then local _,cl=identity(u); return cl end
end
local receivedHost=false
local syncVersionOK,syncPeerVersion,syncWarned=false,nil,false
local log={}
local function trace(t) log[#log+1]=t; if #log>80 then table.remove(log,1) end end
local function active() return db and db.active and not db.localPause and (flaskHost() or (identity('player')=='Roffel' and receivedHost and peerUnit() and (solo or IsInGroup()))) end
-- Addon-message budget. The server gives each prefix a burst of 10 messages and
-- regains 1 per second; a send over budget fails with AddonMessageThrottle and
-- the message is lost (warcraft.wiki.gg: C_ChatInfo.SendAddonMessage). The
-- addon keeps the same budget: a message within it goes out at once, as before;
-- the rest wait in a short FIFO that sendPump() drains as budget returns, ahead
-- of snapshot rows. A throttle result puts the message back at the front.
-- SEND_COST keeps a 0.1 margin for clock jitter between client and server, so a
-- message sent with less than 1.1 left waits up to 0.1 s (for example the 10th
-- of a burst sent in a single frame).
local sendBudget,sendPending,SEND_COST=10,{},1.1
local function lastValue(...) local n=select('#',...); if n>0 then return (select(n,...)) end end
-- Current clients return Enum.SendAddonMessageResult (some as the last value), older ones a boolean.
local function sendOutcome(ok,...) if ok then return true,lastValue(...) end; return false,(...) end
local function transmit(payload)
 sendBudget=sendBudget-1
 local ok,result=sendOutcome(pcall((C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage,PREFIX,payload,'PARTY'))
 trace('TX '..payload:sub(1,24)..' '..tostring(ok)..(result~=nil and ' '..tostring(result) or ''))
 local throttle=Enum and Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.AddonMessageThrottle or 3
 if ok and result==throttle then sendBudget=0; return false,'throttled' end
 if not ok or result==false or (type(result)=='number' and result~=0) then trace('SEND FAILED '..tostring(result)); return false,'send failed' end
 return true,result
end
local function flaskSend(payload)
 if solo then solo.tx[#solo.tx+1]=payload; return true end
 if not IsInGroup() or IsInRaid() or not ((C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage) then return end
 if #sendPending>0 or sendBudget<SEND_COST then
  if #sendPending>=80 then trace('QUEUE FULL '..payload:sub(1,24)); return false,'queue full' end
  sendPending[#sendPending+1]=payload; return true
 end
 local ok,err=transmit(payload); if err=='throttled' then table.insert(sendPending,1,payload) end; return ok,err
end
-- Called every frame: regain budget and send waiting messages while it lasts.
local function sendPump(elapsed)
 sendBudget=math.min(10,sendBudget+elapsed)
 while sendBudget>=SEND_COST and #sendPending>0 do
  if not IsInGroup() or IsInRaid() then sendPending={}; return end
  local payload=table.remove(sendPending,1)
  if select(2,transmit(payload))=='throttled' then table.insert(sendPending,1,payload); return end
 end
end
-- The bulk snapshot stream only sends when nothing else is waiting and the
-- budget allows it, so state and dialogue messages always go first.
local function sendReady() return #sendPending==0 and sendBudget>=SEND_COST end
local function localLine(who,line,screen)
 if not partyChatAllowed() then
  if screen and not solo then if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage('[Innkeeper] '..line,1,.8,.3) end; if UIErrorsFrame then UIErrorsFrame:AddMessage(line,1,.8,.3,1) end end
  return
 end
 if solo then solo.chat[#solo.chat+1]='Innkeeper: '..line; return end
 if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage('[Party] ['..who..']: '..line,.67,.67,1) end
 if screen and UIErrorsFrame then UIErrorsFrame:AddMessage(line,1,.8,.3,1) end
end
local function deliver(who,line,screen)
 -- Public chat is opt-in; never retry a possibly delivered public message.
 if not partyChatAllowed() then localLine(who,line,screen); return end
 if db.partyHumor then
  local fn=solo and solo.publicSend or (not solo and ((C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage))
  if fn then
   local ok,result=pcall(fn,'['..who..'] '..line,'PARTY')
   if ok and result~=false then if who=='Bromli Hearthbrew' then flaskSend('IL111:'..line) end; return end
  end
 end
 localLine(who,line,screen)
 flaskSend('H16:'..who..':'..(screen and '1' or '0')..':'..line)
end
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
-- One formatter is used by Drazzo, Roffel and shared PARTY messages.
-- Keep authored dialogue unchanged, including the six user-provided lines.
local function flaskDisplayBody(target,line)
 if type(line)~='string' then return line end
 -- Party lines have no automatic addressee: do not prefix either character.
 if target=='Party' then return line end
 if line=='Men snälla Max - Hur Svårt ska det vara?' or line=='Jag trodde mer om dig' or line=='Tro inte att det du känner nu kommer vara kvar när du kommer hem' then return line end
 if target~='Drazzo' and target~='Roffel' then return line end
 -- An already addressed line must not become "Drazzo, Drazzo, ...".
 if line:sub(1,#target+1)==target..',' or line:sub(1,#target+1)==target..' ' or line:sub(1,#target+1)==target..':' then return line end
 return target..', '..line
end
local function privateLine(target,kind,n)
 if not active() or not db.flaskan or (target~='Party' and identity('player')~=target) or not flaskLines[kind] or not flaskLines[kind][n] then return end
 if target=='Party' and not partyChatAllowed() then return end
 if solo then solo.chat[#solo.chat+1]=target..': '..flaskDisplayBody(target,flaskLines[kind][n]); return end
 if DEFAULT_CHAT_FRAME then
  if target=='Party' then DEFAULT_CHAT_FRAME:AddMessage('[Party] [Flaskan]: '..flaskDisplayBody(target,flaskLines[kind][n]),.67,.67,1)
  else DEFAULT_CHAT_FRAME:AddMessage('[Whisper] [Flaskan]: '..flaskDisplayBody(target,flaskLines[kind][n]),1,.5,1) end
 end
end
-- Topic-aware, bounded shuffle: keep every authored line and its wire index intact.
-- The history belongs to Drazzo's session only; no new saved or synced state.
local flaskRecent={}
local flaskThemeWords={
 {'personal',{'jeansen','städa','dataspel','känslor','skit ska skit','nej','ge upp'}},
 {'navigation',{'kart','lokalsinn','vilse','genväg','riktning','väg tillbaka','hitta hem','omväg'}},
 {'healing',{'healer','heala','healern','heal','återuppliv','spirit healer'}},
 {'shield',{'sköld','shield','block','defensive','armor','rustning','tank','tanka'}},
 {'bubble',{'bubb','divine shield','odödlig'}},
 {'faith',{'ljuset','helig','välsign','blessing','bön','aura','paladin','kaplan'}},
 {'pulling',{'pull','charge','aggro','threat','taunt','patrull','stridsplan'}},
 {'dungeon',{'dungeon','boss','loot','kista','raid','instance'}},
 {'graveyard',{'kyrkogård','grav','spirit','döda','död','lik','wipe','golvet'}},
 {'economy',{'reparat','repair','kostnad','koppar','guld','pengar'}},
 {'leveling',{'level','xp','talent','rank','stats'}},
 {'quest',{'quest','uppdrag','questlog'}},
 {'rogue',{'stealth','rogue','gank','pickpocket','gift'}},
 {'factions',{'horde','alliance','ironforge','stormwind'}},
 {'tactics',{'hjärn','förnuft','plan','beslut','strategi','kompetens','omdöm'}},
}
local function flaskTheme(line)
 if type(line)~='string' then return 'other' end
 local text=line:lower()
 for _,rule in ipairs(flaskThemeWords) do
  for _,word in ipairs(rule[2]) do if text:find(word,1,true) then return rule[1] end end
 end
 return 'other'
end
local function flaskPick(kind)
 local pool=flaskLines[kind]; if not pool or #pool==0 then return end
 local bag=flaskBags[kind]
 if not bag or #bag==0 then bag={}; for i=1,#pool do bag[i]=i end; flaskBags[kind]=bag end
 local best,bestScore
 for position,index in ipairs(bag) do
  local line=pool[index]
  local topic=flaskTheme(line)
  local score=math.random() -- Random tiebreaker; never hard-code a repeated order.
  for age=1,#flaskRecent do
   local prior=flaskRecent[#flaskRecent-age+1]
   if prior.line==line then score=score-(age<=5 and 250 or 90) end
   -- Avoid similar themes across Paladin, Warrior and shared Party lines.
   if topic~='other' and topic==prior.topic then
    score=score-((age<=2 and 28) or (age<=4 and 11) or 3)
   end
  end
  if score>(bestScore or -math.huge) then best,bestScore=position,score end
 end
 local index=table.remove(bag,best)
 flaskLast[kind]=index
 flaskRecent[#flaskRecent+1]={line=pool[index],topic=flaskTheme(pool[index])}
 if #flaskRecent>8 then table.remove(flaskRecent,1) end
 return index
end
local function flask(kind,manual,target)
 if not active() or not db.flaskan or (not manual and flaskCooldown>0) then return end
 if not flaskHost() then
  if kind=='death' or kind=='level' or kind=='run' or manual then flaskSend('F16:R:'..kind..':'..(manual and '1' or '0')) end
  return
 end
 target=target or 'Drazzo'
 if target=='Party' and not partyChatAllowed() then return end
 if target=='Roffel' and not peerUnit() then return end
 if target~='Party' and kind=='general' then kind=target=='Drazzo' and 'paladin' or 'warrior' end
 if target=='Roffel' and kind=='death' and math.random(100)<=35 then kind='warriorDeath' end
 local pool=flaskLines[kind]; if not pool then return end
 local n=flaskPick(kind)
 if target=='Drazzo' or target=='Party' then privateLine(target,kind,n) end
 if target=='Roffel' or target=='Party' then flaskSend('F193:'..target..':'..kind..':'..n) end
 flaskCooldown=90
end
local refresh, send
local function flaskReceive(m,sender)
 if not solo and (not IsInGroup() or IsInRaid()) then return end
 local class=senderClass(sender)
 if not class then return end
 local state,chat=m:match('^P17:([01]):([01])$'); if not state then state=m:match('^P17:([01])$') end
 if state then
  if class=='PALADIN' and not flaskHost() then receivedHost=true; if chat then db.partyHumor=chat=='1' end; db.active=state=='1'; if db.active then db.startLevel=db.startLevel or (solo and 32 or number(UnitLevel('player'))) end; refresh() end
  return
 end
 if m=='P17:Q' then if class=='WARRIOR' and flaskHost() then flaskSend('P17:'..(db.active and '1' or '0')..':'..(db.partyHumor and '1' or '0')) end; return end
 if not active() then return end
 local target,kind,n=m:match('^F193:(%a+):(%a+):(%d+)$')
 if target then if class=='PALADIN' and not flaskHost() then privateLine(target,kind,tonumber(n)) end; return end
 local who,screen,line=m:match('^H16:([%a ]+):([01]):(.+)$')
 if who then
  if class=='PALADIN' and not flaskHost() and (who=='Innkeeper' or who=='Bromli Hearthbrew') then
   local pools=(who=='Innkeeper' or who=='Bromli Hearthbrew') and tavernLines or flaskLines
   for _,pool in pairs(pools) do for _,text in ipairs(pool) do if text==line then if partyChatAllowed() then db.innLast=line end; localLine(who,line,screen=='1'); return end end end
  end
  return
 end
 local latest=m:match('^IL111:(.+)$'); if latest then if class=='PALADIN' and not flaskHost() and partyChatAllowed() then for _,pool in pairs(tavernLines) do for _,text in ipairs(pool) do if text==latest then db.innLast=latest; return end end end end; return end
 local ik=m:match('^I16:R:(%a+)$')
 if ik then
  if class=='WARRIOR' and flaskHost() and (ik=='general' or (db.active and (ik=='death' or ik=='run' or ik=='level'))) then innkeeper(ik,false) end
  return
 end
 local k,manual=m:match('^F16:R:(%a+):([01])$')
 if db.flaskan and class=='WARRIOR' and flaskHost() and k and (k=='death' or k=='level' or k=='run' or (k=='general' and manual=='1')) then flask(k,manual=='1','Roffel') end
end
local function flaskRandom()
 local target='Drazzo'
 if peerUnit() then local roll=math.random(100); target=roll<=35 and 'Drazzo' or (roll<=70 and 'Roffel' or 'Party') end
 flask('general',false,target)
end
local function init()
 BrotherhoodDB=type(BrotherhoodDB)=='table' and BrotherhoodDB or {}
 db=BrotherhoodDB
 if db.schema and db.schema~=1 then msg('Unsupported save schema; addon disabled.'); db=nil; return end
 for _,k in ipairs({'route','extra','skipped','jokeBags','lastJoke','flaskBags','flaskLast'}) do if type(db[k])~='table' then db[k]={} end end; for i=#db.extra,1,-1 do local r=db.extra[i]; if type(r)~='table' or not validName(r.name) or type(r.day)~='number' or r.day<1 or r.day>3 or type(r.level)~='number' or r.level<1 or r.level>60 then table.remove(db.extra,i) end end; for k,r in pairs(db.route) do if type(r)~='table' or not validName(r.name) or type(r.level)~='number' or r.level<1 or r.level>60 or type(r.desc)~='string' then db.route[k]=nil end end; rebuildMissions(); db.schema=1; db.disabledDays=type(db.disabledDays)=="table" and db.disabledDays or {}; db.meals=type(db.meals)=="table" and db.meals or {}; db.mealSent=type(db.mealSent)=="table" and db.mealSent or {}; if not db.content112 then db.jokeBags={}; db.lastJoke={}; db.innLast=nil; db.content112=true end; db.done=type(db.done)=='table' and db.done or {}; db.ach=type(db.ach)=='table' and db.ach or {}
 for _,k in ipairs({'deaths','quests','bosses','runs','epics','side','challenge','blames'}) do db[k]=math.max(0,math.floor(number(db[k]))) end
 for _,k in ipairs({'toast','water','food','breaks','lastBreakRuns','lastBreakDeaths'}) do db[k]=math.max(0,math.floor(number(db[k]))) end
 if not db.content110 then db.jokeBags={}; db.lastJoke={}; db.flaskBags={}; db.flaskLast={}; db.partyHumor=true; db.content110=true end; if not db.content111 then db.jokeBags={}; db.lastJoke={}; db.content111=true end; db.innTimers=type(db.innTimers)=='table' and db.innTimers or {}; db.innCooldown=math.max(0,number(db.innCooldown)); db.reminders=db.reminders~=false; db.flaskan=db.flaskan~=false
 for _,k in ipairs({'levelOverride','peerOverride'}) do local n=number(db[k]); db[k]=(n>=1 and n<=60) and math.floor(n) or nil end
 db.localPause=db.localPause==true
 db.playtime=math.max(0,number(db.playtime)); db.startLevel=db.startLevel or nil
 db.timers=type(db.timers)=='table' and db.timers or {}
 tavernElapsed=number(db.timers.tavern); flaskElapsed=number(db.timers.flask); flaskNext=number(db.timers.next); if flaskNext<720 then flaskNext=math.random(720,1500) end; flaskCooldown=number(db.timers.cooldown)
 db.jokeBags=db.jokeBags or {}; db.lastJoke=db.lastJoke or {}; db.flaskBags=db.flaskBags or {}; db.flaskLast=db.flaskLast or {}
 jokeBags=db.jokeBags; lastJoke=db.lastJoke; flaskBags=db.flaskBags; flaskLast=db.flaskLast
 day=math.max(1,math.min(3,math.floor(number(db.day))))
 db.challenge=math.min(#challenges,db.challenge); db.active=db.active==true
end
local function score() local s=0; for _,m in ipairs(missions) do if dayEnabled(m[2]) and db.done[m[1]] and not db.skipped[m[1]] then s=s+m[5] end end; return s end
local function actualLevel(unit) if solo then return 32 end; return math.max(0,number(UnitLevel(unit))) end
local function level() return db.levelOverride or actualLevel('player') end
local function peerLevel() return db.peerOverride or (partner and partner.level>0 and partner.level) or (peerUnit() and actualLevel(peerUnit())) or 0 end
-- Display-only titles; persistent achievement keys and thresholds never change.
local achievementTitles={
 quests={'Ink-Stained Adventurer','The Quest Log Grows','Errand Runner Supreme','Azeroth Delivery Service','No Quest Left Unturned'},
 runs={'First Dungeon, First Regret','The Door Is Behind Us','Dungeon Habit','Professional Door Kickers','Keys to the Kingdom'},
 bosses={'Bosses Have Feelings Too','Unscheduled Retirement','The Boss Problem','Raid Boss Nightmares','Legendary Pest Control'},
 levels={'Growing Pains','Talent Point Collector','The Long Road','Veteran of Bad Decisions','The Unreasonable Grind'},
 epics={'Shiny Object Syndrome','Inventory Full of Hope','The Loot Tax','Treasure Magnet','The Goblin Approves'},
 hours={'One More Quest','The Hearth Burns Late','Where Did the Evening Go?','The Innkeeper Knows Your Name','A Very Long Weekend'},
 campaignPct={'The First Footsteps','A Map Full of Trouble','Halfway to Glory','Almost Legendary','The Brotherhood Endures'},
 side={'A Curious Detour','Main Quest? What Main Quest?','Side Quest Specialist','Master of Distractions','Every Road Leads Somewhere'},
 deaths={'A Brief Visit to the Spirit Healer','Frequent Ghost Miles','The Floor Remembers','Graveyard Regular','Immortal, Eventually'}
}
local function achievementTitle(kind,index)
 local pool=achievementTitles[kind]
 return pool and pool[index] or (kind..' '..tostring(index))
end
-- Per-character counters produce LOCAL notices with that character's name.
-- Only cooperative campaign objectives are labelled as a duo; never send
-- achievement chat messages to PARTY or pretend a partner earned a solo one.
local function achievementOwner(key)
 if key=='duo' or key=='campaign' or key:match('^tier_campaignPct%d+') then return 'Drazzo & Roffel' end
 return identity('player') or 'Your character'
end
local function achievementNotice(key,name)
 return 'Achievement unlocked ['..achievementOwner(key)..']: '..name
end
local function achievementMilestone(kind,goal)
 if kind=='hours' then return tostring(goal)..'h' end
 if kind=='campaignPct' then return tostring(goal)..'%' end
 return tostring(goal)
end
local function unlock(k,name,condition)
 if condition and not db.ach[k] then
  db.ach[k]=true
  msg(achievementNotice(k,name))
  if UIErrorsFrame then UIErrorsFrame:AddMessage('Achievement ['..achievementOwner(k)..']: '..name,1,.8,.3,1) end
 end
end
local tiers={{'Quests','quests',{5,10,25,50,100}},{'Dungeons','runs',{1,3,5,10,15}},{'Bosses','bosses',{5,10,25,50,75}},{'Levels','levels',{1,3,5,10,15}},{'Rare loot','epics',{1,3,5,10,15}},{'Play hours','hours',{1,3,5,10,20}},{'Campaign %','campaignPct',{10,25,50,75,100}},{'Side quests','side',{1,3,5,8,10}},{'Deaths','deaths',{1,3,5,10,20}}}
local function tierValue(k) if k=='levels' then return math.max(0,actualLevel('player')-(db.startLevel or actualLevel('player'))) elseif k=='hours' then return math.floor(number(db.playtime)/3600) elseif k=='campaignPct' then return totalPoints()>0 and math.floor(score()/totalPoints()*100) or 0 end; return number(db[k]) end
local function achievements()
 if not active() then return end
 if not solo then for _,t in ipairs(tiers) do for i,n in ipairs(t[3]) do unlock('tier_'..t[2]..i,achievementTitle(t[2],i)..' ('..achievementMilestone(t[2],n)..')',tierValue(t[2])>=n) end end end
 unlock('floor','The Floor Inspector',number(db.deaths)>=10)
 unlock('goblin','Loot Goblin',number(db.epics)>=1)
 unlock('forty','Forty and Still Questionable',level()>=40)
 unlock('quest','Quest Log Enthusiast',number(db.quests)>=30)
 unlock('side','Detour Connoisseur',number(db.side)>=3)
 unlock('duo','Two Legends, One Brain Cell',level()>=40 and peerLevel()>=40)
 unlock('campaign','The Weekend Survivors',totalPoints()>0 and score()==totalPoints())
end
local snapshotKey, snapshotQueue, snapshotAck, snapshotSerial = nil,{},nil,0
local incoming
local lastAppliedSerial=0
local function snapshot()
 local lines={}
 for _,m in ipairs(missions) do lines[#lines+1]=table.concat({m[1],m[2],m[6],db.done[m[1]] and 1 or 0,db.skipped[m[1]] and 1 or 0,(db.route[m[1]] or (m[1]:match('^extra') and missionKind(m)=='quest')) and 1 or 0,m[3]},'|') end
 local mask=0; for i=1,3 do if not dayEnabled(i) then mask=mask+2^(i-1) end end; mask=math.floor(mask); return lines,table.concat(lines,'\n')..':'..mask,mask
end
send=function()
 if not IsInGroup() or IsInRaid() or not partyChatAllowed() then return end
 flaskSend('V119:'..VERSION)
 if not syncVersionOK and not solo then return end
 if flaskHost() then
  flaskSend('P17:'..(db.active and '1' or '0')..':'..(db.partyHumor and '1' or '0'))
  local lines,key,mask=snapshot()
  if key~=snapshotKey or (#snapshotQueue==0 and snapshotAck~=snapshotSerial) then
   snapshotKey=key; snapshotSerial=snapshotSerial+1; snapshotQueue={'B191|'..snapshotSerial..'|'..#lines..'|'..mask}
   for i,line in ipairs(lines) do snapshotQueue[#snapshotQueue+1]='R191|'..snapshotSerial..'|'..i..'|'..line end
   snapshotQueue[#snapshotQueue+1]='E191|'..snapshotSerial
  end
 else flaskSend('P17:Q') end
 flaskSend(table.concat({'1',level(),db.deaths,db.quests,db.bosses,score(),db.runs},':'))
end
local trustedClass=senderClass
local function receiveSnapshot(m,sender)
 local cl=trustedClass(sender)
 local ack=tonumber(m:match('^A191|(%d+)$')); if ack then if flaskHost() and cl=='WARRIOR' and ack==snapshotSerial then snapshotAck=ack end; return end
 if flaskHost() or cl~='PALADIN' then return end
 local id,n,mask=m:match('^B191|(%d+)|(%d+)|([0-7])$'); if not id then id,n=m:match('^B191|(%d+)|(%d+)$') end; if id then n=tonumber(n); local serial=tonumber(id); if n>=11 and n<=41 and serial>lastAppliedSerial and (not incoming or serial>=tonumber(incoming.id)) then incoming={id=id,n=n,rows={},mask=tonumber(mask) or 0,age=0} end; return end
 local rid,ix,line=m:match('^R191|(%d+)|(%d+)|(.+)$'); if rid then ix=tonumber(ix); if incoming and incoming.id==rid and ix>=1 and ix<=incoming.n then incoming.rows[ix]=line end; return end
 local eid=m:match('^E191|(%d+)$'); if not incoming or eid~=incoming.id then return end
 local route,extra,done,skipped={},{},{},{}
 for i=1,incoming.n do
  local row=incoming.rows[i]; if not row then return end
  local k,d,l,a,b,r,name=row:match('^([%w_]+)|(%d)|(%d+)|([01])|([01])|([01])|(.+)$'); d,l=tonumber(d),tonumber(l)
  if not k or not validName(name) or d<1 or d>3 or l<1 or l>60 then return end
  if i<=#baseMissions then local base=baseMissions[i]; if k~=base[1] or d~=base[2] then return end; if r=='1' then route[k]={name=name,level=l,desc=missionKind(base)=='dungeon' and 'Clear dungeon' or 'Complete quests'} end
  else if k~='extra'..(i-#baseMissions) then return end; extra[#extra+1]={name=name,day=d,level=l,kind=r=='1' and 'quest' or 'dungeon'} end
  done[k]=a=='1' or nil; skipped[k]=b=='1' or nil
 end
 db.disabledDays={}; for i=1,3 do if math.floor(incoming.mask/2^(i-1))%2==1 then db.disabledDays[i]=true end end; db.route,db.extra,db.done,db.skipped=route,extra,done,skipped; lastAppliedSerial=tonumber(eid); rebuildMissions(); achievements(); refresh(); flaskSend('A191|'..eid); incoming=nil
end
local function label(parent,x,y,size)
 local t=parent:CreateFontString(nil,'OVERLAY',size or 'GameFontNormal'); t:SetPoint('TOPLEFT',x,y); return t
end
local function button(parent,text,x,y,w,fn)
 local b=CreateFrame('Button',nil,parent,'UIPanelButtonTemplate'); b:SetSize(w,24); b:SetPoint('TOPLEFT',x,y); b:SetText(text); b:SetScript('OnClick',fn); return b
end
refresh=function()
 if not ui or not db then return end
 if ui.portraits then for i,t in ipairs(ui.portraits) do local unit=i==1 and 'player' or peerUnit(); local fallback=(i==1 and flaskHost() or i==2 and not flaskHost()) and 'Interface\\Icons\\Spell_Holy_DevotionAura' or 'Interface\\Icons\\Ability_Warrior_DefensiveStance'; t:SetTexture(fallback); if unit and type(SetPortraitTexture)=='function' then pcall(SetPortraitTexture,t,unit) end end end
 if ui.statCards then for _,a in ipairs(ui.statCards) do a[2]:SetText(tostring(tierValue(a[1]))) end end
 if ui.achCards then for i,t in ipairs(tiers) do local v=tierValue(t[2]); local n=0; for j,goal in ipairs(t[3]) do if db.ach['tier_'..t[2]..j] then n=n+1 end end; local target=t[3][n+1] or t[3][#t[3]]; local a=ui.achCards[i]; a[1]:SetMinMaxValues(0,target); a[1]:SetValue(math.min(v,target)); a[2]:SetText(v..' / '..target..'  ('..n..'/5)') end end
 if ui.dayToggles then for i,b in ipairs(ui.dayToggles) do b:SetText(({"Friday","Saturday","Sunday"})[i]..(dayEnabled(i) and " ON" or " OFF")) end end; local points=score(); if ui.progress then ui.progress:SetMinMaxValues(0,math.max(1,totalPoints())); ui.progress:SetValue(points); ui.progressText:SetText(points..' / '..totalPoints()..' campaign points'); ui.state:SetText(active() and '|cff82d69aACTIVE|r' or '|cffffbf66PAUSED|r'); if flaskHost() then ui.start:Enable() else ui.start:Disable() end; for i,b in ipairs(ui.days) do if i==day then b:Disable() else b:Enable() end end end; if ui.dayLabel then ui.dayLabel:SetText('Viewing '..({'Friday','Saturday','Sunday'})[day]..'  |  '..(dayEnabled(day) and 'Included in campaign' or 'Disabled in Settings')) end; ui.summary:SetText(('%s | L%d | %dh %02dm played'):format(identity('player') or 'Unknown',level(),math.floor(db.playtime/3600),math.floor(db.playtime/60)%60))
 ui.summary:SetTextColor(flaskHost() and .96 or .78,flaskHost() and .55 or .61,flaskHost() and .73 or .43); ui.peer:SetTextColor(flaskHost() and .78 or .96,flaskHost() and .61 or .55,flaskHost() and .43 or .73); ui.peer:SetText(partner and ('Partner: %s | L%d | %d deaths | %d quests | %d pts'):format(partner.name,peerLevel(),partner.deaths,partner.quests,partner.score) or ('%s | L%d (sync pending)'):format(peerName(),peerLevel()))
 ui.levelMode:SetText(('Levels: %s / %s'):format(db.levelOverride and 'Manual' or 'Auto',db.peerOverride and 'Manual' or 'Auto'))
 local list={}; for _,m in ipairs(missions) do if m[2]==day then list[#list+1]=m end end
 local pages=math.max(1,math.ceil(#list/3)); page=math.min(page,pages); ui.page:SetText(page..' / '..pages)
 for i,r in ipairs(rows) do local m=list[(page-1)*3+i]; r.m=m
  if m then r.icon:SetTexture(missionKind(m)=='dungeon' and 'Interface\\Icons\\INV_Misc_Key_03' or 'Interface\\Icons\\INV_Misc_Map_01'); r:SetChecked(db.done[m[1]]==true); local skipped=db.skipped[m[1]]; local low=peerLevel()>0 and math.min(level(),peerLevel()) or level(); r.text:SetTextColor(skipped and .5 or 1,skipped and .5 or (low<m[6] and .55 or .9),.75); r.text:SetText(('%s%s  [Lv %d+]  +%d\n%s'):format(skipped and '[Skipped] ' or '',m[3],m[6],m[5],m[4])); r:Show(); r.replace:Show(); r.skip:Show(); if r.card then r.card:Show() end; if r.accent then r.accent:Show() end; r.skip:SetText(skipped and 'Undo' or 'Skip'); if active() and flaskHost() and dayEnabled(m[2]) and not db.done[m[1]] then r.replace:Enable(); r.skip:Enable() else r.replace:Disable(); r.skip:Disable() end
  else r:Hide(); r.replace:Hide(); r.skip:Hide(); if r.card then r.card:Hide() end; if r.accent then r.accent:Hide() end end
 end
 ui.side:SetText(db.challenge>0 and challenges[db.challenge] or 'Roll a random side quest!')
 ui.stat:SetText(('Deaths: %d    Quests: %d    Bosses*: %d    Runs*: %d\nRare+*: %d    Side quests: %d    Healer blamed: %d'):format(db.deaths,db.quests,db.bosses,db.runs,db.epics,db.side,db.blames))
 local a={}; for _,name in ipairs({'floor','goblin','forty','quest','side','duo','campaign','toast','water','food','responsible','tankard','pub'}) do if db.ach[name] then a[#a+1]=name end end
 if ui.ach then local text={}; for _,t in ipairs(tiers) do local v=tierValue(t[2]); local n=0; for i in ipairs(t[3]) do if db.ach['tier_'..t[2]..i] then n=n+1 end end; text[#text+1]=t[1]..': '..v..'  |  '..n..'/5  |  Next: '..(t[3][n+1] or 'Done') end; ui.ach:SetText(table.concat(text,'\n\n')) end; ui.start:SetText(db.active and 'Pause all' or 'Start / Resume'); if ui.launcher then ui.launcher:GetNormalTexture():SetDesaturated(not db.active or db.localPause) end; ui.flaskToggle:SetText(db.flaskan and 'Flaskan: ON' or 'Flaskan: OFF')
 if ui.partyHumor then ui.partyHumor:SetText(not partyChatAllowed() and 'Party chat: MUTED' or (db.partyHumor and 'Chat: PARTY' or 'Chat: LOCAL')) end; ui.tavern:SetText(db.reminders==false and 'Innkeeper: OFF' or (not active() and 'Innkeeper: PAUSED' or (partyChatAllowed() and 'Innkeeper: ACTIVE' or 'Innkeeper: PRIVATE GROUP ONLY'))); ui.innLast:SetText(db.innLast or 'A warm hearth awaits every weary adventurer.'); ui.remind:SetText(db.reminders and 'Innkeeper: ON' or 'Innkeeper: OFF')
end
-- English encounter names. Exact match within instance; no guessed numeric IDs.
local function dungeonNormalize(v)
 if not safe(v) or type(v)~='string' then return nil end
 return (v:lower():gsub('’',"'"):gsub('^%s+',''):gsub('%s+$',''))
end
local finalEncounters={
 ['city of dalaran']={['shade of the archmage']='dalaran',['the shade of the archmage']='dalaran'},
 ['the drowned city']={["min'loth the serpent"]='drowned'},
 ['drowned city']={["min'loth the serpent"]='drowned'},
 ["krol'dok stronghold"]={['overlord mugg']='krol',['overseer mugg']='krol'},
 ['scarlet monastery']={['bloodmage thalnos']='graveyard',['arcanist doan']='library',['herod']='armory',['high inquisitor whitemane']='cathedral',['scarlet commander mograine and high inquisitor whitemane']='cathedral'},
 ['uldaman']={['archaedas']='uldaman'},
 ['razorfen downs']={['amnennar the coldbringer']='rfd'},
 ['razorfen kraul']={['charlga razorflank']='rfk'},
 ['gnomeregan']={['mekgineer thermaplugg']='gnomeregan'},
 ['maraudon']={['princess theradras']='maraudon'},
}
for _,wing in ipairs({'graveyard','library','armory','cathedral'}) do
 local t={}; for boss,key in pairs(finalEncounters['scarlet monastery']) do if key==wing then t[boss]=key end end
 finalEncounters['scarlet monastery: '..wing]=t
 finalEncounters['scarlet monastery - '..wing]=t
end
local function dungeonFinal(instance,boss)
 local t=finalEncounters[dungeonNormalize(instance) or '']; return t and t[dungeonNormalize(boss) or ''] or nil
end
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
local function build()
 ui=CreateFrame('Frame','BrotherhoodWindow',UIParent,'BackdropTemplate'); ui:SetSize(680,640); ui:SetScale(math.min(1,UIParent:GetHeight()/670,UIParent:GetWidth()/710)); ui:SetPoint('CENTER'); ui:SetFrameStrata('DIALOG'); ui:SetClampedToScreen(true)
 ui:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=16,insets={left=4,right=4,top=4,bottom=4}}); ui:SetBackdropColor(.025,.055,.12,.98); ui:SetBackdropBorderColor(.65,.48,.22,1)
 ui:EnableMouse(true); ui:SetMovable(true); ui:RegisterForDrag('LeftButton'); ui:SetScript('OnDragStart',ui.StartMoving); ui:SetScript('OnDragStop',function(self) self:StopMovingOrSizing(); local a,_,b,x,y=self:GetPoint(); db.position={a,b,x,y} end); if type(db.position)=='table' and type(db.position[1])=='string' and type(db.position[2])=='string' and type(db.position[3])=='number' and type(db.position[4])=='number' then ui:ClearAllPoints(); ui:SetPoint(db.position[1],UIParent,db.position[2],db.position[3],db.position[4]) end
 local function icon(parent,path,x,y,size)
  local t=parent:CreateTexture(nil,'ARTWORK'); t:SetSize(size,size); t:SetPoint('TOPLEFT',x,y); t:SetTexture(path); return t
 end
 
 local function section(y,h,title,path)
  local bg=ui:CreateTexture(nil,'BACKGROUND',nil,1); bg:SetPoint('TOPLEFT',12,y); bg:SetSize(586,h); bg:SetColorTexture(.075,.12,.20,.8)
  local line=ui:CreateTexture(nil,'BACKGROUND',nil,2); line:SetPoint('TOPLEFT',12,y); line:SetSize(586,1); line:SetColorTexture(.55,.41,.19,.85)
  icon(ui,path,20,y-5,16); label(ui,42,y-6,'GameFontNormalSmall'):SetText(title)
 end
 icon(ui,'Interface\\Icons\\INV_BannerPVP_02',20,-12,30)
 label(ui,58,-16,'GameFontNormalLarge'):SetText('MAX ÄVENTYR')
 label(ui,58,-33,'GameFontHighlightSmall'):SetText('Drazzo & Roffel  |  v'..VERSION)
 ui.state=label(ui,450,-18,'GameFontNormalLarge')
 ui.progress=CreateFrame('StatusBar',nil,ui); ui.progress:SetPoint('TOPLEFT',300,-47); ui.progress:SetSize(285,17); ui.progress:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar'); ui.progress:SetStatusBarColor(.20,.42,.72); ui.progress:SetMinMaxValues(0,2050)
 local track=ui.progress:CreateTexture(nil,'BACKGROUND'); track:SetAllPoints(); track:SetColorTexture(.10,.15,.23,1)
 ui.progressText=ui.progress:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); ui.progressText:SetPoint('CENTER')
 local root=ui; local panes={}; local function pane(name,shift) local f=CreateFrame('Frame',nil,root); f:SetSize(680,640); f:SetPoint('TOPLEFT',root,'TOPLEFT',0,shift); panes[name]=f; return f end

 
 button(ui,'X',648,-10,28,function() ui:Hide() end); table.insert(UISpecialFrames,'BrotherhoodWindow')
 ui.summary=label(ui,72,-52,'GameFontHighlightSmall'); ui.peer=label(ui,72,-104,'GameFontHighlightSmall')
 ui.portraits={}; for i=1,2 do local t=icon(ui,'Interface\\Icons\\INV_Misc_QuestionMark',20,-45-(i-1)*52,44); ui.portraits[i]=t end
 ui.progress:ClearAllPoints(); ui.progress:SetPoint('TOPLEFT',380,-60); ui.progress:SetSize(275,20)
 ui.days={}; for i,name in ipairs({'Friday','Saturday','Sunday'}) do local d=i; ui.days[i]=button(ui,name,20+(i-1)*110,-148,105,function() day=d; page=1; db.day=d; refresh() end) end
 ui.start=button(ui,'Start',365,-148,130,function() setActive(not db.active) end)
 local campaignPane=pane('Campaign',-75); local statsPane=pane('Statistics',185); local tavernPane=pane('Tavern',300); local settingsPane=pane('Settings',405); local achPane=pane('Achievements',-55)
 local picker=CreateFrame('Frame',nil,ui,'BackdropTemplate'); picker:SetSize(550,340); picker:SetPoint('CENTER'); picker:SetFrameLevel(ui:GetFrameLevel()+20); picker:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=16}); picker:SetBackdropColor(.03,.07,.14,1); picker:EnableMouse(true); picker:Hide()
 local heading=label(picker,15,-15,'GameFontNormalLarge'); local choices={}; local selected,options,offset,pickKind
 local custom=CreateFrame('EditBox',nil,picker,'InputBoxTemplate'); custom:SetSize(300,24); custom:SetPoint('TOPLEFT',20,-270); custom:SetAutoFocus(false); custom:SetMaxLetters(70)
 local lv=CreateFrame('EditBox',nil,picker,'InputBoxTemplate'); lv:SetSize(45,24); lv:SetPoint('TOPLEFT',335,-270); lv:SetAutoFocus(false); lv:SetNumeric(true); lv:SetMaxLetters(2)
 local function apply(name,lev)
  if not active() or not flaskHost() or not validName(name) or not lev or lev<1 or lev>60 then return end
  if selected then if db.done[selected[1]] then return end; local ix=tonumber(selected[1]:match('^extra(%d+)$')); if ix then db.extra[ix].name=name; db.extra[ix].level=lev else db.route[selected[1]]={name=name,level=lev,desc=missionKind(selected)=='dungeon' and 'Clear dungeon' or 'Complete quests'} end; db.skipped[selected[1]]=nil
  else if #db.extra>=30 then msg('Campaign extra limit reached.'); return end; db.extra[#db.extra+1]={name=name,level=lev,day=day,kind=pickKind}; page=99 end
  rebuildMissions(); picker:Hide(); update()
 end
 local function showChoices() for i,b in ipairs(choices) do local c=options[offset+i]; if c then b:SetText(c[1]..'  [Lv '..c[3]..'+]'); b:Show() else b:Hide() end end end
 for i=1,7 do local idx=i; choices[i]=button(picker,'',20,-40-(i-1)*29,505,function() local c=options[offset+idx]; if c then apply(c[1],c[3]) end end) end
 button(picker,'Prev',20,-245,70,function() offset=math.max(0,offset-7); showChoices() end); button(picker,'Next',100,-245,70,function() if offset+7<#options then offset=offset+7; showChoices() end end)
 button(picker,'Add custom',390,-270,135,function() apply(custom:GetText(),tonumber(lv:GetText())) end); button(picker,'Cancel',420,-305,105,function() picker:Hide() end)
 label(picker,20,-305,'GameFontHighlightSmall'):SetText('Custom: name + recommended level')
 local function openPicker(m,kindOverride) if not active() or not flaskHost() then return end; selected=m; options={}; offset=0; local kind=m and missionKind(m) or kindOverride or 'dungeon'; pickKind=kind; local low=peerLevel()>0 and math.min(level(),peerLevel()) or level(); for _,c in ipairs(catalog) do if c[2]==kind and (not m or c[1]~=m[3]) then options[#options+1]=c end end; table.sort(options,function(a,b) return math.abs(a[3]-low)<math.abs(b[3]-low) end); heading:SetText(m and 'Replace campaign step' or (kind=='quest' and 'Add zone' or 'Add dungeon')); custom:SetText(''); lv:SetText(tostring(low)); showChoices(); picker:Show() end
 -- A clear day summary and compact mission cards (three rows, existing paging).
 ui.dayLabel=label(campaignPane,20,-135,'GameFontNormalSmall')
 local cardHeader=campaignPane:CreateTexture(nil,'BACKGROUND'); cardHeader:SetPoint('TOPLEFT',18,-155); cardHeader:SetSize(637,1); cardHeader:SetColorTexture(.55,.41,.19,.8)
 for i=1,3 do
  local y=-168-(i-1)*50
  local bg=campaignPane:CreateTexture(nil,'BACKGROUND'); bg:SetPoint('TOPLEFT',18,y+5); bg:SetSize(637,46); bg:SetColorTexture(.075,.12,.20,.75)
  local accent=campaignPane:CreateTexture(nil,'BACKGROUND'); accent:SetPoint('TOPLEFT',18,y+5); accent:SetSize(2,46); accent:SetColorTexture(.55,.41,.19,.7)
  local r=CreateFrame('CheckButton',nil,campaignPane,'UICheckButtonTemplate'); r:SetSize(28,28); r:SetPoint('TOPLEFT',24,y)
  r.text=r:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); r.text:SetPoint('LEFT',r,'RIGHT',42,0)
  r.icon=icon(r,'Interface\\Icons\\INV_Misc_Map_01',32,-1,30); r.text:SetWidth(358); r.text:SetJustifyH('LEFT')
  r:SetScript('OnClick',function(self) if not active() or not flaskHost() or not dayEnabled(self.m[2]) or db.skipped[self.m[1]] then self:SetChecked(db.done[self.m[1]]==true); return end; db.done[self.m[1]]=self:GetChecked() and true or nil; update() end)
  r.replace=button(campaignPane,'Replace',480,y-2,85,function() openPicker(r.m) end)
  r.skip=button(campaignPane,'Skip',575,y-2,75,function() if active() and flaskHost() and r.m and not db.done[r.m[1]] then db.skipped[r.m[1]]=not db.skipped[r.m[1]] or nil; update() end end)
  r.card=bg; r.accent=accent; rows[i]=r
 end
 button(campaignPane,'<',20,-325,35,function() page=math.max(1,page-1); refresh() end); ui.page=label(campaignPane,65,-331,'GameFontHighlightSmall'); button(campaignPane,'>',110,-325,35,function() page=page+1; refresh() end)
 button(campaignPane,'+ Add dungeon',310,-325,165,function() openPicker(nil) end); button(campaignPane,'+ Add zone',480,-325,165,function() openPicker(nil,'quest') end)
 local sideBg=campaignPane:CreateTexture(nil,'BACKGROUND'); sideBg:SetPoint('TOPLEFT',18,-369); sideBg:SetSize(637,42); sideBg:SetColorTexture(.08,.14,.23,.7)
 ui.side=label(campaignPane,30,-381,'GameFontHighlight'); ui.side:SetWidth(600); ui.side:SetJustifyH('LEFT')
 button(campaignPane,'Roll side quest',20,-422,130,function() if not active() then return end; db.challenge=math.random(#challenges); refresh() end)
 button(campaignPane,'Complete side quest',160,-422,155,function() if not active() then return end; if db.challenge>0 then db.side=db.side+1; db.challenge=0; update() end end)
 ui.stat=label(statsPane,20,-398,'GameFontHighlight'); ui.stat:SetJustifyH('LEFT'); ui.stat:Hide(); ui.statCards={}; local specs={{'Quests','quests','INV_Misc_Book_09'},{'Dungeons','runs','INV_Misc_Key_03'},{'Bosses','bosses','Ability_Warrior_DecisiveStrike'},{'Levels','levels','Spell_Holy_MagicalSentry'},{'Rare loot','epics','INV_Chest_Chain_05'},{'Deaths','deaths','Ability_Rogue_FeignDeath'},{'Side quests','side','INV_Misc_Map_01'},{'Play hours','hours','INV_Misc_PocketWatch_01'}}; for i,a in ipairs(specs) do local x=20+((i-1)%2)*320; local y=-400-math.floor((i-1)/2)*55; local bg=statsPane:CreateTexture(nil,'BACKGROUND'); bg:SetPoint('TOPLEFT',x,y); bg:SetSize(305,48); bg:SetColorTexture(.08,.14,.23,.95); icon(statsPane,'Interface\\Icons\\'..a[3],x+7,y-7,32); label(statsPane,x+47,y-7):SetText(a[1]); ui.statCards[i]={a[2],label(statsPane,x+47,y-25,'GameFontHighlight')} end; label(statsPane,20,-675,'GameFontHighlightSmall'):SetText('Rare+ counts blue or better. Use manual counter for received loot.')
 for i,k in ipairs({'bosses','runs','epics','blames'}) do local key=k; button(statsPane,(k=='epics' and '+ Rare loot' or '+ '..k),20+(i-1)*135,-635,125,function() if not active() then return end; if key=='runs' then dungeonComplete('manual') else db[key]=db[key]+1 end; update() end) end
 -- Compact hearth panel with last words and direct, manual dialogue actions.
 local warm=tavernPane:CreateTexture(nil,'BACKGROUND'); warm:SetPoint('TOPLEFT',15,-515); warm:SetSize(650,285); warm:SetColorTexture(.19,.105,.055,.98)
 local warmLine=tavernPane:CreateTexture(nil,'BACKGROUND',nil,2); warmLine:SetPoint('TOPLEFT',25,-553); warmLine:SetSize(630,1); warmLine:SetColorTexture(.61,.43,.20,.9)
 label(tavernPane,25,-525,'GameFontNormalLarge'):SetText('Bromli Hearthbrew - Max Äventyr Tavern')
 local hearth=tavernPane:CreateTexture(nil,'ARTWORK'); hearth:SetSize(64,64); hearth:SetPoint('TOPLEFT',30,-573); hearth:SetTexture('Interface\\Icons\\INV_Misc_Beer_01')
 label(tavernPane,111,-582,'GameFontHighlight'):SetText('Veteran Innkeeper of Ironforge')
 ui.tavern=label(tavernPane,111,-610,'GameFontNormal')
 label(tavernPane,30,-657,'GameFontNormal'):SetText('Last words from the innkeeper')
 local quoteBg=tavernPane:CreateTexture(nil,'BACKGROUND',nil,2); quoteBg:SetPoint('TOPLEFT',30,-682); quoteBg:SetSize(615,92); quoteBg:SetColorTexture(.10,.075,.06,.75)
 ui.innLast=label(tavernPane,42,-698,'GameFontHighlight'); ui.innLast:SetWidth(580); ui.innLast:SetJustifyH('LEFT')
 button(tavernPane,'Ask Bromli',25,-827,170,function() innkeeper('general',false); refresh() end)
 button(tavernPane,'Taunt me, Flaskan',210,-827,190,function() flask('general',true); refresh() end)
 label(tavernPane,25,-872,'GameFontDisableSmall'):SetText('Party chat is limited to the verified Drazzo / Roffel duo.')
 label(tavernPane,25,-895,'GameFontDisableSmall'):SetText('Dialogue respects existing cooldowns and Settings options.')
 ui.dayToggles={}; for i,n in ipairs({'Friday','Saturday','Sunday'}) do local d=i; ui.dayToggles[i]=button(settingsPane,n,20+(i-1)*145,-850,135,function() if flaskHost() then db.disabledDays[d]=dayEnabled(d) or nil; update(); send() end end) end
 button(settingsPane,'Meals ON/OFF',20,-800,145,function() if flaskHost() then db.meals.enabled=not db.meals.enabled; refresh() end end)
 label(settingsPane,180,-800,'GameFontHighlightSmall'):SetText('/bh meal lunch 12:30 | /bh meal dinner 18:00')
 ui.remind=button(settingsPane,'Innkeeper',20,-765,180,function() db.reminders=not db.reminders; refresh() end)
 label(settingsPane,20,-615,'GameFontNormalLarge'):SetText('Character settings'); label(settingsPane,20,-700,'GameFontNormalSmall'):SetText('Companions and chat'); label(settingsPane,20,-635,'GameFontDisableSmall'):SetText('* Manual fallback counters. Dungeon confirmation: Drazzo only.')
 ui.levelMode=label(settingsPane,20,-651,'GameFontHighlightSmall')
 for i,k in ipairs({'levelOverride','peerOverride'}) do
  local key=k; local x=20+(i-1)*280
  local edit=CreateFrame('EditBox',nil,settingsPane,'InputBoxTemplate'); edit:SetSize(48,24); edit:SetPoint('TOPLEFT',x+70,-670); edit:SetAutoFocus(false); edit:SetNumeric(true); edit:SetMaxLetters(2)
  label(settingsPane,x,-675):SetText(i==1 and (identity('player') or 'You') or peerName())
  button(settingsPane,'Set',x+125,-670,55,function() local n=tonumber(edit:GetText()); if n and n>=1 and n<=60 then db[key]=n; edit:ClearFocus(); update() else msg('Enter a level from 1 to 60.') end end)
  button(settingsPane,'Auto',x+185,-670,65,function() db[key]=nil; edit:SetText(''); update() end)
 end
 local launcher=CreateFrame('Button','BrotherhoodLauncher',Minimap); launcher:SetSize(32,32); launcher:SetPoint('TOPRIGHT',Minimap,'TOPRIGHT',-2,-64); launcher:SetNormalTexture('Interface\\Icons\\INV_Misc_Beer_01'); launcher:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square'); ui.launcher=launcher; launcher:SetMovable(true); launcher:RegisterForDrag('LeftButton'); launcher:SetScript('OnDragStart',launcher.StartMoving); launcher:SetScript('OnDragStop',function(self) self:StopMovingOrSizing(); local x,y=self:GetCenter(); local mx,my=Minimap:GetCenter(); if x and y and mx and my then db.minimapOffset={x-mx,y-my}; self:ClearAllPoints(); self:SetPoint('CENTER',Minimap,'CENTER',x-mx,y-my) end end); if type(db.minimapOffset)=='table' and type(db.minimapOffset[1])=='number' and type(db.minimapOffset[2])=='number' then launcher:ClearAllPoints(); launcher:SetPoint('CENTER',Minimap,'CENTER',db.minimapOffset[1],db.minimapOffset[2]) end; launcher:RegisterForClicks('LeftButtonUp','RightButtonUp'); launcher:SetScript('OnClick',function(_,key) if key=='RightButton' then if flaskHost() then setActive(not db.active) else db.localPause=not db.localPause; refresh() end; return end; if ui:IsShown() then ui:Hide() else refresh(); ui:Show() end end)
 button(ui,'Sync',520,-148,85,function() send(); refresh() end)
 local diag=CreateFrame('Frame',nil,ui,'BackdropTemplate'); diag:SetSize(570,490); diag:SetPoint('CENTER'); diag:SetFrameLevel(ui:GetFrameLevel()+30); diag:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8'}); diag:SetBackdropColor(.03,.07,.14,1); diag:EnableMouse(true); diag:Hide()
 label(diag,15,-12,'GameFontNormalLarge'):SetText('Max Äventyr Diagnostics')
 local scroll=CreateFrame('ScrollFrame',nil,diag,'UIPanelScrollFrameTemplate'); scroll:SetPoint('TOPLEFT',15,-50); scroll:SetPoint('BOTTOMRIGHT',-35,45)
 local edit=CreateFrame('EditBox',nil,scroll); edit:SetMultiLine(true); edit:SetFontObject('ChatFontNormal'); edit:SetWidth(510); edit:SetAutoFocus(false); scroll:SetScrollChild(edit)
 local function report() edit:SetText(diagnostics()); edit:HighlightText(); edit:SetFocus() end
 button(diag,'Run checks / Copy',15,-455,180,report); button(diag,'Solo tests',205,-455,110,function() edit:SetText(soloTests()..'\n\n'..diagnostics()); edit:HighlightText(); edit:SetFocus() end); button(diag,'Close',430,-455,110,function() edit:ClearFocus(); diag:Hide() end)
 button(settingsPane,'Diagnostics',450,-735,135,function() diag:Show(); report() end)
 ui.flaskToggle=button(settingsPane,'Flaskan',20,-710,150,function() db.flaskan=not db.flaskan; refresh() end)
 button(settingsPane,'Taunt me, Flaskan',180,-710,170,function() flask('general',true) end)
 ui.partyHumor=button(settingsPane,db.partyHumor and "Chat: PARTY" or "Chat: LOCAL",360,-710,225,function() if flaskHost() then db.partyHumor=not db.partyHumor; refresh() else msg("Paladin controls chat mode.") end end)
 ui.ach=label(achPane,25,-160,'GameFontHighlight'); ui.ach:SetJustifyH('LEFT'); ui.ach:Hide(); ui.achCards={}; for i,t in ipairs(tiers) do local y=-160-(i-1)*42; icon(achPane,'Interface\\Icons\\'..({'INV_Misc_Book_09','INV_Misc_Key_03','Ability_Warrior_DecisiveStrike','Spell_Holy_MagicalSentry','INV_Chest_Chain_05','INV_Misc_PocketWatch_01','INV_BannerPVP_02','INV_Misc_Map_01','Ability_Rogue_FeignDeath'})[i],20,y,30); local title=label(achPane,60,y); title:SetText(t[1]); local bar=CreateFrame('StatusBar',nil,achPane); bar:SetPoint('TOPLEFT',230,y-5); bar:SetSize(245,13); bar:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar'); bar:SetStatusBarColor(.72,.54,.24); local bg=bar:CreateTexture(nil,'BACKGROUND'); bg:SetAllPoints(); bg:SetColorTexture(.12,.17,.24,1); ui.achCards[i]={bar,label(achPane,490,y-3,'GameFontHighlightSmall')} end; ui.tabButtons={}
 local function showTab(name)
  for k,f in pairs(panes) do if k==name then f:Show() else f:Hide() end end
  for k,b in pairs(ui.tabButtons) do if k==name then b:Disable() else b:Enable() end end
  picker:Hide()
 end
 for i,name in ipairs({'Campaign','Statistics','Achievements','Tavern','Settings'}) do
  local n=name; ui.tabButtons[n]=button(ui,n,20+(i-1)*130,-180,125,function() showTab(n) end)
 end
 showTab('Campaign');
 launcher:SetScript('OnEnter',function(self) GameTooltip:SetOwner(self,'ANCHOR_LEFT'); GameTooltip:AddLine('Max Äventyr'); GameTooltip:AddLine('Left click: Open / close',1,1,1); GameTooltip:AddLine('Right click: Pause / resume',1,1,1); GameTooltip:Show() end); launcher:SetScript('OnLeave',function() GameTooltip:Hide() end); ui:Hide()
 -- The first refresh() runs in buildSafely (18_Events) once construction has succeeded.
end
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
 if incoming then incoming.age=(incoming.age or 0)+elapsed; if incoming.age>75 then incoming=nil end end
 if tick>=0.5 then tick=0; guard(dungeonPopupTick); if #snapshotQueue>0 and sendReady() then local payload=snapshotQueue[1]; if flaskSend(payload) then table.remove(snapshotQueue,1) end end; if ui and ui:IsShown() then guard(refresh) end end
 if heartbeat>=15 then heartbeat=0; guard(send) end
 if not active() then return end
 db.playtime=db.playtime+elapsed
 if heartbeat==0 then guard(mealTick) end; guard(innTick,elapsed)
 if heartbeat==0 then guard(achievements) end
 flaskCooldown=math.max(0,flaskCooldown-elapsed)
 if db.flaskan and flaskHost() then
  flaskElapsed=flaskElapsed+elapsed
  -- The timer restarts even if the remark fails, so a fault cannot retry every frame.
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
 if e=='GROUP_ROSTER_UPDATE' then partner=nil; receivedHost=false; syncVersionOK=false; syncPeerVersion=nil; syncWarned=false; snapshotKey=nil; snapshotQueue={}; sendPending={}; incoming=nil; lastAppliedSerial=0; update(); if partyChatAllowed() then flaskSend('V119:'..VERSION) end; return end
 if e=='CHAT_MSG_ADDON' then
  local p,m,c,s=...; if not(safe(p) and safe(m) and safe(c) and safe(s)) or p~=PREFIX or c~='PARTY' or type(m)~='string' or type(s)~='string' or #m>240 then return end
  if not IsInGroup() or IsInRaid() then return end
  if m=='T191' then if flaskHost() and active() and trustedClass(s)=='WARRIOR' then tavernElapsed=0 end; return end
  trace('RX '..m:sub(1,24))
  local v=m:match('^V119:(%d+%.%d+%.%d+)$')
  if v then
   if senderClass(s) then
    local prev=syncVersionOK
    syncPeerVersion=v; syncVersionOK=v==VERSION
    if not syncVersionOK and not syncWarned then syncWarned=true; msg('Version mismatch: '..VERSION..' vs '..v..'. Sync paused.') end
    if syncVersionOK and not prev then send() end
   end
   return
  end
  if not syncVersionOK then return end
  if m:match('^[BRAE]191|') then receiveSnapshot(m,s); return end
  if m:sub(1,6)=='IL111:' or m:sub(1,4)=='P17:' or m:sub(1,4)=='F16:' or m:sub(1,4)=='H16:' or m:sub(1,4)=='I16:' or m:sub(1,5)=='F193:' then flaskReceive(m,s); return end
  local u=peerUnit(); if not u or not senderMatchesUnit(s,u) then return end
  local name=UnitName(u); if not safe(name) or not name then return end
  local l,d,q,b,pts,r=m:match('^1:(%d+):(%d+):(%d+):(%d+):(%d+):(%d+)$'); if not l then return end
  l,d,q,b,pts,r=tonumber(l),tonumber(d),tonumber(q),tonumber(b),tonumber(pts),tonumber(r)
  if l>100 or pts>10000 or d>100000 or q>100000 or b>100000 or r>100000 then return end
  dungeonSyncRuns(s,r); partner={name=name,level=l,deaths=d,quests=q,bosses=b,score=pts,runs=r}; achievements(); refresh(); return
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
 local cmd=(input or ''):lower():match('^%s*(.-)%s*$')
 if cmd=='help' then msg('/bh | /bh start | /bh pause | /bh sync | /bh status | /bh undo bosses/runs/epics/blames | /bh reset confirm | /bh tavern | /bh reminders | /bh joke | /bh flaskan | /bh complete | /bh meals on/off | /bh meal lunch 12:30 | /bh day 1/2/3')
 elseif cmd=='flaskan' then flask('general',true)
 elseif cmd=='joke' then innkeeper('general',false)
 elseif cmd=='tavern' then if ui then refresh(); ui:Show() else msg('Window unavailable: '..uiError) end
 elseif cmd=='reminders' then db.reminders=not db.reminders; refresh(); msg(db.reminders and 'Reminders enabled.' or 'Reminders disabled.')
 elseif cmd=='complete' then if flaskHost() then if not dungeonComplete('manual') then msg('No uncounted dungeon visit.') end end
 elseif cmd=='meals on' or cmd=='meals off' then if flaskHost() then db.meals.enabled=cmd=='meals on'; msg('Meal reminders '..(db.meals.enabled and 'enabled' or 'disabled')) end
 elseif cmd:match('^meal ') then local k,t=cmd:match('^meal (%a+) (%d%d:%d%d)$'); local n=t and parseMeal(t); if flaskHost() and n and (k=='lunch' or k=='dinner') then db.meals[k]=n; msg(k..' set to '..t) else msg('/bh meal lunch 12:30 or /bh meal dinner 18:00') end
 elseif cmd:match('^day [123]$') then if flaskHost() then local d=tonumber(cmd:sub(-1)); db.disabledDays[d]=dayEnabled(d) or nil; update(); send() end
 elseif cmd=='start'  then setActive(true)
 elseif cmd=='pause' then setActive(false)
 elseif cmd=='sync' then send()
 elseif cmd=='status' then local v,b,_,toc=GetBuildInfo(); msg(('Game %s build %s interface %s; schema %s'):format(v,b,toc,db.schema)); msg('Auto: level, death, quest; boss events when supported. Manual fallback available.'); msg('Partner: '..(partner and partner.name or 'none'))
 elseif cmd=='reset confirm' then if not flaskHost() then msg('Only the paladin can reset.'); return end; BrotherhoodDB=nil; init(); partner=nil; tavernElapsed=0; flaskElapsed=0; flaskCooldown=0; lastInn={}; page=1; snapshotKey=nil; snapshotQueue={}; update(); send(); msg('Campaign reset.')
 elseif cmd:match('^undo ') then if not active() then return end; local k=cmd:sub(6); if k=='runs' and not flaskHost() then return end; if k=='bosses' or k=='runs' or k=='epics' or k=='blames' then db[k]=math.max(0,db[k]-1); if k=='runs' then send() end; update() end
 else if not ui then msg('Window unavailable: '..uiError) elseif ui:IsShown() then ui:Hide() else refresh(); ui:Show() end end
end
