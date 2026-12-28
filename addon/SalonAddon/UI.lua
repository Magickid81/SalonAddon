local _, S = ...
local M,C,G=S.Model,S.Client,S.Guild
local U={pages={},tab=1,dirty=true}
S.UI=U
local gold={.88,.70,.34};local muted={.65,.71,.80};local white={.93,.94,.97}
local logo="Interface\\AddOns\\SalonAddon\\Media\\GuildLogo"
local roseIcon="Interface\\AddOns\\SalonAddon\\Media\\RoseHeader.blp"
local minimapIcon="Interface\\AddOns\\SalonAddon\\Media\\RoseMinimap.blp"
local labels={"Start","Berufe & Material","Aufträge","Gildenrezepte","Verzauberungen","Kalender","Admin","Einstellungen"}
local roleNames={TANK="Tank",HEALER="Heiler",DAMAGER="Schaden"}
local function paint(frame,r,g,b,a)
    frame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    frame:SetBackdropColor(r,g,b,a or 1);frame:SetBackdropBorderColor(.30,.29,.26,1)
end
local function panel(parent,x,y,w,h)
    local f=CreateFrame("Frame",nil,parent,"BackdropTemplate")
    f:SetPoint("TOPLEFT",x,-y);f:SetSize(w,h);paint(f,.035,.055,.09)
    return f
end
local function text(parent,x,y,w,h,value,color,size)
    local f=parent:CreateFontString(nil,"OVERLAY","GameFontNormal")
    f:SetPoint("TOPLEFT",x,-y);f:SetSize(w,h);f:SetJustifyH("LEFT");f:SetJustifyV("TOP")
    f:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",size or 13)
    f:SetTextColor(unpack(color or white));f:SetText(value or "")
    return f
end
local function button(parent,x,y,w,h,label,callback)
    local b=CreateFrame("Button",nil,parent,"BackdropTemplate")
    b:SetPoint("TOPLEFT",x,-y);b:SetSize(w,h);paint(b,.07,.11,.18)
    b.label=text(b,8,7,w-16,h-10,label,gold,13);b.label:SetJustifyH("CENTER")
    b:SetScript("OnClick",callback)
    b:SetScript("OnEnter",function(self) self:SetBackdropBorderColor(unpack(gold)) end)
    b:SetScript("OnLeave",function(self) self:SetBackdropBorderColor(.30,.29,.26,1) end)
    return b
end
local function edit(parent,x,y,w,placeholder,max)
    local f=CreateFrame("EditBox",nil,parent,"InputBoxTemplate")
    f:SetPoint("TOPLEFT",x,-y);f:SetSize(w,28);f:SetAutoFocus(false);f:SetMaxLetters(max or 160)
    f:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    f.hint=text(parent,x,y-19,w,17,placeholder,muted,12)
    return f
end
local function tooltip(widget,link)
    widget.link=link
    widget:SetScript("OnEnter",function(self)
        if self.link then GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetHyperlink(self.link);GameTooltip:Show() end
    end)
    widget:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
local function image(parent,x,y,w,h,texture)
    local t=parent:CreateTexture(nil,"ARTWORK")
    t:SetPoint("TOPLEFT",x,-y);t:SetSize(w,h);t:SetTexture(texture or logo,"CLAMP","CLAMP","TRILINEAR")
    return t
