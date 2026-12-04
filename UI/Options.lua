local _, ns = ...
local L = ns.L

---------------------------------------------------------------------------
-- Options panel (the "Options" button at the top right of CraftSmart)
---------------------------------------------------------------------------

-- Display options are account-wide; anything not set counts as on.
function ns:Opt(key)
    local d = self.db and self.db.display
    return not d or d[key] ~= false
end

-- options that are off unless turned on
function ns:OptOn(key)
    return self.db and self.db.display and self.db.display[key] == true
end

function ns:IsMinimal()
    return self.db and self.db.viewMode == "minimal"
end

function ns:SetMinimal(on)
    self.db.viewMode = on and "minimal" or "full"
    local f = self.MainFrame
    if f then f:UpdateLayout() if f.embedded and self.ResizeProfessionsForPage then self:ResizeProfessionsForPage() end end
    if self.PositionMain and f and f:IsShown() and not f.embedded then self:PositionMain() end
    if self.OptionsFrame and self.OptionsFrame:IsShown() then self:PlaceOptions() end
end

function ns:SetOpt(key, on)
    self.db.display = self.db.display or {}
    self.db.display[key] = on and true or false
end

local function charGet(k) return function() return ns.char[k] ~= false end end
local function charSet(k, after) return function(on) ns.char[k] = on if after then after(on) end end end
local function optGet(k) return function() return ns:Opt(k) end end
local function optSet(k) return function(on) ns:SetOpt(k, on) end end

