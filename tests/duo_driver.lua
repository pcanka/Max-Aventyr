-- Appended after tests/wow_stubs.lua, a STUB.units line and Core.lua in one chunk by
-- tests/test_duo.py. Turns one addon instance into a small line-based server so the
-- test can run two "clients" as separate processes and route addon messages between them.
-- Protocol: one tab-separated command per line on stdin; every reply ends with "OK".
local function out(s) io.stdout:write(s,'\n') end
local function done() out('OK'); io.stdout:flush() end
local sentSeen=0
local function split(line) local t={}; for f in (line..'\t'):gmatch('(.-)\t') do t[#t+1]=f end; return t end
local H={}
H.fire=function(a) STUB.fire(a[2],a[3],a[4],a[5],a[6]) end
H.run=function(a) local ok,err=STUB.run(tonumber(a[2]),0.5); if ok~=true then out('ERR\t'..tostring(err)) end end
H.slash=function(a) SlashCmdList.BROTHERHOOD(a[2] or '') end
H.drain=function() while sentSeen<#STUB.sent do sentSeen=sentSeen+1; out('MSG\t'..STUB.sent[sentSeen]) end end
H.flask=function(a) flaskCooldown=0; flask(a[2],a[3]=='manual',a[4]) end
H.lines=function()
 local n=0
 for _,l in ipairs(STUB.chat) do if l:find('Flaskan',1,true) then n=n+1 end end
 for _,l in ipairs(STUB.prints) do if l:find('Flaskan',1,true) then n=n+1 end end
 out('N\t'..n)
end
H.state=function()
 out(table.concat({'sync='..tostring(syncVersionOK and true or false),'duo='..tostring(partyChatAllowed() and true or false),
  'lead='..tostring(isLead() and true or false),'active='..tostring(active() and true or false),
  'peer='..tostring(peerUnit() or false),'partner='..tostring(partnerName() or false),
  'active_db='..tostring(db.active),'history='..tostring(db.history and #db.history or 0)},'\t'))
end
H.setgroup=function(a) local n=tonumber(a[2]); GetNumGroupMembers=function() return n end end
H.setdb=function(a) db[a[2]]=(a[3]=='true') end
for line in io.stdin:lines() do
 local a=split(line); local h=H[a[1]]
 if h then local ok,err=pcall(h,a); if not ok then out('ERR\t'..tostring(err)) end else out('ERR\tunknown '..tostring(a[1])) end
 done()
end
