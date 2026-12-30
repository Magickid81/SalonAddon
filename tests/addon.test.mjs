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
 for _,chunk in ipairs(chunks) do
    assert(#chunk<=240)
    assert(utf8.len(chunk),'Addon packet splits a UTF-8 character')
 end
 assert(not S.Wire.receive(transfers,'Anna',chunks[1],1))
 assert(not S.Wire.receive(transfers,'Anna',chunks[2],2))
 assert(not S.Wire.receive(transfers,'Anna',chunks[2],3))
 local output
 for i=#chunks,3,-1 do output=S.Wire.receive(transfers,'Anna',chunks[i],4) or output end
 assert(output==data and not transfers.Anna)
 local decoded=S.Wire.decode(output,'Gilde','Anna Rose',1000001)
 assert(decoded.professions[164].name=='Schmiedekunst üöä' and decoded.professions[164].recipes[110].name==string.rep('ü',50))`);
check('Missing or mismatched chunks never commit and expire',`
 local t={};S.Wire.receive(t,'a','B:T:2:181',0)
 assert(not S.Wire.receive(t,'a','D:X:1:'..string.rep('x',180),1))
 assert(not S.Wire.receive(t,'a','D:T:2:x',2));assert(t.a)
 S.Wire.receive(t,'b','B:B:1:1',603);assert(not t.a)
 assert(not S.Wire.receive(t,'b','D:B:1:too long',604) and not t.b)`);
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
 ScanForTest();S.UI.toggle();assert(#S.UI.pages==8)
 for i=1,8 do S.UI.select(i);S.UI.dirty=true;S.UI.update() end
 local before=FRAME_COUNT
 for i=1,25 do S.UI.dirty=true;S.UI.update() end
 assert(FRAME_COUNT==before)
 assert(S.UI.frame:IsShown());SlashCmdList.SALONADDON();assert(not S.UI.frame:IsShown())`,{full:true});
check('Sidebar layout fits the viewport and dashboard displays guild data in reusable cards',`
 UIParent:SetSize(1024,768)
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');assert(ScanForTest());local U,G=S.UI,S.Guild
 assert(G.createEvent('Gildenabend',NOW+3600,'','EVENT'));assert(G.signup(next(G.own().events),'DAMAGER'))
 local before=FRAME_COUNT;U.toggle();local page=U.pages[1]
 assert(FRAME_COUNT-before<150,'initial window allocated '..(FRAME_COUNT-before)..' widgets')
 assert(page.built and not U.pages[2].built and not U.pages[6].built,'hidden tabs were built eagerly')
 assert(#U.tabs==8 and U.tabs[1].parent==U.sidebar and U.tabs[1].indicator:IsShown())
 assert(U.tabs[2].point[3]<U.tabs[1].point[3] and U.pages[1].point[2]>U.sidebar:GetWidth())
 assert(U.frame:GetWidth()*U.frame.scale<UIParent:GetWidth() and U.frame:GetHeight()*U.frame.scale<UIParent:GetHeight())
 assert(page.homeName:GetText()==S.me and page.metrics[1]:GetText()=='1' and page.metrics[2]:GetText()=='1')
 assert(page.professionRows[1]:IsShown() and page.professionRows[1].label:GetText()=='Schmiedekunst')
 assert(page.professionRows[1].fill:GetWidth()==280 and page.professionRows[1].fill:IsShown())
 assert(page.homeEvents:GetText():find('Gildenabend',1,true))
 U.tabs[6].scripts.OnClick(U.tabs[6]);assert(U.pages[6].built and U.tab==6 and U.pageTitle:GetText()=='Kalender' and U.tabs[6].indicator:IsShown() and not U.tabs[1].indicator:IsShown())
 local loaded=FRAME_COUNT;U.select(1);U.select(6);assert(FRAME_COUNT==loaded,'switching tabs rebuilt widgets')
 `,{full:true});
check('UI shows workshop, orders and guild member states',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');ScanForTest();S.UI.toggle()
 S.UI.select(2);S.UI.pages[2].selected=100;S.UI.dirty=true;S.UI.update()
 S.UI.select(3);S.UI.pages[3].selected=100;S.UI.dirty=true;S.UI.update()
 S.UI.select(4);S.UI.pages[4].selected=100;S.UI.dirty=true;S.UI.update()
 assert(S.UI.pages[4].memberCount:GetText():find('3 Charaktere',1,true))`,{full:true});

check('Own recipe status stays pinned with a large roster and on every member-filter page',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');assert(ScanForTest())
 local G=S.Guild;for i=1,90 do G.roster['A Mitglied '..i]={rankIndex=4,online=false} end
 S.UI.toggle();S.UI.select(4);local page=S.UI.pages[4];page.selected=100;S.UI.dirty=true;S.UI.update()
 assert(page.ownCard:IsShown() and page.ownName:GetText():find(S.me,1,true))
 assert(page.ownStatus:GetText():find('Kennt das Rezept',1,true))
 assert(page.memberSummary:GetText():find('92 ohne Daten',1,true))
 page.memberFilterValue='all';page.memberPage=8;S.UI.dirty=true;S.UI.update()
 assert(page.memberPage==8 and page.ownCard:IsShown() and page.ownStatus:GetText():find('Kennt das Rezept',1,true))`,{full:true});

check('Craft quantity and material note preserve keyboard focus across live recalculation',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');assert(ScanForTest());S.UI.toggle();S.UI.select(2)
 local page=S.UI.pages[2];page.selected=100;S.UI.dirty=true;S.UI.update()
 page.quantity.focus=true;page.quantity:SetText('1');S.UI.update();assert(page.quantity.focus)
 page.quantity:SetText('12');S.UI.update();assert(page.quantity.focus and page.quantity:GetText()=='12')
 page.mode='MATERIALS';page.search:SetText('item:200');S.UI.update()
 page.note.focus=true;page.note:SetText('R');S.UI.update();assert(page.note.focus)
 page.note:SetText('Runenstoff');S.UI.update();assert(page.note.focus and page.note:GetText()=='Runenstoff')`,{full:true});

check('Own recipes show materials without test orders and real orders target other guild members',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');assert(ScanForTest());S.UI.toggle();S.UI.select(2)
 local page=S.UI.pages[2];page.selected=100;S.UI.dirty=true;S.UI.update()
 assert(not page.action:IsShown() and page.quantity:IsShown() and page.materials.scroll:IsShown())
 page.quantity:SetText('12');S.UI.update();assert(page.materialTitle:GetText():find('12 Herstellungen',1,true))
 local T=S.Workshop;local old='TEST:Anna Rose:1:1'
 T.own().tests={[old]={crafter=S.me,recipeID=100,name='Alter Testauftrag',output=1100,quantity=1,state='OPEN'}}
 page.action.scripts.OnClick(page.action);assert(next(T.own().orders)==nil and #T.orders()==0)
 assert(not T.transition(old,'ACCEPTED') and not T.encode('O',NOW):find(old,1,true))
 local recipe=T.localCatalog()[100];T.cache().catalogs['Bert Rose']={entries={[100]=recipe}}
 T.invalidateCrafts();page.crafterIndex=2;S.UI.dirty=true;S.UI.update()
 assert(page.activeCrafter.name=='Bert Rose' and page.action:IsShown() and page.action.label:GetText()=='Bei diesem Hersteller bestellen')
 page.action.scripts.OnClick(page.action);local id=next(T.own().orders);assert(id and S.UI.tab==3)
 assert(T.own().orders[id].crafter=='Bert Rose' and T.own().orders[id].materials[1].count==36)
 assert(#T.orders()==1 and T.encode('O',NOW):find(id,1,true))`,{full:true});

check('Large profession scans are atomic, time-sliced, and stop on closing Salon',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN')
 local reads=0;C_TradeSkillUI.GetAllRecipeIDs=function()local ids={};for i=1,36 do ids[i]=i end;return ids end
 C_TradeSkillUI.GetRecipeInfo=function(id)reads=reads+1;return {name='Rezept '..id,learned=false,categoryID=41} end
 assert(not S.scan() and reads==0)
 S.UI.toggle();S.scanAt=nil;assert(S.scan());S.frame.scripts.OnUpdate(nil,.25)
 assert(reads==12 and not S.character.professions[164])
 S.UI.frame:Hide();CLOCK=CLOCK+1;S.frame.scripts.OnUpdate(nil,.25)
 assert(reads==12 and not S.character.professions[164] and not S.scanJob)
 S.UI.toggle();S.scanAt=nil;assert(S.scan())
 for i=1,3 do CLOCK=CLOCK+1;S.frame.scripts.OnUpdate(nil,.25) end
 assert(S.character.professions[164].recipes[36] and not S.scanJob)
 `,{full:true});

check('Recipe offers use real unbound bag items and cached personal bank items, scanned only on opening',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');assert(ScanForTest())
 local T,G=S.Workshop,S.Guild
 local bagReads=0;local bankReads=0
 local items={[5001]={itemID=5001,itemName='Pläne: Testschwert',stackCount=2,isBound=false},
 [5002]={itemID=5002,itemName='Pläne: Testhelm',stackCount=1,isBound=false},
 [5003]={itemID=5003,itemName='Pläne: Gebunden',stackCount=1,isBound=true},
 [5004]={itemID=5004,itemName='Erz',stackCount=1,isBound=false}}
 C_Container={GetContainerNumSlots=function(bag)return bag==0 and 3 or bag==6 and 1 or 0 end,
 GetContainerItemInfo=function(bag,slot)
   if bag==0 then bagReads=bagReads+1;return items[({5001,5003,5004})[slot]]
   elseif bag==6 then bankReads=bankReads+1;return items[5002] end
 end}
 C_Bank={FetchPurchasedBankTabIDs=function(kind)assert(kind==0);return {6} end}
 C_Item.GetItemInfoInstant=function(id)return id,'Rezept','Schmiedekunst','',10,id==5004 and 7 or 9,4 end
 assert(#T.recipeOffers('')==0 and bagReads==0)
 S.UI.toggle();S.UI.select(2);local page=S.UI.pages[2]
 local rows=T.recipeOffers('Testschwert')
 assert(#rows==1 and rows[1].itemID==5001 and rows[1].bags==2 and rows[1].ownState=='known')
 assert(#T.recipeOffers('')==1 and #T.recipeOffers('Gebunden')==0)
 page.mode='RECIPES';page.search:SetText('item:5001');S.UI.update()
 for _,row in ipairs(page.list.rows) do if row.data and row.data.itemID==5001 then row.scripts.OnClick(row) end end
 S.UI.update();assert(page.product:IsShown() and page.product.itemIcon.itemID==5001 and bagReads==3)
 S.frame.scripts.OnEvent(nil,'BANKFRAME_OPENED');CLOCK=CLOCK+1;S.frame.scripts.OnUpdate(nil,.25)
 S.frame.scripts.OnEvent(nil,'BANKFRAME_CLOSED');assert(bankReads==1)
 local bank=T.recipeOffers('item:5002');assert(#bank==1 and bank[1].bags==0 and bank[1].bank==1 and bank[1].ownState=='missing')
 assert(T.publishRecipeOffer(5002,1));assert(not T.publishRecipeOffer(5002,2))
 S.UI.frame:Hide();CLOCK=CLOCK+10;S.frame.scripts.OnUpdate(nil,.25);assert(bagReads==3 and bankReads==1)
 S.UI.toggle();assert(bagReads==6)
 `,{full:true});

