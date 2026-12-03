-- English encounter names. Exact match within instance; no guessed numeric IDs.
local function dungeonNormalize(v)
 if not safe(v) or type(v)~='string' then return nil end
 return (v:lower():gsub('’',"'"):gsub('^%s+',''):gsub('%s+$',''))
end
local finalEncounters={
 ['city of dalaran']={['shade of the archmage']='dalaran',['the shade of the archmage']='dalaran'},
 ['the drowned city']={["min'loth the serpent"]='drowned'},
 ['drowned city']={["min'loth the serpent"]='drowned'},
 ["krol'dok stronghold"]={['overlord mugg']='krol',['overseer mugg']='krol'},
 ['scarlet monastery']={['bloodmage thalnos']='graveyard',['arcanist doan']='library',['herod']='armory',['high inquisitor whitemane']='cathedral',['scarlet commander mograine and high inquisitor whitemane']='cathedral'},
 ['uldaman']={['archaedas']='uldaman'},
 ['razorfen downs']={['amnennar the coldbringer']='rfd'},
 ['razorfen kraul']={['charlga razorflank']='rfk'},
 ['gnomeregan']={['mekgineer thermaplugg']='gnomeregan'},
 ['maraudon']={['princess theradras']='maraudon'},
}
for _,wing in ipairs({'graveyard','library','armory','cathedral'}) do
 local t={}; for boss,key in pairs(finalEncounters['scarlet monastery']) do if key==wing then t[boss]=key end end
 finalEncounters['scarlet monastery: '..wing]=t
 finalEncounters['scarlet monastery - '..wing]=t
end
local function dungeonFinal(instance,boss)
 local t=finalEncounters[dungeonNormalize(instance) or '']; return t and t[dungeonNormalize(boss) or ''] or nil
end
