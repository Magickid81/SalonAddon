local _,S=...
local U,E,C,G=S.UI,S.Enchantments,S.Client,S.Guild
local w=U.widgets
local text,button,edit,panel,scrollText=w.text,w.button,w.edit,w.panel,w.scrollText
local gold,muted,white=w.gold,w.muted,w.white

local function equipmentButton(parent,x,y,definition,onSelect)
    local b=button(parent,x,y,151,43,"",function(self) onSelect(self.slot) end)
    b.slot=definition[1];b.slotLabel=definition[2]
    local icon=b:CreateTexture(nil,"ARTWORK");icon:SetPoint("TOPLEFT",5,-5);icon:SetSize(32,32);b.icon=icon
    b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",43,-6);b.label:SetSize(103,34);b.label:SetJustifyH("LEFT");b.label:SetFont(STANDARD_TEXT_FONT,12)
    b:SetScript("OnEnter",function(self)
        self:SetBackdropBorderColor(unpack(gold))
        if self.item and self.item.link then
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            if type(GameTooltip.SetInventoryItem)=="function" then GameTooltip:SetInventoryItem("player",self.slot)
            else GameTooltip:SetHyperlink(self.item.link) end
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave",function(self) self:SetBackdropBorderColor(.30,.29,.26,1);GameTooltip:Hide() end)
    return b
end

local function enchantButton(parent,x,y,width,onSelect)
    local b=button(parent,x,y,width,41,"",function(self) if self.recipe then onSelect(self.recipe.id) end end)
    local icon=b:CreateTexture(nil,"ARTWORK");icon:SetPoint("TOPLEFT",5,-5);icon:SetSize(30,30);b.icon=icon
    b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",43,-5);b.label:SetSize(width-50,36);b.label:SetFont(STANDARD_TEXT_FONT,12);b.label:SetJustifyH("LEFT")
    b:SetScript("OnEnter",function(self)
        self:SetBackdropBorderColor(unpack(gold))
        if self.recipe then
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            if type(GameTooltip.SetSpellByID)=="function" then C.call(GameTooltip.SetSpellByID,GameTooltip,self.recipe.id)
            else C.call(GameTooltip.SetHyperlink,GameTooltip,"spell:"..self.recipe.id) end
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave",function(self) self:SetBackdropBorderColor(.30,.29,.26,1);GameTooltip:Hide() end)
    return b
end

function U.enchantmentPage(page)
    page.enchantments=true;page.slot=1;page.recipePage=1;page.makerIndex=1
    text(page,8,7,305,27,"Deine Ausrüstung",gold,19)
    text(page,8,38,306,42,"Wähle einen Ausrüstungsplatz. Über dem Symbol siehst du den WoW-Tooltip.",muted,12)
    page.gear={}
    for i,definition in ipairs(E.slots) do
        local column=math.floor((i-1)/9);local row=(i-1)%9
        page.gear[i]=equipmentButton(page,8+column*155,82+row*46,definition,function(slot)
            page.slot=slot;page.recipeID=nil;page.recipePage=1;page.makerIndex=1;U.dirty=true
        end)
    end
    text(page,8,508,310,25,"Grün: bereits verzaubert · Grau: leer",muted,12)
    page.equippedTitle=text(page,330,7,478,44,"",gold,18)
    page.equippedStatus=text(page,330,48,665,25,"",muted,12)
    button(page,820,5,180,34,"Gilde abgleichen",function() G.request() end)
    page.search=edit(page,334,82,326,"Verzauberung suchen",120)
    page.search:SetScript("OnTextChanged",function() page.recipeID=nil;page.recipePage=1;page.makerIndex=1;U.dirty=true end)
    page.search:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    page.list=panel(page,330,122,336,350);page.rows={}
    for i=1,8 do
        page.rows[i]=enchantButton(page.list,1,1+(i-1)*43,334,function(id)
            page.recipeID=id;page.makerIndex=1;U.dirty=true
        end)
    end
    button(page,330,492,48,30,"<",function() page.recipePage=math.max(1,page.recipePage-1);U.dirty=true end)
    page.count=text(page,390,500,215,22,"",muted,12)
    button(page,618,492,48,30,">",function() page.recipePage=page.recipePage+1;U.dirty=true end)
    page.detailTitle=text(page,682,81,315,48,"Verzauberung wählen",gold,16)
    page.detail=scrollText(page,682,136,302,102)
    text(page,682,245,315,22,"Verzauberer",gold,14)
    page.makerPrev=button(page,682,269,40,30,"<",function() page.makerIndex=math.max(1,page.makerIndex-1);U.dirty=true end)
    page.makerNext=button(page,956,269,40,30,">",function() page.makerIndex=page.makerIndex+1;U.dirty=true end)
    page.maker=text(page,732,269,214,43,"",white,13)
    page.materialTitle=text(page,682,319,315,22,"Benötigte Materialien",gold,14)
    page.materials=U.makeMaterialList(page,682,346,290,130)
    page.footer=text(page,682,489,315,47,"",muted,12)
end

function U.updateEnchantments(page)
    local item;local equipment=E.equipment()
    for i,b in ipairs(page.gear) do
        local row=equipment[i];b.item=row
        b.icon:SetTexture(row.icon or "Interface\\Buttons\\UI-Quickslot2")
        local line="Leer"
        if row.link then
            line=row.enchantID and row.enchantID>0 and "|cff63d78cVerzaubert|r" or row.enchantID==0 and "Unverzaubert" or "Ausgerüstet"
        end
        b.label:SetText(row.label.."\n"..line)
        b:SetBackdropBorderColor(unpack(row.slot==page.slot and gold or {.20,.24,.31}))
        if row.slot==page.slot then item=row end
    end
    if page.lastLink~=(item and item.link) then
        page.lastLink=item and item.link;page.recipeID=nil;page.recipePage=1;page.makerIndex=1
    end
    if item then
        page.search.hint:SetText("Verzauberung für "..item.label.." suchen")
        page.equippedTitle:SetText(item.name or (item.label.." – leer"))
        page.equippedStatus:SetText(item.label..(item.enchantID and item.enchantID>0 and " · Bereits verzaubert (Details im Gegenstandstooltip)" or ""))
    end
    local rows=E.forItem(item,page.search:GetText())
    local maximum=math.max(1,math.ceil(#rows/8));page.recipePage=math.max(1,math.min(page.recipePage,maximum))
    local chosen
    for _,r in ipairs(rows) do if r.id==page.recipeID then chosen=r end end
    for i,b in ipairs(page.rows) do
        local row=rows[(page.recipePage-1)*8+i];b.recipe=row;b:SetShown(row~=nil)
        if row then
            local spell=C.call(C_Spell and C_Spell.GetSpellInfo,row.id)
            b.icon:SetTexture(spell and spell.iconID or "Interface\\Icons\\INV_Enchant_DustDream")
            b.label:SetText(row.name.."\n"..#row.makers.." Verzauberer · "..(row.confirmed and "Geprüft" or "Platzvorschlag"))
            b:SetBackdropBorderColor(unpack(row.id==page.recipeID and gold or {.20,.24,.31}))
        end
    end
    page.count:SetText(#rows.." Rezepte · "..page.recipePage.." / "..maximum)
    page.makerPrev:SetShown(chosen~=nil);page.makerNext:SetShown(chosen~=nil)
    page.materials:set({});page.maker:SetText("")
    if not chosen then
        page.detailTitle:SetText("Verzauberung wählen")
        if not item or not item.link then page.detail:set("Dieser Ausrüstungsplatz ist leer. Wähle einen getragenen Gegenstand aus.")
        elseif #rows==0 then page.detail:set("Keine passenden Verzauberungen für "..item.label.." erfasst. Verzauberer können ihre Berufsrezepte über den Gildenabgleich bereitstellen.")
        else page.detail:set("Wähle ein Rezept in der mittleren Liste, um Verzauberer und Materialien zu sehen.") end
        page.materialTitle:SetText("Benötigte Materialien");page.footer:SetText("");return
    end
    page.detailTitle:SetText(chosen.name)
    local description=E.description(chosen.id) or "Effekt im WoW-Zaubertooltip ansehen."
    page.detail:set((chosen.confirmed and "|cff63d78cFür dieses Item vom Spiel bestätigt.|r" or "|cffe7bd65Platzvorschlag; Eignung im Handelsfenster prüfen.|r").."\n"..description)
    page.makerIndex=math.max(1,math.min(page.makerIndex,#chosen.makers));local maker=chosen.makers[page.makerIndex]
    page.maker:SetText(maker.name.."\n"..(maker.stale and "Veraltete Daten" or maker.online and "Online" or "Offline").." · "..page.makerIndex.."/"..#chosen.makers)
    local materials=E.materials(chosen,maker)
    page.materialTitle:SetText(materials and "Benötigte Materialien (1×)" or "Materialdaten noch nicht erfasst")
    page.materials:set(materials or {},false)
    page.footer:SetText("Wende dich an diesen Verzauberer. Die Verzauberung erfolgt am Gegenstand im Handelsfenster.")
end