local SECTIONS = {
    { title = L["View"], items = {
        { label = L["Minimalist view"], tip = L["One narrow column: the recipe list with a small craft bar under it (selected recipe, your reagents, amount, Craft, Queue and Shop). The details, shopping list and queue panels are hidden.\n\nTurn off to get the full window back."],
          get = function() return ns:IsMinimal() end,
          set = function(on) ns:SetMinimal(on) end },
        { label = L["Replace WoW UI"], tip = L["When a profession opens (including with its keybind), the game's window is kept open but hidden, and CraftSmart opens in its place. Esc or closing CraftSmart closes the profession.\n\nThe WoW UI button at the top brings the game's window back with CraftSmart beside it. If TradeSkillMaster is installed, the TSM button switches to TSM's crafting window instead."],
          get = optGet("background"), set = optSet("background") },
    } },
    { title = L["Buttons"], items = {
        { label = L["Minimap button"], tip = L["The CraftSmart button on the minimap. Left-click opens CraftSmart, right-click opens the craft queue. Same as /cs minimap."],
          get = function() return not (ns.db.minimap and ns.db.minimap.hide) end,
          set = function(on) ns:SetMinimapShown(on) end },
        { label = L["Broker launcher (Titan Panel, ElvUI...)"], tip = L["The CraftSmart launcher for LibDataBroker displays. Turning this on or off takes effect after a UI reload."],
          get = function() return ns.db.minimap.broker ~= false end,
          set = function(on) ns:SetBrokerEnabled(on) end },
    } },
    { title = L["Windows"], items = {
        { label = L["Remember window position"], tip = L["Off: CraftSmart opens at its default spot every time, and moving it only lasts until you close it.\n\nOn: it opens where you last moved it. /cs resetpos puts it back."], get = function() return ns.char.rememberPos == true end, set = charSet("rememberPos", function(on) if on then ns:SaveWindowPos() end end) },
        { label = L["Open with the Professions window"], tip = L["Show CraftSmart beside the Professions window when you open a profession."], get = charGet("autoShow"), set = charSet("autoShow") },
        { label = L["Shopping list: count your mailbox"], tip = L["Count items waiting in your mailbox (Auction House purchases arrive there) as items you have, so the shopping list and the Auctionator list don't buy them again. Your bank always counts. Both are remembered from your last visit."], get = optGet("countMail"), set = function(on) ns:SetOpt("countMail", on) ns:RefreshUI() end },
        { label = L["Make room for vendor and NPC windows"], tip = L["When CraftSmart replaces the Professions window and you talk to a vendor, trainer, quest giver, banker or mailbox, their window opens beside CraftSmart instead of on top of it."], get = optGet("npcPush"), set = function(on) ns:SetOpt("npcPush", on) if ns.MainFrame and ns.MainFrame:IsShown() then ns:PositionMain() end end },
        { label = L["NPC windows open to the right of CraftSmart"], tip = L["On: CraftSmart stays where it is and the vendor or NPC window opens to its right.\n\nOff: the vendor or NPC window opens on the left and CraftSmart moves to its right, like the game's own windows."], get = optGet("npcRight"), set = function(on) ns:SetOpt("npcRight", on) if ns.MainFrame and ns.MainFrame:IsShown() then ns:PositionMain() end end },
        { label = L["Auction House shopping panel"], tip = L["Show the CraftSmart shopping panel next to the Auction House."],
          get = charGet("ahPanel"), set = charSet("ahPanel", function(on) if ns.AHPanel then ns.AHPanel:SetShown(on) end end) },
        { label = L["Stars in the Professions recipe list"], tip = L["Mark the recipe CraftSmart recommends in the game's recipe list."], get = charGet("marks"), set = charSet("marks") },
        { label = L["CraftSmart line in item tooltips"], tip = L["Add a line to reagent tooltips showing what your route needs."], get = charGet("tooltip"), set = charSet("tooltip") },
    } },
    { title = L["Show in CraftSmart"], items = {
        { label = L["Show all professions"], tip = L["Show a button for every profession at the top of CraftSmart, including the ones this character hasn't learned, so you can browse their guides and recipes. Off: only the professions you know."], get = function() return ns:OptOn("allProfs") end,
          set = function(on) ns.db.display = ns.db.display or {} ns.db.display.allProfs = on and true or nil end },
        { label = L["Have Mats: all recipes"], tip = L["Have Mats normally lists only recipes that still give skill-ups. Turn this on to list every recipe you have the mats for, skill-ups first. (Always on for professions without a guide, like Skinning and Fishing.)"],
          get = function() return ns.db.display and ns.db.display.matsAll == true end,
          set = function(on) ns.db.display = ns.db.display or {} ns.db.display.matsAll = on and true or nil end },
        { label = L["All: group by how you get them"], tip = L["Group the All tab by Trainer, Vendor, Quest reward and Drop instead of by recipe type (Cloaks, Leather Boots, Potions...)."], get = function() return ns:OptOn("learnBySource") end,
          set = function(on) ns.db.display = ns.db.display or {} ns.db.display.learnBySource = on and true or nil end },
        { label = L["Learned: also show recipes you haven't learned"], tip = L["Also list recipes you don't know yet in the Learned list: the ones your profession window shows and the leveling guide's own recipes, with how to learn each (trainer, vendor, quest or drop). Recipes only the other faction can get are left out."], get = function() return ns:OptOn("allUnlearned") end,
          set = function(on) ns.db.display = ns.db.display or {} ns.db.display.allUnlearned = on and true or nil end },
        { label = L["Alternative recipes in the Guide"], tip = L["Show the guide's other options for each skill range (alt / opt). Turn off to see only the recipes you're following."], get = optGet("alts"), set = optSet("alts") },
        { label = L["Trainer milestones in the Guide"], tip = L["Show the blue trainer / skill cap rows."], get = optGet("trainers"), set = optSet("trainers") },
        { label = L["Finished steps in the Guide"], tip = L["Keep steps you've already passed in the list."], get = optGet("finished"), set = optSet("finished") },
        { label = L["Guide notes row"], tip = L["Show the 'Guide notes & changes' row at the top of the Guide."], get = optGet("notesRow"), set = optSet("notesRow") },
        { label = L["Skill-up symbols"], tip = L["Show the orange / yellow / green skill-up chevrons beside known recipes."], get = optGet("diffIcons"), set = optSet("diffIcons") },
        { label = L["Prefer easy-to-get recipes"], tip = L["When picking the cheapest of the guide's options ($ and Pick cheapest $), skip options that need a drop recipe you haven't learned yet, unless no other option has prices. Trainer, vendor and quest recipes are fine."], get = optGet("easyRecipes"), set = optSet("easyRecipes") },
        { label = L["Cheapest option markers ($)"], tip = L["Mark the cheapest of the guide's alternatives with a green $."], get = optGet("cheapMarks"), set = optSet("cheapMarks") },
        { label = L["Prices in the shopping list"], tip = L["Show Auction House and vendor prices on each shopping list row. The total stays at the bottom."], get = optGet("shopPrices"), set = optSet("shopPrices") },
    } },
}

local function CreateCheck(parent, item)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb.label = ns.Font(cb, "GameFontHighlight")
    cb.label:SetPoint("LEFT", cb, "RIGHT", 2, 1)
    cb.label:SetText(item.label)
    cb.item = item
    cb:SetScript("OnClick", function(self)
        item.set(self:GetChecked() and true or false)
        ns:RefreshUI()
        parent:Refresh()
    end)
    cb:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(item.label, 1, 1, 1)
        GameTooltip:AddLine(item.tip, nil, nil, nil, true)
        GameTooltip:Show()
    end)
    cb:SetScript("OnLeave", GameTooltip_Hide)
    return cb
end

