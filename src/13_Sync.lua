local snapshotKey, snapshotQueue, snapshotAck, snapshotSerial = nil,{},nil,0
local incoming
local lastAppliedSerial=0
local function snapshot()
 local lines={}
 for _,m in ipairs(missions) do lines[#lines+1]=table.concat({m[1],m[2],m[6],db.done[m[1]] and 1 or 0,db.skipped[m[1]] and 1 or 0,(db.route[m[1]] or (m[1]:match('^extra') and missionKind(m)=='quest')) and 1 or 0,m[3]},'|') end
 local mask=0; for i=1,3 do if not dayEnabled(i) then mask=mask+2^(i-1) end end; mask=math.floor(mask); return lines,table.concat(lines,'\n')..':'..mask,mask
end
send=function()
 if not IsInGroup() or IsInRaid() or not partyChatAllowed() then return end
 flaskSend('V119:'..VERSION)
 if not syncVersionOK and not solo then return end
 if flaskHost() then
  flaskSend('P17:'..(db.active and '1' or '0')..':'..(db.partyHumor and '1' or '0'))
  local lines,key,mask=snapshot()
  if key~=snapshotKey or (#snapshotQueue==0 and snapshotAck~=snapshotSerial) then
   snapshotKey=key; snapshotSerial=snapshotSerial+1; snapshotQueue={'B191|'..snapshotSerial..'|'..#lines..'|'..mask}
   for i,line in ipairs(lines) do snapshotQueue[#snapshotQueue+1]='R191|'..snapshotSerial..'|'..i..'|'..line end
   snapshotQueue[#snapshotQueue+1]='E191|'..snapshotSerial
  end
 else flaskSend('P17:Q') end
 flaskSend(table.concat({'1',level(),db.deaths,db.quests,db.bosses,score(),db.runs},':'))
end
local trustedClass=senderClass
local function receiveSnapshot(m,sender)
 local cl=trustedClass(sender)
 local ack=tonumber(m:match('^A191|(%d+)$')); if ack then if flaskHost() and cl=='WARRIOR' and ack==snapshotSerial then snapshotAck=ack end; return end
 if flaskHost() or cl~='PALADIN' then return end
 local id,n,mask=m:match('^B191|(%d+)|(%d+)|([0-7])$'); if not id then id,n=m:match('^B191|(%d+)|(%d+)$') end; if id then n=tonumber(n); local serial=tonumber(id); if n>=11 and n<=41 and serial>lastAppliedSerial and (not incoming or serial>=tonumber(incoming.id)) then incoming={id=id,n=n,rows={},mask=tonumber(mask) or 0,age=0} end; return end
 local rid,ix,line=m:match('^R191|(%d+)|(%d+)|(.+)$'); if rid then ix=tonumber(ix); if incoming and incoming.id==rid and ix>=1 and ix<=incoming.n then incoming.rows[ix]=line end; return end
 local eid=m:match('^E191|(%d+)$'); if not incoming or eid~=incoming.id then return end
 local route,extra,done,skipped={},{},{},{}
 for i=1,incoming.n do
  local row=incoming.rows[i]; if not row then return end
  local k,d,l,a,b,r,name=row:match('^([%w_]+)|(%d)|(%d+)|([01])|([01])|([01])|(.+)$'); d,l=tonumber(d),tonumber(l)
  if not k or not validName(name) or d<1 or d>3 or l<1 or l>60 then return end
  if i<=#baseMissions then local base=baseMissions[i]; if k~=base[1] or d~=base[2] then return end; if r=='1' then route[k]={name=name,level=l,desc=missionKind(base)=='dungeon' and 'Clear dungeon' or 'Complete quests'} end
  else if k~='extra'..(i-#baseMissions) then return end; extra[#extra+1]={name=name,day=d,level=l,kind=r=='1' and 'quest' or 'dungeon'} end
  done[k]=a=='1' or nil; skipped[k]=b=='1' or nil
 end
 db.disabledDays={}; for i=1,3 do if math.floor(incoming.mask/2^(i-1))%2==1 then db.disabledDays[i]=true end end; db.route,db.extra,db.done,db.skipped=route,extra,done,skipped; lastAppliedSerial=tonumber(eid); rebuildMissions(); achievements(); refresh(); flaskSend('A191|'..eid); incoming=nil
end
