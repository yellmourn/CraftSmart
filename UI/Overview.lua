local _, ns = ...
local L = ns.L

---------------------------------------------------------------------------
-- Professions overview: shown in CraftSmart while no profession is open (for
-- example the first time after a login or /reload). Lists your professions
-- with their skill, like the game's overview page. Clicking one opens it (a
-- secure cast, the same as clicking it in the spellbook), and CraftSmart then
-- switches to its recipes.
---------------------------------------------------------------------------
local ROW_H = 54
local MAX_ROWS = 8

local function RankName(max)
    if not max or max <= 0 then return "" end
    if max <= 75 then return "Apprentice"
    elseif max <= 150 then return "Journeyman"
    elseif max <= 225 then return "Expert"
    else return "Artisan" end
end

-- Every profession the character has (crafting and gathering), in the game's order
local function KnownProfessions()
    local out = {}
    if not (GetProfessions and GetProfessionInfo) then return out end
    local list = { GetProfessions() }
    -- primary professions first, then Cooking, Fishing, First Aid (like the game's page)
    for _, i in ipairs({ 1, 2, 5, 4, 6, 3 }) do
        local idx = list[i]
        if idx then
            local ok, name, icon, rank, max, _, _, skillLine = pcall(GetProfessionInfo, idx)
            if ok and name then
                local prof = skillLine and ns.bySkillLine[skillLine]
                out[#out + 1] = { name = name, icon = icon, rank = rank or 0, max = max or 0, prof = prof }
            end
        end
    end
    -- anything CraftSmart knows about that the list above missed
    for _, key in ipairs(ns.order) do
        local s = ns.char.skills[key]
        local seen = false
        for _, e in ipairs(out) do if e.prof and e.prof.key == key then seen = true end end
        if s and not seen then
            local p = ns.professions[key]
            out[#out + 1] = { name = ns:PN(p), icon = p.icon, rank = s.level or 0, max = s.max or 0, prof = p }
        end
    end
    return out
end

local function CreateRow(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(ROW_H - 6)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 0.82, 0.3, 0.10)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.25)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(38, 38)
    b.icon:SetPoint("LEFT", 6, 0)
    b.name = ns.Font(b, "GameFontNormalLarge")
    b.name:SetPoint("TOPLEFT", b.icon, "TOPRIGHT", 10, -2)
    b.rank = ns.Font(b, "GameFontHighlightSmall")
    b.rank:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -3)
    b.rank:SetTextColor(0.75, 0.75, 0.75)

    local bar = CreateFrame("StatusBar", nil, b)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(0.2, 0.55, 0.2)
    bar:SetHeight(16)
    bar:SetPoint("LEFT", b, "LEFT", 210, 0)
    bar:SetPoint("RIGHT", b, "RIGHT", -12, 0)
    local barBg = bar:CreateTexture(nil, "BACKGROUND")
    barBg:SetAllPoints()
    barBg:SetColorTexture(0, 0, 0, 0.6)
    bar.text = ns.Font(bar, "GameFontHighlightSmall", "CENTER")
    bar.text:SetPoint("CENTER")
    b.bar = bar

    b.ShowTooltip = function(self, owner)
        GameTooltip:SetOwner(owner or self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.data and self.data.name or "")
        if self.openKey then
            GameTooltip:AddLine(L["Click to open it in CraftSmart."], 1, 1, 1)
        elseif self.data and not self.data.prof then
            GameTooltip:AddLine(L["A gathering profession - nothing to craft here."], 0.6, 0.6, 0.6, true)
        elseif InCombatLockdown() then
            GameTooltip:AddLine(L["Can't open professions in combat."], 1, 0.4, 0.4)
        end
        GameTooltip:Show()
    end
    -- the click itself is a secure cast laid over the row (addons can't open professions)
    b:SetScript("OnEnter", function(self)
        if self.openKey and ns:PlaceCastOverlay(self, self.openKey, true) then return end
        self:ShowTooltip()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:SetScript("OnClick", function(self)
        -- only reached when the secure overlay couldn't be placed (combat)
        if self.data and self.data.prof then ns.char.selected = self.data.prof.key ns:RefreshUI() end
    end)
    return b
end

function ns:CreateOverview(f)
    local o = CreateFrame("Frame", nil, f, "BackdropTemplate")
    ns.SkinPanel(o, 0.75)
    o:Hide()
    o.title = ns.Font(o, "GameFontNormalLarge")
    o.title:SetPoint("TOPLEFT", 14, -12)
    o.title:SetText(L["Professions"])
    o.hint = ns.Font(o, "GameFontHighlightSmall")
    o.hint:SetPoint("TOPLEFT", o.title, "BOTTOMLEFT", 0, -4)
    o.hint:SetText(L["Click a profession to open it."])
    o.hint:SetTextColor(0.7, 0.7, 0.7)
    o.rows = {}
    for i = 1, MAX_ROWS do
        local r = CreateRow(o)
        r:SetPoint("TOPLEFT", 10, -50 - (i - 1) * ROW_H)
        r:SetPoint("RIGHT", o, "RIGHT", -10, 0)
        o.rows[i] = r
    end
    o.empty = ns.Font(o, "GameFontDisable", "CENTER")
    o.empty:SetPoint("CENTER")
    o.empty:SetText(L["You haven't learned any professions yet.\nVisit a profession trainer to get started."])
    -- with no professions, CraftSmart can still be a reference: browse every profession
    o.browse = ns.Button(o, L["Browse all professions"], 150, 22, function()
        ns.db.display = ns.db.display or {}
        ns.db.display.allProfs = true
        ns:RefreshUI()
    end)
    o.browse:SetPoint("TOP", o.empty, "BOTTOM", 0, -12)
    o.browse:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(L["Browse all professions"], 1, 1, 1)
        GameTooltip:AddLine(L["Turns on Show all professions (Options): a button for every profession appears at the top, so you can look through its guide, recipes and reagents."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    o.browse:SetScript("OnLeave", GameTooltip_Hide)

    function o:Refresh()
        local list = KnownProfessions()
        local combat = InCombatLockdown()
        for i, r in ipairs(self.rows) do
            local d = list[i]
            r.data = d
            if d then
                r.icon:SetTexture(d.icon or (d.prof and d.prof.icon))
                r.icon:SetDesaturated(not d.prof)
                r.name:SetText(d.name)
                r.rank:SetText(RankName(d.max))
                r.bar:SetMinMaxValues(0, (d.max and d.max > 0) and d.max or 1)
                r.bar:SetValue(d.rank or 0)
                r.bar.text:SetText(("%s %d/%d"):format(d.name, d.rank or 0, d.max or 0))
                r.bar:SetStatusBarColor(d.prof and 0.2 or 0.35, d.prof and 0.55 or 0.35, d.prof and 0.2 or 0.35)
                r.openKey = (d.prof and not combat and ns:CanOpenProfession(d.prof.key, true)) and d.prof.key or nil
                r:Show()
            else
                r:Hide()
            end
        end
        local allOn = ns:OptOn("allProfs")
        self.empty:SetText(#list == 0 and allOn and L["You haven't learned any professions yet.\nPick a profession at the top to browse its guide and recipes."]
            or L["You haven't learned any professions yet.\nVisit a profession trainer to get started."])
        self.empty:SetShown(#list == 0)
        self.browse:SetShown(#list == 0 and not allOn)
    end
    return o
end
