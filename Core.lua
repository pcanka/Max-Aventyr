local VERSION = '1.13.0'
-- Adventure data: the suggestion catalog, side-quest ideas and shared window state.
-- Catalog entries are {name, kind, recommended level}. They are suggestions only;
-- any zone or dungeon can be added as a custom goal.
local catalog={
 {'Arathi Highlands','quest',32},{'Stranglethorn Vale','quest',32},{'Desolace','quest',34},{'Dustwallow Marsh','quest',35},{'Badlands','quest',38},{'Swamp of Sorrows','quest',38},{'Feralas','quest',40},{'Tanaris','quest',40},
 {'City of Dalaran','dungeon',32},{'Scarlet Monastery: Graveyard','dungeon',30},{'Scarlet Monastery: Library','dungeon',33},{'Scarlet Monastery: Armory','dungeon',36},{'Scarlet Monastery: Cathedral','dungeon',38},{'Razorfen Kraul','dungeon',30},{'Razorfen Downs','dungeon',40},{'Uldaman','dungeon',40},{'The Drowned City','dungeon',35},{"Krol'dok Stronghold",'dungeon',40},{'Gnomeregan','dungeon',30},{'Maraudon','dungeon',45}}
for _,z in ipairs({{'Wetlands','quest',25},{'Ashenvale','quest',25},{'Thousand Needles','quest',30},{'The Hinterlands','quest',45},{'Searing Gorge','quest',46},{'Un\'Goro Crater','quest',50},{'Felwood','quest',50},{'Western Plaguelands','quest',53},{'Winterspring','quest',55},{'Riverglades','quest',36}}) do catalog[#catalog+1]=z end
local function validName(n) return type(n)=='string' and #n>0 and #n<=70 and not n:find('[%c|]') end
-- The first eight entries keep their original positions so saved side-quest indexes stay valid.
local challenges={'Kill an elite as a duo','Finish a dungeon without either dying','Find a rare mob','Help a stranger with a quest','Both upgrade one gear slot','Take a screenshot together','Survive a five-mob pull','Visit a dungeon new to both of you','Visit a zone you have never explored','Finish one quest chain from start to end','Kill an elite without dying','Upgrade one gear slot'}
-- Challenges that only make sense with a partner in the group.
local challengeDuo={[1]=true,[2]=true,[5]=true,[6]=true,[8]=true}
local db, ui = nil,nil
local rows, partner = {},nil
-- Goal list window state: view 1 = open goals, 2 = completed goals.
local page, view = 1, 1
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
local PREFIX='Brotherhood111'
local function safe(v) return not (issecretvalue and issecretvalue(v)) end
local function number(v) return safe(v) and type(v)=='number' and v==v and math.abs(v)<math.huge and v or 0 end
local function msg(s) print('|cffffd477Max Äventyr:|r '..s) end
-- Forward declarations, assigned in later modules.
local refresh, send, update
-- First name token, lower case: "Roffel Toffel-Forever" -> "roffel".
local function nickKey(s)
 if type(s)~='string' or not safe(s) then return nil end
 return s:lower():match('^[^%s%-]+')
end
-- Letters and digits only, for tolerant comparison of sender names.
local function collapse(s)
 if type(s)~='string' or not safe(s) then return '' end
 return (s:lower():gsub('[^%w\128-\255]',''))
end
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

-- Wording for a player on their own (singular, nobody else in the group).
flaskLines.soloGeneral={"Du går ensam. Modigt, eller bara dåligt planerat?","Ingen healer, ingen kompis, ingen plan. Klassiskt.","Jag följer efter dig av ren nyfikenhet. Hur långt går det här?","Du har samma karta som alla andra och hittar ändå ett nytt sätt att gå vilse.","Din questlogg växer snabbare än din förmåga att slutföra den.","Jag skulle råna dig, men din väska är full av saker du aldrig kommer sälja.","Någon borde berätta att mobs inte är rädda för entusiasm.","Jag har sett murlocs med bättre rutter och sämre självförtroende.","Ensam i Azeroth. Då kan åtminstone ingen skylla på healern.","Ännu en lång promenad mot en markör som flyttar sig. Mycket spännande.","Din hearthstone är på cooldown, precis som ditt omdöme.","Jag kallar det utforskning. Det är bara ett finare ord för att vara vilse.","Du kunde ha tagit genvägen. Du tog den intressanta vägen.","Har du tänkt på att repa dig innan nästa pull? Nej, förstås inte.","Ge upp"}
flaskLines.soloDeath={"Och där ligger du igen. Golvet har börjat känna igen dig.","Spirit healern hälsar. Ni börjar bli goda vänner.","Det där hade du kunnat undvika. Hade.","Jag tänkte hjälpa till, men du var så tydlig med att vilja ligga ner.","Release Spirit. Den enda knappen som aldrig sviker dig.","Ännu en rundtur på kyrkogården. Gratis, tyvärr bara för dig.","Du dog med värdighet. Tyvärr var jag den enda som såg det.","Reparationskostnaden skickar sina varma hälsningar."}
flaskLines.soloRun={"Du klarade dungeonen. Jag begär ändå en oberoende granskning.","Bossen föll. Eller så gav den bara upp av medlidande.","Fint jobbat. Nu återstår att hitta ut.","Loot i väskan, självförtroende på topp, kartan fortfarande upp och ner.","Dungeon klarad. Kvar att klara: lunch.","Jag skulle applådera, men händerna är upptagna med att dölja avundsjukan."}
flaskLines.soloLevel={"En level till. Mobsen börjar ta dig på allvar.","Siffran blev större. Frågetecknen står kvar.","Grattis. Nu kan du dö på en högre nivå.","Level up! Mitt förtroende steg inte lika snabbt.","Fler talent points, samma tveksamma beslut."}
local flaskBags, flaskLast = {}, {}
local flaskElapsed, flaskNext, flaskCooldown = 0, math.random(720,1500), 0
-- Offline test harness state; nil in the game. Shape: {me={name,class,level}, peer={name,class,level}|nil, count, raid, tx, chat}.
local solo
-- Name (first word, original case) and class of a unit. No character names are
-- built in: whoever is logged in is "me".
local function identity(unit)
 if solo then
  local u=(unit=='player' and solo.me) or (unit=='party1' and solo.peer) or nil
  if u then return u.name,u.class end
  return
 end
 if not UnitName or not UnitClass then return end
 local display=UnitName(unit); local _,cl=UnitClass(unit)
 if not safe(display) or not safe(cl) or type(display)~='string' or display=='' then return end
 return display:match('^[^%s%-]+'),cl
end
local function myName() return (identity('player')) end
-- The default duo is Drazzo (Paladin) and Roffel (Warrior, played by Max): each is the
-- other's default partner, and any other character defaults to Roffel. Another
-- partner is chosen with /bh partner <name>; /bh partner none turns duo features off.
local DEFAULT_ROFFEL={name='Roffel',owner='Max',class='WARRIOR',default=true}
local DEFAULT_DRAZZO={name='Drazzo',class='PALADIN',default=true}
local function partnerConfig()
 local p=db and db.partner
 if type(p)=='table' then
  if p.off then return nil end
  if validName(p.name) then return p end
 end
 return nickKey(myName() or '')=='roffel' and DEFAULT_DRAZZO or DEFAULT_ROFFEL
end
local function partnerName() local p=partnerConfig(); return p and p.name end
local function partnerLabel()
 local p=partnerConfig(); if not p then return nil end
 return p.owner and (p.name..' ('..p.owner..')') or p.name
end
-- The group unit that is my chosen partner, if any.
local function peerUnit()
 local p=partnerConfig(); if not p then return end
 local want=nickKey(p.name)
 for i=1,4 do
  local u='party'..i
  local n,cl=identity(u)
  if n and nickKey(n)==want and (not p.class or cl==p.class) then return u end
 end
end
-- Fail closed: duo features (party humor, shared remarks, addon messages) need
-- a party of exactly two with the chosen partner in it.
local function partyChatAllowed()
 if solo then return (solo.count or 2)==2 and not solo.raid and peerUnit()~=nil end
 local ok,allowed=pcall(function()
  if not IsInGroup or not IsInRaid or not GetNumGroupMembers then return false end
  local grouped,raid,count=IsInGroup(),IsInRaid(),GetNumGroupMembers()
  return safe(grouped) and safe(raid) and safe(count) and grouped==true and raid==false and count==2 and identity('player')~=nil and peerUnit()~=nil
 end)
 return ok and allowed==true
end
-- Who speaks for the pair so shared remarks are not doubled: the name that
-- sorts first. Alone, or without a verified duo, I speak for myself.
local function isLead()
 if not partyChatAllowed() then return true end
 return (nickKey(myName() or '') or '')<=(nickKey(partnerName() or '') or '')
end
local log={}
local function trace(t) log[#log+1]=t; if #log>80 then table.remove(log,1) end end
-- Who sent an addon message? In a verified duo the only other sender is my
-- partner, so an unfamiliar name format (realm suffix, surname, dash) never
-- breaks sync. Each distinct sender string is logged once for Diagnostics.
local seenSenders={}
local function senderRole(sender)
 if type(sender)~='string' or not safe(sender) or sender=='' then return end
 local c,me,pn=collapse(sender),collapse(myName() or ''),collapse(partnerName() or '')
 local meMatch=me~='' and c:sub(1,#me)==me
 local pnMatch=pn~='' and c:sub(1,#pn)==pn
 local role,how
 if meMatch and (not pnMatch or #me>=#pn) then role='self'
 elseif pnMatch then role='partner'
 elseif partyChatAllowed() then role,how='partner','fallback' end
 if not seenSenders[sender] and #log<80 then seenSenders[sender]=true; trace('SENDER '..sender..' = '..tostring(role)..(how and ' ('..how..')' or '')) end
 return role
end
local function fromPartner(sender) return partyChatAllowed() and senderRole(sender)=='partner' end
local syncVersionOK,syncPeerVersion,syncWarned=false,nil,false
-- Addon-message budget. The server gives each prefix a burst of 10 messages and
-- regains 1 per second; a send over budget fails with AddonMessageThrottle and
-- the message is lost (warcraft.wiki.gg: C_ChatInfo.SendAddonMessage). The
-- addon keeps the same budget: a message within it goes out at once, as before;
-- the rest wait in a short FIFO that sendPump() drains as budget returns.
-- A throttle result puts the message back at the front.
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
-- The addon counts whenever it is switched on; there is no host to wait for.
local function active() return db and db.active==true and not db.localPause end
-- Local-only display: these lines never reach another player.
local function localLine(who,line,screen)
 if solo then solo.chat[#solo.chat+1]=who..': '..line; return end
 if DEFAULT_CHAT_FRAME then
  if partyChatAllowed() then DEFAULT_CHAT_FRAME:AddMessage('[Party] ['..who..']: '..line,.67,.67,1)
  else DEFAULT_CHAT_FRAME:AddMessage('['..who..'] '..line,1,.8,.3) end
 end
 if screen and UIErrorsFrame then UIErrorsFrame:AddMessage(line,1,.8,.3,1) end
end
-- Real PARTY chat is used only in a verified two-person group with my partner,
-- and only when party chat is switched on. Never retry a possibly delivered
-- public message. Without the partner, the line is shown to me alone.
local function deliver(who,line,screen)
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
local innkeeper
local lastInn={}
local innRanges={general={720,1200},ale={2100,3300},water={2700,3600},reminder={3600,5400}}
local function innSchedule(kind) local r=innRanges[kind]; return math.random(r[1],r[2]) end
-- Names a remark may mention: me, my partner when grouped with them, and Max
-- (who plays Roffel). A line that names someone else is never shown.
local function nameSet(withPartner)
 local names={}; local me=myName(); if me then names[me]=true end
 local p=partnerConfig()
 if withPartner and p then names[p.name]=true end
 if names.Roffel then names.Max=true end
 return names
end
local namedPeople={'Drazzo','Roffel','Max'}
local function lineAllowed(line,names)
 for _,who in ipairs(namedPeople) do
  if line:find('%f[%w]'..who..'%f[%W]') and not names[who] then return false end
 end
 return true
end
local function pickJoke(kind)
 local pool=tavernLines[kind]; local names=nameSet(partyChatAllowed())
 local bag={}; for _,i in ipairs(jokeBags[kind] or {}) do if pool[i] and lineAllowed(pool[i],names) then bag[#bag+1]=i end end
 if #bag==0 then for i=1,#pool do if lineAllowed(pool[i],names) then bag[#bag+1]=i end end end
 jokeBags[kind]=bag
 local i=math.random(#bag)
 -- Avoid repeating the same opening word where alternatives remain.
 local previous=pool[lastJoke[kind] or 0]
 if previous then
  local opening=previous:match('^%S+')
  for offset=0,#bag-1 do local candidate=(i+offset-1)%#bag+1; if pool[bag[candidate]]:match('^%S+')~=opening then i=candidate; break end end
 end
 if #bag>1 and bag[i]==lastJoke[kind] then i=i%#bag+1 end
 local index=table.remove(bag,i); lastJoke[kind]=index; return pool[index]
end
-- The lead (or a player on their own) speaks. A partner's events are relayed to
-- the lead so the pair gets one voice, not two.
innkeeper=function(kind,screen,manual)
 if not active() or not tavernLines[kind] then return end
 if not manual and db.reminders==false then return end
 if not isLead() then
  if manual then localLine('Bromli Hearthbrew',pickJoke(kind),screen); return true end
  if kind=='death' or kind=='run' or kind=='level' then flaskSend('I16:R:'..kind) end
  return
 end
 if not manual and ((db.innCooldown or 0)>0 or (not solo and InCombatLockdown and InCombatLockdown())) then return end
 local line=pickJoke(kind); db.innCooldown=180; db.innLast=line; deliver('Bromli Hearthbrew',line,screen); return true
end
local function innTick(elapsed)
 if not isLead() or db.reminders==false then return end
 db.innCooldown=math.max(0,(db.innCooldown or 0)-elapsed)
 for _,kind in ipairs({'reminder','water','ale','general'}) do
  db.innTimers[kind]=(type(db.innTimers[kind])=='number' and db.innTimers[kind] or innSchedule(kind))-elapsed
  if db.innTimers[kind]<=0 then db.innTimers[kind]=innSchedule(kind); innkeeper(kind,false) end
 end
end
local function mealTick(clock)
 if not active() or not isLead() or not db.meals or not db.meals.enabled then return end
 local now=clock or (date and date('*t')); if not now then return end
 local stamp=now.year*1000+now.yday; db.mealSent=db.mealSent or {}
 for _,kind in ipairs({'lunch','dinner'}) do
  local target=db.meals[kind] or (kind=='lunch' and 750 or 1080); local delta=now.hour*60+now.min-target
  if delta>=0 and delta<15 and db.mealSent[kind]~=stamp and innkeeper(kind,false) then db.mealSent[kind]=stamp end
 end
end
local function parseMeal(s) local h,m=s:match('^(%d%d):(%d%d)$'); h,m=tonumber(h),tonumber(m); if h and m and h<24 and m<60 then return h*60+m end end
-- Flaskan, the troll rogue. Every client chooses and shows its own remarks
-- locally, so personal remarks never depend on the network. The only message
-- sent is the lead's occasional shared "Party" remark, which both players see.
-- The address of a remark: my own name for personal ones, none for shared ones.
local function flaskDisplayBody(target,line)
 if type(line)~='string' then return line end
 if target=='Party' then return line end
 if line=='Men snälla Max - Hur Svårt ska det vara?' or line=='Jag trodde mer om dig' or line=='Tro inte att det du känner nu kommer vara kvar när du kommer hem' then return line end
 -- An already addressed line must not become "Drazzo, Drazzo, ...".
 if line:sub(1,#target+1)==target..',' or line:sub(1,#target+1)==target..' ' or line:sub(1,#target+1)==target..':' then return line end
 return target..', '..line
end
local function privateLine(target,kind,n)
 local line=flaskLines[kind] and flaskLines[kind][n]
 if not line or not active() or not db.flaskan then return end
 if target=='Party' and not partyChatAllowed() then return end
 local body=flaskDisplayBody(target,line)
 if solo then solo.chat[#solo.chat+1]=target..': '..body; return end
 if DEFAULT_CHAT_FRAME then
  if target=='Party' then DEFAULT_CHAT_FRAME:AddMessage('[Party] [Flaskan]: '..body,.67,.67,1)
  else DEFAULT_CHAT_FRAME:AddMessage('[Whisper] [Flaskan]: '..body,1,.5,1) end
 end
end
-- Topic-aware, bounded shuffle: keep every authored line and its wire index intact.
-- The history belongs to this session only; no new saved or synced state.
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
-- Pick a line index from a pool. `names` lists who may be named in it, so a
-- remark aimed at Roffel is never shown to anyone else.
local function flaskPick(kind,names)
 local pool=flaskLines[kind]; if not pool or #pool==0 then return end
 names=names or nameSet(false)
 local bag={}
 for _,index in ipairs(flaskBags[kind] or {}) do if pool[index] and lineAllowed(pool[index],names) then bag[#bag+1]=index end end
 if #bag==0 then for i=1,#pool do if lineAllowed(pool[i],names) then bag[#bag+1]=i end end end
 flaskBags[kind]=bag
 if #bag==0 then return end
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
-- Which pool a personal remark comes from: class-specific ones for paladins and
-- warriors, singular "solo" wording when nobody else is in the group.
local function flaskPoolFor(kind)
 local duo=partyChatAllowed()
 if kind=='general' then
  local _,cl=identity('player')
  if cl=='PALADIN' then return 'paladin' elseif cl=='WARRIOR' then return 'warrior' end
  return duo and 'general' or 'soloGeneral'
 end
 if duo then return kind end
 return 'solo'..kind:sub(1,1):upper()..kind:sub(2)
end
-- kind: general | death | level | run. target: 'Self' (default) or 'Party'.
local function flask(kind,manual,target)
 if not active() or not db.flaskan or (not manual and flaskCooldown>0) then return end
 local me=myName() or 'You'
 if target=='Party' then
  if not partyChatAllowed() or not isLead() then return end
  local n=flaskPick('general',nameSet(true)); if not n then return end
  privateLine('Party','general',n)
  flaskSend('F193:Party:general:'..n)
 else
  local pool=flaskPoolFor(kind)
  if me=='Roffel' and kind=='death' and math.random(100)<=35 then pool='warriorDeath' end
  local n=flaskPick(pool); if not n then return end
  privateLine(me,pool,n)
 end
 flaskCooldown=90
end
-- The timed remark: mostly personal; the lead sometimes adds a shared one.
local function flaskRandom()
 local target='Self'
 if partyChatAllowed() and isLead() and math.random(100)<=30 then target='Party' end
 flask('general',false,target)
end
-- Levels, the adventure goal list, save-file normalisation and migration.
local function actualLevel(unit)
 if solo then local u=unit=='player' and solo.me or solo.peer; return u and u.level or 32 end
 return math.max(0,number(UnitLevel(unit)))
end
local function level() return db.levelOverride or actualLevel('player') end
local function peerLevel() return db.peerOverride or (partner and partner.level>0 and partner.level) or (peerUnit() and actualLevel(peerUnit())) or 0 end
-- The level new goals should suit: the lower of the pair when the partner is here.
local function groupLevel()
 local mine,theirs=level(),peerLevel()
 if partyChatAllowed() and theirs>0 then return math.min(mine,theirs) end
 return mine
end
-- ADVENTURE GOALS: an open-ended list of zones and dungeons, saved per character.
local MAX_GOALS=60
local function goalCounts() local open,done=0,0; for _,g in ipairs(db.goals) do if g.done then done=done+1 else open=open+1 end end; return open,done end
local function addGoal(name,kind,lev)
 if not validName(name) or (kind~='quest' and kind~='dungeon') or type(lev)~='number' or lev<1 or lev>60 then return false,'invalid' end
 for _,g in ipairs(db.goals) do if not g.done and g.name:lower()==name:lower() then return false,'duplicate' end end
 if #db.goals>=MAX_GOALS then
  -- Make room by dropping the oldest completed goal.
  for i,g in ipairs(db.goals) do if g.done then table.remove(db.goals,i); break end end
  if #db.goals>=MAX_GOALS then return false,'full' end
 end
 db.goalSeq=number(db.goalSeq)+1
 db.goals[#db.goals+1]={id=db.goalSeq,name=name,kind=kind,level=math.floor(lev),done=false}
 return true
end
local function setGoalDone(g,done)
 done=done and true or false
 if g.done==done then return false end
 g.done=done; g.doneAt=done and date and date('%Y-%m-%d') or nil
 db.goalsDone=math.max(0,number(db.goalsDone)+(done and 1 or -1))
 return true
end
local function removeGoal(g) for i,x in ipairs(db.goals) do if x==g then table.remove(db.goals,i); return true end end; return false end
-- View 1 lists open goals in the order added; view 2 lists completed goals, newest first.
local function goalList(v)
 local out={}
 for _,g in ipairs(db.goals) do if (v==2)==(g.done==true) then out[#out+1]=g end end
 if v==2 then local r={}; for i=#out,1,-1 do r[#r+1]=out[i] end; out=r end
 return out
end
-- Catalog entries not already on the open list, nearest to the group level first.
local function suggestGoals(kind,limit)
 local open={}; for _,g in ipairs(db.goals) do if not g.done then open[g.name:lower()]=true end end
 local low=groupLevel(); local out={}
 for _,c in ipairs(catalog) do if (not kind or c[2]==kind) and not open[c[1]:lower()] then out[#out+1]=c end end
 table.sort(out,function(a,b) local da,dbb=math.abs(a[3]-low),math.abs(b[3]-low); if da~=dbb then return da<dbb end; return a[1]<b[1] end)
 if limit then while #out>limit do table.remove(out) end end
 return out
end
-- The Friday-Sunday LAN campaign was retired in 1.13. Keep a short record of it.
local lanPoints={fri_arathi=100,fri_dalaran=250,fri_stv=150,fri_sm=200,sat_desolace=100,sat_drowned=250,sat_river=150,sat_sm=250,sun_badlands=100,sun_krol=250,sun_uld=250}
local function archiveLan()
 local done,points=0,0
 for k,v in pairs(type(db.done)=='table' and db.done or {}) do
  if v==true and not (type(db.skipped)=='table' and db.skipped[k]) then done=done+1; points=points+(lanPoints[k] or (type(k)=='string' and k:find('^extra') and 150) or 0) end
 end
 if done>0 or number(db.deaths)>0 or number(db.quests)>0 then
  db.history[#db.history+1]={title='LAN 4-6 Dec 2026',text=('%d campaign missions done, %d points'):format(done,points)}
 end
end
local function init()
 BrotherhoodDB=type(BrotherhoodDB)=='table' and BrotherhoodDB or {}
 db=BrotherhoodDB
 if db.schema and db.schema~=1 then msg('Unsupported save schema; addon disabled.'); db=nil; return end
 db.schema=1
 for _,k in ipairs({'jokeBags','lastJoke','flaskBags','flaskLast','ach','goals','history','innTimers','timers','meals','mealSent'}) do if type(db[k])~='table' then db[k]={} end end
 for i=#db.goals,1,-1 do
  local g=db.goals[i]
  if type(g)~='table' or not validName(g.name) or (g.kind~='quest' and g.kind~='dungeon') or type(g.level)~='number' or g.level<1 or g.level>60 then table.remove(db.goals,i) else g.done=g.done==true end
 end
 for i=#db.history,1,-1 do local h=db.history[i]; if type(h)~='table' or not validName(h.title) or type(h.text)~='string' then table.remove(db.history,i) end end
 -- Partner: nil means the default duo (Roffel / Max). Only the name is kept.
 local p=db.partner
 if type(p)=='table' and p.off then db.partner={off=true}
 elseif type(p)=='table' and validName(p.name) then db.partner={name=p.name}
 else db.partner=nil end
 for _,k in ipairs({'deaths','quests','bosses','runs','epics','side','challenge','blames','goalsDone','goalSeq'}) do db[k]=math.max(0,math.floor(number(db[k]))) end
 for _,k in ipairs({'toast','water','food','breaks','lastBreakRuns','lastBreakDeaths'}) do db[k]=math.max(0,math.floor(number(db[k]))) end
 if not db.v113 then
  -- First start of 1.13: archive the LAN campaign and switch to everyday play.
  archiveLan(); db.active=true; db.localPause=false; db.v113=true
 end
 if not db.content110 then db.jokeBags={}; db.lastJoke={}; db.flaskBags={}; db.flaskLast={}; db.partyHumor=true; db.content110=true end
 if not db.content113 then db.flaskBags={}; db.flaskLast={}; db.content113=true end
 db.innCooldown=math.max(0,number(db.innCooldown)); db.reminders=db.reminders~=false; db.flaskan=db.flaskan~=false
 for _,k in ipairs({'levelOverride','peerOverride'}) do local n=number(db[k]); db[k]=(n>=1 and n<=60) and math.floor(n) or nil end
 db.localPause=db.localPause==true
 db.playtime=math.max(0,number(db.playtime)); db.startLevel=db.startLevel or nil
 tavernElapsed=number(db.timers.tavern); flaskElapsed=number(db.timers.flask); flaskNext=number(db.timers.next); if flaskNext<720 then flaskNext=math.random(720,1500) end; flaskCooldown=number(db.timers.cooldown)
 jokeBags=db.jokeBags; lastJoke=db.lastJoke; flaskBags=db.flaskBags; flaskLast=db.flaskLast
 view=1; page=1
 db.challenge=math.min(#challenges,db.challenge); db.active=db.active==true
end
-- Display-only titles; persistent achievement keys and thresholds never change.
local achievementTitles={
 quests={'Ink-Stained Adventurer','The Quest Log Grows','Errand Runner Supreme','Azeroth Delivery Service','No Quest Left Unturned'},
 runs={'First Dungeon, First Regret','The Door Is Behind Us','Dungeon Habit','Professional Door Kickers','Keys to the Kingdom'},
 bosses={'Bosses Have Feelings Too','Unscheduled Retirement','The Boss Problem','Raid Boss Nightmares','Legendary Pest Control'},
 levels={'Growing Pains','Talent Point Collector','The Long Road','Veteran of Bad Decisions','The Unreasonable Grind'},
 epics={'Shiny Object Syndrome','Inventory Full of Hope','The Loot Tax','Treasure Magnet','The Goblin Approves'},
 hours={'One More Quest','The Hearth Burns Late','Where Did the Evening Go?','The Innkeeper Knows Your Name','A Very Long Weekend'},
 goalsDone={'First Goal Reached','Goal Getter','The List Gets Shorter','Adventure Planner','Always Another Horizon'},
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
 if key=='duo' then return (myName() or 'You')..' & '..(partnerName() or 'partner') end
 return myName() or 'Your character'
end
local function achievementNotice(key,name)
 return 'Achievement unlocked ['..achievementOwner(key)..']: '..name
end
local function achievementMilestone(kind,goal)
 if kind=='hours' then return tostring(goal)..'h' end
  return tostring(goal)
end
local function unlock(k,name,condition)
 if condition and not db.ach[k] then
  db.ach[k]=true
  msg(achievementNotice(k,name))
  if UIErrorsFrame then UIErrorsFrame:AddMessage('Achievement ['..achievementOwner(k)..']: '..name,1,.8,.3,1) end
 end
end
local tiers={{'Quests','quests',{5,10,25,50,100}},{'Dungeons','runs',{1,3,5,10,15}},{'Bosses','bosses',{5,10,25,50,75}},{'Levels','levels',{1,3,5,10,15}},{'Rare loot','epics',{1,3,5,10,15}},{'Play hours','hours',{1,3,5,10,20}},{'Goals','goalsDone',{1,3,5,10,25}},{'Side quests','side',{1,3,5,8,10}},{'Deaths','deaths',{1,3,5,10,20}}}
local function tierValue(k) if k=='levels' then return math.max(0,actualLevel('player')-(db.startLevel or actualLevel('player'))) elseif k=='hours' then return math.floor(number(db.playtime)/3600) end; return number(db[k]) end
local function achievements()
 if not active() then return end
 if not solo then for _,t in ipairs(tiers) do for i,n in ipairs(t[3]) do unlock('tier_'..t[2]..i,achievementTitle(t[2],i)..' ('..achievementMilestone(t[2],n)..')',tierValue(t[2])>=n) end end end
 unlock('floor','The Floor Inspector',number(db.deaths)>=10)
 unlock('goblin','Loot Goblin',number(db.epics)>=1)
 unlock('forty','Forty and Still Questionable',level()>=40)
 unlock('quest','Quest Log Enthusiast',number(db.quests)>=30)
 unlock('side','Detour Connoisseur',number(db.side)>=3)
 unlock('duo','Two Legends, One Brain Cell',level()>=40 and peerLevel()>=40)
end
-- Partner exchange. Everything here is optional extra: counting, remarks and the
-- goal list all work without it. Only my chosen partner, alone with me in a
-- party of two, is ever listened to.
send=function()
 if not partyChatAllowed() then return end
 flaskSend('V119:'..VERSION)
 if not syncVersionOK and not solo then return end
 flaskSend(table.concat({'1',level(),db.deaths,db.quests,db.bosses,db.goalsDone,db.runs},':'))
end
update=function() achievements(); refresh() end
local function setActive(value)
 local first=value and not db.startLevel
 db.active=value and true or false
 if value then db.localPause=false; db.startLevel=db.startLevel or level(); if first then innkeeper('welcome',false) end end
 update()
end
local function knownLine(pools,line) for _,pool in pairs(pools) do for _,text in ipairs(pool) do if text==line then return true end end end; return false end
-- Handle one addon message from the group. `sender` is checked before anything else.
local function receiveAddon(m,sender)
 if not fromPartner(sender) then return end
 local v=m:match('^V119:(%d+%.%d+%.%d+)$')
 if v then
  local prev=syncVersionOK
  syncPeerVersion=v; syncVersionOK=v==VERSION
  if not syncVersionOK and not syncWarned then syncWarned=true; msg('Version mismatch: '..VERSION..' vs '..v..'. Duo features paused.') end
  if syncVersionOK and not prev then send() end
  return
 end
 if not syncVersionOK then return end
 -- The lead's shared remark, shown on both screens.
 local kind,n=m:match('^F193:Party:(%a+):(%d+)$')
 if kind then if not isLead() and kind=='general' then privateLine('Party',kind,tonumber(n)) end; return end
 -- The lead's innkeeper line, delivered locally because party chat is off.
 local who,screen,line=m:match('^H16:([%a ]+):([01]):(.+)$')
 if who then
  if not isLead() and (who=='Innkeeper' or who=='Bromli Hearthbrew') and knownLine(tavernLines,line) then db.innLast=line; localLine(who,line,screen=='1') end
  return
 end
 local latest=m:match('^IL111:(.+)$')
 if latest then if not isLead() and knownLine(tavernLines,latest) then db.innLast=latest end; return end
 -- The partner's death, dungeon or level-up, for the lead's innkeeper to comment on.
 local ik=m:match('^I16:R:(%a+)$')
 if ik then if isLead() and active() and (ik=='death' or ik=='run' or ik=='level') then innkeeper(ik,false) end; return end
 local l,d,q,b,goals,r=m:match('^1:(%d+):(%d+):(%d+):(%d+):(%d+):(%d+)$')
 if not l then return end
 l,d,q,b,goals,r=tonumber(l),tonumber(d),tonumber(q),tonumber(b),tonumber(goals),tonumber(r)
 if l>100 or goals>10000 or d>100000 or q>100000 or b>100000 or r>100000 then return end
 local u=peerUnit(); local name=u and identity(u) or partnerName()
 partner={name=name,level=l,deaths=d,quests=q,bosses=b,goals=goals,runs=r}; achievements(); refresh()
end
-- /bh partner <name> | max | none. Only the first name matters; the match ignores case and surnames.
local function setPartner(text)
 text=(text or ''):match('^%s*(.-)%s*$'); local k=text:lower()
 if k=='' then msg('Partner: '..(partnerLabel() or 'none (solo mode)')..'. Use /bh partner <name>, /bh partner max or /bh partner none.'); return end
 if k=='max' or k=='roffel' then db.partner=nil
 elseif k=='none' or k=='solo' or k=='off' then db.partner={off=true}
 else
  local name=text:match('^[^%s%-|]+')
  if not name or #name>24 or not validName(name) then msg('Enter a single character name, for example /bh partner Bob'); return end
  db.partner={name=name:sub(1,1):upper()..name:sub(2)}
 end
 partner=nil; syncVersionOK=false; syncPeerVersion=nil; syncWarned=false; sendPending={}
 msg('Partner: '..(partnerLabel() or 'none (solo mode)'))
 if partyChatAllowed() then flaskSend('V119:'..VERSION) end
 update()
end
local function label(parent,x,y,size)
 local t=parent:CreateFontString(nil,'OVERLAY',size or 'GameFontNormal'); t:SetPoint('TOPLEFT',x,y); return t
end
local function button(parent,text,x,y,w,fn)
 local b=CreateFrame('Button',nil,parent,'UIPanelButtonTemplate'); b:SetSize(w,24); b:SetPoint('TOPLEFT',x,y); b:SetText(text); b:SetScript('OnClick',fn); return b
end
local classIcons={PALADIN='Spell_Holy_DevotionAura',WARRIOR='Ability_Warrior_DefensiveStance',MAGE='Spell_Frost_FrostBolt02',ROGUE='Ability_Stealth',PRIEST='Spell_Holy_PowerWordShield',WARLOCK='Spell_Shadow_ShadowBolt',HUNTER='Ability_Hunter_SniperShot',DRUID='Ability_Druid_Maul',SHAMAN='Spell_Nature_BloodLust'}
local function classIcon(cl) return 'Interface\\Icons\\'..(classIcons[cl] or 'INV_Misc_QuestionMark') end
refresh=function()
 if not ui or not db then return end
 local me,myClass=identity('player'); local peer=peerUnit(); local peerNick,peerClass=identity(peer or 'party1')
 if ui.portraits then for i,t in ipairs(ui.portraits) do local unit=i==1 and 'player' or peer; t:SetTexture(classIcon(i==1 and myClass or peerClass)); if unit and type(SetPortraitTexture)=='function' then pcall(SetPortraitTexture,t,unit) end; if i==2 then if peer then t:Show() else t:Hide() end end end end
 if ui.statCards then for _,a in ipairs(ui.statCards) do a[2]:SetText(tostring(tierValue(a[1]))) end end
 if ui.achCards then for i,t in ipairs(tiers) do local v=tierValue(t[2]); local n=0; for j,goal in ipairs(t[3]) do if db.ach['tier_'..t[2]..j] then n=n+1 end end; local target=t[3][n+1] or t[3][#t[3]]; local a=ui.achCards[i]; a[1]:SetMinMaxValues(0,target); a[1]:SetValue(math.min(v,target)); a[2]:SetText(v..' / '..target..'  ('..n..'/5)') end end
 local open,done=goalCounts()
 if ui.progress then
  ui.progress:SetMinMaxValues(0,math.max(1,open+done)); ui.progress:SetValue(done)
  ui.progressText:SetText(done..' of '..(open+done)..' goals done')
  ui.state:SetText(active() and '|cff82d69aACTIVE|r' or '|cffffbf66PAUSED|r')
  for i,b in ipairs(ui.days) do if i==view then b:Disable() else b:Enable() end end
 end
 if ui.subtitle then ui.subtitle:SetText((me or 'You')..(partyChatAllowed() and (' & '..(partnerName() or '')) or ' (solo)')..'  |  v'..VERSION) end
 if ui.dayLabel then ui.dayLabel:SetText(view==1 and 'Open goals' or 'Completed goals') end
 ui.summary:SetText(('%s | L%d | %dh %02dm played'):format(me or 'Unknown',level(),math.floor(db.playtime/3600),math.floor(db.playtime/60)%60))
 ui.summary:SetTextColor(.96,.55,.73); ui.peer:SetTextColor(.78,.61,.43)
 local p=partnerConfig()
 if not p then ui.peer:SetText('Partner: none (solo mode)')
 elseif partner then ui.peer:SetText(('Partner: %s | L%d | %d deaths | %d quests | %d goals'):format(partner.name,peerLevel(),partner.deaths,partner.quests,partner.goals))
 elseif peer then ui.peer:SetText(('%s | L%d (waiting for their addon)'):format(partnerName(),peerLevel()))
 else ui.peer:SetText(('Partner: %s (not in group)'):format(partnerLabel())) end
 ui.levelMode:SetText(('Levels: %s / %s'):format(db.levelOverride and 'Manual' or 'Auto',db.peerOverride and 'Manual' or 'Auto'))
 if ui.partnerText then ui.partnerText:SetText('Partner: '..(partnerLabel() or 'none')) end
 local list=goalList(view)
 local pages=math.max(1,math.ceil(#list/3)); page=math.min(page,pages); ui.page:SetText(page..' / '..pages)
 for i,r in ipairs(rows) do local g=list[(page-1)*3+i]; r.g=g
  if g then
   r.icon:SetTexture(g.kind=='dungeon' and 'Interface\\Icons\\INV_Misc_Key_03' or 'Interface\\Icons\\INV_Misc_Map_01'); r:SetChecked(g.done==true)
   local low=groupLevel(); r.text:SetTextColor(g.done and .55 or 1,g.done and .75 or (low<g.level and .55 or .9),g.done and .55 or .75)
   r.text:SetText(('%s  [Lv %d+]\n%s%s'):format(g.name,g.level,g.kind=='dungeon' and 'Clear dungeon' or 'Complete quests',g.doneAt and ('  -  done '..g.doneAt) or ''))
   r:Show(); r.replace:Show(); if r.card then r.card:Show() end; if r.accent then r.accent:Show() end
  else r:Hide(); r.replace:Hide(); if r.card then r.card:Hide() end; if r.accent then r.accent:Hide() end end
 end
 if ui.emptyText then ui.emptyText:SetText(#list==0 and (view==1 and 'No open goals. Add a zone or dungeon below.' or 'No completed goals yet.') or '') end
 local pool=db.challenge>0 and challenges[db.challenge]
 ui.side:SetText(pool or 'Roll a random side quest!')
 if ui.history then local h=db.history[#db.history]; ui.history:SetText(h and (h.title..': '..h.text) or '') end
 if ui.ach then local text={}; for _,t in ipairs(tiers) do local v=tierValue(t[2]); local n=0; for i in ipairs(t[3]) do if db.ach['tier_'..t[2]..i] then n=n+1 end end; text[#text+1]=t[1]..': '..v..'  |  '..n..'/5  |  Next: '..(t[3][n+1] or 'Done') end; ui.ach:SetText(table.concat(text,'\n\n')) end
 ui.start:SetText(db.active and 'Pause' or 'Resume'); if ui.launcher then ui.launcher:GetNormalTexture():SetDesaturated(not db.active or db.localPause) end; ui.flaskToggle:SetText(db.flaskan and 'Flaskan: ON' or 'Flaskan: OFF')
 if ui.partyHumor then ui.partyHumor:SetText(not partyChatAllowed() and 'Party chat: MUTED' or (db.partyHumor and 'Chat: PARTY' or 'Chat: LOCAL')) end
 ui.tavern:SetText(db.reminders==false and 'Innkeeper: OFF' or (not active() and 'Innkeeper: PAUSED' or (partyChatAllowed() and 'Innkeeper: ACTIVE (duo)' or 'Innkeeper: ACTIVE (solo)'))); ui.innLast:SetText(db.innLast or 'A warm hearth awaits every weary adventurer.'); ui.remind:SetText(db.reminders and 'Innkeeper: ON' or 'Innkeeper: OFF')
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
 ui.subtitle=label(ui,58,-33,'GameFontHighlightSmall')
 ui.state=label(ui,450,-18,'GameFontNormalLarge')
 ui.progress=CreateFrame('StatusBar',nil,ui); ui.progress:SetPoint('TOPLEFT',300,-47); ui.progress:SetSize(285,17); ui.progress:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar'); ui.progress:SetStatusBarColor(.20,.42,.72); ui.progress:SetMinMaxValues(0,2050)
 local track=ui.progress:CreateTexture(nil,'BACKGROUND'); track:SetAllPoints(); track:SetColorTexture(.10,.15,.23,1)
 ui.progressText=ui.progress:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); ui.progressText:SetPoint('CENTER')
 local root=ui; local panes={}; local function pane(name,shift) local f=CreateFrame('Frame',nil,root); f:SetSize(680,640); f:SetPoint('TOPLEFT',root,'TOPLEFT',0,shift); panes[name]=f; return f end

 
 button(ui,'X',648,-10,28,function() ui:Hide() end); table.insert(UISpecialFrames,'BrotherhoodWindow')
 ui.summary=label(ui,72,-52,'GameFontHighlightSmall'); ui.peer=label(ui,72,-104,'GameFontHighlightSmall')
 ui.portraits={}; for i=1,2 do local t=icon(ui,'Interface\\Icons\\INV_Misc_QuestionMark',20,-45-(i-1)*52,44); ui.portraits[i]=t end
 ui.progress:ClearAllPoints(); ui.progress:SetPoint('TOPLEFT',380,-60); ui.progress:SetSize(275,20)
 ui.days={}; for i,name in ipairs({'Open goals','Completed'}) do local v=i; ui.days[i]=button(ui,name,20+(i-1)*125,-148,120,function() view=v; page=1; refresh() end) end
 ui.start=button(ui,'Pause',365,-148,130,function() setActive(not db.active) end)
 local campaignPane=pane('Adventure',-75); local statsPane=pane('Statistics',185); local tavernPane=pane('Tavern',300); local settingsPane=pane('Settings',405); local achPane=pane('Achievements',-55)
 local picker=CreateFrame('Frame',nil,ui,'BackdropTemplate'); picker:SetSize(550,340); picker:SetPoint('CENTER'); picker:SetFrameLevel(ui:GetFrameLevel()+20); picker:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=16}); picker:SetBackdropColor(.03,.07,.14,1); picker:EnableMouse(true); picker:Hide()
 local heading=label(picker,15,-15,'GameFontNormalLarge'); local choices={}; local options,offset,pickKind
 local custom=CreateFrame('EditBox',nil,picker,'InputBoxTemplate'); custom:SetSize(300,24); custom:SetPoint('TOPLEFT',20,-270); custom:SetAutoFocus(false); custom:SetMaxLetters(70)
 local lv=CreateFrame('EditBox',nil,picker,'InputBoxTemplate'); lv:SetSize(45,24); lv:SetPoint('TOPLEFT',335,-270); lv:SetAutoFocus(false); lv:SetNumeric(true); lv:SetMaxLetters(2)
 local function apply(name,lev)
  local ok,why=addGoal(name,pickKind,lev)
  if not ok then msg(why=='duplicate' and 'That goal is already on your list.' or (why=='full' and 'The goal list is full.' or 'Enter a name and a level from 1 to 60.')); return end
  view=1; page=99; picker:Hide(); update()
 end
 local function showChoices() for i,b in ipairs(choices) do local c=options[offset+i]; if c then b:SetText(c[1]..'  [Lv '..c[3]..'+]'); b:Show() else b:Hide() end end end
 for i=1,7 do local idx=i; choices[i]=button(picker,'',20,-40-(i-1)*29,505,function() local c=options[offset+idx]; if c then apply(c[1],c[3]) end end) end
 button(picker,'Prev',20,-245,70,function() offset=math.max(0,offset-7); showChoices() end); button(picker,'Next',100,-245,70,function() if offset+7<#options then offset=offset+7; showChoices() end end)
 button(picker,'Add custom',390,-270,135,function() apply(custom:GetText(),tonumber(lv:GetText())) end); button(picker,'Cancel',420,-305,105,function() picker:Hide() end)
 label(picker,20,-305,'GameFontHighlightSmall'):SetText('Custom: name + recommended level')
 local function openPicker(kind) pickKind=kind or 'dungeon'; options=suggestGoals(pickKind); offset=0; heading:SetText(pickKind=='quest' and 'Add zone' or 'Add dungeon'); custom:SetText(''); lv:SetText(tostring(groupLevel())); showChoices(); picker:Show() end
 -- Compact goal cards (three rows, paged).
 ui.dayLabel=label(campaignPane,20,-135,'GameFontNormalSmall')
 local cardHeader=campaignPane:CreateTexture(nil,'BACKGROUND'); cardHeader:SetPoint('TOPLEFT',18,-155); cardHeader:SetSize(637,1); cardHeader:SetColorTexture(.55,.41,.19,.8)
 for i=1,3 do
  local y=-168-(i-1)*50
  local bg=campaignPane:CreateTexture(nil,'BACKGROUND'); bg:SetPoint('TOPLEFT',18,y+5); bg:SetSize(637,46); bg:SetColorTexture(.075,.12,.20,.75)
  local accent=campaignPane:CreateTexture(nil,'BACKGROUND'); accent:SetPoint('TOPLEFT',18,y+5); accent:SetSize(2,46); accent:SetColorTexture(.55,.41,.19,.7)
  local r=CreateFrame('CheckButton',nil,campaignPane,'UICheckButtonTemplate'); r:SetSize(28,28); r:SetPoint('TOPLEFT',24,y)
  r.text=r:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); r.text:SetPoint('LEFT',r,'RIGHT',42,0)
  r.icon=icon(r,'Interface\\Icons\\INV_Misc_Map_01',32,-1,30); r.text:SetWidth(358); r.text:SetJustifyH('LEFT')
  r:SetScript('OnClick',function(self) local g=self.g; if not g then return end; setGoalDone(g,self:GetChecked()); update() end)
  r.replace=button(campaignPane,'Remove',560,y-2,90,function() if r.g then removeGoal(r.g); update() end end)
  r.card=bg; r.accent=accent; rows[i]=r
 end
 button(campaignPane,'<',20,-325,35,function() page=math.max(1,page-1); refresh() end); ui.page=label(campaignPane,65,-331,'GameFontHighlightSmall'); ui.emptyText=label(campaignPane,30,-200,'GameFontDisableSmall'); button(campaignPane,'>',110,-325,35,function() page=page+1; refresh() end)
 button(campaignPane,'+ Add dungeon',310,-325,165,function() openPicker('dungeon') end); button(campaignPane,'+ Add zone',480,-325,165,function() openPicker('quest') end)
 local sideBg=campaignPane:CreateTexture(nil,'BACKGROUND'); sideBg:SetPoint('TOPLEFT',18,-369); sideBg:SetSize(637,42); sideBg:SetColorTexture(.08,.14,.23,.7)
 ui.side=label(campaignPane,30,-381,'GameFontHighlight'); ui.side:SetWidth(600); ui.side:SetJustifyH('LEFT')
 button(campaignPane,'Roll side quest',20,-422,130,function() if not active() then return end; local pick; repeat pick=math.random(#challenges) until partyChatAllowed() or not challengeDuo[pick]; db.challenge=pick; refresh() end)
 button(campaignPane,'Complete side quest',160,-422,155,function() if not active() then return end; if db.challenge>0 then db.side=db.side+1; db.challenge=0; update() end end)
 ui.stat=label(statsPane,20,-398,'GameFontHighlight'); ui.stat:SetJustifyH('LEFT'); ui.stat:Hide(); ui.statCards={}; local specs={{'Quests','quests','INV_Misc_Book_09'},{'Dungeons','runs','INV_Misc_Key_03'},{'Bosses','bosses','Ability_Warrior_DecisiveStrike'},{'Levels','levels','Spell_Holy_MagicalSentry'},{'Rare loot','epics','INV_Chest_Chain_05'},{'Deaths','deaths','Ability_Rogue_FeignDeath'},{'Side quests','side','INV_Misc_Map_01'},{'Play hours','hours','INV_Misc_PocketWatch_01'}}; for i,a in ipairs(specs) do local x=20+((i-1)%2)*320; local y=-400-math.floor((i-1)/2)*55; local bg=statsPane:CreateTexture(nil,'BACKGROUND'); bg:SetPoint('TOPLEFT',x,y); bg:SetSize(305,48); bg:SetColorTexture(.08,.14,.23,.95); icon(statsPane,'Interface\\Icons\\'..a[3],x+7,y-7,32); label(statsPane,x+47,y-7):SetText(a[1]); ui.statCards[i]={a[2],label(statsPane,x+47,y-25,'GameFontHighlight')} end; label(statsPane,20,-675,'GameFontHighlightSmall'):SetText('Rare+ counts blue or better. Use manual counter for received loot.'); ui.history=label(statsPane,20,-700,'GameFontDisableSmall')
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
 button(tavernPane,'Ask Bromli',25,-827,170,function() innkeeper('general',false,true); refresh() end)
 button(tavernPane,'Taunt me, Flaskan',210,-827,190,function() flask('general',true); refresh() end)
 label(tavernPane,25,-872,'GameFontDisableSmall'):SetText('Party chat is only used in a two-player group with your chosen partner.')
 label(tavernPane,25,-895,'GameFontDisableSmall'):SetText('Dialogue respects existing cooldowns and Settings options.')
 ui.partnerText=label(settingsPane,20,-832,'GameFontHighlightSmall')
 local partnerEdit=CreateFrame('EditBox',nil,settingsPane,'InputBoxTemplate'); partnerEdit:SetSize(130,24); partnerEdit:SetPoint('TOPLEFT',20,-852); partnerEdit:SetAutoFocus(false); partnerEdit:SetMaxLetters(24)
 button(settingsPane,'Set partner',160,-850,110,function() setPartner(partnerEdit:GetText()); partnerEdit:SetText(''); partnerEdit:ClearFocus() end)
 button(settingsPane,'Max (default)',275,-850,125,function() setPartner('max') end)
 button(settingsPane,'No partner',405,-850,115,function() setPartner('none') end)
 button(settingsPane,'Meals ON/OFF',20,-800,145,function() if isLead() then db.meals.enabled=not db.meals.enabled; refresh() else msg('Only the lead player controls meal reminders.') end end)
 label(settingsPane,180,-800,'GameFontHighlightSmall'):SetText('/bh meal lunch 12:30 | /bh meal dinner 18:00')
 ui.remind=button(settingsPane,'Innkeeper',20,-765,180,function() db.reminders=not db.reminders; refresh() end)
 label(settingsPane,20,-615,'GameFontNormalLarge'):SetText('Character settings'); label(settingsPane,20,-700,'GameFontNormalSmall'):SetText('Companions and chat'); label(settingsPane,20,-635,'GameFontDisableSmall'):SetText('* Manual fallback counters.')
 ui.levelMode=label(settingsPane,20,-651,'GameFontHighlightSmall')
 for i,k in ipairs({'levelOverride','peerOverride'}) do
  local key=k; local x=20+(i-1)*280
  local edit=CreateFrame('EditBox',nil,settingsPane,'InputBoxTemplate'); edit:SetSize(48,24); edit:SetPoint('TOPLEFT',x+70,-670); edit:SetAutoFocus(false); edit:SetNumeric(true); edit:SetMaxLetters(2)
  label(settingsPane,x,-675):SetText(i==1 and (identity('player') or 'You') or (partnerName() or 'Partner'))
  button(settingsPane,'Set',x+125,-670,55,function() local n=tonumber(edit:GetText()); if n and n>=1 and n<=60 then db[key]=n; edit:ClearFocus(); update() else msg('Enter a level from 1 to 60.') end end)
  button(settingsPane,'Auto',x+185,-670,65,function() db[key]=nil; edit:SetText(''); update() end)
 end
 local launcher=CreateFrame('Button','BrotherhoodLauncher',Minimap); launcher:SetSize(32,32); launcher:SetPoint('TOPRIGHT',Minimap,'TOPRIGHT',-2,-64); launcher:SetNormalTexture('Interface\\Icons\\INV_Misc_Beer_01'); launcher:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square'); ui.launcher=launcher; launcher:SetMovable(true); launcher:RegisterForDrag('LeftButton'); launcher:SetScript('OnDragStart',launcher.StartMoving); launcher:SetScript('OnDragStop',function(self) self:StopMovingOrSizing(); local x,y=self:GetCenter(); local mx,my=Minimap:GetCenter(); if x and y and mx and my then db.minimapOffset={x-mx,y-my}; self:ClearAllPoints(); self:SetPoint('CENTER',Minimap,'CENTER',x-mx,y-my) end end); if type(db.minimapOffset)=='table' and type(db.minimapOffset[1])=='number' and type(db.minimapOffset[2])=='number' then launcher:ClearAllPoints(); launcher:SetPoint('CENTER',Minimap,'CENTER',db.minimapOffset[1],db.minimapOffset[2]) end; launcher:RegisterForClicks('LeftButtonUp','RightButtonUp'); launcher:SetScript('OnClick',function(_,key) if key=='RightButton' then setActive(not db.active); return end; if ui:IsShown() then ui:Hide() else refresh(); ui:Show() end end)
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
 ui.partyHumor=button(settingsPane,db.partyHumor and "Chat: PARTY" or "Chat: LOCAL",360,-710,225,function() if isLead() then db.partyHumor=not db.partyHumor; refresh() else msg("Only the lead player (first name alphabetically) controls chat mode.") end end)
 ui.ach=label(achPane,25,-160,'GameFontHighlight'); ui.ach:SetJustifyH('LEFT'); ui.ach:Hide(); ui.achCards={}; for i,t in ipairs(tiers) do local y=-160-(i-1)*42; icon(achPane,'Interface\\Icons\\'..({'INV_Misc_Book_09','INV_Misc_Key_03','Ability_Warrior_DecisiveStrike','Spell_Holy_MagicalSentry','INV_Chest_Chain_05','INV_Misc_PocketWatch_01','INV_BannerPVP_02','INV_Misc_Map_01','Ability_Rogue_FeignDeath'})[i],20,y,30); local title=label(achPane,60,y); title:SetText(t[1]); local bar=CreateFrame('StatusBar',nil,achPane); bar:SetPoint('TOPLEFT',230,y-5); bar:SetSize(245,13); bar:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar'); bar:SetStatusBarColor(.72,.54,.24); local bg=bar:CreateTexture(nil,'BACKGROUND'); bg:SetAllPoints(); bg:SetColorTexture(.12,.17,.24,1); ui.achCards[i]={bar,label(achPane,490,y-3,'GameFontHighlightSmall')} end; ui.tabButtons={}
 local function showTab(name)
  for k,f in pairs(panes) do if k==name then f:Show() else f:Hide() end end
  for k,b in pairs(ui.tabButtons) do if k==name then b:Disable() else b:Enable() end end
  picker:Hide()
 end
 for i,name in ipairs({'Adventure','Statistics','Achievements','Tavern','Settings'}) do
  local n=name; ui.tabButtons[n]=button(ui,n,20+(i-1)*130,-180,125,function() showTab(n) end)
 end
 showTab('Adventure');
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
