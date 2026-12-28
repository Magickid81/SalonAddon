import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import path from 'node:path';
import {runtime,addon,files} from './runtime.mjs';
function check(name,code,{full=false}={}) {
  test(name,()=>{const vm=runtime({full});try{vm.run(code)}finally{vm.close()}});
}
const profile=`local p={professions={[164]={name='Schmiedekunst',rank=300,maximum=300,scannedAt=1000000,recipes={
 [100]={name='Schwert der Rose',learned=true,output=1100},[101]={name='Helm der Rose',learned=false}}}},events={},signups={}}`;
check('Explicit recipe states and stale data remain distinct',profile+`
 local r={id=100,professionID=164}; assert(S.Model.recipeStatus(r,p,1000001)=='known')
 r.id=101;assert(S.Model.recipeStatus(r,p,1000001)=='missing')
 r.id=102;assert(S.Model.recipeStatus(r,p,1000001)=='unknown')
 r.id=100;assert(S.Model.recipeStatus(r,p,2000000)=='stale')
 assert(S.Model.recipeStatus(r,nil,1000001)=='unknown')`);
check('Bank unknown is not a shortage, sufficient bags still count',`
 local rows,missing,unknown=S.Model.materials({{itemID=1,count=3}},2,function()return 2,nil end)
 assert(not rows[1].known and missing==0 and unknown==1)
 rows,missing,unknown=S.Model.materials({{itemID=1,count=3}},2,function()return 7,nil end)
 assert(rows[1].enough and rows[1].bank==nil and unknown==0)
 rows,missing,unknown=S.Model.materials({{itemID=1,count=3}},2,function()return 2,5 end)
 assert(rows[1].short==1 and rows[1].bank==3 and missing==1)`);
check('Full names preserve surnames rather than treating them as realms',`
 assert(S.Model.character('Magickid Eisenbart','Normal PVE')=='Magickid Eisenbart')
 assert(S.Model.character('Magickid Waldhain-NormalPvE')=='Magickid Waldhain')
 GetUnitName=function()return 'Magickid Eisenbart' end
 GetRealmName=function()return 'Normal PVE' end
 local name,realm=S.Client.identity();assert(name=='Magickid Eisenbart' and realm=='Normal PVE')
 GetUnitName=nil;UnitFullName=function()return 'Magickid','Waldhain' end
 name,realm=S.Client.identity();assert(name=='Magickid Waldhain' and realm=='Normal PVE')`);
check('Item IDs cannot be confused with spell IDs',`
 local r={id=100,name='Schwert der Rose',professionName='Schmiedekunst'}
 assert(S.Model.matches(r,'100'));assert(S.Model.matches(r,'Rose Schmied'))
 assert(S.Model.matches(r,'|Henchant:100|h[Test]|h'))
 assert(not S.Model.matches(r,'|Hitem:100|h[Rezept]|h'))`);
check('Comparison includes removed stats and dual equipment slots',`
 local changes=S.Model.compare({stats={STR=8}},{stats={STR=3,INT=5}})
 assert(#changes==2 and changes[1].delta==-5 and changes[2].delta==5)
 assert(#S.Model.slots.INVTYPE_FINGER==2 and #S.Model.slots.INVTYPE_WEAPON==2)
 assert(S.Model.compare({},nil)==nil)`);
check('Snapshot roundtrip keeps known/unknown flags and event categories',profile+`
 p.events['Anna Rose:1:1']={title='Gildenraid',startAt=1000200,note='Bitte pünktlich',kind='RAID'}
 p.signups['Anna Rose:1:1']='HEALER'
 local encoded=S.Wire.encode(p,'Gilde','Anna Rose',1000001)
 local decoded=S.Wire.decode(encoded,'Gilde','Anna Rose',1000001)
 assert(decoded.professions[164].recipes[101].learned==false)
 assert(decoded.events['Anna Rose:1:1'].kind=='RAID')
 assert(decoded.signups['Anna Rose:1:1']=='HEALER')`);
check('Snapshot rejects wrong guild, sender, incomplete and oversized data',profile+`
 local data=S.Wire.encode(p,'Gilde','Anna Rose',1000001)
 assert(not S.Wire.decode(data,'Fremde Gilde','Anna Rose',1000001))
 assert(not S.Wire.decode(data,'Gilde','Bert Rose',1000001))
 assert(not S.Wire.decode(data:sub(1,-5),'Gilde','Anna Rose',1000001))
 assert(not S.Wire.decode(string.rep('x',400001),'Gilde','Anna Rose',1000001))`);
check('Snapshots cannot create other characters events or inject roles',profile+`
 p.events['Bert Rose:1:1']={title='Falsch',startAt=1000200,kind='EVENT'}
 assert(not S.Wire.decode(S.Wire.encode(p,'G','Anna Rose',1000001),'G','Anna Rose',1000001))
 p.events={};p.signups['a:1:1']='ADMIN'
 assert(not S.Wire.decode(S.Wire.encode(p,'G','Anna Rose',1000001),'G','Anna Rose',1000001))`);
