-- Minimal World of Warcraft API mock for the offline stability scenarios.
-- Loaded before Core.lua in a fresh Lua state. Not shipped with the addon.
--
-- Widgets behave like real frames where the addon depends on it: frames start
-- shown, Show/Hide/IsShown track state, SetScript stores handlers, and any
-- other CamelCase method is accepted and returns a new widget. Lowercase keys
-- (the addon's own fields such as ui.summary) are nil until assigned, exactly
-- like on a real frame.
STUB={prints={},sent={},chat={},frames={},results={},failTemplate=nil,out=print}

local methods={}
local function new(kind,name)
 local o={__kind=kind,__name=name,__shown=true,__scripts={}}
 return setmetatable(o,{__index=function(_,k)
  if methods[k] then return methods[k] end
  if type(k)=='string' and k:find('^%u') then return function() return new('Region') end end
 end})
end
STUB.new=new
function methods:Show() rawset(self,'__shown',true) end
function methods:Hide() rawset(self,'__shown',false) end
function methods:IsShown() return rawget(self,'__shown') end
function methods:SetScript(k,fn) rawget(self,'__scripts')[k]=fn; if k=='OnEvent' then STUB.eventFrame=self end end
function methods:GetScript(k) return rawget(self,'__scripts')[k] end
function methods:SetText(t) rawset(self,'__text',t) end
function methods:GetText() return rawget(self,'__text') or '' end
function methods:SetChecked(v) rawset(self,'__checked',v) end
function methods:GetChecked() return rawget(self,'__checked') end
function methods:GetHeight() return 768 end
function methods:GetWidth() return 1024 end
function methods:GetFrameLevel() return 1 end
function methods:AddMessage(t) STUB.chat[#STUB.chat+1]=tostring(t) end
function methods:RegisterEvent() end

function CreateFrame(kind,name,parent,template)
 if template and template==STUB.failTemplate then error('stub: template unavailable: '..template) end
 local o=new(kind,name); STUB.frames[#STUB.frames+1]=o; if name then _G[name]=o end; return o
end
UIParent=new('Frame','UIParent'); Minimap=new('Frame','Minimap'); GameTooltip=new('GameTooltip','GameTooltip')
DEFAULT_CHAT_FRAME=new('ScrollingMessageFrame'); UIErrorsFrame=new('MessageFrame')
UISpecialFrames={}; SlashCmdList={}; StaticPopupDialogs={}

-- Drazzo (host paladin) in a two-person party with Roffel (warrior), using the
-- Forever name format: UnitName returns "First Last", UnitFullName the parts.
STUB.units={
 player={name='Drazzo Oathkeeper',first='Drazzo',last='Oathkeeper',class='PALADIN',level=32},
 party1={name='Roffel Toffel',first='Roffel',last='Toffel',class='WARRIOR',level=32},
}
function UnitName(u) local d=STUB.units[u]; return d and d.name end
function UnitFullName(u) local d=STUB.units[u]; if d then return d.first,d.last end end
function UnitClass(u) local d=STUB.units[u]; if d then return d.class,d.class end end
function UnitLevel(u) local d=STUB.units[u]; return d and d.level or 0 end
function UnitAffectingCombat() return false end
function InCombatLockdown() return false end
function IsInGroup() return true end
function IsInRaid() return false end
function GetNumGroupMembers() return 2 end
function GetRealmName() return 'Forever' end
function GetInstanceInfo() return 'Elwynn Forest','none',0,'',5,0,false,0 end
function GetBuildInfo() return '1.16.0','00000','Dec 1 2026',16001 end
function SetPortraitTexture() end
function StaticPopup_Show() return new('Frame') end
function StaticPopup_Hide() end
function StaticPopup_Visible() return false end
function SendChatMessage(text,chan) STUB.chat[#STUB.chat+1]=tostring(chan)..': '..tostring(text) end
-- WoW's error handler (what scriptErrors and BugSack hook). Records each error
-- with the stack at the moment the handler runs, so a scenario can tell whether
-- it ran where the error happened.
STUB.errors={}
function geterrorhandler() return function(e) STUB.errors[#STUB.errors+1]={err=tostring(e),stack=debug.traceback()} end end
-- Addon messages. STUB.sent holds what the server accepted. Set STUB.server.burst
-- to enforce the documented per-prefix throttle (burst N, regaining 1 per second
-- of game time): over budget the send returns 3 (AddonMessageThrottle) and the
-- message is lost, counted in STUB.throttled. Without it every send succeeds.
-- STUB.server.jitter(n) delays the server's view of send n by that many seconds
-- (network jitter). STUB.server.reply(text) replaces the API's return values
-- (older clients and wrappers return other shapes); the message counts as sent.
STUB.now=0; STUB.throttled=0; STUB.sentAt={}; STUB.server={rate=1,last=0,n=0}
C_ChatInfo={
 RegisterAddonMessagePrefix=function() return true end,
 SendAddonMessage=function(prefix,text)
  local s=STUB.server
  if s.reply then STUB.sent[#STUB.sent+1]=text; STUB.sentAt[#STUB.sent]=STUB.now; return s.reply(text) end
  if s.burst then
   s.n=s.n+1
   local t=math.max(s.last,STUB.now+(s.jitter and s.jitter(s.n) or 0))
   s.allow=math.min(s.burst,(s.allow or s.burst)+(t-s.last)*s.rate); s.last=t
   if s.allow<1 then STUB.throttled=STUB.throttled+1; return 3 end
   s.allow=s.allow-1
  end
  STUB.sent[#STUB.sent+1]=text; STUB.sentAt[#STUB.sent]=STUB.now; return 0
 end,
}
date=os.date
print=function(...)
 local t={}; for i=1,select('#',...) do t[i]=tostring((select(i,...))) end
 STUB.prints[#STUB.prints+1]=table.concat(t,' ')
end

-- Scenario helpers.
function STUB.fire(e,...) local h=rawget(STUB.eventFrame,'__scripts').OnEvent; h(STUB.eventFrame,e,...) end
-- Advance the game clock; returns false plus the error if OnUpdate ever raises.
function STUB.run(seconds,step)
 step=step or 0.1
 local h=rawget(STUB.eventFrame,'__scripts').OnUpdate
 for _=1,math.floor(seconds/step+0.5) do
  STUB.now=STUB.now+step
  local ok,err=pcall(h,STUB.eventFrame,step); if not ok then return false,err end
 end
 return true
end
function STUB.count(text) local n=0; for _,p in ipairs(STUB.prints) do if p:find(text,1,true) then n=n+1 end end; return n end
function STUB.sentCount(pattern) local n=0; for _,m in ipairs(STUB.sent) do if m:find(pattern) then n=n+1 end end; return n end
function STUB.has(list,text) for _,v in ipairs(list) do if tostring(v):find(text,1,true) then return true end end; return false end
function STUB.check(name,fn)
 local ok,err=pcall(fn)
 STUB.results[#STUB.results+1]=(ok and 'PASS ' or 'FAIL ')..name..(ok and '' or ': '..tostring(err))
end
function STUB.report() for _,r in ipairs(STUB.results) do STUB.out(r) end end