check('Recipe offer details distinguish missing recipes from insufficient profession skill',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');ScanForTest();local G,T=S.Guild,S.Workshop
 local reads=0;C_TooltipInfo={GetItemByID=function(id)
    reads=reads+1;return {lines={{leftText='Pläne: Testhelm'},{leftText='Benötigt Schmiedekunst (275)'}}}
 end}
 S.bagRecipes={[501]={itemID=501,name='Pläne: Testhelm',count=1,professionID=164,professionName='Schmiedekunst'}}
 local guild=S.db.guilds[G.key]
 for name,rank in pairs({['Bert Rose']=200,['Cara Rose']=300}) do
    guild.members[name]={professions={[164]={name='Schmiedekunst',rank=rank,maximum=300,scannedAt=NOW,recipes={[101]={name='Testhelm',learned=false}}}},events={},signups={}}
 end
 local item=T.recipeOffers('item:501')[1];assert(item.recipe and reads==0 and #item.members==2)
 local requirement,ownRank=T.offerEligibility(item)
 assert(requirement.rank==275 and ownRank==300 and item.members[1].name=='Cara Rose' and item.members[1].skillReady)
 assert(item.members[2].name=='Bert Rose' and item.members[2].skillReady==false)
 T.offerEligibility(item);assert(reads==1)
 `,{full:true});
check('Published recipe offers roundtrip independently and withdrawals clear cached offers',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local T,G,W=S.Workshop,S.Guild,S.Wire
 S.bagRecipes={[501]={itemID=501,name='Formel: Schutz',count=2,professionID=333,professionName='Verzauberkunst'}}
 assert(not T.publishRecipeOffer(502,1));assert(T.publishRecipeOffer(501,2))
 local payload=T.encode('F',NOW);assert(not T.encode('O',NOW):find('Formel: Schutz',1,true))
 local decoded=T.decode(payload,S.me,'F',NOW);assert(decoded.offers[501].amount==2)
 local remote=payload:gsub('Anna Rose','Bert Rose')
 for _,chunk in ipairs(W.chunks(remote,'offer1')) do T.message(T.offerPrefix,chunk,'GUILD','Bert Rose') end
 assert(#T.guildRecipeOffers('Formel')==1 and #T.guildRecipeOffers('Formel')[1].providers==2)
 assert(T.withdrawRecipeOffer(501));assert(#T.guildRecipeOffers('')[1].providers==1)
 local empty=T.encode('F',NOW):gsub('Anna Rose','Bert Rose')
 for _,chunk in ipairs(W.chunks(empty,'offer2')) do T.message(T.offerPrefix,chunk,'GUILD','Bert Rose') end
 assert(#T.guildRecipeOffers('')==0)
 assert(not T.decode(remote,'Cara Rose','F',NOW))
 `,{full:true});

check('Category lookup fills saved recipe IDs on opening without modifying knowledge and stays idle when closed',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local T=S.Workshop
 S.character.professions[164]={name='Schmiedekunst',rank=300,maximum=300,scannedAt=NOW-100,recipes={
 [100]={name='Testschwert',learned=false},[101]={name='Testhelm',learned=true}}}
 C_TradeSkillUI.IsTradeSkillReady=function()return false end
 C_TradeSkillUI.GetAllRecipeIDs=function()error('No profession scan allowed') end
 local nativeReads=0
 C_TradeSkillUI.GetRecipeInfo=function(id)nativeReads=nativeReads+1;if id==100 then return {recipeID=id,categoryID=41,learned=true} end end
 CLOCK=CLOCK+10;S.frame.scripts.OnUpdate(nil,.25);assert(nativeReads==0)
 S.UI.toggle();CLOCK=CLOCK+2;S.frame.scripts.OnUpdate(nil,.25)
 assert(nativeReads==2 and T.categoryIndex()[164][100].path[2]=='Waffen' and not T.categoryIndex()[164][101])
 assert(S.character.professions[164].scannedAt==NOW-100 and not S.character.professions[164].recipes[100].learned)
 local decoded=T.decode(T.encode('K',NOW),S.me,'K',NOW);assert(decoded.entries[100].path[2]=='Waffen')
 S.UI.frame:Hide();CLOCK=CLOCK+100;T.scheduleCategoryLookup();CLOCK=CLOCK+10;S.frame.scripts.OnUpdate(nil,.25)
 assert(nativeReads==2)
 `,{full:true});

check('Native nested profession categories sync separately from existing recipe snapshots',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');assert(ScanForTest())
 local T,G,W=S.Workshop,S.Guild,S.Wire
 local category=S.character.professions[164].recipes[100].category
 assert(category[1]=='Schmiedekunst' and category[2]=='Waffen')
 local original=T.encode('C',NOW);assert(T.decode(original,S.me,'C',NOW).entries[100])
 local payload=T.encode('K',NOW);assert(T.decode(payload,S.me,'K',NOW).entries[101].path[2]=='Rüstung')
 local lines={};W.row(lines,'H',2,G.key,'Bert Rose',NOW,'K',0)
 W.row(lines,'K',3331,333,NOW,'Verzauberkunst','Waffe','Stärke')
 W.row(lines,'Z',3);local data=table.concat(lines,'\\n')
 local remote=T.decode(data,'Bert Rose','K',NOW);assert(remote.entries[3331].path[3]=='Stärke')
 for _,chunk in ipairs(W.chunks(data,'cat')) do T.message(T.categoryPrefix,chunk,'GUILD','Bert Rose') end
 assert(T.categoryIndex()[333][3331].path[2]=='Waffe')
 assert(not T.decode(data,'Cara Rose','K',NOW))
 for _,chunk in ipairs(W.chunks(data,'other')) do T.message(T.categoryPrefix,chunk,'PARTY','Bert Rose') end
 assert(T.cache().categories['Bert Rose'].sentAt==NOW)
 assert(not T.decode(data:gsub('Waffe',''), 'Bert Rose','K',NOW))
 `,{full:true});

check('Profession tree expands and collapses native categories and searches leaves across branches',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');assert(ScanForTest());S.UI.toggle();S.UI.select(4)
 local page=S.UI.pages[4];local tree=page.list
 assert(#tree.nodes==1 and tree.nodes[1].label=='Schmiedekunst')
 assert(tree.rows[1].label:GetText():find('Trade_BlackSmithing',1,true) and S.UI.professionIcon(nil,'Angeln'):find('Trade_Fishing',1,true) and S.UI.professionIcon(nil,'Bergbau'):find('Trade_Mining',1,true))
 tree.rows[1].scripts.OnClick(tree.rows[1]);S.UI.update()
 assert(#tree.nodes==3 and tree.nodes[2].label=='Rüstung' and tree.nodes[3].label=='Waffen')
 tree.rows[3].scripts.OnClick(tree.rows[3]);S.UI.update()
 assert(tree.nodes[4].data.id==100)
 tree.rows[4].scripts.OnClick(tree.rows[4]);S.UI.update()
 assert(page.selected==100 and page.ownCard:IsShown())
 tree.rows[1].scripts.OnClick(tree.rows[1]);S.UI.update();assert(#tree.nodes==1)
 page.search:SetText('Testhelm');S.UI.update()
 assert(#tree.nodes==3 and tree.nodes[3].data.id==101)
 tree.rows[3].scripts.OnClick(tree.rows[3]);S.UI.update();assert(page.selected==101)
 S.UI.select(2);page=S.UI.pages[2];tree=page.list
 page.search:SetText('Testschwert');S.UI.update()
 assert(tree.nodes[3].data.id==100 and tree.nodes[2].label=='Waffen')
 tree.rows[3].scripts.OnClick(tree.rows[3]);S.UI.update()
 assert(page.selected==100 and page.materials.scroll:IsShown() and not page.action:IsShown())
 local p=S.character.professions[164];p.rank=299;p.recipes[100].skillUp=true;p.recipes[100].skillVerified=true
 assert(S.Workshop.setNeed(200,2,'Schmiedekunst: Testschwert (Skillen)'))
 page.mode='MATERIALS';page.search:SetText('item:200');S.UI.update()
 assert(tree.nodes[1].label=='Schmiedekunst' and tree.nodes[2].label=='Waffen' and tree.nodes[3].data.itemID==200)
 page.mode='SKILL';page.search:SetText('Testschwert');S.UI.update()
 page.selected=100;S.UI.dirty=true;S.UI.update()
 assert(page.materials.rows[1].materialID==200)
 page.materials.rows[1].itemIcon.scripts.OnClick(page.materials.rows[1].itemIcon);S.UI.update()
 assert(page.mode=='MATERIALS' and page.selected==200 and page.search:GetText()=='item:200')
 `,{full:true});

check('Enchantments distinguish two-handed, shield, weapon and armor slot restrictions',`
 local E=S.Enchantments
 local sword={slot=16,link='item:900:0',equipLoc='INVTYPE_WEAPONMAINHAND'}
 local twohand={slot=16,link='item:901:0',equipLoc='INVTYPE_2HWEAPON'}
 local shield={slot=17,link='item:902:0',equipLoc='INVTYPE_SHIELD'}
 assert(E.slotKind('Zweihandwaffe - Stärke')=='TWOHAND')
 assert(E.slotMatches(E.slotKind('Enchant 2H Weapon - Agility'),twohand))
 assert(not E.slotMatches('TWOHAND',sword) and not E.slotMatches('WEAPON',shield))
 assert(E.slotMatches('SHIELD',shield) and not E.slotMatches('OFFHAND',shield))
 assert(E.slotMatches(E.slotKind('Armschiene - Ausdauer'),{slot=9,link='item:903:0'}))
 assert(E.slotKind('Brillantes Zauberöl')==nil and E.slotKind('Runed Arcanite Rod')==nil)`);

check('Enchant page matches learned guild recipes to worn gear, presents makers and materials without sharing equipment',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local E,T,G=S.Enchantments,S.Workshop,S.Guild
 local gearLink='|cff00ff00|Hitem:900:0:0:0|h[Testschwert]|h|r'
 GetInventoryItemLink=function(_,slot) if slot==16 then return gearLink end end
 C_Item.GetItemInfoInstant=function()return 900,'Waffe','Schwert','INVTYPE_WEAPONMAINHAND',9000,2,7 end
 ItemLocation={CreateFromEquipmentSlot=function(_,slot)return {slot=slot} end}
 C_Item.GetItemGUID=function(loc)return 'Item-guid-'..loc.slot end
 C_TradeSkillUI.IsEnchantTargetValid=function(id,guid)assert(guid=='Item-guid-16');return id==201 end
 local now=NOW;local profession={name='Verzauberkunst',rank=300,maximum=300,scannedAt=now,recipes={
  [201]={name='Waffe - Stärke',learned=true},[202]={name='Schild - Ausdauer',learned=true},[203]={name='Waffe - Beweglichkeit',learned=true},[204]={name='Waffe - Unbekannt',learned=false}}}
 S.db.guilds[G.key].members['Bert Rose']={professions={[333]=profession},events={},signups={}}
 T.cache().catalogs['Bert Rose']={entries={[201]={id=201,professionID=333,name='Waffe - Stärke',scannedAt=now,reagents={{itemID=200,count=4}}}}}
 local item=E.equipment()[15];assert(item.slot==16 and item.guid=='Item-guid-16' and item.enchantID==0)
 local rows=E.forItem(item,'');assert(#rows==2 and rows[1].id==201 and rows[1].confirmed and not rows[2].confirmed)
 assert(rows[1].makers[1].name=='Bert Rose' and E.materials(rows[1],rows[1].makers[1])[1].count==4)
 S.UI.toggle();S.UI.select(5);local page=S.UI.pages[5];page.slot=16;S.UI.dirty=true;S.UI.update()
 page.rows[1].scripts.OnClick(page.rows[1]);S.UI.update()
 assert(page.maker:GetText():find('Bert Rose',1,true) and page.materials.rows[1].itemIcon.itemID==200)
 assert(page.detailTitle:GetText()=='Waffe - Stärke')
 gearLink='item:900:1234:0';S.refresh();S.UI.update();assert(page.equippedStatus:GetText():find('Bereits verzaubert',1,true))
 assert(S.UI.mapButton:GetWidth()==28 and not T.encode('C',NOW):find('Item-guid-16',1,true))`,{full:true});

check('Selecting legs shows only leg enchants even when native validation accepts every recipe',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local E,G=S.Enchantments,S.Guild
 GetInventoryItemLink=function(_,slot) if slot==1 or slot==5 or slot==7 then return 'item:'..(900+slot)..':0' end end
 C_Item.GetItemInfoInstant=function(link)
    local id=tonumber(link:match('item:(%d+)'));return id,'Rüstung','Stoff',({[901]='INVTYPE_HEAD',[905]='INVTYPE_CHEST',[907]='INVTYPE_LEGS'})[id],9000,4,1
 end
 ItemLocation={CreateFromEquipmentSlot=function(_,slot)return {slot=slot} end}
 C_Item.GetItemGUID=function(loc)return 'Item-guid-'..loc.slot end
 C_TradeSkillUI.IsEnchantTargetValid=function()return true end
 local p={name='Verzauberkunst',rank=300,maximum=300,scannedAt=NOW,recipes={
    [201]={name='Beine - Stärke',learned=true},[202]={name='Brust - Ausdauer',learned=true},
    [203]={name='Kopf - Beweglichkeit',learned=true},[204]={name='Schild - Abwehr',learned=true},
    [205]={name='Kopf oder Beine - Schutz',learned=true},[206]={name='Brillantes Zauberöl',learned=true},
    [207]={name='Arkanum des Schutzes',learned=true},[208]={name='Unbekannter Effekt',learned=true}}}
 C_Spell={GetSpellDescription=function(id) if id==207 then return 'Verzaubert einen Gegenstand, der am Kopf oder an den Beinen getragen wird.' end end}
 C_TradeSkillUI.GetRecipeInfo=function(id)return {isEnchantingRecipe=id==207} end
 S.db.guilds[G.key].members['Bert Rose']={professions={[333]=p},events={},signups={}}
 S.UI.toggle();S.UI.select(5);local page=S.UI.pages[5]
 for _,b in ipairs(page.gear) do if b.slot==7 then b.scripts.OnClick(b);break end end
 S.UI.update();local visible={};for _,b in ipairs(page.rows) do if b:IsShown() then visible[b.recipe.id]=true end end
 assert(visible[201] and visible[205] and visible[207])
 assert(not visible[202] and not visible[203] and not visible[204] and not visible[206] and not visible[208])
 for _,b in ipairs(page.gear) do if b.slot==5 then b.scripts.OnClick(b);break end end
 S.UI.update();assert(page.rows[1].recipe.id==202 and not page.rows[2]:IsShown())
 `,{full:true});

check('Enchantments display German effect descriptions even when Forever returns English',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local E,G=S.Enchantments,S.Guild
 local descriptions={
   [201]='Permanently enchant a cloak to give 30 additional armor.',
   [202]='Permanently enchant a cloak to increase fire resistance by 7.',
   [203]='Permanently enchant a cloak to sometimes release an unknown effect.',
   [204]='Verzaubert einen Umhang dauerhaft und erhöht die Rüstung um 50.',
   [205]='Permanently enchant a cloak to give 1% dodge chance.',
   [206]='Permanently enchant a cloak to give 5 additional armor.'}
 C_Spell={GetSpellDescription=function(id)return descriptions[id] end}
 C_TradeSkillUI.GetRecipeDescription=function(id)if id==206 then return 'Verzaubert einen Umhang dauerhaft und erhöht die Rüstung um 5.' end end
 GetInventoryItemLink=function(_,slot)if slot==15 then return 'item:915:0' end end
 C_Item.GetItemInfoInstant=function()return 915,'Rüstung','Stoff','INVTYPE_CLOAK',9000,4,1 end
 local recipes={};for id in pairs(descriptions)do recipes[id]={name='Umhang - Verteidigung '..id,learned=true}end
 S.db.guilds[G.key].members['Bert Rose']={professions={[333]={name='Verzauberkunst',rank=300,maximum=300,scannedAt=NOW,recipes=recipes}},events={},signups={}}
 S.UI.toggle();S.UI.select(5);local page=S.UI.pages[5];page.slot=15;S.UI.dirty=true;S.UI.update()
 local details;page.detail.set=function(_,value) details=value end
 page.recipeID=201;S.UI.dirty=true;S.UI.update()
 assert(details:find('+30 Rüstung',1,true) and not details:find('Permanently',1,true))
 assert(E.displayDescription(202):find('+7 Feuerwiderstand',1,true))
 assert(not E.displayDescription(203):find('unknown effect',1,true))
 assert(E.displayDescription(204)==descriptions[204]);assert(E.displayDescription(205):find('+1% Ausweichchance',1,true))
 assert(E.displayDescription(206)==C_TradeSkillUI.GetRecipeDescription(206))
 assert(E.description(201)==descriptions[201]) -- Slot detection still has access to the original game data.
 `,{full:true});

check('Workshop quotes requested item quantities, merges duplicate reagents, and exposes item tooltip',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN')
 C_TradeSkillUI.GetRecipeSchematic=function(id) return {outputItemID=id+1000,quantityMin=2,quantityMax=3,
   reagentSlotSchematics={{required=true,quantityRequired=3,reagents={{itemID=200}}},{required=true,quantityRequired=1,reagents={{itemID=200}}}}} end
 assert(ScanForTest());local T=S.Workshop;local recipe=T.localCatalog()[100]
 local quote=T.quote(recipe,5);assert(quote.crafts==3 and quote.min==6 and quote.max==9 and #quote.materials==1 and quote.materials[1].count==12)
 S.UI.toggle();S.UI.select(2);local page=S.UI.pages[2];page.selected=100;S.UI.dirty=true;S.UI.update()
 assert(page.product.itemIcon.itemID==1100 and page.materials.rows[1].itemIcon.itemID==200)
 assert(page.quantity.hint:GetText()=='Gewünschte Stückzahl' and page.quantity.hint:GetWidth()>=200)
 GameTooltip.SetHyperlink=function(self,link) self.link=link end
 page.materials.rows[1].itemIcon.scripts.OnEnter(page.materials.rows[1].itemIcon)
 assert(GameTooltip.link=='item:200')
 S.UI.select(3);assert(S.UI.tabs[3].label:GetText()=='Aufträge')`,{full:true});

check('Material requests require an explicit publication, even for recipes that can raise skill',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN')
 C_TradeSkillUI.GetBaseProfessionInfo=function()return {professionID=164,professionName='Schmiedekunst',skillLevel=299,maxSkillLevel=300} end
 C_TradeSkillUI.GetRecipeInfo=function(id)return {name='Skillrezept',learned=id==100,canSkillUp=true,relativeDifficulty=1,maxTrivialLevel=300} end
 ScanForTest();local T=S.Workshop
 T.cache().catalogs['Bert Rose']={entries={[100]={id=100,name='Skillrezept',professionID=164,professionName='Schmiedekunst',skillUp=true,scannedAt=NOW,reagents={{itemID=200,count=3}}}}}
 assert(#T.materialNeeds('')==0 and #T.materialNeeds('item:200')==0)
 assert(not T.skillPlan(100,5)) -- unknown bank, no false claim of shortage
 S.character.lastBank=NOW;assert(T.skillPlan(100,5))
 assert(T.own().needs[200].amount==6) -- 15 needed, 9 personal inventory
 local rows=T.materialNeeds('item:200');assert(#rows==1 and rows[1].people[S.me].amount==6 and not rows[1].people['Bert Rose'])
 T.cache().orders['Bert Rose']={orders={},replies={},needs={[200]={amount=4,note='Für meinen Beruf'}}}
 rows=T.materialNeeds('item:200');assert(rows[1].people['Bert Rose'].amount==4)
 assert(T.setNeed(200,20,'Runenstoff zum Skillen'));assert(T.setNeed(200,0,''));assert(T.own().needs[200]==nil)
 rows=T.materialNeeds('item:200');assert(#rows==1 and not rows[1].people[S.me] and rows[1].people['Bert Rose'].amount==4)
 T.cache().orders['Bert Rose'].needs={};assert(#T.materialNeeds('item:200')==0)
 S.UI.toggle();S.UI.select(2);local page=S.UI.pages[2];page.mode='MATERIALS';page.search:SetText('item:200');S.UI.update()
 assert(page.selected==200 and page.quantity:GetText()=='')
 `,{full:true});

check('Material requests can be withdrawn singly or as a whole skill plan, preserving other requests',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local T=S.Workshop
 local own=T.own();own.needs[200]={amount=3,note='Schmiedekunst: Hammer (Skillen)'}
 own.needs[201]={amount=2,note='Schmiedekunst: Hammer (Skillen)'}
 own.needs[202]={amount=1,note='Unabhängiges Gesuch'}
 T.cache().orders['Bert Rose']={orders={},replies={},needs={[200]={amount=7,note='Eigenes Gesuch'}}}
 S.UI.toggle();S.UI.select(2);local page=S.UI.pages[2];page.mode='MATERIALS';page.search:SetText('item:200');S.UI.update()
 assert(page.withdrawNeed:IsShown() and page.withdrawNeedPlan:IsShown())
 page.withdrawNeedPlan.scripts.OnClick(page.withdrawNeedPlan);S.UI.update()
 assert(not own.needs[200] and not own.needs[201] and own.needs[202].amount==1)
 assert(T.materialNeeds('item:200')[1].people['Bert Rose'].amount==7)
 page.search:SetText('item:202');S.UI.update();assert(page.withdrawNeed:IsShown() and not page.withdrawNeedPlan:IsShown())
 page.withdrawNeed.scripts.OnClick(page.withdrawNeed);S.UI.update();assert(not own.needs[202])
 C_TradeSkillUI.GetBaseProfessionInfo=function()return {professionID=164,professionName='Schmiedekunst',skillLevel=299,maxSkillLevel=300} end
 C_TradeSkillUI.GetRecipeInfo=function(id)return {name='Skillrezept',learned=id==100,canSkillUp=true,relativeDifficulty=1,maxTrivialLevel=300} end
 assert(ScanForTest());S.character.lastBank=NOW
 assert(T.setNeed(200,2,'Manueller Bedarf'));assert(T.skillPlan(100,5));assert(own.needs[200].amount==6)
 local key,n=T.needSkillPlan(200);assert(n==1);assert(T.withdrawSkillPlanNeeds(key))
 assert(own.needs[200].amount==2 and own.needs[200].note=='Manueller Bedarf')
 `,{full:true});

check('Grey, trivial-at-current-rank and old unverified skill recipes cannot create skill plans',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local T=S.Workshop
 C_TradeSkillUI.GetBaseProfessionInfo=function()return {professionID=164,professionName='Schmiedekunst',skillLevel=299,maxSkillLevel=300} end
 C_TradeSkillUI.GetAllRecipeIDs=function()return {100,101,102} end
 C_TradeSkillUI.GetRecipeInfo=function(id)
    return {name='Rezept '..id,learned=true,canSkillUp=true,relativeDifficulty=id==100 and 3 or 1,maxTrivialLevel=id==101 and 299 or 300}
 end
 assert(ScanForTest())
 local rows=T.skillRecipes('');assert(#rows==1 and rows[1].id==102)
 assert(not T.skillPlan(100,1) and not T.skillPlan(101,1))
 S.character.professions[164].recipes[102].skillVerified=nil
 assert(#T.skillRecipes('')==0 and not T.skillPlan(102,1))
 assert(#T.materialNeeds('')==0)
 `,{full:true});

check('Two isolated player stores exchange an order through the complete workflow',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local T,G,W=S.Workshop,S.Guild,S.Wire;local key=G.key
 local function player(name)
   S.me=name;S.db={settings={share=true,brightness=.025},guilds={[key]={members={}}}}
   S.character={professions={},guildData={[key]={events={},signups={}}}}
   T.context(key);return {db=S.db,character=S.character,name=name}
 end
 local function use(p) S.db=p.db;S.character=p.character;S.me=p.name;T.context(key) end
 local requester=player('Anna Rose');local crafter=player('Bert Rose');assert(ScanForTest())
 local function deliver(payload,sender,receiver,prefix,token)
   use(receiver);for _,part in ipairs(W.chunks(payload,token)) do assert(T.message(prefix,part,'GUILD',sender.name)) end
 end
 local function send(sender,receiver,kind,token)
   use(sender);local payload=T.encode(kind,NOW);deliver(payload,sender,receiver,kind=='C' and T.catalogPrefix or T.orderPrefix,token)
 end
 send(crafter,requester,'C','Catalog1')
 assert(#T.findCrafts('Testschwert')==1 and T.findCrafts('item:1100')[1].crafters[1].name=='Bert Rose')
 assert(T.order(100,'Bert Rose',4));local id=next(T.own().orders)
 assert(T.own().orders[id].materials[1].count==12 and not T.transition(id,'MATERIALS_SENT'))
 local function notify(sentState)
   S.UI.update();assert(not S.UI.orderNotice,'An order popup was created')
   assert(S.UI.mapButton.orderBadge:IsShown() and S.UI.unreadOrderCount==1)
   local found=false;for _,r in ipairs(T.orders()) do if r.state==sentState then found=true end end;assert(found)
   assert(not S.UI.frame or not S.UI.frame:IsShown())
   S.UI.mapButton.scripts.OnClick(S.UI.mapButton)
   assert(S.UI.frame:IsShown() and S.UI.tab==3 and not S.UI.mapButton.orderBadge:IsShown())
   S.UI.frame:Hide()
 end
 local beforeNotice=FRAME_COUNT
 send(requester,crafter,'O','Order1');assert(T.orders()[1].incoming and FRAME_COUNT==beforeNotice)
 assert(T.own().unreadOrders[id]);use(crafter);S.UI.refreshOrderBadge();assert(S.UI.mapButton.orderBadge:IsShown());notify('OPEN')
 send(requester,crafter,'O','Order1Repeat');S.UI.update();assert(not S.UI.mapButton.orderBadge:IsShown())
 assert(not T.transition(id,'CRAFTED'));assert(T.transition(id,'ACCEPTED'))
 send(crafter,requester,'O','Reply1');notify('ACCEPTED')
 assert(T.transition(id,'MATERIALS_SENT'));assert(not T.transition(id,'CANCELLED'))
 send(requester,crafter,'O','Order2');notify('MATERIALS_SENT')
 assert(T.transition(id,'MATERIALS_RECEIVED'));send(crafter,requester,'O','Reply2');notify('MATERIALS_RECEIVED')
 use(crafter);assert(T.transition(id,'CRAFTED'));send(crafter,requester,'O','Reply3');notify('CRAFTED')
 use(crafter);assert(T.transition(id,'SHIPPED'));send(crafter,requester,'O','Reply4');notify('SHIPPED')
 assert(T.transition(id,'RECEIVED'));send(requester,crafter,'O','Order3');notify('RECEIVED')
 use(requester);assert(T.transition(id,'ARCHIVE'));assert(#T.orders()==0)
 assert(T.order(100,'Bert Rose',1));local cancelled=next(T.own().orders)
 send(requester,crafter,'O','Order4');notify('OPEN')
 use(requester);assert(T.transition(cancelled,'CANCELLED'));send(requester,crafter,'O','Order5');notify('CANCELLED')
 use(requester);assert(T.transition(cancelled,'ARCHIVE'));assert(T.order(100,'Bert Rose',1));local declined=next(T.own().orders)
 send(requester,crafter,'O','Order6');notify('OPEN');assert(T.transition(declined,'DECLINED'))
 send(crafter,requester,'O','Reply5');notify('DECLINED')
 assert(T.transition(declined,'ARCHIVE'));assert(T.order(100,'Bert Rose',1));assert(T.order(100,'Bert Rose',2))
 send(requester,crafter,'O','Order7');S.UI.update()
 assert(S.UI.unreadOrderCount==2 and S.UI.mapButton.orderCount:GetText()=='2')
 S.UI.mapButton.scripts.OnClick(S.UI.mapButton);assert(not S.UI.mapButton.orderBadge:IsShown() and S.UI.tab==3)`,{full:true});

check('Manufacturer search reuses its index and invalidates on new data and closing the window',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');ScanForTest();local G,T,W=S.Guild,S.Workshop,S.Wire
 S.UI.toggle();S.UI.select(2)
 local first=T.findCrafts('');local index=T.craftIndex;assert(#first>0 and index)
 assert(T.findCrafts('Testschwert')[1] and T.craftIndex==index)
 local localRecipe=T.localCatalog()[100]
 local lines={};W.row(lines,'H',2,G.key,'Bert Rose',NOW,'C',0)
 W.row(lines,'C',100,164,'Blacksmithing','Test Sword',localRecipe.output,1,1,0,NOW,'200:3');W.row(lines,'Z',3)
 for _,packet in ipairs(W.chunks(table.concat(lines,'\\n'),'IndexPeer')) do G.message(T.catalogPrefix,packet,'GUILD','Bert Rose') end
 assert(not T.craftIndex)
 local rows=T.findCrafts('Test Sword');assert(#rows==1 and #rows[1].crafters==2)
 S.UI.frame:Hide();assert(not T.craftIndex)
 `,{full:true});
check('Multilingual tailoring and enchantment snapshots arrive intact from a guild peer',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local T,G,W=S.Workshop,S.Guild,S.Wire;local key=G.key
 local receiver={db=S.db,character=S.character,name=S.me}
 local sender='Bert Rose'
 S.db={settings={share=true,brightness=.025},guilds={[key]={members={}}}}
 S.me=sender;S.character={guildData={[key]={events={},signups={}}},professions={}}
 T.context(key)
 local tailoring={name='Schneiderei',rank=200,maximum=300,scannedAt=NOW,recipes={}}
 local enchanting={name='Verzauberkunst',rank=200,maximum=300,scannedAt=NOW,recipes={}}
 for i=1,36 do
    tailoring.recipes[1000+i]={name='Grüner Überwurf '..i,learned=true,output=5000+i,quantityMin=1,quantityMax=1,reagents={{itemID=200,count=2}},category={'Rüstung','Umhänge'}}
    enchanting.recipes[2000+i]={name='Handschuhe - Überragende Stärke '..i,learned=true,reagents={{itemID=201,count=1}},category={'Verzauberungen','Handschuhe'}}
 end
 S.character.professions={[197]=tailoring,[333]=enchanting};S.db.characters={[sender]=S.character};T.invalidateCategories(true)
 local profile=W.encode(G.own(),key,sender,NOW);local catalog=T.encode('C',NOW);local categories=T.encode('K',NOW)
 S.db=receiver.db;S.character=receiver.character;S.me=receiver.name;T.context(key);T.invalidateCategories(true)
 for i,packet in ipairs({{G.prefix,profile},{T.catalogPrefix,catalog},{T.categoryPrefix,categories}}) do
    for _,chunk in ipairs(W.chunks(packet[2],'Peer'..i)) do
        assert(utf8.len(chunk),'Invalid native packet');G.message(packet[1],chunk,'GUILD',sender)
    end
 end
 assert(G.profiles()[sender].professions[197].recipes[1001].name=='Grüner Überwurf 1')
 local matches=T.findCrafts('item:5001');assert(#matches==1 and matches[1].crafters[1].name==sender)
 assert(S.Enchantments.guildRecipes()[2001].makers[sender].reagents[1].itemID==201)
 assert(T.categoryIndex()[197][1001].path[2]=='Umhänge')
 `,{full:true});

check('Workshop rejects stale makers, malformed payloads, and unauthorized state changes',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');ScanForTest();local T,G,W=S.Workshop,S.Guild,S.Wire
 local r=T.localCatalog()[100];r.scannedAt=NOW-8*86400
 T.cache().catalogs['Bert Rose']={entries={[100]=r}}
 assert(not T.order(100,'Bert Rose',2))
 r.scannedAt=NOW;assert(T.order(100,'Bert Rose',2));local id=next(T.own().orders)
 assert(not T.transition(id,'SHIPPED'));assert(T.transition(id,'CANCELLED'))
 local payload=T.encode('O',NOW);assert(T.decode(payload,S.me,'O',NOW))
 assert(not T.decode(payload,'Bert Rose','O',NOW));assert(not T.decode(payload:sub(1,-2),S.me,'O',NOW))
 S.db.guilds[G.key].policy={author='Bert Rose',revision=1,recipesRead=99,recipesWrite=1,calendarRead=99,calendarWrite=99,adminRead=0}
 assert(not T.setNeed(200,20,'Test'));assert(not T.order(100,'Bert Rose',2))`,{full:true});
check('Own profession scans do not mistake linked recipes for player knowledge',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');assert(ScanForTest())
 local old=S.character.professions[164]
 C_TradeSkillUI.IsTradeSkillLinked=function()return true end
 assert(not ScanForTest() and S.character.professions[164]==old)
 C_TradeSkillUI.IsTradeSkillLinked=function()return false end
 C_TradeSkillUI.GetRecipeInfo=function()return nil end
 assert(not ScanForTest() and S.character.professions[164]==old)`,{full:true});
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
 S.ruleset='pvp';assert(not S.Access.can('managePermissions'))
 S.ruleset='normal';assert(S.Access.can('managePermissions'))
 S.me='Magickid Irgendwer';G.roster[S.me]={rankIndex=99};assert(not S.Access.can('managePermissions'))`,{full:true});
check('Forever rule detection preserves legacy data and isolates other ruleset stores',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G,C=S.Guild,S.Client;local root=SalonAddonDB
 assert(S.ruleset=='normal' and S.db==root and root.storageScope:find('@normal',1,true))
 assert(ScanForTest());local original=S.character;local key=G.key
 G.own().events['Anna Rose:1:1']={title='PvE-Termin',startAt=NOW+3600,kind='EVENT'}
 C_GameRules.IsGameRuleActive=function(rule)return rule==Enum.GameRule.PvPRuleset end
 G.key=nil;S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN')
 assert(S.ruleset=='pvp' and S.db~=root and S.character~=original and G.key==key)
 assert(next(S.character.professions)==nil and next(G.own().events)==nil)
 G.own().events['Anna Rose:2:1']={title='PvP-Termin',startAt=NOW+3600,kind='EVENT'}
 C_GameRules.IsGameRuleActive=function()return false end
 G.key=nil;S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN')
 assert(S.db==root and S.character==original and G.own().events['Anna Rose:1:1'] and not G.own().events['Anna Rose:2:1'])
 C_GameRules.IsGameRuleActive=function()return true end;assert(C.ruleset('')=='hardcore')
 C_GameRules=nil;assert(C.ruleset('CAMWOW EU5 Realm 1 PvE')=='normal' and C.ruleset('RP-PvP')=='rppvp')
 `,{full:true});
check('A changed guild rank policy immediately filters previously cached recipes and calendar entries',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G=S.Guild;local guild=S.db.guilds[G.key]
 local name='Cara Rose';local id=name..':1:1'
 guild.members[name]={version='0.6.8',professions={[164]={name='Schmiedekunst',recipes={[100]={learned=true}}}},events={[id]={title='Alt',startAt=NOW+600,kind='EVENT'}},signups={}}
 guild.calendars[name]={sentAt=NOW,revision=1,events={[id]={title='Neu',startAt=NOW+600,kind='EVENT'}},signups={}}
 assert(G.profiles()[name].professions[164] and G.profiles()[name].events[id].title=='Neu')
 guild.policy={author='Bert Rose',revision=1,recipesRead=99,recipesWrite=1,calendarRead=99,calendarWrite=1,adminRead=0}
 assert(next(G.profiles()[name].professions)==nil and next(G.profiles()[name].events)==nil)
 guild.policy.recipesWrite=99;guild.policy.calendarWrite=99
 assert(G.profiles()[name].professions[164] and G.profiles()[name].events[id])
 `,{full:true});
check('A forged leader policy from an ordinary member is ignored',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G=S.Guild
 local p={professions={},events={},signups={},policy={revision=10,recipesRead=0,recipesWrite=0,calendarRead=0,calendarWrite=0,adminRead=99}}
 local data=S.Wire.encode(p,G.key,'Cara Rose',NOW)
 for _,chunk in ipairs(S.Wire.chunks(data,'x')) do G.message(G.prefix,chunk,'GUILD','Cara Rose') end
 assert(S.db.guilds[G.key].policy==nil)
 data=S.Wire.encode(p,G.key,'Bert Rose',NOW)
 for _,chunk in ipairs(S.Wire.chunks(data,'y')) do G.message(G.prefix,chunk,'GUILD','Bert Rose') end
 assert(S.Access.policy().revision==10)`,{full:true});
check('Dungeon and raid events share the calendar, edits retain signups',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G=S.Guild
 assert(G.createEvent('Raid',NOW+3600,'Bitte pünktlich','RAID'))
 local id=next(G.own().events);assert(G.signup(id,'TANK'))
 assert(G.updateEvent(id,'Neuer Raid',NOW+7200,'','RAID'))
 assert(G.own().signups[id]=='TANK' and G.own().events[id].title=='Neuer Raid')
 assert(G.createEvent('Dungeon',NOW+3600,'','DUNGEON'))
 S.UI.toggle();assert(#S.UI.tabs==8)
 for _,tab in ipairs(S.UI.tabs) do assert(tab.label:GetText()~='Dungeons') end
 S.UI.select(6);local calendar=S.UI.pages[6];assert(calendar.eventCount:GetText():find('2 Termine',1,true))
 local dungeon,raid=false,false;for _,row in ipairs(calendar.eventRows) do
    if row.event then dungeon=dungeon or row.event.kind=='DUNGEON';raid=raid or row.event.kind=='RAID' end
 end;assert(dungeon and raid)
 S.UI.openEventEditor(nil,S.Model.events(G.profiles(),NOW)[1]);assert(S.UI.deleteEventButton:IsShown())
 S.UI.openEventEditor({year=2027,month=1,day=15});assert(not S.UI.deleteEventButton:IsShown())
 assert(G.removeEvent(id));assert(not G.signup(id,'TANK'))`,{full:true});
check('Calendar tooltips list roles and character classes and invitations target confirmed online members',`
 local nativeRoster=GetGuildRosterInfo
 GetGuildRosterInfo=function(i)
   local name,rank,index,level,_,zone,note,officer,online=nativeRoster(i)
   local class=({{'Krieger','WARRIOR'},{'Priester','PRIEST'},{'Magier','MAGE'}})[i]
   return name,rank,index,level,class[1],zone,note,officer,online,nil,class[2]
 end
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G=S.Guild
 assert(G.createEvent('Burg Shadowfang',NOW+3600,'Treffpunkt','DUNGEON',33,5))
 local id=next(G.own().events);assert(G.signup(id,'TANK'))
 G.roster['Dora Rose']={rankIndex=1,online=true,className='Jäger',classFile='HUNTER'};G.roster['Eli Rose']={rankIndex=1,online=true,className='Druide',classFile='DRUID'}
 G.roster['Fia Rose']={rankIndex=1,online=false,className='Paladin',classFile='PALADIN'}
 local calendars=S.db.guilds[G.key].calendars
 calendars['Bert Rose']={events={},signups={[id]='HEALER'},signupTimes={[id]=NOW+1},sentAt=NOW,revision=1}
 calendars['Dora Rose']={events={},signups={[id]='DAMAGER'},signupTimes={[id]=NOW+2},sentAt=NOW,revision=1}
 calendars['Cara Rose']={events={},signups={[id]='DAMAGER'},signupTimes={[id]=NOW+3},sentAt=NOW,revision=1}
 calendars['Eli Rose']={events={},signups={[id]='HEALER'},signupTimes={[id]=NOW+4},sentAt=NOW,revision=1}
 calendars['Fia Rose']={events={},signups={[id]='HEALER'},signupTimes={[id]=NOW+5},sentAt=NOW,revision=1}
 local tooltipLines={}
 GameTooltip.SetText=function(_,value)tooltipLines={value}end
 GameTooltip.AddLine=function(_,value)tooltipLines[#tooltipLines+1]=value end
 local invites={};C_PartyInfo={CanInvite=function()return true end,InviteUnit=function(name)invites[#invites+1]=name end}
 GetNumGroupMembers=function()return 2 end;UnitInParty=function(name)return name=='Dora Rose' end
 S.UI.toggle();S.UI.select(6);local page=S.UI.pages[6]
 local details;local originalSet=page.detail.set
 page.detail.set=function(self,data)details=data;originalSet(self,data)end
 S.UI.dirty=true;S.UI.update()
 assert(G.roster['Bert Rose'].classFile=='PRIEST' and G.roster['Bert Rose'].className=='Priester')
 assert(details:find('Heiler 1/1',1,true) and details:find('Reserve',1,true))
 assert(page.participantRows[2].name:GetText():find('Bert Rose',1,true) and page.participantRows[2].class:GetText():find('Priester',1,true) and page.participantRows[2].icon:GetText():find('ClassIcon_Priest',1,true))
 assert(page.participantRows[3].name:GetText():find('Dora Rose',1,true) and page.participantRows[3].class:GetText():find('Jäger',1,true) and page.participantRows[4].class:GetText():find('Magier',1,true))
 assert(page.participantRows[5].status:GetText()=='Reserve' and page.participantCount:GetText()=='1–5 / 6')
 page.participantNext.scripts.OnClick(page.participantNext);S.UI.update()
 assert(page.participantRows[5].name:GetText():find('Fia Rose',1,true) and page.participantRows[5].class:GetText():find('Paladin',1,true))
 assert(details:find('Priester ×1',1,true) and details:find('Jäger ×1',1,true) and details:find('Magier ×1',1,true))
 local dayButton;for _,b in ipairs(page.cells) do if b.day==page.day then dayButton=b end end
 dayButton.scripts.OnEnter(dayButton);local tip=table.concat(tooltipLines,' ')
 assert(tip:find('Burg Shadowfang',1,true) and tip:find('Heiler (1/1)',1,true) and tip:find('Bert Rose · Priester',1,true) and tip:find('Eli Rose · Druide',1,true))
 dayButton.scripts.OnLeave(dayButton);assert(not GameTooltip:IsShown())
 page.eventRows[1].scripts.OnEnter(page.eventRows[1]);assert(table.concat(tooltipLines,' '):find('Bert Rose',1,true))
 page.eventRows[1].scripts.OnLeave(page.eventRows[1]);assert(not GameTooltip:IsShown())
 assert(page.invite:IsShown() and #invites==0)
 page.invite.scripts.OnClick(page.invite);assert(#invites==1 and invites[1]=='Bert Rose')
 C_PartyInfo.CanInvite=function()return false end;page.invite.scripts.OnClick(page.invite);assert(#invites==1)
 C_PartyInfo.CanInvite=function()return true end;GetNumGroupMembers=function()return 5 end
 page.invite.scripts.OnClick(page.invite);assert(#invites==1)
 assert(G.createEvent('Gildenabend',NOW+7200,'','EVENT'));S.UI.update()
 dayButton.scripts.OnEnter(dayButton);local multiple=table.concat(tooltipLines,' ')
 assert(multiple:find('Burg Shadowfang',1,true) and multiple:find('Gildenabend',1,true))
 dayButton.scripts.OnLeave(dayButton)
 page.eventRows[2].scripts.OnEnter(page.eventRows[2]);local single=table.concat(tooltipLines,' ')
 assert(single:find('Gildenabend',1,true) and not single:find('Burg Shadowfang',1,true))
 `,{full:true});

check('Opening the calendar and instance selector never invokes native LFG or map discovery',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN')
 local nativeCalls=0
 C_LFGInfo={GetLevelUpInstances=function()nativeCalls=nativeCalls+1;return {} end,GetDungeonInfo=function()nativeCalls=nativeCalls+1 end}
 GetLFGDungeonInfo=function()nativeCalls=nativeCalls+1 end
 GetRealZoneText=function()nativeCalls=nativeCalls+1;return 'Unexpected' end
 S.UI.toggle();S.UI.select(6)
 assert(nativeCalls==0,'Calendar invoked native LFG or map discovery')
 S.UI.openEventEditor({year=2027,month=1,day=15})
 local editor=S.UI.editor
 assert(nativeCalls==0 and editor.instanceRows[1].instance)
 assert(#S.Client.instanceCatalog('DUNGEON')==28 and #S.Client.instanceCatalog('RAID')==3)
 `,{full:true});

check('The calendar day grid creates no nested buttons or unused icon textures',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN')
 local create=CreateFrame;local extraWidgets=0
 local calendarPage=S.UI.calendarPage
 S.UI.calendarPage=function(page)
    CreateFrame=function(kind,name,parent,template)
        if parent and parent.kind=='Button' and (kind=='Button' or kind=='Texture') then extraWidgets=extraWidgets+1 end
        return create(kind,name,parent,template)
    end
    calendarPage(page);CreateFrame=create
 end
 S.UI.toggle();S.UI.select(6)
 assert(extraWidgets==0,'Calendar created '..extraWidgets..' extra button/texture widgets before any event exists')
 for _,b in ipairs(S.UI.pages[6].cells) do assert(not b.label:GetText():find('|T',1,true)) end
 `,{full:true});

check('New calendar entry opens a compact editor without popup widgets',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');S.UI.toggle();S.UI.select(6)
 local page=S.UI.pages[6];local before=FRAME_COUNT
 page.new.scripts.OnClick(page.new)
 local editor=S.UI.editor
 assert(editor:IsShown())
 assert(FRAME_COUNT-before<=65,'Opening an event allocated '..(FRAME_COUNT-before)..' widgets')
 assert(not editor.datePicker and not editor.timePicker and not editor.instancePicker,'Nested picker frames were created')
 local after=FRAME_COUNT
 editor.cancel.scripts.OnClick(editor.cancel);assert(not editor:IsShown())
 page.new.scripts.OnClick(page.new);assert(editor:IsShown())
 editor.instanceNext.scripts.OnClick(editor.instanceNext);assert(editor.instancePage==2)
 editor.kindButtons[2].scripts.OnClick(editor.kindButtons[2]);assert(editor.kind=='RAID' and editor.instanceRows[1].instance)
 editor.kindButtons[3].scripts.OnClick(editor.kindButtons[3]);assert(editor.kind=='EVENT' and not editor.instanceRows[1]:IsShown())
 assert(FRAME_COUNT==after,'Reopening or changing selectors created more native widgets')
 S.UI.select(1);assert(not editor:IsShown())
 `,{full:true});

check('Dungeon and raid full-text searches filter every page and preserve input focus',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');S.UI.toggle();S.UI.select(6)
 local page=S.UI.pages[6];page.new.scripts.OnClick(page.new)
 local f=S.UI.editor;local before=FRAME_COUNT
 assert(f.instanceSearch:IsShown() and f.instanceCount:GetText():find('28 Treffer',1,true))
 f.instanceNext.scripts.OnClick(f.instanceNext);assert(f.instancePage==2)
 f.instanceSearch.focus=true;f.instanceSearch:SetText('TODES')
 assert(f.instancePage==1 and f.instanceSearch.focus and f.instanceRows[1].instance.id==36)
 assert(not f.instanceRows[2]:IsShown() and f.instanceCount:GetText():find('1 Treffer',1,true))
 f.instanceSearch:SetText('HOEHLEN wehklag');assert(f.instanceRows[1].instance.id==43 and f.instanceSearch.focus)
 f.instanceSearch:SetText('DÜSTER');assert(f.instanceRows[1].instance.id==429)
 f.instanceSearch:SetText('BLACKROCK');assert(f.instanceRows[1].instance and f.instanceRows[2].instance)
 f.instanceSearch:SetText('unbekannt');assert(f.instanceRows[1].custom and f.instanceCount:GetText():find('0 Treffer',1,true))
 f.instanceSearch:SetText('DEADMINES');f.instanceRows[1].scripts.OnClick(f.instanceRows[1]);assert(f.instance.id==36)
 f.kindButtons[2].scripts.OnClick(f.kindButtons[2]);assert(f.instanceSearch:GetText()=='' and not f.instance)
 f.instanceSearch:SetText('HYJAL summit');assert(f.instanceRows[1].instance.id==2981 and not f.instanceRows[2]:IsShown())
 f.instanceSearch:SetText('onyxia');f.instanceRows[1].scripts.OnClick(f.instanceRows[1]);assert(f.instance.id==249)
 f.kindButtons[3].scripts.OnClick(f.kindButtons[3]);assert(not f.instanceSearch:IsShown() and not f.instanceSearch.hint:IsShown())
 f.cancel.scripts.OnClick(f.cancel);page.new.scripts.OnClick(page.new);assert(f.instanceSearch:GetText()=='' and f.instancePage==1)
 assert(FRAME_COUNT==before)
 `,{full:true});

check('Date and time selectors create an instance-specific event with calendar icons',`
 NOW=os.time({year=2027,month=1,day=15,hour=12,min=0,sec=0})
 function time(t) if t then return os.time(t) end;return NOW end
 function date(format,t) return os.date(format,t or NOW) end
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');S.UI.toggle();S.UI.select(6)
 local U,G=S.UI,S.Guild
 local page=U.pages[6]
 for _,b in ipairs(page.cells) do if b.day==16 then b.scripts.OnClick(b);U.update() end end
 page.new.scripts.OnClick(page.new);local f=U.editor
 assert(f.dateInput:GetText()=='16.01.2027')
 assert(f.instanceRows[1].instance)
 local instance=f.instanceRows[1].instance
 f.instanceRows[1].scripts.OnClick(f.instanceRows[1])
 assert(f.instance.id==instance.id and not f.titleInput:IsShown())
 f.dateNext.scripts.OnClick(f.dateNext);assert(f.dateInput:GetText()=='17.01.2027')
 f.timeNext.scripts.OnClick(f.timeNext);assert(f.timeInput:GetText()=='20:15')
 f.timeInput:SetText('21:35');assert(f.timeInput:GetText()=='21:35')
 f.save.scripts.OnClick(f.save);assert(not f:IsShown())
 local id,event=next(G.own().events)
 assert(event.instanceID==instance.id and event.capacity==instance.capacity and event.title==instance.name)
 assert(date('%d.%m.%Y %H:%M',event.startAt)=='17.01.2027 21:35')
 assert(page.day==17 and page.month==1 and page.year==2027)
 local found=false
 for _,b in ipairs(page.cells) do if b.day==17 then
    assert(b.label:GetText():find('|T'..instance.icon..':18:18|t',1,true))
    b.scripts.OnClick(b);U.update();found=true
 end end
 assert(found and page.eventRows[1].event.id==id and page.eventRows[1].label:GetText():find(instance.icon,1,true))
 page.new.scripts.OnClick(page.new)
 f.kindButtons[3].scripts.OnClick(f.kindButtons[3]);assert(f.titleInput:IsShown())
 f.titleInput:SetText('Gildentreffen');f.timeInput:SetText('21:36');f.save.scripts.OnClick(f.save)
 assert(not f:IsShown())
 for _,b in ipairs(page.cells) do if b.day==17 then assert(b.label:GetText():find('RoseMinimap.blp',1,true)) end end
 assert(page.eventRows[2].label:GetText():find('RoseMinimap.blp',1,true))
 -- Edit and delete through the same editor without allocating new widgets.
 page.eventRows[1].scripts.OnClick(page.eventRows[1]);U.update();page.edit.scripts.OnClick(page.edit)
 assert(f.eventID==id and f.instance.id==instance.id and f.delete:IsShown())
 f.noteInput:SetText('Treffpunkt');f.save.scripts.OnClick(f.save);assert(G.own().events[id].note=='Treffpunkt')
 page.eventRows[1].scripts.OnClick(page.eventRows[1]);U.update();page.edit.scripts.OnClick(page.edit)
 f.delete.scripts.OnClick(f.delete);assert(not G.own().events[id] and not f:IsShown())
 `,{full:true});

check('Dungeon role slots, reserve limits, raid limits and deterministic promotion',`
 local M=S.Model
 local e={kind='DUNGEON',instanceID=36,signups={}}
 for i=1,5 do e.signups[#e.signups+1]={name='DD'..i,role='DAMAGER',at=i} end
 e.signups[#e.signups+1]={name='Tank',role='TANK',at=6}
 e.signups[#e.signups+1]={name='Heiler',role='HEALER',at=7}
 e.signups[#e.signups+1]={name='Extra',role='TANK',at=8}
 M.assignParticipants(e);assert(e.capacity==5 and e.mainCount==5 and e.reserveCount==2 and e.overflowCount==1)
 assert(e.roleCounts.TANK==1 and e.roleCounts.HEALER==1 and e.roleCounts.DAMAGER==3)
 assert(e.signups[4].status=='reserve' and e.signups[5].status=='reserve' and e.signups[8].status=='overflow')
 table.remove(e.signups,1);M.assignParticipants(e);assert(e.signups[3].name=='DD4' and e.signups[3].status=='main')
 local raid={kind='RAID',instanceID=3052,signups={}}
 for i=1,16 do raid.signups[i]={name='R'..i,role='DAMAGER',at=i} end
 M.assignParticipants(raid);assert(raid.capacity==10 and raid.mainCount==10 and raid.reserveCount==5 and raid.overflowCount==1)
 assert(M.eventCapacity('DUNGEON',3039)==10)
 assert(M.eventCapacity('RAID',249)==40)
 `);

check('Compact calendar snapshots preserve instances and signup order; full groups reject new signups',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G,W=S.Guild,S.Wire
 assert(G.createEvent('Die Todesminen',NOW+3600,'','DUNGEON',36,5))
 local id=next(G.own().events)
 for i=1,5 do
   local name='DD '..i;G.roster[name]={rankIndex=4,online=true}
   S.db.guilds[G.key].calendars[name]={sentAt=NOW,revision=1,events={},signups={[id]='DAMAGER'},signupTimes={[id]=NOW-20+i}}
 end
 assert(not G.signup(id,'DAMAGER'))
 assert(G.signup(id,'TANK'));assert(G.own().signupTimes[id]==NOW)
 local data=W.encodeCalendar(G.own(),G.key,S.me,NOW)
 local snapshot=W.decodeCalendar(data,G.key,S.me,NOW)
 assert(snapshot.events[id].instanceID==36 and snapshot.events[id].capacity==5 and snapshot.signupTimes[id]==NOW)
 assert(W.decode(W.encode(G.own(),G.key,S.me,NOW),G.key,S.me,NOW).events[id])
 assert(not W.decodeCalendar(data,G.key,'Bert Rose',NOW))
 assert(G.signup(id,nil))
 assert(not G.own().signups[id])
 `,{full:true});

check('Calendar snapshots arrive independently of professions and older revisions cannot restore deleted events',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G,W=S.Guild,S.Wire
 local id='Bert Rose:123:1'
 local p={events={[id]={title='Onyxias Hort',kind='RAID',startAt=NOW+3600,instanceID=249,capacity=40}},signups={},signupTimes={},calendarRevision=2}
 local data=W.encodeCalendar(p,G.key,'Bert Rose',NOW)
 for _,chunk in ipairs(W.chunks(data,'cal1')) do G.message(G.calendarPrefix,chunk,'GUILD','Bert Rose') end
 assert(G.profiles()['Bert Rose'].events[id].instanceID==249)
 p.events={};p.calendarRevision=3
 for _,chunk in ipairs(W.chunks(W.encodeCalendar(p,G.key,'Bert Rose',NOW),'cal2')) do G.message(G.calendarPrefix,chunk,'GUILD','Bert Rose') end
 assert(not G.profiles()['Bert Rose'].events[id])
 for _,chunk in ipairs(W.chunks(data,'cal3')) do G.message(G.calendarPrefix,chunk,'GUILD','Bert Rose') end
 assert(not G.profiles()['Bert Rose'].events[id])
 `,{full:true});

check('Raid and event login reminders are shown once per stage even for guildmates without signups',`
 NOW=os.time({year=2027,month=1,day=15,hour=12,min=0,sec=0})
 function time(t) if t then return os.time(t) end;return NOW end
 function date(format,t) return os.date(format,t or NOW) end
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G=S.Guild
 local events={['Bert Rose:1:1']={title='Onyxia',kind='RAID',startAt=NOW+86400},
    ['Bert Rose:1:2']={title='Gildenabend',kind='EVENT',startAt=NOW+3600},
    ['Bert Rose:1:3']={title='Dungeon',kind='DUNGEON',startAt=NOW+3600}}
 S.db.guilds[G.key].calendars['Bert Rose']={events=events,signups={},signupTimes={},sentAt=NOW,revision=1}
 CLOCK=CLOCK+3;S.checkLoginReminders()
 local records=S.character.guildData[G.key].reminders
 assert(records['Bert Rose:1:1'].before and records['Bert Rose:1:2'].today and not records['Bert Rose:1:3'])
 assert(S.UI.calendarWarningFrame:IsShown() and #S.UI.calendarWarnings==1)
 S.checkLoginReminders();assert(#S.UI.calendarWarnings==1)
 NOW=NOW+86400-3600;S.loginReminderDeadline=CLOCK+120;S.checkLoginReminders()
 assert(records['Bert Rose:1:1'].before and records['Bert Rose:1:1'].today and #S.UI.calendarWarnings==2)
 `,{full:true});

check('Sender validation rejects nonguild and visible chat channels',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G=S.Guild
 local p={professions={},events={},signups={}}
 local data=S.Wire.encode(p,G.key,'Intruder Rose',NOW)
 for _,chunk in ipairs(S.Wire.chunks(data,'t')) do G.message(G.prefix,chunk,'GUILD','Intruder Rose') end
 assert(not S.db.guilds[G.key].members['Intruder Rose'])
 G.message(G.prefix,'Q','WHISPER','Bert Rose');assert(G.sendAt~=nil)`,{full:true});
check('Queue retries server throttling and sends invisible addon data only',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');ScanForTest();local G=S.Guild
 G.publish();local index=G.queueIndex;SEND_RESULT=3;G.tick(.2);assert(G.queueIndex==index)
 SEND_RESULT=0;G.tick(.2);assert(G.queueIndex==index)
 CLOCK=CLOCK+1;G.tick(.2);assert(G.queueIndex==index+1)
 for _,sent in ipairs(SENT) do assert(sent[3]=='GUILD' and sent[1]=='SALON1') end`,{full:true});
check('A native send error does not advance recipe or workshop transfers',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');ScanForTest();local G,T=S.Guild,S.Workshop
 local send=C_ChatInfo.SendAddonMessage;local attempts=0
 C_ChatInfo.SendAddonMessage=function()attempts=attempts+1;error('Rejected packet')end
 G.publish();G.tick(.2);assert(G.queueIndex==1 and attempts==1)
 G.tick(.2);assert(G.queueIndex==1 and attempts==1)
 CLOCK=CLOCK+1;C_ChatInfo.SendAddonMessage=send;G.tick(.2);assert(G.queueIndex==2)
 G.queue={};G.queueIndex=1;G.calendarAt=nil;T.ordersAt=nil;T.offersAt=nil;T.requestAt=nil;T.catalogAt=CLOCK
 C_ChatInfo.SendAddonMessage=function()attempts=attempts+1;error('Rejected packet')end
 assert(T.tick(false));assert(T.queues[T.catalogPrefix].index==1)
 CLOCK=CLOCK+1;C_ChatInfo.SendAddonMessage=send;assert(T.tick(false));assert(T.queues[T.catalogPrefix].index==2)
 `,{full:true});
check('Repeated guild queries do not restart an in-flight snapshot or postpone the next one',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');ScanForTest();local G,T=S.Guild,S.Workshop
 G.publish();local first=G.queue[1];G.sendAt=nil
 G.schedule(5);local due=G.sendAt;local catalogDue=T.catalogAt
 G.schedule(50);assert(G.sendAt==due and T.catalogAt==catalogDue)
 T.ordersAt=nil;T.offersAt=nil;T.requestAt=nil;G.calendarAt=nil
 CLOCK=due;G.tick(.2);assert(G.queue[1]==first and G.queueIndex==2 and G.sendAt==due)
 `,{full:true});
check('Hourly guild refresh runs with the window closed, coalesces peer queries and pauses with sharing',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G,T=S.Guild,S.Workshop
 local function clearScheduled()
   G.sendAt=nil;G.calendarAt=nil;G.queue={};G.queueIndex=1;G.calendarQueue={};G.calendarIndex=1
   T.requestAt=nil;T.repeatAt=nil;T.ordersAt=nil;T.offersAt=nil;T.catalogAt=nil;T.categoryAt=nil;T.queues={}
 end
 clearScheduled();local due=G.hourlyAt;assert(due>=CLOCK+3570 and due<=CLOCK+3600)
 local scans=0;S.Client.captureBagRecipes=function()scans=scans+1 end;S.Client.refreshProfessions=function()scans=scans+1 end
 S.Workshop.tickCategoryLookup=function()scans=scans+1 end
 CLOCK=due-1;S.frame.scripts.OnUpdate(nil,.25);assert(#SENT==0 and scans==0)
 CLOCK=due;S.frame.scripts.OnUpdate(nil,.25)
 local prefixes={};for _,packet in ipairs(SENT) do assert(packet[2]=='Q' and packet[3]=='GUILD');prefixes[packet[1]]=true end
 assert(prefixes[G.prefix] and prefixes[G.calendarPrefix] and prefixes[T.catalogPrefix] and prefixes[T.orderPrefix] and prefixes[T.offerPrefix])
 assert(G.sendAt and G.calendarAt and T.catalogAt and T.categoryAt and T.ordersAt and T.offersAt and not S.UI.frame and scans==0)
 local ownDue=G.hourlyAt;CLOCK=CLOCK+100;G.message(G.prefix,'Q','GUILD','Bert Rose')
 assert(G.hourlyAt>ownDue and G.hourlyAt>=CLOCK+3570)
 local peerDue=G.hourlyAt;G.message(G.prefix,'Q:'..S.me,'GUILD','Bert Rose');assert(G.hourlyAt==peerDue)
 clearScheduled();SENT={};S.db.settings.share=false;CLOCK=peerDue+1;S.frame.scripts.OnUpdate(nil,.25);assert(#SENT==0 and scans==0)
 S.db.settings.share=true;S.frame.scripts.OnUpdate(nil,.25);assert(#SENT==5 and G.hourlyAt>CLOCK+3500 and scans==0)
 GUILD=nil;G.context();assert(not G.hourlyAt)
 `,{full:true});
check('Stalled snapshots trigger bounded repair requests addressed only to their sender',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G,T,W=S.Guild,S.Workshop,S.Wire
 local sender='Bert Rose';W.receive(G.transfers,sender,'B:Token:2:181',CLOCK)
 G.sendAt=nil;G.calendarAt=nil;T.requestAt=nil;T.ordersAt=nil;T.offersAt=nil;T.catalogAt=nil;T.categoryAt=nil
 CLOCK=CLOCK+29;G.checkStalledTransfers(CLOCK);assert(#SENT==0)
 CLOCK=CLOCK+10;assert(G.checkStalledTransfers(CLOCK));assert(#SENT==1 and SENT[1][2]=='Q:'..sender and SENT[1][3]=='GUILD')
 CLOCK=CLOCK+10;assert(not G.checkStalledTransfers(CLOCK) and #SENT==1)
 CLOCK=CLOCK+60;assert(G.checkStalledTransfers(CLOCK) and #SENT==2)
 CLOCK=CLOCK+60;assert(not G.checkStalledTransfers(CLOCK) and #SENT==2)
 G.message(G.prefix,'Q:Cara Rose','GUILD',sender);assert(not G.sendAt)
 G.message(G.prefix,'Q:'..S.me,'GUILD',sender);assert(G.sendAt)
 T.catalogAt=nil;G.message(T.catalogPrefix,'Q:Cara Rose','GUILD',sender);assert(not T.catalogAt)
 G.message(T.catalogPrefix,'Q:'..S.me,'GUILD',sender);assert(T.catalogAt)
 `,{full:true});
check('Visible sync status distinguishes empty, completed and partial member data',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G,T=S.Guild,S.Workshop
 local guild=S.db.guilds[G.key]
 guild.members['Bert Rose']={version='0.6.8',sentAt=NOW,receivedAt=NOW,professions={[164]={recipes={[100]={learned=true}}}}}
 T.cache().catalogs['Bert Rose']={sentAt=NOW-1800,entries={[100]={}}}
 G.roster['Cara Rose'].online=true
 G.transfers['Cara Rose']={started=CLOCK,lastProgress=CLOCK,got=2,count=5}
 local report=G.syncReport();assert(report.online==2 and report.onlineProfiles==1 and report.catalogs==1)
 assert(report.members[1].name=='Bert Rose' and report.members[1].recipes==1 and report.members[1].catalog==1)
 assert(report.members[1].profileAt==NOW and report.members[1].catalogAt==NOW-1800)
 assert(report.members[2].name=='Cara Rose' and report.members[2].profileProgress=='2/5')
 S.UI.toggle();S.UI.select(8);local page=S.UI.pages[8]
 assert(page.syncSummary:GetText():find('2 andere Mitglieder online',1,true))
 assert(page.lastSyncDetails:find('2/5 Pakete empfangen',1,true))
 S.UI.frame:Hide();local before=page.lastSyncDetails
 CLOCK=CLOCK+2;G.transfers['Cara Rose'].got=3;S.frame.scripts.OnUpdate(nil,.25)
 assert(page.lastSyncDetails==before)
 `,{full:true});
check('Recent guild addon traffic identifies an online peer even when the roster is stale',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G,T,W=S.Guild,S.Workshop,S.Wire
 local sender='Cara Rose';assert(not G.roster[sender].online)
 local rosterRequests=0;C_GuildInfo.GuildRoster=function()rosterRequests=rosterRequests+1 end
 local p={professions={},events={},signups={}}
 for _,chunk in ipairs(W.chunks(W.encode(p,G.key,sender,NOW),'live')) do G.message(G.prefix,chunk,'GUILD',sender) end
 G.context() -- An outdated roster event must not erase the evidence of incoming traffic.
 local report=G.syncReport();assert(report.online==2 and report.onlineProfiles==1,'receiving member reported offline')
 assert(rosterRequests==1,'native roster refresh must be bounded')
 assert(ScanForTest());S.UI.toggle();S.UI.select(4);local page=S.UI.pages[4]
 local details;page.details.set=function(_,value) details=value end
 page.selected=100;page.memberFilterValue='all';S.UI.dirty=true;S.UI.update()
 assert(details and details:find('Cara Rose · online',1,true),'recipe details show an active member offline')
 S.UI.frame:Hide()
 G.message(T.catalogPrefix,'B:Catalogue:2:181','GUILD',sender)
 CLOCK=CLOCK+40;G.repairAt=nil;assert(G.checkStalledTransfers(CLOCK),'stalled catalog is never repaired')
 assert(SENT[#SENT][1]==T.catalogPrefix and SENT[#SENT][2]=='Q:'..sender)
 CLOCK=CLOCK+200;assert(G.syncReport().online==1,'recent activity must expire')
 GUILD=nil;G.context();assert(not G.key and G.syncReport().online==0)
 `,{full:true});
check('Large queued profile snapshots do not starve catalogs and categories',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');ScanForTest();local G,T=S.Guild,S.Workshop
 for i=1000,1300 do S.character.professions[164].recipes[i]={name='Rezept '..i,learned=true,output=i+3000,reagents={{itemID=200,count=3}},quantityMin=1,quantityMax=1,categoryPath={'Waffen'}} end
 G.publish();local first=G.queue[1];assert(#G.queue>20)
 G.calendarAt=nil;T.ordersAt=nil;T.offersAt=nil;T.requestAt=nil;T.catalogAt=CLOCK;T.categoryAt=CLOCK
 G.sendAt=CLOCK
 for i=1,12 do CLOCK=CLOCK+.2;G.tick(.2) end
 local sent={};for _,packet in ipairs(SENT) do sent[packet[1]]=(sent[packet[1]] or 0)+1 end
 assert(G.queue[1]==first and G.queueIndex>1,'profile was interrupted')
 assert((sent[T.catalogPrefix] or 0)>1,'catalog starved behind profile')
 assert((sent[T.categoryPrefix] or 0)>0,'category starved behind catalog')
 assert(#SENT==12,'more than one packet per tick')
 `,{full:true});
check('Interrupted and older recipe snapshots never replace the last complete newer profile',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');local G,W=S.Guild,S.Wire;local sender='Bert Rose'
 local p={professions={[164]={name='Schmiedekunst',rank=200,maximum=300,scannedAt=NOW,recipes={}}},events={},signups={}}
 for i=1,30 do p.professions[164].recipes[i]={name='Rezept '..i,learned=true} end
 local function parts(stamp,token) return W.chunks(W.encode(p,G.key,sender,stamp),token) end
 local function deliver(packets) for _,packet in ipairs(packets) do G.message(G.prefix,packet,'GUILD',sender) end end
 local old=parts(NOW,'First');deliver(old);assert(G.profiles()[sender].professions[164].recipes[30])
 p.professions[164].recipes[31]={name='Neu',learned=true};p.professions[164].scannedAt=NOW+10
 CLOCK=CLOCK+10;NOW=NOW+10;local newer=parts(NOW,'Interrupted')
 G.message(G.prefix,newer[1],'GUILD',sender);G.message(G.prefix,newer[2],'GUILD',sender)
 assert(not G.profiles()[sender].professions[164].recipes[31])
 -- A new login produces a complete fresh snapshot; the incomplete one is abandoned.
 CLOCK=CLOCK+20;NOW=NOW+20;deliver(parts(NOW,'Rejoined'))
 assert(G.profiles()[sender].professions[164].recipes[31])
 CLOCK=CLOCK+10;deliver(old)
 assert(G.profiles()[sender].professions[164].recipes[31],'obsolete snapshot overwrote newer data')
 `,{full:true});
check('Leaving the guild discards pending messages and old members',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');S.Guild.publish();assert(#S.Guild.queue>0)
 GUILD=nil;S.Guild.context();assert(not S.Guild.key and #S.Guild.queue==0)
 assert(next(S.Guild.roster)==nil)`,{full:true});
check('Admin UI reads server inactivity and names rank thresholds',`
 S.frame.scripts.OnEvent(nil,'PLAYER_LOGIN');S.me='Magickid Eisenbart';S.Guild.roster[S.me]={rankIndex=4}
 S.UI.toggle();S.UI.select(7);assert(S.UI.tab==7)
 local page=S.UI.pages[7];assert(page.inactiveCount:GetText():find('1 länger als 30',1,true) and page.days.hint:GetWidth()>=200)
 page.mode='permissions';S.UI.dirty=true;S.UI.update()
 assert(page.policyInfo:GetText():find('Du kannst die Rechte ändern',1,true))`,{full:true});
test('No public chat or guild-bank access appears in the shipped implementation',()=>{
  const code=files.map(name=>readFileSync(path.join(addon,name),'utf8').replace(/--[^\n]*/g,'')).join('\n');
  assert.doesNotMatch(code,/\b(?:SendChatMessage|SendChatMessageInsecure|print|GuildUninvite|GuildControlSetRank|GetGuildBank\w*|SetGuildBank\w*)\s*\(/);
  assert.doesNotMatch(code,/DEFAULT_CHAT_FRAME|ChatFrame\d/);
});
