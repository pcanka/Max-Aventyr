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