end
local function dropdown(parent,x,y,w,onSelect)
    local b=button(parent,x,y,w,30,"Alle Berufe  v",function(self)
        self.menu:SetShown(not self.menu:IsShown())
    end)
    b.menu=CreateFrame("Frame",nil,b,"BackdropTemplate");b.menu:SetPoint("TOPLEFT",b,"BOTTOMLEFT",0,-2)
    b.menu:SetSize(w,30);paint(b.menu,.04,.06,.10);b.menu:SetFrameStrata("DIALOG");b.menu:Hide()
    b.menu:SetClampedToScreen(true)
    b.options={}
    for i=1,16 do
        local option=button(b.menu,1,1+(i-1)*28,w-2,28,"",function(self)
            b.value=self.value;b.label:SetText(self.label:GetText().."  v");b.menu:Hide();onSelect(self.value)
        end)
        b.options[i]=option
    end
    function b:setOptions(options)
        self.menu:SetHeight(#options*28+2)
        for i,option in ipairs(self.options) do
            local data=options[i];option:SetShown(data~=nil)
            if data then option.value=data.value;option.label:SetText(data.label) end
        end
    end
    return b
end
local function scrollText(parent,x,y,w,h)
    local scroll=CreateFrame("ScrollFrame",nil,parent,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",x,-y);scroll:SetSize(w,h)
    local child=CreateFrame("Frame",nil,scroll);child:SetSize(w, h);scroll:SetScrollChild(child)
    local label=text(child,0,0,w-10,h,"",white,13)
    return {set=function(_,value)
        label:SetText(value);label:SetHeight(math.max(h,label:GetStringHeight()+15));child:SetHeight(label:GetHeight())
    end,scroll=scroll}
end
local function stamp(value)
    return value and value>0 and date("%d.%m.%Y %H:%M",value) or "noch nicht erfasst"
end
local function colored(value,color) return "|c"..color..value.."|r" end
U.widgets={paint=paint,panel=panel,text=text,button=button,edit=edit,tooltip=tooltip,scrollText=scrollText,gold=gold,muted=muted,white=white}
local function chosen(page)
    for _,recipe in ipairs(page.filtered or {}) do if recipe.id==page.selected then return recipe end end
end

function U.select(index)
    if not S.Access.canReadTab(index) then S.status("Dein Gildenrang hat für diesen Bereich kein Leserecht.");return end
    U.tab=index
    for i,page in ipairs(U.pages) do page:SetShown(i==index) end
    for i,b in ipairs(U.tabs) do b:SetBackdropBorderColor(unpack(i==index and gold or {.30,.29,.26})) end
    for _,page in ipairs(U.pages) do
        if page.memberFilter then page.memberFilter.menu:Hide() end
    end
    U.dirty=true;U.update()
end

local function home(page)
    image(page,42,45,210,227)
    text(page,294,42,650,40,"Salon der Schwarzen Rose",gold,26)
    text(page,294,96,650,66,"Gemeinsam wissen, wer was kann.\nRezepte teilen, Materialien planen und Gildenabende verabreden.",white,16)
    local cards={{"Berufe & Material","Rezepte, Materialgesuche und Hersteller finden",2},
        {"Gildenrezepte","Wer kennt es? Wem fehlt es noch?",4},
        {"Aufträge","Bestellungen und Herstellung verfolgen",3},
        {"Termine & Kalender","Dungeons, Raids und Events gemeinsam planen",6}}
    for i,card in ipairs(cards) do
        local x=294+((i-1)%2)*355;local y=192+math.floor((i-1)/2)*112
        local b=button(page,x,y,335,96,card[1],function() U.select(card[3]) end)
        b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",14,-15);b.label:SetSize(307,24);b.label:SetJustifyH("LEFT")
        text(b,14,44,307,42,card[2],muted,13)
    end
    local enchant=button(page,42,290,210,82,"Verzauberungen",function() U.select(5) end)
    enchant.label:ClearAllPoints();enchant.label:SetPoint("TOPLEFT",12,-12);enchant.label:SetSize(186,24);enchant.label:SetJustifyH("LEFT")
    text(enchant,12,39,186,38,"Eigene Ausrüstung und Gildenverzauberer",muted,12)
    page.summary=text(page,42,444,946,90,"",muted,13)
end

local function recipePage(page)
    page.search=edit(page,12,31,575,"Suche: Name, Rezept-ID oder Rezeptlink",240)
    page.search:SetScript("OnTextChanged",function() page.selected=nil;page.memberPage=1;U.dirty=true end)
    page.search:SetScript("OnEnterPressed",function(self)
        local query,notice=C.query(self:GetText())
        if query then self:SetText(query) end
        if notice then S.status(notice) end
        self:ClearFocus();U.dirty=true
    end)
    page.search:SetScript("OnReceiveDrag",function(self)
        local kind,id,link=GetCursorInfo()
        if kind=="item" then
            local query,notice=C.query(link or ("item:"..id))
            if query then self:SetText(query) end
            if notice then S.status(notice) end
            ClearCursor()
        end
    end)
    button(page,614,29,180,30,"Gildendaten abfragen",function() G.request() end)
    button(page,810,29,180,30,"Beruf erfassen",function() S.scan() end)
    text(page,8,73,992,36,"Beruf und Kategorie aufklappen. Vorhandene Kategorien werden automatisch ergänzt.",muted,12)
    page.list=U.createRecipeTree(page,8,112,440,378,12,function(recipe)
        page.selected=recipe.id;page.memberPage=1;U.dirty=true
    end)
    page.title=text(page,474,114,514,48,"Rezept auswählen",gold,18)
    page.ownCard=panel(page,474,165,514,83)
    page.ownName=text(page.ownCard,12,8,490,20,"",gold,14)
    page.ownStatus=text(page.ownCard,12,31,490,20,"",white,14)
    page.ownScan=text(page.ownCard,12,54,490,20,"",muted,12)
    page.memberFilter=dropdown(page,474,261,218,function(value) page.memberFilterValue=value;page.memberPage=1;U.dirty=true end)
    page.memberFilterValue="data"
    page.memberFilter:setOptions({{label="Mit Rezeptdaten",value="data"},{label="Alle Mitglieder",value="all"},
        {label="Kennt das Rezept",value="known"},{label="Rezept fehlt",value="missing"},
        {label="Veraltete Daten",value="stale"},{label="Ohne Rezeptdaten",value="unknown"}})
    page.memberSummary=text(page,704,261,282,42,"",muted,12)
    page.details=scrollText(page,474,310,496,175)
    page.memberPage=1
    button(page,474,501,70,30,"<",function() page.memberPage=math.max(1,page.memberPage-1);U.dirty=true end)
    page.memberCount=text(page,557,510,330,24,"",muted,12)
    button(page,900,501,70,30,">",function() page.memberPage=page.memberPage+1;U.dirty=true end)
end

local function settingsPage(page)
    text(page,25,20,920,30,"Darstellung & Gildendaten",gold,22)
    text(page,25,76,880,56,"Die Fensterhelligkeit verändert den Hintergrund. Schrift und Bedienelemente bleiben gut lesbar.",muted,14)
    for i,value in ipairs({.025,.075,.15}) do
        button(page,25+(i-1)*210,145,192,34,({"Dunkel","Mittel","Hell"})[i],function()
            S.db.settings.brightness=value;U.style()
        end)
    end
    page.share=button(page,25,217,612,36,"",function()
        S.db.settings.share=not S.db.settings.share
        if S.db.settings.share then G.request() else G.queue={};G.queueIndex=1;G.transfers={};G.sendAt=nil;G.calendarQueue={};G.calendarIndex=1;G.calendarTransfers={};G.calendarAt=nil;S.Workshop.context(G.key) end
        U.dirty=true
    end)
    text(page,25,272,930,84,"Geteilt werden: Charaktername, Berufsdaten, Rezepte und Herstellmaterial, gemeldete Materialgesuche, Auftragsdaten, Kalendertermine und Anmeldungen. Der Austausch erfolgt unsichtbar innerhalb der Gilde. Persönliche Taschen- und Bankbestände, Gold und Chattexte bleiben lokal.",muted,14)
    button(page,25,383,295,34,"Fensterposition zurücksetzen",function()
        S.db.settings.position=nil;U.frame:ClearAllPoints();U.frame:SetPoint("CENTER")
    end)
    button(page,342,383,295,34,"Empfangene Gildendaten löschen",function()
        if G.key then
            local guild=S.db.guilds[G.key];guild.members={};guild.calendars={}
            if guild.workshop then guild.workshop.catalogs={};guild.workshop.orders={};guild.workshop.categories={};guild.workshop.offers={} end
            S.Workshop.invalidateCategories(false)
        end
        S.status("Empfangene Daten dieser Gilde lokal gelöscht.");U.dirty=true
    end)
    text(page,25,449,920,70,"Salon Addon "..S.version.." · WoW Forever\nÖffnen: Minimap-Knopf oder /salon · Keine sichtbaren Chatnachrichten.\nRezeptstände älter als sieben Tage werden als veraltet markiert.",muted,13)
end

function U.style()
    if not U.frame then return end
    local value=S.db.settings.brightness
    paint(U.frame,value,value+.018,value+.045,.98)
end

function U.create()
    if U.frame then return end
    local f=CreateFrame("Frame","SalonAddonFrame",UIParent,"BackdropTemplate")
    U.frame=f;f:SetSize(1060,730);f:SetFrameStrata("HIGH");f:SetClampedToScreen(true)
    local scale=math.min(1,(UIParent:GetWidth()-30)/1060,(UIParent:GetHeight()-30)/730)
    f:SetScale(scale);f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local point,_,relative,x,y=self:GetPoint()
        S.db.settings.position={point=point,relative=relative,x=x,y=y}
    end)
    local pos=S.db.settings.position
    if pos then f:SetPoint(pos.point,UIParent,pos.relative,pos.x,pos.y) else f:SetPoint("CENTER") end
    image(f,20,10,72,72,roseIcon)
    text(f,108,17,520,34,"SALON ADDON",gold,24)
    U.guildLabel=text(f,108,52,800,24,"",muted,12)
    button(f,1007,16,30,30,"X",function() f:Hide() end)
    U.tabs={}
    local widths={78,186,117,155,160,110,85,125};local x=20
    for i,label in ipairs(labels) do
        U.tabs[i]=button(f,x,94,widths[i]-6,36,label,function() U.select(i) end);x=x+widths[i]
        local page=CreateFrame("Frame",nil,f);page:SetPoint("TOPLEFT",20,-148);page:SetSize(1020,540);page:Hide();U.pages[i]=page
    end
    home(U.pages[1]);U.workshopPage(U.pages[2]);U.ordersPage(U.pages[3])
    recipePage(U.pages[4]);U.enchantmentPage(U.pages[5]);U.calendarPage(U.pages[6]);U.adminPage(U.pages[7]);settingsPage(U.pages[8])
    U.statusLabel=text(f,24,701,1010,23,"",muted,12)
    f:SetScript("OnShow",function() U.dirty=true;if S.ready then S.windowOpened() end end)
    f:SetScript("OnHide",function()
        if U.editor then U.editor:Hide() end
        for _,page in ipairs(U.pages) do
            if page.search then page.search:ClearFocus() end
            if page.memberFilter then page.memberFilter.menu:Hide() end
            if page.workshop then page.quantity:ClearFocus();page.note:ClearFocus() end
        end
    end)
    UISpecialFrames=UISpecialFrames or {};table.insert(UISpecialFrames,"SalonAddonFrame")
    U.style();f:Hide();U.select(1)
end

function U.minimap()
    if not Minimap or U.mapButton then return end
    local b=CreateFrame("Button","SalonAddonMinimapButton",Minimap,"BackdropTemplate")
    U.mapButton=b;b:SetSize(28,28);b:SetPoint("TOPLEFT",Minimap,"TOPLEFT",-12,-2)
    b:SetFrameStrata("MEDIUM");paint(b,.03,.05,.10)
    image(b,2,2,24,24,minimapIcon)
    b:SetScript("OnClick",function() U.toggle() end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT");GameTooltip:SetText("Salon Addon")
        GameTooltip:AddLine("Gildenfenster öffnen",.88,.70,.34);GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
end

function U.toggle()
    U.create();U.frame:SetShown(not U.frame:IsShown());U.dirty=true
    U.update()
end

local function fillList(page)
    local catalog=M.catalog(G.profiles())
    local list={};local query=page.search:GetText()
    for _,recipe in ipairs(catalog) do
        if M.matches(recipe,query) then list[#list+1]=recipe end
    end
    page.filtered=list
    local categories=S.Workshop.categoryIndex()
    page.list:set(list,function(recipe) return {U.recipePath(recipe,categories)} end,function(recipe)
        local own=S.character.professions[recipe.professionID]
        local known=own and own.recipes[recipe.id]
        return (known and known.learned and "|cff63d78c[+]|r " or "")..recipe.name
    end,function(recipe) return recipe.id end,page.selected,"GUILD",query)
    local recipe=chosen(page)
    if recipe then page.title:SetText(recipe.name) else
        page.title:SetText(#list==0 and "Noch keine passenden Rezepte" or "Rezept auswählen")
        page.ownCard:Hide();page.memberFilter:Hide();page.memberSummary:SetText("")
        page.details:set("Öffne dein Berufsfenster zum Erfassen. Andere Gildencharaktere müssen ihre Berufe ebenfalls öffnen.\n\nRezeptgegenstand ins Suchfeld ziehen oder seinen Link einfügen und Enter drücken. Das Addon sucht nach dem Namen; den passenden Eintrag anschließend auswählen.")
        if page.memberCount then page.memberCount:SetText("") end
    end
    return recipe
end

local function guildDetails(page,recipe)
    local profiles=G.profiles();local now=time()
    local colors={known="ff63d78c",missing="fff08b83",stale="ffe7bd65",unknown="ff9caabd"}
    local function describe(name)
        local profile=profiles[name]
        local status,label=M.recipeStatus(recipe,profile,now)
        local profession=profile and profile.professions[recipe.professionID]
        return {name=name,status=status,label=colored(label,colors[status])
            ..(profession and (" · "..profession.rank.."/"..profession.maximum) or ""),
            scannedAt=profession and profession.scannedAt,
            online=G.roster[name] and G.roster[name].online==true}
    end
    local own=describe(S.me)
    page.ownCard:Show();page.ownName:SetText("Du · "..S.me);page.ownStatus:SetText(own.label)
    page.ownScan:SetText(own.scannedAt and ("Beruf erfasst: "..stamp(own.scannedAt)) or "Öffne dein Berufsfenster, um die Daten zu erfassen.")
    local counts={known=0,missing=0,stale=0,unknown=0};local total=1;local rows={}
    local filter=page.memberFilterValue or "data"
    for name in pairs(G.roster) do
        if name~=S.me then
            total=total+1;local row=describe(name);counts[row.status]=counts[row.status]+1
            if filter=="all" or filter==row.status or (filter=="data" and row.status~="unknown") then rows[#rows+1]=row end
        end
    end
    local priority={missing=1,known=2,stale=3,unknown=4}
    table.sort(rows,function(a,b)
        if a.status~=b.status then return priority[a.status]<priority[b.status] end
        if a.online~=b.online then return a.online==true end
        return a.name<b.name
    end)
    local filters={data="Mit Rezeptdaten",all="Alle Mitglieder",known="Kennt das Rezept",missing="Rezept fehlt",stale="Veraltete Daten",unknown="Ohne Rezeptdaten"}
    page.memberFilter:Show();page.memberFilter.label:SetText(filters[filter].."  v")
    page.memberSummary:SetText(counts.known.." kennt · "..counts.missing.." fehlt\n"..counts.stale.." veraltet · "..counts.unknown.." ohne Daten")
    local maxPage=math.max(1,math.ceil(#rows/4));page.memberPage=math.max(1,math.min(page.memberPage,maxPage))
    local lines={}
    for i=(page.memberPage-1)*4+1,math.min(#rows,page.memberPage*4) do
        local row=rows[i]
        lines[#lines+1]=row.name..(row.online and " · online" or " · offline")
        lines[#lines+1]=row.label
        if row.scannedAt then lines[#lines+1]="Erfasst: "..stamp(row.scannedAt) end
        lines[#lines+1]=""
    end
    if #lines==0 then lines[1]="Keine weiteren Mitglieder mit passenden Rezeptdaten. Andere Charaktere müssen das Addon installiert und ihre Berufe geöffnet haben." end
    page.details:set(table.concat(lines,"\n"))
    page.memberCount:SetText(total.." Charaktere · "..#rows.." Treffer · "..page.memberPage.."/"..maxPage)
end

function U.update()
    if U.badgeDirty and U.refreshOrderBadge then U.badgeDirty=false;U.refreshOrderBadge() end
    if not U.frame or not U.frame:IsShown() or not U.dirty then return end
    U.dirty=false
    if not S.Access.canReadTab(U.tab) then U.select(1);return end
    U.guildLabel:SetText((G.guildName or "Keine Gilde").." · "..S.me.." · WoW Forever")
    U.statusLabel:SetText(S.notice or "Öffne deine Berufe, damit die Gilde deinen Rezeptstand erhält.")
    local page=U.pages[U.tab]
    if U.tab==1 then
        local count,known=0,0
        for _,p in pairs(S.character.professions) do count=count+1;for _,r in pairs(p.recipes) do if r.learned then known=known+1 end end end
        local peers=0;for name in pairs(G.profiles()) do if name~=S.me then peers=peers+1 end end
        page.summary:SetText(count.." erfasste Berufe · "..known.." bekannte Rezepte · Daten von "..peers.." weiteren Gildencharakteren\n\nAlle Informationen bleiben im Addonfenster. Zum ersten Abgleich die eigenen Berufe öffnen und im Reiter Gildenrezepte „Gildendaten abfragen“ wählen.")
    elseif U.tab==2 then U.updateWorkshop(page)
    elseif U.tab==3 then U.updateOrders(page)
    elseif U.tab==4 then
        local recipe=fillList(page)
        if recipe then
            guildDetails(page,recipe)
        end
    elseif U.tab==5 then U.updateEnchantments(page)
    elseif U.tab==6 then U.updateCalendar(page)
    elseif U.tab==7 then U.updateAdmin(page)
    elseif U.tab==8 then
        page.share.label:SetText("Unsichtbarer Gildendatenaustausch: "..(S.db.settings.share and "AN" or "AUS"))
    end
end

local monthNames={"Januar","Februar","März","April","Mai","Juni","Juli","August","September","Oktober","November","Dezember"}
local normalBorder={.30,.29,.26}
local function dayKey(day) return day.year*10000+day.month*100+day.day end
local function dateBounds()
    local now=time()
    return date("*t",now),date("*t",now+90*86400)
end
local function closePickers(f)
    f.datePicker:Hide();f.timePicker:Hide();f.instancePicker:Hide();f.kindInput.menu:Hide();f.capacityInput.menu:Hide()
end
local function selectedDateText(f)
    return string.format("%02d.%02d.%04d",f.day,f.month,f.year)
end
local function selectedTimeText(f)
    return string.format("%02d:%02d",f.hour,f.minute)
end
local function updateTimePicker(f)
    f.timeButton.label:SetText(selectedTimeText(f).."  v")
    f.timePicker.preview:SetText(selectedTimeText(f))
    for _,b in ipairs(f.timePicker.hours) do b:SetBackdropBorderColor(unpack(b.value==f.hour and gold or normalBorder)) end
    for _,b in ipairs(f.timePicker.minutes) do b:SetBackdropBorderColor(unpack(b.value==f.minute and gold or normalBorder)) end
end
local function updateDatePicker(f)
    local p=f.datePicker
    p.heading:SetText(monthNames[p.month].." "..p.year)
    local days,offset=M.month(p.year,p.month)
    local first,last=dateBounds()
    local month=p.year*12+p.month
    p.prev:SetEnabled(month>first.year*12+first.month)
    p.next:SetEnabled(month<last.year*12+last.month)
    for i,b in ipairs(p.cells) do
        local day=i-offset;b.day=day>=1 and day<=days and day or nil
        b:SetShown(b.day~=nil)
        if b.day then
            local key=p.year*10000+p.month*100+b.day
            local valid=key>=dayKey(first) and key<=dayKey(last)
            b:SetEnabled(valid);b.label:SetText(tostring(b.day));b.label:SetTextColor(unpack(valid and white or muted))
            b:SetBackdropBorderColor(unpack(p.year==f.year and p.month==f.month and b.day==f.day and gold or normalBorder))
        end
    end
end
local function createDatePicker(f)
    local p=panel(f,30,192,300,280);p:SetFrameStrata("FULLSCREEN_DIALOG");p:SetClampedToScreen(true);p:EnableMouse(true)
    local function move(delta)
        p.month=p.month+delta
        if p.month==0 then p.month=12;p.year=p.year-1 elseif p.month==13 then p.month=1;p.year=p.year+1 end
        updateDatePicker(f)
    end
    p.prev=button(p,8,7,36,28,"<",function() move(-1) end)
    p.heading=text(p,54,13,192,24,"",gold,15);p.heading:SetJustifyH("CENTER")
    p.next=button(p,256,7,36,28,">",function() move(1) end)
    for i,day in ipairs({"Mo","Di","Mi","Do","Fr","Sa","So"}) do
        local label=text(p,9+(i-1)*40,47,38,19,day,muted,12);label:SetJustifyH("CENTER")
    end
    p.cells={}
    for i=1,42 do
        local b=button(p,9+((i-1)%7)*40,69+math.floor((i-1)/7)*32,38,30,"",function(self)
            if not self.day or not self:IsEnabled() then return end
            f.year=p.year;f.month=p.month;f.day=self.day
            f.dateButton.label:SetText(selectedDateText(f).."  v")
            f.validation:SetText("");p:Hide()
        end)
        p.cells[i]=b
    end
    p:Hide();return p
end
local function createTimePicker(f)
    local p=panel(f,285,192,320,290);p:SetFrameStrata("FULLSCREEN_DIALOG");p:SetClampedToScreen(true);p:EnableMouse(true)
    text(p,10,9,180,22,"Uhrzeit auswählen",gold,15)
    p.preview=text(p,218,9,90,22,"",gold,15);p.preview:SetJustifyH("RIGHT")
    text(p,10,35,100,18,"Stunden",muted,12)
    p.hours={}
    for hour=0,23 do
        local b=button(p,10+(hour%6)*50,54+math.floor(hour/6)*27,46,25,string.format("%02d",hour),function(self)
            f.hour=self.value;f.validation:SetText("");updateTimePicker(f)
        end)
        b.value=hour;p.hours[#p.hours+1]=b
    end
    text(p,10,166,100,18,"Minuten",muted,12)
    p.minutes={}
    for i=0,11 do
        local b=button(p,10+(i%6)*50,185+math.floor(i/6)*27,46,25,string.format("%02d",i*5),function(self)
            f.minute=self.value;f.validation:SetText("");updateTimePicker(f)
        end)
        b.value=i*5;p.minutes[#p.minutes+1]=b
    end
    local function fine(delta)
        local minutes=(f.hour*60+f.minute+delta)%1440
        f.hour=math.floor(minutes/60);f.minute=minutes%60;f.validation:SetText("");updateTimePicker(f)
    end
    button(p,10,251,64,28,"-1 Min.",function() fine(-1) end)
    button(p,80,251,64,28,"+1 Min.",function() fine(1) end)
    button(p,170,251,138,28,"Übernehmen",function() p:Hide() end)
    p:Hide();return p
end
local function updateInstancePicker(f)
    local p=f.instancePicker
    local rows=C.instanceCatalog(f.kind)
    p.page=math.max(1,math.min(p.page,math.max(1,math.ceil((#rows+1)/8))))
    p.count:SetText(p.page.." / "..math.max(1,math.ceil((#rows+1)/8)))
    for i,b in ipairs(p.rows) do
        local n=(p.page-1)*8+i
        local instance=rows[n]
        b.instance=instance;b.custom=n==#rows+1
        b:SetShown(instance~=nil or b.custom)
        if instance then
            b.icon:SetTexture(instance.icon);b.icon:Show()
            b.label:SetText(instance.name.." · "..instance.capacity.." Spieler")
        elseif b.custom then b.icon:Hide();b.label:SetText("Andere Instanz") end
    end
end
local function updateEventKind(f)
    local custom=f.kind=="EVENT" or f.customInstance
    f.instanceButton:SetShown(f.kind~="EVENT")
    f.instanceLabel:SetShown(f.kind~="EVENT")
    f.titleInput:SetShown(custom);f.titleInput.hint:SetShown(custom)
    f.capacityInput:SetShown(f.kind~="EVENT" and custom);f.capacityLabel:SetShown(f.kind~="EVENT" and custom)
    f.titleInput.hint:SetText(f.kind=="EVENT" and "Eventtitel" or "Name der Instanz")
    f.kindInput.label:SetText(M.kinds[f.kind].."  v")
    f.instanceLabel:SetText(f.kind=="RAID" and "Schlachtzug" or "Dungeon")
    local instance=f.instance
    f.instanceButton.label:SetText(instance and (instance.name.." · "..instance.capacity.." Spieler  v") or f.customInstance and "Andere Instanz  v" or "Bitte Instanz auswählen  v")
    f.capacityInput:setOptions(f.kind=="RAID" and {{label="10 Spieler",value=10},{label="20 Spieler",value=20},{label="40 Spieler",value=40}}
        or {{label="5 Spieler",value=5},{label="10 Spieler",value=10}})
    f.capacityInput.label:SetText(tostring(f.capacity or (f.kind=="RAID" and 40 or 5)).." Spieler  v")
    f.instanceInfo:SetShown(instance~=nil and f.kind~="EVENT")
    if instance then
        local reserve=f.kind=="RAID" and 5 or 2
        f.instanceInfo:SetText(instance.capacity.." reguläre Plätze · "..reserve.." Reserve"
            ..(f.kind=="DUNGEON" and instance.capacity==5 and "\n1 Tank · 1 Heiler · 3 Schaden" or ""))
    end
end
local function createInstancePicker(f)
    local p=panel(f,206,125,404,366);p:SetFrameStrata("FULLSCREEN_DIALOG");p:SetClampedToScreen(true);p:EnableMouse(true)
    p.page=1;p.rows={}
    for i=1,8 do
        local b=button(p,8,8+(i-1)*39,386,36,"",function(self)
            f.instance=self.instance;f.customInstance=self.custom==true
            if self.instance then f.capacity=self.instance.capacity
            else f.capacity=f.kind=="RAID" and 40 or 5;f.titleInput:SetText("") end
            f.validation:SetText("");p:Hide();updateEventKind(f)
        end)
        b.icon=image(b,5,4,28,28,"Interface\\Icons\\INV_Sword_04")
        b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",39,-8);b.label:SetSize(338,24);b.label:SetJustifyH("LEFT")
        p.rows[i]=b
    end
    button(p,8,327,54,30,"<",function() p.page=p.page-1;updateInstancePicker(f) end)
    p.count=text(p,83,334,234,22,"",muted,12);p.count:SetJustifyH("CENTER")
    button(p,340,327,54,30,">",function() p.page=p.page+1;updateInstancePicker(f) end)
    p:Hide();return p
end

function U.openEventEditor(day,event)
    if not G.key then S.status("Für Gildentermine musst du in einer Gilde sein.");return end
    if not S.Access.can("calendarWrite") then S.status("Dein Gildenrang hat kein Schreibrecht für Termine.");return end
    if not U.editor then
        local f=CreateFrame("Frame",nil,U.frame,"BackdropTemplate")
        U.editor=f;f:SetSize(650,430);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:EnableMouse(true)
        paint(f,.045,.065,.105)
        f.heading=text(f,24,20,390,30,"Termin anlegen",gold,20)
        text(f,30,69,166,20,"Terminart",muted,12)
        f.kindInput=dropdown(f,30,91,165,function(value)
            f.kind=value;f.instance=nil;f.customInstance=false;f.titleInput:SetText("");f.capacity=value=="RAID" and 40 or 5
            f.validation:SetText("");updateEventKind(f)
        end)
        f.kindInput:setOptions({{label="Dungeon",value="DUNGEON"},{label="Raid",value="RAID"},{label="Event",value="EVENT"}})
        f.instanceLabel=text(f,212,69,398,20,"Dungeon",muted,12)
        f.instanceButton=button(f,212,91,398,32,"Instanz auswählen  v",function()
            local visible=f.instancePicker:IsShown();closePickers(f)
            if not visible then f.instancePicker.page=1;updateInstancePicker(f);f.instancePicker:Show() end
        end)
        f.titleInput=edit(f,30,155,400,"Titel",80)
        f.capacityLabel=text(f,446,136,164,18,"Gruppengröße",muted,12)
        f.capacityInput=dropdown(f,446,155,164,function(value) f.capacity=value end)
        f.instanceInfo=text(f,30,136,580,42,"",muted,13)
        text(f,30,199,245,20,"Datum",muted,12)
        f.dateButton=button(f,30,219,245,32,"Datum wählen  v",function()
            local visible=f.datePicker:IsShown();closePickers(f)
            if not visible then
                f.datePicker.year=f.year;f.datePicker.month=f.month
                updateDatePicker(f);f.datePicker:Show()
            end
        end)
        text(f,290,199,200,20,"Uhrzeit (lokale Zeit)",muted,12)
        f.timeButton=button(f,290,219,150,32,"Uhrzeit wählen  v",function()
            local visible=f.timePicker:IsShown();closePickers(f)
            if not visible then updateTimePicker(f);f.timePicker:Show() end
        end)
        f.noteInput=edit(f,30,290,580,"Hinweis (optional)",180)
        f.validation=text(f,30,330,580,26,"",muted,12)
        f.datePicker=createDatePicker(f);f.timePicker=createTimePicker(f);f.instancePicker=createInstancePicker(f)
        -- Popups sit immediately below their corresponding fields, above the editor.
        f.datePicker:ClearAllPoints();f.datePicker:SetPoint("TOPLEFT",f.dateButton,"BOTTOMLEFT",0,-3)
        f.timePicker:ClearAllPoints();f.timePicker:SetPoint("TOPLEFT",f.timeButton,"BOTTOMLEFT",0,-3)
        for _,field in ipairs({f.kindInput,f.capacityInput}) do
            field:SetScript("OnClick",function(self)
                local visible=self.menu:IsShown();closePickers(f);self.menu:SetShown(not visible)
            end)
        end
        f.save=button(f,30,374,280,36,"Speichern",function()
            local when=C.parseDate(selectedDateText(f).." "..selectedTimeText(f),time())
            if not when then f.validation:SetText("Bitte einen zukünftigen Termin innerhalb der nächsten 90 Tage wählen.");return end
            local title=f.instance and f.instance.name or f.titleInput:GetText()
            if f.kind~="EVENT" and not f.instance and not f.customInstance then
                f.validation:SetText("Bitte zuerst eine Instanz auswählen.");return
            end
            local id=f.instance and f.instance.id
            local ok,notice
            if f.eventID then ok,notice=G.updateEvent(f.eventID,title,when,f.noteInput:GetText(),f.kind,id,f.capacity)
            else ok,notice=G.createEvent(title,when,f.noteInput:GetText(),f.kind,id,f.capacity) end
            S.status(notice)
            if ok then f:Hide() else f.validation:SetText(notice) end
        end)
        button(f,330,374,280,36,"Abbrechen",function() f:Hide() end)
        f:SetScript("OnHide",function()
            f.titleInput:ClearFocus();f.noteInput:ClearFocus();closePickers(f)
        end)
    end
    local f=U.editor
    f.eventID=event and event.id;f.kind=event and event.kind or "DUNGEON"
    f.instance=event and C.calendarInstance(f.kind,event.instanceID,event.title) or nil
    f.customInstance=event~=nil and f.kind~="EVENT" and not f.instance
    f.capacity=event and event.capacity or (f.kind=="RAID" and 40 or 5)
    f.heading:SetText(event and "Eigenen Termin bearbeiten" or "Termin anlegen")
    f.titleInput:SetText(event and event.title or "")
    f.noteInput:SetText(event and event.note or "")
    local today,last=dateBounds();local chosenDay=event and date("*t",event.startAt) or day or today
    if not event and (dayKey(chosenDay)<dayKey(today) or dayKey(chosenDay)>dayKey(last)) then chosenDay=today end
    f.year=chosenDay.year;f.month=chosenDay.month;f.day=chosenDay.day
    f.hour=event and chosenDay.hour or 20;f.minute=event and chosenDay.min or 0
    if not event and dayKey(chosenDay)==dayKey(today) and today.hour*60+today.min>=1200 then
        local later=date("*t",time()+3600);f.year=later.year;f.month=later.month;f.day=later.day;f.hour=later.hour;f.minute=later.min
    end
    f.dateButton.label:SetText(selectedDateText(f).."  v");updateTimePicker(f);updateEventKind(f)
    f.validation:SetText("");closePickers(f)
    U.addEditorDelete();U.deleteEventButton:SetShown(f.eventID~=nil)
    f:Show()
end

function U.calendarPage(page)
    local today=date("*t",time());page.year=today.year;page.month=today.month;page.day=today.day;page.eventPage=1
    local function moveMonth(delta)
        page.month=page.month+delta
        if page.month==0 then page.month=12;page.year=page.year-1 end
        if page.month==13 then page.month=1;page.year=page.year+1 end
        page.day=1;page.selected=nil;page.eventPage=1;U.dirty=true
    end
    button(page,8,7,44,32,"<",function() moveMonth(-1) end)
    page.heading=text(page,70,12,365,30,"",gold,22)
    button(page,446,7,100,32,"Heute",function()
        local now=date("*t",time());page.year=now.year;page.month=now.month;page.day=now.day
        page.selected=nil;page.eventPage=1;U.dirty=true
    end)
    button(page,564,7,44,32,">",function() moveMonth(1) end)
    for i,day in ipairs({"Mo","Di","Mi","Do","Fr","Sa","So"}) do text(page,15+(i-1)*87,57,79,22,day,muted,13) end
    page.cells={}
    for i=1,42 do
        local b=button(page,8+((i-1)%7)*87,87+math.floor((i-1)/7)*66,84,63,"",function(self)
            if self.day then page.day=self.day;page.selected=nil;page.eventPage=1;U.dirty=true end
        end)
        b.label:SetJustifyH("LEFT");b.label:SetJustifyV("TOP");b.label:SetFont(STANDARD_TEXT_FONT,12)
        b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",6,-5);b.label:SetSize(72,29)
        b.icons={}
        for n=1,3 do
            local icon=CreateFrame("Button",nil,b);icon:SetPoint("TOPLEFT",6+(n-1)*24,-36);icon:SetSize(21,21)
            icon.texture=icon:CreateTexture(nil,"ARTWORK");icon.texture:SetAllPoints(icon)
            icon:SetScript("OnClick",function(self)
                if self.event and b.day then page.day=b.day;page.selected=self.event.id;page.eventPage=1;U.dirty=true end
            end)
            icon:SetScript("OnEnter",function(self)
                if self.event then GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(self.event.title);GameTooltip:AddLine(stamp(self.event.startAt));GameTooltip:Show() end
            end)
            icon:SetScript("OnLeave",function() GameTooltip:Hide() end)
            icon:Hide();b.icons[n]=icon
        end
        page.cells[i]=b
    end
    text(page,8,501,600,35,"Dungeon · Raid · Event  |  Alle Zeiten sind lokale PC-Zeit.\nTermine bleiben bis 24 Stunden nach Beginn sichtbar.",muted,12)
    page.dayHeading=text(page,646,10,354,30,"",gold,18)
    page.eventRows={}
    for i=1,3 do
        local b=button(page,646,55+(i-1)*38,350,35,"",function(self) page.selected=self.event.id;U.dirty=true end)
        b.label:SetJustifyH("LEFT");b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",38,-8);b.label:SetSize(302,27)
        b.icon=image(b,5,4,27,27,"Interface\\Icons\\INV_Sword_04");page.eventRows[i]=b
    end
    button(page,646,178,42,28,"<",function() page.eventPage=math.max(1,page.eventPage-1);U.dirty=true end)
    page.eventCount=text(page,706,186,230,22,"",muted,12)
    button(page,954,178,42,28,">",function() page.eventPage=page.eventPage+1;U.dirty=true end)
    page.detail=scrollText(page,646,222,330,215)
    for i,role in ipairs({"TANK","HEALER","DAMAGER"}) do
        button(page,646+(i-1)*119,450,112,30,roleNames[role],function()
            local _,notice=G.signup(page.selected,role);S.status(notice)
        end)
    end
    button(page,646,492,112,30,"Neu",function()
        U.openEventEditor({year=page.year,month=page.month,day=page.day})
    end)
    page.edit=button(page,765,492,112,30,"Bearbeiten",function()
        if page.selectedEvent and page.selectedEvent.owner==S.me then U.openEventEditor(nil,page.selectedEvent) end
    end)
    button(page,884,492,112,30,"Abmelden",function() local _,notice=G.signup(page.selected,nil);S.status(notice) end)
end

function U.updateCalendar(page)
    C.instanceCatalog("DUNGEON")
    page.heading:SetText(monthNames[page.month].." "..page.year)
    page.dayHeading:SetText(string.format("%02d.%02d.%04d",page.day,page.month,page.year))
    local monthEvents,dayEvents={},{}
    for _,event in ipairs(M.events(G.profiles(),time())) do
        local d=date("*t",event.startAt)
        if d.year==page.year and d.month==page.month then
            monthEvents[d.day]=monthEvents[d.day] or {};table.insert(monthEvents[d.day],event)
            if d.day==page.day then dayEvents[#dayEvents+1]=event end
        end
    end
    local days,offset=M.month(page.year,page.month)
    for i,b in ipairs(page.cells) do
        local day=i-offset;b.day=day>=1 and day<=days and day or nil
        b:SetShown(b.day~=nil)
        if b.day then
            local count=monthEvents[day] and #monthEvents[day] or 0
            b.label:SetText(day..(count>0 and ("\n"..count.." Termin"..(count==1 and "" or "e")) or ""))
            b:SetBackdropBorderColor(unpack(day==page.day and gold or {.20,.24,.31}))
        end
        for n,icon in ipairs(b.icons) do
            local event=b.day and monthEvents[b.day] and monthEvents[b.day][n]
            icon.event=event;icon:SetShown(event~=nil)
            if event then icon.texture:SetTexture(C.calendarIcon(event)) end
        end
    end
    page.eventPage=math.min(page.eventPage,math.max(1,math.ceil(#dayEvents/3)))
    page.eventCount:SetText(#dayEvents.." Termine · "..page.eventPage.." / "..math.max(1,math.ceil(#dayEvents/3)))
    local selected
    for _,event in ipairs(dayEvents) do if event.id==page.selected then selected=event end end
    if not selected and #dayEvents>0 then selected=dayEvents[1];page.selected=selected.id end
    page.selectedEvent=selected;page.edit:SetShown(selected~=nil and selected.owner==S.me)
    for i,b in ipairs(page.eventRows) do
        local event=dayEvents[(page.eventPage-1)*3+i];b.event=event;b:SetShown(event~=nil)
        if event then
            b.icon:SetTexture(C.calendarIcon(event))
            b.label:SetText(date("%H:%M",event.startAt).." · "..event.title)
        end
    end
    if not selected then page.detail:set("Kein Termin an diesem Tag.\n\nMit „Neu“ einen Dungeon, Raid oder ein anderes Gildenevent eintragen. Im Kalender einen Tag auswählen, um dessen Termine zu sehen.");return end
    local lines={selected.title,M.kinds[selected.kind].." · "..stamp(selected.startAt),"Ersteller: "..selected.owner,selected.note,""}
    if selected.capacity then
        lines[#lines+1]=selected.mainCount.."/"..selected.capacity.." Plätze · "..selected.reserveCount.."/"..selected.reserveLimit.." Reserve"
        if selected.kind=="DUNGEON" and selected.capacity==5 then
            local r=selected.roleCounts
            lines[#lines+1]="Tank "..r.TANK.."/1 · Heiler "..r.HEALER.."/1 · Schaden "..r.DAMAGER.."/3"
        end
    else lines[#lines+1]=selected.mainCount.." angemeldet" end
    for _,state in ipairs({{"main","Teilnehmer"},{"reserve","Reserve"},{"overflow","Ohne Zusage"}}) do
        local added=false
        for _,signup in ipairs(selected.signups) do
            if signup.status==state[1] then
                if not added then lines[#lines+1]="";lines[#lines+1]=state[2]..":";added=true end
                lines[#lines+1]=roleNames[signup.role].." · "..signup.name
            end
        end
    end
    lines[#lines+1]="";lines[#lines+1]="Zum Löschen eines eigenen Termins „Bearbeiten“ öffnen."
    page.detail:set(table.concat(lines,"\n"))
    -- Editor offers deletion only for the current character's own event.
    if not U.deleteEventButton and U.editor then U.addEditorDelete() end
end

function U.addEditorDelete()
    if U.deleteEventButton or not U.editor then return end
    local b=button(U.editor,425,20,185,28,"Termin löschen",function()
        if U.editor.eventID then G.removeEvent(U.editor.eventID);U.editor:Hide() end
    end)
    U.deleteEventButton=b
    U.editor:HookScript("OnShow",function() b:SetShown(U.editor.eventID~=nil) end)
end

function U.calendarWarning(event,phase)
    U.calendarWarnings=U.calendarWarnings or {}
    U.calendarWarnings[#U.calendarWarnings+1]={event=event,phase=phase}
    if not U.calendarWarningFrame then
        local f=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
        U.calendarWarningFrame=f;f:SetSize(710,104);f:SetPoint("TOP",UIParent,"TOP",0,-150)
        f:SetFrameStrata("FULLSCREEN_DIALOG");f:SetClampedToScreen(true);paint(f,.06,.035,.06,.94)
        f.icon=image(f,18,18,68,68)
        f.title=text(f,104,13,580,30,"",gold,21)
        f.message=text(f,104,47,580,48,"",white,17)
        f:Hide()
        function f:nextWarning()
            local notice=table.remove(U.calendarWarnings,1)
            if not notice then self:Hide();self:SetScript("OnUpdate",nil);return end
            local e=notice.event
            self.icon:SetTexture(C.calendarIcon(e))
            self.title:SetText((e.kind=="RAID" and "RAID" or "GILDENEVENT")..(notice.phase=="today" and " HEUTE" or " MORGEN"))
            self.message:SetText(e.title.."\n"..stamp(e.startAt))
            self.remaining=8;self:Show()
            self:SetScript("OnUpdate",function(frame,elapsed)
                frame.remaining=frame.remaining-elapsed
                if frame.remaining<=0 then frame:nextWarning() end
            end)
        end
    end
    local f=U.calendarWarningFrame
    if not f:IsShown() then f:nextWarning() end
end

function U.adminPage(page)
    page.mode="inactive";page.page=1
    text(page,15,12,950,30,"Gildenverwaltung",gold,22)
    button(page,15,62,220,32,"Inaktive Charaktere",function() page.mode="inactive";U.dirty=true end)
    button(page,251,62,220,32,"Rangrechte",function() page.mode="permissions";U.dirty=true end)
    page.inactive=CreateFrame("Frame",nil,page);page.inactive:SetPoint("TOPLEFT",0,-116);page.inactive:SetSize(1000,420)
    page.permissions=CreateFrame("Frame",nil,page);page.permissions:SetPoint("TOPLEFT",0,-116);page.permissions:SetSize(1000,420)
    local body=page.inactive
    page.days=edit(body,24,31,90,"Länger offline als (Tage)",4);page.days:SetText("30");page.days:SetNumeric(true);page.days.hint:SetWidth(232)
    page.days:SetScript("OnTextChanged",function() page.page=1;U.dirty=true end)
    button(body,267,29,220,30,"Gildenliste aktualisieren",function()
        C.call(C_GuildInfo and C_GuildInfo.GuildRoster);G.context();U.dirty=true
    end)
    text(body,24,81,940,43,"Die letzte Onlinezeit stammt aus der WoW-Gildenliste, auch ohne Addon beim betroffenen Charakter. Monate werden mit 30,5 Tagen angenähert; fehlende Werte bleiben unbekannt.",muted,12)
    page.inactiveList=scrollText(body,24,139,928,216)
    button(body,24,376,70,30,"<",function() page.page=math.max(1,page.page-1);U.dirty=true end)
    page.inactiveCount=text(body,112,384,720,24,"",muted,12)
    button(body,902,376,70,30,">",function() page.page=page.page+1;U.dirty=true end)
    local rights=page.permissions
    text(rights,24,5,940,55,"Ein ausgewählter Rang und alle höheren Ränge erhalten das Recht. Gildenleitung und fest eingetragene Projektadmins haben immer Zugriff. Die eigentlichen WoW-Gildenränge werden dabei nicht verändert.",muted,13)
    page.permissionInputs={}
    local descriptions={"Gildenrezepte lesen","Eigenen Rezeptstand teilen","Kalender lesen","Eigene Termine und Anmeldungen schreiben","Adminbereich lesen"}
    for i,key in ipairs(M.permissionKeys) do
        text(rights,24,83+(i-1)*53,390,32,descriptions[i],white,14)
        local b=dropdown(rights,435,76+(i-1)*53,480,function(value)
            local _,notice=S.Access.set(key,value);S.status(notice);U.dirty=true
        end)
        page.permissionInputs[key]=b
    end
    page.policyInfo=text(rights,24,352,940,68,"",muted,12)
end

function U.updateAdmin(page)
    page.inactive:SetShown(page.mode=="inactive");page.permissions:SetShown(page.mode=="permissions")
    if page.mode=="inactive" then
        local days=math.max(1,math.min(9999,tonumber(page.days:GetText()) or 30))
        local rows,unknown=M.inactive(G.roster,days)
        page.page=math.min(page.page,math.max(1,math.ceil(#rows/8)))
        local lines={}
        for i=(page.page-1)*8+1,math.min(#rows,page.page*8) do
            local r=rows[i]
            lines[#lines+1]=r.name.." · "..(r.rank or "Rang unbekannt").." · Stufe "..(r.level or "?")
            lines[#lines+1]="Offline: "..r.lastOnline.." (ca. "..math.floor(r.days).." Tage)\n"
        end
        if #rows==0 then lines[1]="Keine passenden Charaktere mit verfügbarer Offlinezeit." end
        page.inactiveList:set(table.concat(lines,"\n"))
        page.inactiveCount:SetText(#rows.." länger als "..days.." Tage offline · "..unknown.." unbekannt · Seite "..page.page.."/"..math.max(1,math.ceil(#rows/8)))
    else
        local count=C.call(GuildControlGetNumRanks) or 0
        local options,names={},{}
        for i=1,math.min(15,count) do
            local name=C.call(GuildControlGetRankName,i) or ("Rang "..(i-1))
            names[i-1]=name;options[#options+1]={label=name.." und höher",value=i-1}
        end
        options[#options+1]={label="Alle Gildenränge",value=99};names[99]="Alle Gildenränge"
        local policy=S.Access.policy();local manager=S.Access.can("managePermissions")
        for _,key in ipairs(M.permissionKeys) do
            local b=page.permissionInputs[key]
            b:setOptions(manager and options or {})
            b.label:SetText(names[policy[key]] or ("Rang "..policy[key].." und höher"))
        end
        page.policyInfo:SetText((manager and "Du kannst die Rechte ändern." or "Nur Gildenleitung und feste Projektadmins können diese Rechte ändern.")
            .." Stand: "..(policy.revision>0 and ("Version "..policy.revision.." von "..policy.author) or "Voreinstellung")
            .."\nDie Rangregeln steuern die Oberfläche und akzeptierte Änderungen. Sie verschlüsseln keine über den Gildenkanal verteilten Daten.")
    end
end
