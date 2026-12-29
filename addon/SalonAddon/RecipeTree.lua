local _,S=...
local U,C=S.UI,S.Client
local w=U.widgets
local gold,muted,white=w.gold,w.muted,w.white

-- Use the captured native profession categories, including their ancestors.
function U.recipePath(recipe,index)
    local path={recipe.professionName or "Beruf unbekannt"}
    local info=index[recipe.professionID] and index[recipe.professionID][recipe.id]
    if info then
        for _,name in ipairs(info.path) do
            if name~=path[#path] then path[#path+1]=name end
        end
    end
    if not info then path[#path+1]="Kategorie noch nicht erfasst" end
    return path
end

function U.materialPaths(row,index)
    local paths={}
    for _,recipe in pairs(row.uses or {}) do paths[#paths+1]=U.recipePath(recipe,index) end
    if #paths==0 then
        local _,class,subclass=C.call(C_Item and C_Item.GetItemInfoInstant,row.itemID)
        local path={"Materialgesuche"}
        path[#path+1]=type(subclass)=="string" and subclass~="" and subclass
            or type(class)=="string" and class~="" and class or "Ohne Berufszuordnung"
        paths[1]=path
    end
    return paths
end

local function branch(label,key,depth)
    return {label=label,key=key,depth=depth,children={},count=0}
end

local function ordered(children)
    local rows={}
    for _,child in pairs(children) do rows[#rows+1]=child end
    table.sort(rows,function(a,b)
        if (a.children~=nil)~=(b.children~=nil) then return a.children~=nil end
        if a.label~=b.label then return a.label<b.label end
        return a.key<b.key
    end)
    return rows
end

-- Render a bounded pool of rows. Even thousands of recipes need only the
-- frames that fit on screen, and mouse-wheel scrolling is row-accurate.
function U.createRecipeTree(parent,x,y,width,height,number,onSelect)
    local tree=w.panel(parent,x,y,width,height)
    tree.rows={};tree.states={};tree.nodes={}
    local rowHeight=math.floor((height-2)/number)
    local function move(delta)
        if tree.state then
            tree.state.offset=math.max(1,math.min(math.max(1,#tree.nodes-number+1),tree.state.offset+delta))
            U.dirty=true
        end
    end
    tree:EnableMouseWheel(true)
    tree:SetScript("OnMouseWheel",function(_,delta) move(-delta*3) end)
    for i=1,number do
        local b=w.button(tree,1,1+(i-1)*rowHeight,width-2,rowHeight-1,"",function(self)
            local node=self.node
            if not node then return end
            if node.children then
                tree.state.open[node.key]=not node.expanded
                if not node.expanded and i==number then tree.state.offset=tree.state.offset+1 end
                U.dirty=true
            else onSelect(node.data) end
        end)
        U.itemIcon(b,4,3,math.min(28,rowHeight-7))
        b.label:SetJustifyH("LEFT")
        b.label:SetFont(STANDARD_TEXT_FONT,12)
        b:EnableMouseWheel(true)
        b:SetScript("OnMouseWheel",function(_,delta) move(-delta*3) end)
        b:SetScript("OnEnter",function(self)
            self:SetBackdropBorderColor(unpack(gold))
            if self.node then
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                GameTooltip:SetText(self.node.label)
                GameTooltip:Show()
            end
        end)
        b:SetScript("OnLeave",function(self)
            self:SetBackdropBorderColor(unpack(self.selectedRow and gold or w.theme.separator));GameTooltip:Hide()
        end)
        b.itemIcon:EnableMouseWheel(true)
        b.itemIcon:SetScript("OnMouseWheel",function(_,delta) move(-delta*3) end)
        tree.rows[i]=b
    end
    w.button(parent,x,y+height+13,55,30,"<",function() move(-number) end)
    tree.counter=w.text(parent,x+65,y+height+21,width-130,24,"",muted,12)
    w.button(parent,x+width-55,y+height+13,55,30,">",function() move(number) end)

    function tree:set(rows,paths,label,key,selected,mode,query)
        local state=self.states[mode]
        if not state or state.query~=query then
            state={query=query,open={},offset=1};self.states[mode]=state
        end
        self.state=state
        local root=branch("","", -1)
        for _,row in ipairs(rows) do
            for _,path in ipairs(paths(row)) do
                local node=root
                local ancestors={root}
                for depth,name in ipairs(path) do
                    local segment="g:"..name
                    if not node.children[segment] then
                        node.children[segment]=branch(name,node.key.."/"..#name..":"..name,depth-1)
                        if depth==1 then
                            local recipe=row.recipe or row
                            node.children[segment].icon=U.professionIcon(recipe.professionName==name and recipe.professionID or nil,name)
                        end
                    end
                    node=node.children[segment];ancestors[#ancestors+1]=node
                end
                local id="i:"..tostring(key(row))
                if not node.children[id] then
                    node.children[id]={label=row.name,key=id,depth=#path,data=row}
                    for _,ancestor in ipairs(ancestors) do ancestor.count=ancestor.count+1 end
                end
            end
        end
        local flat={}
        local function flatten(node)
            for _,child in ipairs(ordered(node.children)) do
                flat[#flat+1]=child
                if child.children then
                    local open=state.open[child.key]
                    if open==nil then open=query~="" end
                    child.expanded=open
                    if open then flatten(child) end
                end
            end
        end
        flatten(root)
        self.nodes=flat
        state.offset=math.max(1,math.min(state.offset,math.max(1,#flat-number+1)))
        for i,b in ipairs(self.rows) do
            local node=flat[state.offset+i-1]
            b.node=node;b.data=node and node.data;b.recipe=b.data;b:SetShown(node~=nil)
            if node then
                local indent=math.min(node.depth,6)*17
                b.label:ClearAllPoints()
                b.itemIcon:ClearAllPoints()
                if node.children then
                    U.setItem(b,nil)
                    b.label:SetPoint("TOPLEFT",10+indent,-8);b.label:SetSize(width-20-indent,rowHeight-9)
                    b.label:SetTextColor(unpack(gold))
                    local symbolSize=math.min(24,rowHeight-12)
                    local icon=node.icon and "|T"..node.icon..":"..symbolSize..":"..symbolSize.."|t  " or ""
                    b.label:SetText((node.expanded and "−  " or "+  ")..icon..node.label.." ("..node.count..")")
                    w.rowStyle(b,false,true,i%2==0)
                else
                    local itemID=node.data.output or node.data.itemID
                    U.setItem(b,itemID)
                    b.itemIcon:SetPoint("TOPLEFT",7+indent,-4)
                    local left=12+indent+(itemID and 32 or 14)
                    b.label:SetPoint("TOPLEFT",left,-5);b.label:SetSize(width-left-8,rowHeight-6)
                    b.label:SetTextColor(unpack(white));b.label:SetText(label(node.data))
                    w.rowStyle(b,key(node.data)==selected,false,i%2==0)
                end
            end
        end
        self.counter:SetText(#rows.." Treffer · "..(#flat>0 and (state.offset.."–"..math.min(#flat,state.offset+number-1).."/"..#flat) or "0"))
    end
    return tree
end
