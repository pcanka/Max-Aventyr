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
