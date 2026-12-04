local _, ns = ...
local L = ns.L

---------------------------------------------------------------------------
-- Minimap button + LibDataBroker launcher
-- Left-click: open/close CraftSmart (works without a profession window open)
-- Right-click: open CraftSmart on the craft queue
-- Drag: move around the minimap. /cs minimap hides or shows it.
-- If LibDBIcon is loaded (minimap button bags), it handles the button instead.
---------------------------------------------------------------------------
local ICON = "Interface\\AddOns\\CraftSmart\\Media\\CraftSmartIcon"

local function Tooltip(tt)
    tt:AddLine(L["CraftSmart"])
    local prof = ns:GetSelectedProf()
    if prof then
        local lvl, max, known = ns:GetSkill(prof)
        if known then tt:AddDoubleLine(ns:PN(prof), ("%d / %d"):format(lvl, max), 1, 1, 1, 1, 1, 1) end
        local cur = ns:CurrentStep(prof)
        if cur then tt:AddDoubleLine(L["Next"], ns:RN(cur.recipe), 1, 0.82, 0, 1, 1, 1) end
    end
    local q = ns:QueueCount()
    if q > 0 then tt:AddDoubleLine(L["Queued crafts"], q, 1, 0.82, 0, 1, 1, 1) end
    tt:AddLine(" ")
    tt:AddLine(L["Left-click: open / close (opens your profession too)"], 0.6, 0.6, 0.6)
    tt:AddLine(L["Right-click: open the craft queue"], 0.6, 0.6, 0.6)
end

local function Click(button)
    if button == "RightButton" then
        local f = ns:CreateMainFrame()
        ns.char.rightView = "queue"
        ns.char.showShop = true
        f:UpdateLayout()
        if not f:IsShown() then ns:OpenStandalone() else ns:RefreshUI() end
    else
        ns:Toggle()
    end
end

-- Open CraftSmart as its own window (no Professions window needed)
function ns:OpenStandalone()
    local f = self:CreateMainFrame()
    f.standalone = not (self.ProfessionHost and self:ProfessionHost())   -- opened with no profession open
    if f.embedded then f:SetEmbedded(nil) end
    f.autoShown = nil
    f.scrollToCurrent = true
    f:Show()
    self:PositionMain()
end

function ns:BrokerText()
    local prof = self:GetSelectedProf()
    local text = L["CraftSmart"]
    if prof then
        local lvl, max, known = self:GetSkill(prof)
        if known then text = ("%s %d/%d"):format(ns:PN(prof), lvl, max) end
    end
    local q = self:QueueCount()
    if q > 0 then text = text .. (L[" |cffffd100(%d queued)|r"]):format(q) end
    return text
end

---------------------------------------------------------------------------
-- Own minimap button (used when LibDBIcon isn't available)
---------------------------------------------------------------------------
local function UpdatePosition(b)
    local angle = math.rad(ns.db.minimap.minimapPos or 215)
    local r = (Minimap:GetWidth() / 2) + 6
    b:ClearAllPoints()
    b:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

function ns:CreateMinimapButton()
    if self.minimapButton or not Minimap then return end
    -- secure, so a left-click can also open your profession (a /cast, like the spellbook)
    local b = CreateFrame("Button", "CraftSmartMinimapButton", Minimap, "SecureActionButtonTemplate")
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("AnyUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetSize(20, 20)
    bg:SetPoint("TOPLEFT", 7, -5)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON)
    icon:SetSize(20, 20)
    icon:SetPoint("TOPLEFT", 6, -6)
    b.icon = icon
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")

    b:SetScript("PreClick", function(self, button)
        if InCombatLockdown() then return end
        local cast = button == "LeftButton" and ns:LauncherCastName()
        self:SetAttribute("type1", cast and "macro" or nil)
        self:SetAttribute("macrotext1", cast and ("/cast " .. cast) or nil)
    end)
    b:HookScript("OnClick", function(_, button) Click(button) end)
    ns.LauncherClick = Click
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        Tooltip(GameTooltip)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:SetScript("OnDragStart", function(self)
        self:LockHighlight()
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            ns.db.minimap.minimapPos = math.deg(math.atan2(cy / scale - my, cx / scale - mx)) % 360
            UpdatePosition(self)
        end)
    end)
    b:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        self:UnlockHighlight()
    end)
    self.minimapButton = b
    UpdatePosition(b)
    b:SetShown(not self.db.minimap.hide)
end

---------------------------------------------------------------------------
-- Setup at login (after every addon, so broker displays have loaded LDB)
---------------------------------------------------------------------------
-- Opening CraftSmart from the minimap also opens the selected profession
-- (hidden behind CraftSmart when "Replace the Professions window" is on).
function ns:LauncherCastName()
    local f = self.MainFrame
    if f and f:IsShown() then return nil end          -- this click closes CraftSmart
    if self.tradeOpen then return nil end
    local prof = self:GetSelectedProf()
    if not prof or not self.char.skills[prof.key] then
        for _, key in ipairs(self.order) do
            if self.char.skills[key] and self:ProfessionCastName(key) then prof = self.professions[key] break end
        end
    end
    return prof and self:ProfessionCastName(prof.key) or nil
end

function ns:InstallLaunchers()
    if self.launchersInstalled then return end
    self.launchersInstalled = true
    self.db.minimap = self.db.minimap or { minimapPos = 215, hide = false }
    -- the broker launcher is created once at login; turning it off takes a /reload
    self.brokerLoaded = self.db.minimap.broker ~= false

    local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
    if LDB and self.brokerLoaded then
        self.ldb = LDB:NewDataObject("CraftSmart", {
            type = "data source",
            label = L["CraftSmart"],
            text = L["CraftSmart"],
            icon = ICON,
            OnClick = function(_, button) Click(button) end,
            OnTooltipShow = function(tt) Tooltip(tt) end,
        })
    end
    -- CraftSmart's own (secure) minimap button rather than LibDBIcon's, so
    -- clicking it can open your profession as well
    self:CreateMinimapButton()
    self:UpdateBroker()
end

function ns:UpdateBroker()
    if self.ldb then self.ldb.text = self:BrokerText() end
end

function ns:ToggleMinimapButton()
    self:SetMinimapShown(self.db.minimap.hide)
    ns.Print(L["Minimap button "] .. (self.db.minimap.hide and "hidden" or "shown") .. ".")
    if self.OptionsFrame and self.OptionsFrame:IsShown() then self.OptionsFrame:Refresh() end
end

function ns:SetMinimapShown(show)
    self.db.minimap.hide = not show
    if not self.usesDBIcon and not self.minimapButton and show then self:CreateMinimapButton() end
    if self.usesDBIcon then
        if self.db.minimap.hide then self.usesDBIcon:Hide("CraftSmart") else self.usesDBIcon:Show("CraftSmart") end
    elseif self.minimapButton then
        self.minimapButton:SetShown(not self.db.minimap.hide)
    end
end

function ns:SetBrokerEnabled(on)
    self.db.minimap.broker = on and true or false
end

function ns:BrokerNeedsReload()
    return (self.db.minimap.broker ~= false) ~= (self.brokerLoaded and true or false)
end
