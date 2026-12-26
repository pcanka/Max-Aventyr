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