check('Chunk transfer supports UTF-8, out of order packets and duplicates',profile+`
 p.professions[164].name='Schmiedekunst üöä'
 for i=102,110 do p.professions[164].recipes[i]={name=string.rep('ü',50),learned=false} end
 local data=S.Wire.encode(p,'Gilde','Anna Rose',1000001)
 local chunks=S.Wire.chunks(data,'Token12');local transfers={}
 for _,chunk in ipairs(chunks) do assert(#chunk<=240) end
 assert(not S.Wire.receive(transfers,'Anna',chunks[1],1))
 assert(not S.Wire.receive(transfers,'Anna',chunks[2],2))
 assert(not S.Wire.receive(transfers,'Anna',chunks[2],3))
 local output
 for i=#chunks,3,-1 do output=S.Wire.receive(transfers,'Anna',chunks[i],4) or output end
 assert(output==data and not transfers.Anna)`);
check('Missing or mismatched chunks never commit and expire',`
 local t={};S.Wire.receive(t,'a','B:T:2:181',0)
 assert(not S.Wire.receive(t,'a','D:X:1:'..string.rep('x',180),1))
 assert(not S.Wire.receive(t,'a','D:T:2:x',2));assert(t.a)
 S.Wire.receive(t,'b','B:B:1:1',601);assert(not t.a)
 assert(not S.Wire.receive(t,'b','D:B:1:too long',602) and not t.b)`);
check('Malformed packet fuzz never crashes decoder or allocates unbounded entries',`
 local inputs={'','B:x:999999999:2','D:x:0:x','H\\t1','D::1:',string.char(0),'Z\\t1'}
 for _,value in ipairs(inputs) do
   assert(pcall(S.Wire.decode,value,'G','A',1000000))
   assert(pcall(S.Wire.receive,{},'A',value,0))
 end
 local t={};for i=1,1000 do S.Wire.receive(t,tostring(i),'B:T:1:1',0) end
 local count=0;for _ in pairs(t) do count=count+1 end;assert(count==80)`);
check('Leap years and Monday-based calendar cells are correct',`
 local days,offset=S.Model.month(2024,2);assert(days==29 and offset==3)
 days,offset=S.Model.month(2026,12);assert(days==31 and offset==1)
 days,offset=S.Model.month(2027,1);assert(days==31 and offset==4)
 assert(S.Model.month(2100,2)==28);assert(S.Model.month(2000,2)==29)`);
check('Inactivity filter sorts offline characters and marks unknown values',`
 local rows,unknown=S.Model.inactive({
   A={offlineDays=31,rankName='Mitglied',lastOnline='31T'},
   B={offlineDays=90,lastOnline='3M'},C={offlineDays=30},D={},E={online=true,offlineDays=100}},30)
 assert(#rows==2 and rows[1].name=='B' and rows[2].name=='A' and unknown==1)`);