function ns:CreateOptionsPanel(f)
    if self.OptionsFrame then return self.OptionsFrame end
    local p = CreateFrame("Frame", "CraftSmartOptions", f, "BackdropTemplate")
    ns.SkinPanel(p, 0.97)
    p:SetWidth(290)
    p:SetFrameLevel((f:GetFrameLevel() or 1) + 5)
    p:EnableMouse(true)
    p:Hide()

    p.title = ns.Font(p, "GameFontNormalLarge")
    p.title:SetPoint("TOPLEFT", 12, -10)
    p.title:SetText(L["Options"])
    local close = CreateFrame("Button", nil, p, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 0, 0)
    -- addon version, small and grey, just left of the close button
    p.version = ns.Font(p, "GameFontDisableSmall", "RIGHT")
    p.version:SetPoint("RIGHT", close, "LEFT", -2, 0)
    p.version:SetTextColor(0.6, 0.6, 0.6)
    p.version:SetText("v" .. tostring(ns.version or "?"))

    p.checks = {}
    local y = -36
    for _, sec in ipairs(SECTIONS) do
        local h = ns.Font(p, "GameFontNormal")
        h:SetPoint("TOPLEFT", 12, y)
        h:SetText(sec.title)
        y = y - 18
        for _, item in ipairs(sec.items) do
            local cb = CreateCheck(p, item)
            cb:SetPoint("TOPLEFT", 14, y)
            p.checks[#p.checks + 1] = cb
            y = y - 22
        end
        y = y - 6
    end

    p.reloadNote = ns.Font(p, "GameFontHighlightSmall")
    p.reloadNote:SetPoint("TOPLEFT", 14, y - 4)
    p.reloadNote:SetText(L["|cffffd100The broker change needs a reload.|r"])
    p.reload = ns.Button(p, L["Reload UI"], 90, 20, function() ReloadUI() end)
    p.reload:SetPoint("TOPRIGHT", -12, y)

    p.showAll = ns.Button(p, L["Show everything"], 120, 20, function()
        local d = ns.db.display or {}
        ns.db.display = { matsAll = d.matsAll, allUnlearned = d.allUnlearned, easyRecipes = d.easyRecipes, learnBySource = d.learnBySource }
        ns:RefreshUI()
        p:Refresh()
    end)
    p.showAll:SetPoint("TOPLEFT", 12, y - 28)
    p.simple = ns.Button(p, L["Simple view"], 120, 20, function()
        for _, k in ipairs({ "alts", "trainers", "finished", "notesRow", "cheapMarks" }) do ns:SetOpt(k, false) end
        ns:RefreshUI()
        p:Refresh()
    end)
    p.simple:SetPoint("LEFT", p.showAll, "RIGHT", 6, 0)
    p.simple:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Simple view"], 1, 1, 1)
        GameTooltip:AddLine(L["Guide shows only the recipes you're following from your current skill on, without alternatives, trainers, notes or $ markers."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    p.simple:SetScript("OnLeave", GameTooltip_Hide)
    p.contentHeight = -(y - 28) + 34
    p:SetHeight(p.contentHeight)

    -- wide enough for the longest option (labels are longer in some languages)
    function p:FitWidth()
        local w = 290
        for _, cb in ipairs(self.checks) do
            local lw = cb.label:GetStringWidth() or 0
            w = math.max(w, 14 + 24 + 2 + lw + 16)
        end
        local bw = 12 + (self.showAll:GetWidth() or 120) + 6 + (self.simple:GetWidth() or 120) + 12
        w = math.max(w, bw, (self.title:GetStringWidth() or 0) + (self.version:GetStringWidth() or 0) + 60)
        self:SetWidth(math.ceil(w))
    end
    p:FitWidth()

    function p:Refresh()
        for _, cb in ipairs(self.checks) do cb:SetChecked(cb.item.get()) end
        local reload = ns.BrokerNeedsReload and ns:BrokerNeedsReload()
        self.reload:SetShown(reload)
        self.reloadNote:SetShown(reload)
    end
    p:SetScript("OnShow", function(self) self:FitWidth() self:Refresh() end)
    self.OptionsFrame = p
    return p
end

function ns:ToggleOptions()
    local f = self:CreateMainFrame()
    local p = self:CreateOptionsPanel(f)
    if p:IsShown() then p:Hide() else
        if not f:IsShown() then self:OpenStandalone() end
        self:PlaceOptions()
        p:Show()
    end
end

-- The options open as a side panel next to the CraftSmart window: on the
-- right, or on the left when there's no room on the right of the screen.
function ns:PlaceOptions()
    local f, p = self.MainFrame, self.OptionsFrame
    if not f or not p then return end
    if p.FitWidth then p:FitWidth() end
    p:ClearAllPoints()
    local right, left = f:GetRight(), f:GetLeft()
    local screen = UIParent:GetRight() or (GetScreenWidth and GetScreenWidth()) or 0
    local w = p:GetWidth() + 4
    if right and left and right + w > screen and left - w >= 0 then
        p:SetPoint("TOPRIGHT", f, "TOPLEFT", -4, 0)
    else
        p:SetPoint("TOPLEFT", f, "TOPRIGHT", 4, 0)
    end
    -- full height of the window, like the shopping panel, unless the options need more
    local fh = f:GetHeight()
    if fh and p.contentHeight and fh > p.contentHeight then p:SetHeight(fh) elseif p.contentHeight then p:SetHeight(p.contentHeight) end
end
