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