check('Real UI lifecycle builds all eight tabs, updates without frame leaks',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');assert(S.ready and S.Guild.registered)
 S.scan();S.UI.toggle();assert(#S.UI.pages==8)
 for i=1,8 do S.UI.select(i);S.UI.dirty=true;S.UI.update() end
 local before=FRAME_COUNT
 for i=1,25 do S.UI.dirty=true;S.UI.update() end
 assert(FRAME_COUNT==before)
 assert(S.UI.frame:IsShown());SlashCmdList.SALONADDON();assert(not S.UI.frame:IsShown())`,{full:true});
check('UI shows materials, equipment and guild member states',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');S.scan();S.UI.toggle()
 S.UI.select(2);S.UI.pages[2].selected=100;S.UI.dirty=true;S.UI.update()
 S.UI.select(3);S.UI.pages[3].selected=100;S.UI.dirty=true;S.UI.update()
 S.UI.select(4);S.UI.pages[4].selected=100;S.UI.dirty=true;S.UI.update()
 assert(S.UI.pages[4].memberCount:GetText():find('3 Charaktere',1,true))`,{full:true});
check('Own profession scans do not mistake linked recipes for player knowledge',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');assert(S.scan())
 local old=S.character.professions[164]
 C_TradeSkillUI.IsTradeSkillLinked=function()return true end
 assert(not S.scan() and S.character.professions[164]==old)
 C_TradeSkillUI.IsTradeSkillLinked=function()return false end
 C_TradeSkillUI.GetRecipeInfo=function()return nil end
 assert(not S.scan() and S.character.professions[164]==old)`,{full:true});
check('Ranks deny writes in both UI action and receiver checks',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G=S.Guild
 S.db.guilds[G.key].policy={author='Bert Rose',revision=1,recipesRead=99,recipesWrite=1,calendarRead=99,calendarWrite=1,adminRead=1}
 assert(not S.Access.can('calendarWrite'));assert(not S.Access.can('adminRead'))
 assert(not G.createEvent('Raid',NOW+3600,'','RAID'))
 assert(not S.Access.set('adminRead',99))
 local p={professions={[164]={name='Schmied',rank=1,maximum=75,scannedAt=NOW,recipes={}}},events={},signups={}}
 local chunks=S.Wire.chunks(S.Wire.encode(p,G.key,'Cara Rose',NOW),'x')
 for _,chunk in ipairs(chunks) do G.message(G.prefix,chunk,'GUILD','Cara Rose') end
 assert(next(S.db.guilds[G.key].members['Cara Rose'].professions)==nil)`,{full:true});
check('Fixed full-name owners retain all rights at the lowest guild rank',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G=S.Guild
 S.me='Magickid Eisenbart';G.roster[S.me]={rankIndex=99}
 assert(S.Access.owner() and S.Access.can('managePermissions') and S.Access.can('adminRead'))
 assert(S.Access.set('adminRead',2))
 S.me='Magickid Waldhain';G.roster[S.me]={rankIndex=99}
 assert(S.Access.can('calendarWrite') and S.Access.can('managePermissions'))
 S.me='Magickid Irgendwer';G.roster[S.me]={rankIndex=99};assert(not S.Access.can('managePermissions'))`,{full:true});
check('A forged leader policy from an ordinary member is ignored',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G=S.Guild
 local p={professions={},events={},signups={},policy={revision=10,recipesRead=0,recipesWrite=0,calendarRead=0,calendarWrite=0,adminRead=99}}
 local data=S.Wire.encode(p,G.key,'Cara Rose',NOW)
 for _,chunk in ipairs(S.Wire.chunks(data,'x')) do G.message(G.prefix,chunk,'GUILD','Cara Rose') end
 assert(S.db.guilds[G.key].policy==nil)
 data=S.Wire.encode(p,G.key,'Bert Rose',NOW)
 for _,chunk in ipairs(S.Wire.chunks(data,'y')) do G.message(G.prefix,chunk,'GUILD','Bert Rose') end
 assert(S.Access.policy().revision==10)`,{full:true});
check('Dungeon and raid events stay separate, edits retain signups',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G=S.Guild
 assert(G.createEvent('Raid',NOW+3600,'Bitte pünktlich','RAID'))
 local id=next(G.own().events);assert(G.signup(id,'TANK'))
 assert(G.updateEvent(id,'Neuer Raid',NOW+7200,'','RAID'))
 assert(G.own().signups[id]=='TANK' and G.own().events[id].title=='Neuer Raid')
 S.UI.toggle();S.UI.select(5);assert(S.UI.pages[5].pagination:GetText():find('0 Termine',1,true))
 S.UI.select(6);assert(S.UI.pages[6].eventCount:GetText():find('1 Termine',1,true))
 S.UI.openEventEditor(nil,S.Model.events(G.profiles(),NOW)[1]);assert(S.UI.deleteEventButton:IsShown())
 S.UI.openEventEditor({year=2027,month=1,day=15});assert(not S.UI.deleteEventButton:IsShown())
 assert(G.removeEvent(id));assert(not G.signup(id,'TANK'))`,{full:true});
check('Sender validation rejects nonguild and visible chat channels',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G=S.Guild
 local p={professions={},events={},signups={}}
 local data=S.Wire.encode(p,G.key,'Intruder Rose',NOW)
 for _,chunk in ipairs(S.Wire.chunks(data,'t')) do G.message(G.prefix,chunk,'GUILD','Intruder Rose') end
 assert(not S.db.guilds[G.key].members['Intruder Rose'])
 G.message(G.prefix,'Q','WHISPER','Bert Rose');assert(G.sendAt~=nil)`,{full:true});
check('Queue retries server throttling and sends invisible addon data only',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');S.scan();local G=S.Guild
 G.publish();local index=G.queueIndex;SEND_RESULT=3;G.tick(.2);assert(G.queueIndex==index)
 SEND_RESULT=0;G.tick(.2);assert(G.queueIndex==index+1)
 for _,sent in ipairs(SENT) do assert(sent[3]=='GUILD' and sent[1]=='SALON1') end`,{full:true});
check('Leaving the guild discards pending messages and old members',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');S.Guild.publish();assert(#S.Guild.queue>0)
 GUILD=nil;S.Guild.context();assert(not S.Guild.key and #S.Guild.queue==0)
 assert(next(S.Guild.roster)==nil)`,{full:true});
check('Admin UI reads server inactivity and names rank thresholds',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');S.me='Magickid Eisenbart';S.Guild.roster[S.me]={rankIndex=4}
 S.UI.toggle();S.UI.select(7);assert(S.UI.tab==7)
 local page=S.UI.pages[7];assert(page.inactiveCount:GetText():find('1 länger als 30',1,true))
 page.mode='permissions';S.UI.dirty=true;S.UI.update()
 assert(page.policyInfo:GetText():find('Du kannst die Rechte ändern',1,true))`,{full:true});
test('No public chat or guild-bank access appears in the shipped implementation',()=>{
  const code=files.map(name=>readFileSync(path.join(addon,name),'utf8').replace(/--[^\n]*/g,'')).join('\n');
  assert.doesNotMatch(code,/\b(?:SendChatMessage|SendChatMessageInsecure|print|GuildUninvite|GuildControlSetRank|GetGuildBank\w*|SetGuildBank\w*)\s*\(/);
  assert.doesNotMatch(code,/DEFAULT_CHAT_FRAME|ChatFrame\d/);
});
