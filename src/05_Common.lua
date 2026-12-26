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
