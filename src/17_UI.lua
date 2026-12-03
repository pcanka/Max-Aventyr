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
