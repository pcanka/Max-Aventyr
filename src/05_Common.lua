local PREFIX='Brotherhood111'
local function safe(v) return not (issecretvalue and issecretvalue(v)) end
local function number(v) return safe(v) and type(v)=='number' and v==v and math.abs(v)<math.huge and v or 0 end
local function msg(s) print('|cffffd477Max Äventyr:|r '..s) end
local innkeeper
