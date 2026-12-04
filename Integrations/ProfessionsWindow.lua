local _, ns = ...
local L = ns.L

-- Adds a "CraftSmart" tab to the Blizzard Professions window (next to
-- Recipes / Specializations) and shows the planner inside it.
-- Everything is guarded: if the tab system isn't available, the
-- "side" layout (docked beside the window) is used instead.

local PAGE_MARGIN = 12

-- Like pcall, but errors still reach the normal Lua error display.
local function Try(fn, ...)
    local args = { ... }
    local n = select("#", ...)
    return xpcall(function() return fn(unpack(args, 1, n)) end, geterrorhandler and geterrorhandler() or print)
end

function ns:EnsureProfessionsTab()
    if self.profTabID ~= nil then return self.profTabID end
    if not (ProfessionsFrame and ProfessionsFrame.AddNamedTab) then return nil end
    -- WoW: Forever's compact Professions window hides the bottom tab bar
    local ts = ProfessionsFrame.TabSystem
    if not (ts and ts.IsShown and ts:IsShown()) then
        ns.Print(L["Your Professions window has no bottom tab bar - using the side tab instead."])
        self.char.layout = "side"
        return nil
    end

    local page = CreateFrame("Frame", "CraftSmartProfessionsPage", ProfessionsFrame)
    page:SetAllPoints(ProfessionsFrame)
    page:Hide()
    -- ProfessionsFrame:SetTab() asks the page how wide the window should be
    function page:GetDesiredPageWidth()
        local f = ns.MainFrame
        return math.floor(((f and f:GetWidth()) or 940) + PAGE_MARGIN)
    end
    page:SetScript("OnShow", function() ns:AttachToPage() end)

    local ok, id = pcall(ProfessionsFrame.AddNamedTab, ProfessionsFrame, "CraftSmart", page)
    if ok and id then
        self.profTabID, self.profPage = id, page
    else
        self.profTabID = false
        ns.Print(L["Couldn't add a tab to the Professions window - docking beside it instead. (/cs layout window to float it)"])
        self.char.layout = "side"
    end
    return self.profTabID
end

function ns:AttachToPage()
    local page = self.profPage
    if not page then return end
    local f = self:CreateMainFrame()
    if self.openProf then
        self.char.selected = self.openProf.key
        if not f.embedded then self.char.sel[self.openProf.key] = nil end
    end
    f.autoShown = nil
    f.scrollToCurrent = true
    if f.embedded ~= page then f:SetEmbedded(page) end
    f:Show()
    f:Refresh()
    self:ResizeProfessionsForPage()
end

function ns:IsProfessionsTabActive()
    return self.profPage and self.profPage:IsVisible() and true or false
end

function ns:ResizeProfessionsForPage()
    if not (self.profPage and self.profPage:IsVisible() and ProfessionsFrame) then return end
    local w = self.profPage:GetDesiredPageWidth()
    if math.abs((ProfessionsFrame:GetWidth() or 0) - w) > 1 then
        pcall(ProfessionsFrame.SetWidth, ProfessionsFrame, w)
        if UpdateUIPanelPositions then pcall(UpdateUIPanelPositions, ProfessionsFrame) end
    end
end

function ns:ToggleProfessionsTab()
    if not self.profTabID then return end
    if self:IsProfessionsTabActive() then
        local recipes = ProfessionsFrame.recipesTabID
        if recipes then Try(ProfessionsFrame.SetTab, ProfessionsFrame, recipes) end
    else
        Try(ProfessionsFrame.SetTab, ProfessionsFrame, self.profTabID)
    end
end

-- Leave the Professions tab and go back to a separate window/side panel.
function ns:Detach()
    local f = self.MainFrame
    if f and f.embedded then
        f:SetEmbedded(nil)
        f:Hide()
        if self:IsProfessionsTabActive() and ProfessionsFrame.recipesTabID then
            Try(ProfessionsFrame.SetTab, ProfessionsFrame, ProfessionsFrame.recipesTabID)
        end
    end
    if self.char.layout ~= "tab" and self.profTabID and ProfessionsFrame.TabSystem and ProfessionsFrame.TabSystem.SetTabShown then
        pcall(ProfessionsFrame.TabSystem.SetTabShown, ProfessionsFrame.TabSystem, self.profTabID, false)
    elseif self.char.layout == "tab" and self.profTabID and ProfessionsFrame.TabSystem and ProfessionsFrame.TabSystem.SetTabShown then
        pcall(ProfessionsFrame.TabSystem.SetTabShown, ProfessionsFrame.TabSystem, self.profTabID, true)
    end
    if f and self.char.layout == "side" and self.tradeOpen then
        f:Show()
        f.autoShown = true
        self:PositionMain()
    end
end

-- Blizzard re-evaluates its tabs when the window changes profession; keep ours in step
-- with the chosen layout.
function ns:HookProfessionsTabs()
    if self.profTabsHooked or not (ProfessionsFrame and ProfessionsFrame.UpdateTabs) then return end
    self.profTabsHooked = true
    hooksecurefunc(ProfessionsFrame, "UpdateTabs", function()
        if ns.profTabID and ProfessionsFrame.TabSystem and ProfessionsFrame.TabSystem.SetTabShown then
            pcall(ProfessionsFrame.TabSystem.SetTabShown, ProfessionsFrame.TabSystem, ns.profTabID, ns.char.layout == "tab")
        end
    end)
end

---------------------------------------------------------------------------
-- Side tab (default): a CraftSmart button under the profession tabs on the
-- right edge of the Professions window. It opens a panel docked beside the
-- window that opens and closes with it.
---------------------------------------------------------------------------
-- Forever uses its own Professions windows (an overview page plus a crafting
-- page, switched with tabs on the right edge), so the host is found by
-- behaviour instead of only by Blizzard's standard frame names.
ns.hostCandidates = ns.hostCandidates or {}
local KNOWN_HOSTS = { "ProfessionsFrame", "TradeSkillFrame", "ProfessionsBookFrame", "ProfessionsBook" }

local function LooksLikeHost(frame)
    if type(frame) ~= "table" or not frame.GetName or not frame.IsShown then return false end
    if frame.IsForbidden and frame:IsForbidden() then return false end
    local ok, name = pcall(frame.GetName, frame)
    if not ok or type(name) ~= "string" or name:find("^CraftSmart") then return false end
    local n = name:lower()
    if not (n:find("profession") or n:find("tradeskill") or n:find("craft")) then return false end
    local okW, w, h = pcall(function() return frame:GetWidth(), frame:GetHeight() end)
    return okW and type(w) == "number" and w > 300 and h > 300
end

function ns:AddHostCandidate(frame)
    if not LooksLikeHost(frame) then return end
    for _, f in ipairs(self.hostCandidates) do if f == frame then return end end
    table.insert(self.hostCandidates, frame)
    if frame.HookScript then
        frame:HookScript("OnShow", function(f) ns:OnHostShown(f) end)
        frame:HookScript("OnHide", function(f) ns:OnHostHidden(f) end)
    end
    -- found while already open (first open loads the window on demand)
    if frame:IsShown() then self:OnHostShown(frame) end
end

function ns:DiscoverHosts()
    for _, n in ipairs(KNOWN_HOSTS) do
        local f = _G[n]
        if type(f) == "table" and f.GetObjectType then self:AddHostCandidate(f) end
    end
end

function ns:ProfessionHost()
    self:DiscoverHosts()
    -- IsVisible, not IsShown: a window inside a closed one still reports "shown"
    local function open(f)
        local ok, v = pcall(function() return f:IsVisible() end)
        if ok then return v end
        return f:IsShown()
    end
    if self.host and open(self.host) then return self.host end
    for _, f in ipairs(self.hostCandidates) do
        if open(f) then self.host = f return f end
    end
end

function ns:OnHostShown(frame)
    self.host = frame
    if self.MainFrame then self.MainFrame.standalone = nil end
    self:HookBookPage()
    if self:MaybeBackground(frame) or self.bgHost == frame then
        -- CraftSmart replaces the game's window: it is the only crafting window
        local f = self:CreateMainFrame()
        if f.embedded then f:SetEmbedded(nil) end
        if not f:IsShown() then
            f.autoShown = true
            f.scrollToCurrent = true
            f:Show()
        end
        self:PositionMain()
        self:UpdateWowButton()
        return
    end
    if self.char.layout ~= "side" then self:UpdateWowButton() return end
    C_Timer.After(0.1, function()
        if not frame:IsShown() then return end
        self:EnsureSideTab()
        if self.char.sideOpen ~= false and self.char.autoShow ~= false then
            local f = self:CreateMainFrame()
            if f.embedded then f:SetEmbedded(nil) end
            if not f:IsShown() then
                f.autoShown = true
                f.scrollToCurrent = true
                f:Show()
            end
            self:PositionMain()
        end
        self:UpdateSideTab()
        self:UpdateWowButton()
    end)
end

-- The profession closed (Esc, its close button, the keybind): CraftSmart goes with
-- it, however it was opened, unless you opened it on its own with no profession
-- open. Checked again a moment later, since the game may still be closing things.
function ns:CloseWithProfession(why)
    local function check(final)
        local f = self.MainFrame
        if not f or not f:IsShown() then return end
        if f.embedded then return end
        if self:IsSwitching() then
            -- a window switch is still settling: look again once it's done
            self:Trace("close check: waiting for the window switch to finish")
            C_Timer.After(math.max(0.05, self.switchingUntil - GetTime() + 0.02), function() check(true) end)
            return
        end
        local host = self:ProfessionHost()
        if host then
            self:Trace((L["close check (%s): still open - host %s, trade skill %s"]):format(why or "?",
                host and (host:GetName() or "?") or "none", tostring(self.tradeOpen)))
            return
        end
        if f.standalone then self:Trace("close check: CraftSmart was opened on its own - left open") return end
        self:Trace("close check (" .. (why or "?") .. "): closing CraftSmart with the profession")
        f.autoShown = nil
        f.hidingWithHost = true
        f:Hide()
        f.hidingWithHost = nil
        if self.sideTab then self.sideTab:Hide() end
    end
    C_Timer.After(0.05, function() check() end)
    C_Timer.After(0.5, function() check(true) end)
end

function ns:OnHostHidden(frame)
    if self.db and self.db.trace then
        local ok, n = pcall(function() return frame:GetName() end)
        print("|cffd4a017CraftSmart trace|r: Professions window hidden:", ok and tostring(n) or "?")
    end
    local wasHidden = self.hidden and self.hidden[frame]
    if wasHidden then self:RestoreHost(frame) end
    if self:IsSwitching() then
        -- TSM / WoW UI switch: the window usually comes back; check again afterwards
        self:Trace("switching windows: checking again when the switch is done")
        self:CloseWithProfession("Professions window closed during a switch")
        return
    end
    -- CraftSmart was standing in for this window: it closed, so close CraftSmart now.
    -- (If the game only swapped it and shows it again, CraftSmart comes back with it.)
    local f = self.MainFrame
    if wasHidden and f and f:IsShown() and not f.embedded and not f.standalone then
        self:Trace("the hidden Professions window closed: closing CraftSmart")
        f.autoShown = nil
        f.hidingWithHost = true
        f:Hide()
        f.hidingWithHost = nil
    end
    -- another host (e.g. the crafting page replacing the overview) may now be shown
    C_Timer.After(0.05, function()
        local other = self:ProfessionHost()
        if other then
            self:Trace("another Professions window is open: " .. tostring(other:GetName()))
            self:OnHostShown(other)
            return
        end
        if self.sideTab then self.sideTab:Hide() end
        self:CloseWithProfession("Professions window closed")
    end)
end

function ns:InstallHostHooks()
    if self.hostHooksInstalled then return end
    self.hostHooksInstalled = true
    if ShowUIPanel then
        hooksecurefunc("ShowUIPanel", function(frame)
            if ns.db and ns.db.trace then
                local ok, n = pcall(function() return frame and frame:GetName() end)
                print("|cffd4a017CraftSmart trace|r: ShowUIPanel", ok and tostring(n) or "?", "host:", LooksLikeHost(frame) and "yes" or "no")
            end
            if LooksLikeHost(frame) then
                ns:AddHostCandidate(frame)
                ns:OnHostShown(frame)
            end
        end)
    end
    self:DiscoverHosts()
end

-- /cs debug: what CraftSmart can see, to diagnose custom profession windows
function ns:Debug()
    local P = ns.Print
    P((L["v%s  layout=%s  sideOpen=%s  tradeOpen=%s  openProf=%s"]):format(tostring(ns.version), tostring(self.char.layout),
        tostring(self.char.sideOpen), tostring(self.tradeOpen), self.openProf and self.openProf.key or "nil"))
    local f = self.MainFrame
    if f then
        local ok, parent = pcall(function() return f:GetParent() and f:GetParent():GetName() end)
        P((L["window: mode=%s shown=%s parent=%s panelSlot=%s docked=%s standalone=%s hiddenHost=%s"]):format(
            self.UIMode and self:UIMode() or "?", tostring(f:IsShown()), ok and tostring(parent) or "?", tostring(f.panelSlot),
            tostring(f.dockedTo and (f.dockedTo.GetName and f.dockedTo:GetName()) or nil), tostring(f.standalone), tostring(self.bgHost and self.bgHost:GetName())))
        P("switching windows: " .. tostring(self:IsSwitching()))
    end
    P("prices: " .. self:PriceSourceSummary())
    do
        local t, kind = self:DockTarget()
        P((L["docked to: %s (%s)"]):format(t and (t:GetName() or "unnamed window") or "nothing - floating", kind or "no profession window"))
    end
    local learned = {}
    for k, v in pairs(self.char.skills) do learned[#learned + 1] = ("%s %d/%d"):format(k, v.level or 0, v.max or 0) end
    P("known professions: " .. (#learned > 0 and table.concat(learned, ", ") or "none"))
    if C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo then
        local ok, info = pcall(C_TradeSkillUI.GetBaseProfessionInfo)
        if ok and type(info) == "table" then
            P((L["open trade skill: id=%s name=%s skill=%s/%s"]):format(tostring(info.professionID), tostring(info.professionName), tostring(info.skillLevel), tostring(info.maxSkillLevel)))
        end
    end
    for _, n in ipairs(KNOWN_HOSTS) do
        local f = _G[n]
        if f then P((L["%s exists, shown=%s"]):format(n, tostring(f.IsShown and f:IsShown()))) end
    end
    local names = {}
    for _, f in ipairs(self.hostCandidates) do names[#names + 1] = (f:GetName() or "?") .. (f:IsShown() and "*" or "") end
    P("host candidates: " .. (#names > 0 and table.concat(names, ", ") or "none") .. "  (* = shown)")
    -- shown named frames that look profession-related
    local seen = {}
    local kids = { UIParent:GetChildren() }
    for _, c in ipairs(kids) do
        local ok, n, shown = pcall(function()
            if c.IsForbidden and c:IsForbidden() then return nil end
            return c:GetName(), c:IsShown()
        end)
        if ok and type(n) == "string" and shown then
            local l = n:lower()
            if l:find("prof") or l:find("trade") or l:find("craft") or l:find("skill") then seen[#seen + 1] = n end
        end
    end
    P("shown frames on screen: " .. (#seen > 0 and table.concat(seen, ", ") or "none matching"))
    -- frame under the mouse and its parents
    local foci = GetMouseFoci and GetMouseFoci() or { GetMouseFocus and GetMouseFocus() }
    local fr = foci and foci[1]
    local chain = {}
    while fr and #chain < 8 do
        local ok, n, parent = pcall(function()
            if fr.IsForbidden and fr:IsForbidden() then return "(protected)", nil end
            return fr:GetName(), fr:GetParent()
        end)
        chain[#chain + 1] = (ok and n) or "(unnamed)"
        fr = ok and parent or nil
    end
    P("under mouse: " .. (#chain > 0 and table.concat(chain, " < ") or "nothing"))
end

-- Find the column of profession tabs that sits on the window's right edge.
-- Returns leftOffset, rightOffset (from the window's right edge) and the
-- lowest tab bottom, or nil if none were found.
local function FindSideTabs(host)
    local hr, ht = host:GetRight(), host:GetTop()
    if not hr or not ht then return end
    local minL, maxR, low
    local tabs = {}
    local function scan(...)
        for i = 1, select("#", ...) do
            local c = select(i, ...)
            -- protected Blizzard frames (e.g. CommunitiesAddDialog) can't be touched by addons
            local usable = type(c) == "table" and c ~= ns.sideTab and c ~= ns.MainFrame
                and not (c.IsForbidden and c:IsForbidden())
            local ok, l, r, b, t
            if usable then
                ok, l, r, b, t = pcall(function()
                    if not c:IsShown() then return nil end
                    return c:GetLeft(), c:GetRight(), c:GetBottom(), c:GetTop()
                end)
            end
            if ok and l then
                if r and b and t and l >= hr - 12 and r <= hr + 90 and (r - l) < 90 and (t - b) < 90 and t <= ht then
                    tabs[#tabs + 1] = { frame = c, l = l, r = r, b = b, t = t }
                    minL = math.min(minL or l, l)
                    maxR = math.max(maxR or r, r)
                    low = math.min(low or b, b)
                end
            end
        end
    end
    scan(host:GetChildren())
    -- only look at top-level frames if the tabs aren't children of the window
    if not minL and host.GetParent and host:GetParent() then scan(host:GetParent():GetChildren()) end
    if not minL then return end
    table.sort(tabs, function(a, b) return a.t > b.t end)
    return minL - hr, maxR - hr, low - ht, tabs
end

function ns:SidePanelOffset(host)
    local _, right = FindSideTabs(host)
    local tabRight = self.sideTab and self.sideTab:IsShown() and self.sideTab:GetRight() and host:GetRight()
        and (self.sideTab:GetRight() - host:GetRight()) or 0
    return math.max(right or 0, tabRight, 0) + 4
end

---------------------------------------------------------------------------
-- Copying the look of the game's own side tabs
---------------------------------------------------------------------------
local ICON = "Interface\\AddOns\\CraftSmart\\Media\\CraftSmartIcon"
ns.ICON = ICON
-- square version with the original slate background, sized to fill a tab like the game's icons
local TAB_ICON = "Interface\\AddOns\\CraftSmart\\Media\\CraftSmartTab"

local function TexKey(r)
    local atlas = r.GetAtlas and r:GetAtlas()
    if atlas and atlas ~= "" then return "a:" .. atlas end
    return "t:" .. tostring(r:GetTexture())
end

-- Regions of a tab, indexed the same way on every tab built from one template.
local function Regions(frame)
    local out = {}
    for _, r in ipairs({ frame:GetRegions() }) do
        local ty = r.GetObjectType and r:GetObjectType()
        if ty == "Texture" or ty == "MaskTexture" then out[#out + 1] = r end
    end
    return out
end

local function CopyPoints(src, dst, ref, map, b)
    dst:ClearAllPoints()
    local n = src:GetNumPoints() or 0
    if n == 0 then dst:SetAllPoints(b) return end
    for p = 1, n do
        local pt, rel, rpt, x, y = src:GetPoint(p)
        if rel == ref or rel == nil then rel = b else rel = map[rel] or b end
        dst:SetPoint(pt, rel, rpt, x, y)
    end
end

local function CopyTexture(src, dst)
    local atlas = src.GetAtlas and src:GetAtlas()
    if atlas and atlas ~= "" then
        dst:SetAtlas(atlas, false)
    else
        dst:SetTexture(src:GetTexture())
        dst:SetTexCoord(src:GetTexCoord())
    end
    dst:SetSize(src:GetSize())
    if src.GetBlendMode and dst.SetBlendMode then dst:SetBlendMode(src:GetBlendMode()) end
    if src.GetVertexColor and dst.SetVertexColor then dst:SetVertexColor(src:GetVertexColor()) end
    if src.IsDesaturated and dst.SetDesaturated then dst:SetDesaturated(src:IsDesaturated()) end
    if src.GetAlpha then dst:SetAlpha(src:GetAlpha()) end
end

-- Rebuild our tab's textures from the game's tabs. With 3+ tabs the icon is
-- the texture that differs on every tab, the selected glow is the texture
-- shown on only one tab, and everything else is shared frame/border art.
function ns:StyleSideTab(b, tabs)
    local ref = tabs[1] and tabs[1].frame
    if not ref then return false end
    local sig = tostring(ref) .. "#" .. #tabs
    if b.styleSig == sig then return true end
    local ok = pcall(function()
        for _, t in ipairs(b.copied or {}) do t:Hide() end
        b.copied = {}
        b.selGlow = nil

        local regs = Regions(ref)
        local others = {}
        for i = 2, math.min(#tabs, 4) do others[#others + 1] = Regions(tabs[i].frame) end
        local map, iconSrc = {}, nil
        for i, r in ipairs(regs) do
            local key = TexKey(r)
            local differs, shownCount, total = 0, (r:IsShown() and 1 or 0), 1
            for _, o in ipairs(others) do
                local orr = o[i]
                if orr then
                    total = total + 1
                    if TexKey(orr) ~= key then differs = differs + 1 end
                    if orr:IsShown() then shownCount = shownCount + 1 end
                end
            end
            local isIcon = (#others >= 2 and differs == #others) or (#others == 1 and differs == 1 and r:GetDrawLayer() == "ARTWORK")
            local ty = r:GetObjectType()
            if isIcon and ty == "Texture" then
                iconSrc = r
            elseif ty == "MaskTexture" then
                local m = b:CreateMaskTexture()
                CopyTexture(r, m)
                map[r] = m
                b.copied[#b.copied + 1] = m
            else
                local layer, sub = r:GetDrawLayer()
                -- keep frame art drawn on top of the icon (OVERLAY) above it
                if layer == "OVERLAY" then sub = math.max(1, sub or 0) end
                local t = b:CreateTexture(nil, layer, nil, sub)
                CopyTexture(r, t)
                map[r] = t
                b.copied[#b.copied + 1] = t
                if total >= 3 and shownCount == 1 then
                    b.selGlow = t        -- only the selected game tab shows it
                    t:Hide()
                elseif shownCount * 2 < total then
                    t:Hide()             -- normally hidden (e.g. pushed state)
                end
            end
        end
        -- second pass: anchors (regions may anchor to each other)
        for i, r in ipairs(regs) do
            if map[r] then CopyPoints(r, map[r], ref, map, b) end
        end

        local w, h = ref:GetWidth(), ref:GetHeight()
        b:SetSize(w, h)
        -- The game's tabs have an inner background that can sit in the same layer
        -- as their icon; draw ours above everything except borders and glows.
        b.icon:ClearAllPoints()
        b.icon:SetDrawLayer("OVERLAY", 0)
        b.icon:SetTexCoord(0, 1, 0, 1)
        local iw, ih = iconSrc and iconSrc:GetSize()
        if iconSrc and iw and iw > 4 and ih and ih > 4 then
            CopyPoints(iconSrc, b.icon, ref, map, b)
            b.icon:SetSize(iw, ih)
        else
            -- fill the tab's inner square (measured in game: ~88% of the tab height,
            -- centred slightly left because of the notch on the tab's right side)
            local size = math.floor(math.min(w, h) * 0.88 + 0.5)
            b.icon:SetSize(size, size)
            -- measured in game: 1px further left lines it up with the tab's inner glow
            b.icon:SetPoint("CENTER", b, "CENTER", -(w * 0.07) - 1, 0)
        end
        -- our own fallback art is no longer needed
        b.fallbackBg:Hide()
        local ct = b:GetCheckedTexture()
        if ct and b.selGlow then ct:SetAlpha(0) end   -- the copied glow shows "open" instead
        local copiedHighlight = false
        for _, t in ipairs(b.copied) do
            if t.GetDrawLayer and t:GetDrawLayer() == "HIGHLIGHT" then copiedHighlight = true end
        end
        local own = b:GetHighlightTexture()
        if own then own:SetAlpha(copiedHighlight and 0 or 1) end
    end)
    b.styleSig = ok and sig or nil
    return ok
end

function ns:EnsureSideTab()
    local host = self:ProfessionHost()
    if not host then return end
    local b = self.sideTab
    if not b then
        b = CreateFrame("CheckButton", "CraftSmartSideTab", UIParent)
        b:SetSize(36, 36)
        -- fallback look, replaced by a copy of the game's tabs once they're found
        local bg = b:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture("Interface\\SpellBook\\SpellBook-SkillLineTab")
        bg:SetSize(64, 64)
        bg:SetPoint("TOPLEFT", -3, 11)
        b.fallbackBg = bg
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
        b.icon:SetTexture(TAB_ICON)
        b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        b:SetCheckedTexture("Interface\\Buttons\\CheckButtonHilight")
        local ct = b:GetCheckedTexture()
        if ct then ct:SetBlendMode("ADD") end
        b:SetScript("OnClick", function() ns:ToggleSidePanel() end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(L["CraftSmart"])
            GameTooltip:AddLine(L["Leveling route, cheapest skill-ups and shopping list."], 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        self.sideTab = b
    end
    b:SetParent(host)
    b:SetFrameStrata(host:GetFrameStrata())
    b:SetFrameLevel((host:GetFrameLevel() or 1) + 5)
    -- place it under the existing profession tabs, after the game has laid them out,
    -- and keep watching: learning a profession (e.g. First Aid) adds a tab
    C_Timer.After(0.05, function() ns:UpdateSideTab() end)
    if not self.sideTabTicker and C_Timer.NewTicker then
        self.sideTabTicker = C_Timer.NewTicker(1, function()
            if ns.sideTab and ns.sideTab:IsVisible() then ns:UpdateSideTab(true) end
            -- re-dock when TSM's window appears, or its "WoW UI" button brings Blizzard's back
            local f = ns.MainFrame
            if f and f:IsShown() and not f.embedded and ns.char.layout == "side" and ns:ProfessionHost() then
                local target = ns:DockTarget()
                if target ~= f.dockedTo then
                    ns:PositionMain()
                    ns:UpdateSideTab()
                end
            end
        end)
    end
    return b
end

function ns:SetSideTabChecked(on)
    local b = self.sideTab
    if not b then return end
    b:SetChecked(on and true or false)
    if b.selGlow then b.selGlow:SetShown(on and true or false) end
end

function ns:UpdateSideTab(quiet)
    local b, host = self.sideTab, self:ProfessionHost()
    if not b then return end
    if not host or self.char.layout ~= "side" then b:Hide() return end
    -- Blizzard's window hidden by another addon (TSM): no side tab to show on it
    if not self:HostVisible(host) then
        b:Hide()
        local f = self.MainFrame
        if f and f:IsShown() and not f.embedded then self:PositionMain() end
        return
    end
    local wasShown = b:IsShown()
    b:Hide()   -- keep our tab out of the search
    local left, _, low, tabs = FindSideTabs(host)
    local key = tabs and (#tabs .. ":" .. math.floor(low or 0)) or "none"
    if quiet and wasShown and key == b.layoutKey then b:Show() return end
    b.layoutKey = key
    b:ClearAllPoints()
    if tabs and #tabs > 0 then
        self:StyleSideTab(b, tabs)
        -- same spacing as the game's tabs
        local pitch
        if #tabs >= 2 then pitch = tabs[1].t - tabs[2].t else pitch = (tabs[1].t - tabs[1].b) + 10 end
        local last = tabs[#tabs]
        b:SetPoint("TOPLEFT", host, "TOPRIGHT", last.l - host:GetRight(), (last.t - pitch) - host:GetTop())
    else
        b:SetPoint("TOPLEFT", host, "TOPRIGHT", 0, -60)
    end
    b:Show()
    local f = self.MainFrame
    self:SetSideTabChecked(f and f:IsShown() and not f.embedded)
    if f and f:IsShown() and not f.embedded then self:PositionMain() end
end

function ns:ToggleSidePanel()
    local f = self:CreateMainFrame()
    if f.embedded then f:SetEmbedded(nil) f:Hide() end
    if f:IsShown() then
        f.userClose = true
        f:Hide()
        f.userClose = nil
        f.autoShown = nil
        self.char.sideOpen = false
    else
        self.char.sideOpen = true
        if self.openProf then self.char.selected = self.openProf.key end
        f.autoShown = true
        f.scrollToCurrent = true
        f:Show()
        self:PositionMain()
    end
    self:SetSideTabChecked(f:IsShown())
end

---------------------------------------------------------------------------
-- Opening a profession from the CraftSmart profession icons.
-- Addons may not call C_TradeSkillUI.OpenTradeSkill or click the game's tabs,
-- so a secure action button casts the profession instead (just like clicking it
-- in the spellbook). It is placed over the hovered icon by absolute position so
-- it never anchors to (and protects) the CraftSmart frames.
---------------------------------------------------------------------------
local SMELTING = 2656

function ns:ProfessionCastName(key)
    if key == "Mining" then
        local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(SMELTING)
        return name or "Smelting"
    end
    return self.profSpell and self.profSpell[key]
end

function ns:CanOpenProfession(key, force)
    if not self.char.skills[key] or (not force and not self:ProfessionHost()) then return false end
    if self:ProfessionOpen() and self.openProf and self.openProf.key == key then return false end -- already showing
    if self:ProfessionCastName(key) then return true end
    if self.professions[key] and self.professions[key].noGuide then
        local id, name = self:GameTabSpell(key)
        return (id or name) ~= nil
    end
    return false
end

-- The ability that opens a gathering profession's crafting window. A profession's
-- abilities sit in the spellbook at slots offset+1 .. offset+num (from the game's
-- profession info, the same offset its tab on the Professions window carries).
-- The crafting one is the ability that isn't the profession itself: Skinning ->
-- Tanning, Fishing -> Bait and Tackle (Fishing's first ability is fishing itself).
function ns:GameTabSpell(key)
    local prof = self.professions[key]
    local book = self.profBook and self.profBook[key]
    if not (prof and book and book.offset and C_SpellBook) then return nil end
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or "spell"
    local num = math.max(book.num or 0, 1)
    for i = 1, math.min(num, 4) do
        local slot = book.offset + i
        local id, name
        if C_SpellBook.GetSpellBookItemInfo then
            local ok, info = pcall(C_SpellBook.GetSpellBookItemInfo, slot, bank)
            if ok and type(info) == "table" then id, name = info.spellID or info.actionID, info.name end
        end
        if not name and C_SpellBook.GetSpellBookItemName then
            local ok, n = pcall(C_SpellBook.GetSpellBookItemName, slot, bank)
            if ok then name = n end
        end
        local okP, passive = pcall(function() return C_SpellBook.IsSpellBookItemPassive and C_SpellBook.IsSpellBookItemPassive(slot, bank) end)
        if name and name ~= book.name and name ~= prof.name and not name:find("^Find ") and not (okP and passive) then
            return id, name
        end
    end
end

function ns:GetCastOverlay()
    local o = self.castOverlay
    if o then return o end
    o = CreateFrame("Button", "CraftSmartCastOverlay", UIParent, "SecureActionButtonTemplate")
    o:RegisterForClicks("AnyUp", "AnyDown")
    o:SetFrameStrata("TOOLTIP")
    o:SetAttribute("type", "macro")
    o:Hide()
    o:SetScript("OnEnter", function(self)
        if self.tab then self.tab:LockHighlight() self.tab:ShowTooltip(self) end
    end)
    o:SetScript("OnLeave", function(self)
        GameTooltip_Hide()
        if self.tab then self.tab:UnlockHighlight() end
        if not InCombatLockdown() then self:Hide() end
    end)
    o:HookScript("OnClick", function(self, button, down)
        if down == false or down == nil then
            if self.tab and self.tab.onOverlayClick then self.tab.onOverlayClick() end
            -- switching to another profession: the game closes the current one first,
            -- which must not close CraftSmart. Give the new one a moment to open.
            local f = ns.MainFrame
            if f and f:IsShown() then
                ns.switchingUntil = GetTime() + 1.5
                ns.profSwitchKeep = true
                C_Timer.After(1.6, function()
                    ns.profSwitchKeep = nil
                    if ns:ProfessionHost() and not f:IsShown() then
                        f.autoShown = true
                        f:Show()
                        ns:PositionMain()
                    end
                    ns:RefreshUI()
                end)
            end
            local key = self.key
            if key then ns.pickedProf = { key = key, t = GetTime() } end
            if key then
                ns.char.selected = key
                if ns.MainFrame then ns.MainFrame.scrollToCurrent = true end
                ns:RefreshUI()
            end
        end
    end)
    self.castOverlay = o
    return o
end

function ns:PlaceCastOverlay(tab, key, force)
    if InCombatLockdown() or not self:CanOpenProfession(key, force) then return false end
    local l, b, w, h = tab:GetLeft(), tab:GetBottom(), tab:GetWidth(), tab:GetHeight()
    if not (l and b and w and h) then return false end
    local o = self:GetCastOverlay()
    local scale = tab:GetEffectiveScale() / UIParent:GetEffectiveScale()
    o.tab, o.key = tab, key
    -- Herbalism / Skinning / Fishing: press the game's own profession tab (a secure
    -- click, like /click) - it opens their crafting window the way the WoW UI does
    local spellID, spellName
    if self.professions[key] and self.professions[key].noGuide then spellID, spellName = self:GameTabSpell(key) end
    o:SetAttribute("clickbutton", nil)
    if spellID then
        o:SetAttribute("type", "spell")
        o:SetAttribute("spell", spellID)
    else
        o:SetAttribute("type", "macro")
        o:SetAttribute("spell", nil)
        o:SetAttribute("macrotext", "/cast " .. (spellName or self:ProfessionCastName(key) or ""))
    end
    o:ClearAllPoints()
    o:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l * scale, b * scale)
    o:SetSize(w * scale, h * scale)
    o:Show()
    tab:LockHighlight()
    tab:ShowTooltip(o)
    return true
end

---------------------------------------------------------------------------
-- Skill-up symbols (orange / yellow / green). The game's own icons are
-- borrowed from the Blizzard recipe list as soon as it draws them; until
-- then CraftSmart's matching textures are used.
---------------------------------------------------------------------------
local SKILLUP_FALLBACK = {
    [0] = "Interface\\AddOns\\CraftSmart\\Media\\SkillUpOrange",
    [1] = "Interface\\AddOns\\CraftSmart\\Media\\SkillUpYellow",
    [2] = "Interface\\AddOns\\CraftSmart\\Media\\SkillUpGreen",
}

function ns:SetSkillUpIcon(tex, diff)
    if diff == nil or not SKILLUP_FALLBACK[diff] then tex:Hide() return end
    local g = self.db and self.db.skillIcons and self.db.skillIcons[diff]
    tex:SetVertexColor(1, 1, 1, 1)
    tex:SetTexCoord(0, 1, 0, 1)
    if g and g.atlas and (not C_Texture or not C_Texture.GetAtlasInfo or C_Texture.GetAtlasInfo(g.atlas)) then
        tex:SetAtlas(g.atlas, false)
        if g.vc then tex:SetVertexColor(unpack(g.vc)) end
    elseif g and g.file then
        tex:SetTexture(g.file)
        if g.tc then tex:SetTexCoord(unpack(g.tc)) end
        if g.vc then tex:SetVertexColor(unpack(g.vc)) end
    else
        tex:SetTexture(SKILLUP_FALLBACK[diff])
    end
    tex:Show()
end

local function looksLikeSkillIcon(r)
    if not (r and r.GetObjectType and r:GetObjectType() == "Texture" and r:IsShown()) then return false end
    local atlas = r.GetAtlas and r:GetAtlas()
    if atlas and atlas ~= "" then
        local l = atlas:lower()
        return l:find("skill") or l:find("difficult") or l:find("arrow") or l:find("chevron")
    end
    return false
end

-- Called for each Blizzard recipe-list row (see Hooks.lua): remember which
-- texture the game uses for each difficulty.
function ns:CaptureSkillIcon(frame, recipeInfo)
    local diff = recipeInfo and recipeInfo.relativeDifficulty
    if type(diff) ~= "number" or diff < 0 or diff > 2 then return end
    self.db.skillIcons = self.db.skillIcons or {}
    if self.db.skillIcons[diff] and self.db.skillIcons[diff].checked then return end
    local icon
    local su = rawget(frame, "SkillUps")
    if type(su) == "table" and type(rawget(su, "Icon")) == "table" and su.Icon.IsShown and su.Icon:IsShown() then icon = su.Icon end
    if not icon then
        for _, r in ipairs({ frame:GetRegions() }) do if looksLikeSkillIcon(r) then icon = r break end end
    end
    if not icon then
        for _, c in ipairs({ frame:GetChildren() }) do
            for _, r in ipairs({ c:GetRegions() }) do if looksLikeSkillIcon(r) then icon = r break end end
            if icon then break end
        end
    end
    if not icon then return end
    local atlas = icon.GetAtlas and icon:GetAtlas()
    local entry = { checked = true, vc = { icon:GetVertexColor() } }
    if atlas and atlas ~= "" then entry.atlas = atlas else entry.file = icon:GetTexture() entry.tc = { icon:GetTexCoord() } end
    if entry.atlas or entry.file then
        self.db.skillIcons[diff] = entry
        self:RefreshSoon()
    end
end

---------------------------------------------------------------------------
-- Replacement profession windows (TradeSkillMaster)
-- TSM shows its own crafting window and moves Blizzard's Professions window
-- off-screen / makes it invisible. CraftSmart then docks to TSM's window, or
-- floats where you last dragged it.
---------------------------------------------------------------------------
local function OnScreen(f)
    local ok, l, r, b, t, a = pcall(function()
        return f:GetLeft(), f:GetRight(), f:GetBottom(), f:GetTop(), f:GetEffectiveAlpha()
    end)
    if not ok or not l or not r or not b or not t then return false end
    if a and a < 0.1 then return false end
    local W, H = UIParent:GetWidth() or 0, UIParent:GetHeight() or 0
    if W <= 0 or H <= 0 then return true end
    local fs, us = f:GetEffectiveScale() or 1, UIParent:GetEffectiveScale() or 1
    local k = fs / us
    l, r, b, t = l * k, r * k, b * k, t * k
    -- at least 100px of it must be inside the screen
    return r > 100 and l < W - 100 and t > 100 and b < H - 100
end

function ns:HostVisible(host)
    return host and host:IsVisible() and OnScreen(host) or false
end

-- TSM's crafting window: a shown, window-sized top-level frame named TSM*.
local function isTSMName(name)
    return type(name) == "string" and (name:find("^TSM") or name:find("TradeSkillMaster")) and true or false
end

function ns:FindReplacementWindow()
    -- found before: reuse it (the full frame scan only runs while it's not known)
    local cached = self.tsmWindowCache
    if cached then
        local ok, shown = pcall(function() return cached:IsShown() end)
        if ok and shown and OnScreen(cached) then return cached end
        if ok and not shown then return nil end
    end
    local best, bestArea
    local function consider(c)
        local ok, name, w, h = pcall(function()
            if c.IsForbidden and c:IsForbidden() then return nil end
            if not c:IsShown() then return nil end
            return c:GetName(), c:GetWidth(), c:GetHeight()
        end)
        if ok and isTSMName(name) and w and h and w > 400 and h > 300 and OnScreen(c) then
            local area = w * h
            if not bestArea or area > bestArea then best, bestArea = c, area end
        end
    end
    -- TSM's windows aren't always direct children of UIParent: check every named frame too
    local now = GetTime and GetTime() or 0
    if EnumerateFrames and self:HasTSM() and not cached and (not self.tsmScanAt or now - self.tsmScanAt > 2) then
        self.tsmScanAt = now
        local f = EnumerateFrames()
        local n = 0
        while f and n < 20000 do
            n = n + 1
            local ok, name = pcall(f.GetName, f)
            if ok and isTSMName(name) then consider(f) end
            f = EnumerateFrames(f)
        end
        if best then self.tsmWindowCache = best return best end
    end
    for _, c in ipairs({ UIParent:GetChildren() }) do
        local ok, name, w, h = pcall(function()
            if c.IsForbidden and c:IsForbidden() then return nil end
            if not c:IsShown() then return nil end
            return c:GetName(), c:GetWidth(), c:GetHeight()
        end)
        if ok and type(name) == "string" and (name:find("^TSM") or name:find("TradeSkillMaster")) and w and h and w > 400 and h > 300 and OnScreen(c) then
            local area = w * h
            if not bestArea or area > bestArea then best, bestArea = c, area end
        end
    end
    return best
end

-- Where the docked panel should attach: the Professions window if you can see
-- it, else TSM's window, else nothing (float).
function ns:DockTarget()
    local host = self:ProfessionHost()
    if not host then return nil end
    if self:HostVisible(host) then return host, "blizzard" end
    local tsm = self:FindReplacementWindow()
    if tsm then return tsm, "replacement" end
    return nil, "hidden"
end

---------------------------------------------------------------------------
-- Replace WoW UI. Crafting needs the profession to be open, but not visible:
-- the game's window is kept open, shrunk to nothing and see-through, while
-- CraftSmart is the crafting window. The window you get is your choice:
--   "cs"  CraftSmart only (default), "wow" the game's window with CraftSmart
--   beside it, "tsm" TradeSkillMaster's crafting window with CraftSmart beside it.
---------------------------------------------------------------------------
function ns:HasTSM()
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("TradeSkillMaster")
    if loaded == nil and IsAddOnLoaded then loaded = IsAddOnLoaded("TradeSkillMaster") end
    return loaded and true or false
end

function ns:UIMode()
    if self.char.uiMode == "tsm" and self:HasTSM() then return "tsm" end
    if self.char.uiMode == "wow" or not self:Opt("background") then return "wow" end
    return "cs"
end

function ns:ShouldHideHost()
    return self:UIMode() == "cs" and self.char.layout ~= "tab"
end

-- Hidden = moved off the screen and made see-through (like TSM does). The size
-- is never touched: shrinking the game's window made its bars stretch across
-- the screen when it came back.
local OFF_X, OFF_Y = -10000, 10000

local function saveState(frame)
    local pts = {}
    for i = 1, (frame:GetNumPoints() or 0) do
        local p, rel, rp, x, y = frame:GetPoint(i)
        if p and not (x == OFF_X and y == OFF_Y) then pts[#pts + 1] = { p, rel, rp, x, y } end
    end
    return { alpha = frame:GetAlpha() or 1, points = pts }
end

local function restoreFrame(frame, saved, panel)
    if not frame then return end
    frame:SetAlpha((saved and saved.alpha and saved.alpha > 0.1) and saved.alpha or 1)
    if frame.GetScale and (frame:GetScale() or 1) < 0.01 then frame:SetScale(1) end   -- from older versions
    frame:ClearAllPoints()
    for _, pt in ipairs(saved and saved.points or {}) do pcall(frame.SetPoint, frame, unpack(pt)) end
    -- the game's windows: the window manager puts them back in their usual place
    if panel and UpdateUIPanelPositions then pcall(UpdateUIPanelPositions, frame) end
    if (frame:GetNumPoints() or 0) == 0 then frame:SetPoint("CENTER") end
end

local function hideFrame(frame)
    if frame.GetScale and (frame:GetScale() or 1) < 0.01 then frame:SetScale(1) end
    frame:SetAlpha(0)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", OFF_X, OFF_Y)
end

-- the window manager re-places its windows whenever one opens or closes: keep
-- a hidden window off the screen
function ns:InstallPanelGuard()
    if self.panelGuard or not UpdateUIPanelPositions then return end
    self.panelGuard = true
    hooksecurefunc("UpdateUIPanelPositions", function()
        if InCombatLockdown() or ns.restoringPanel then return end
        for h in pairs(ns.hidden or {}) do if h:IsShown() then hideFrame(h) end end
        -- an NPC window (vendor, trainer, quest, bank...) opened or closed: make room
        local f = ns.MainFrame
        if f and f:IsShown() and (f.panelSlot or f.npcPushed) and not ns.placingNPC then ns.placingNPC = true ns:PositionMain() ns.placingNPC = nil end
    end)
end

-- The game's windows that are open next to CraftSmart (a vendor, trainer, quest
-- giver, bank, mailbox...), left to right. The hidden Professions window doesn't count.
local NPC_PANELS = { "MerchantFrame", "GossipFrame", "QuestFrame", "ClassTrainerFrame", "BankFrame", "MailFrame",
    "TaxiFrame", "PetStableFrame", "ItemTextFrame", "TabardFrame", "GuildRegistrarFrame", "PetitionFrame",
    "InspectFrame", "CharacterFrame", "SpellBookFrame", "PlayerSpellsFrame", "FriendsFrame" }
function ns:OpenNPCPanels()
    local list, seen = {}, {}
    local function add(fr)
        if fr and not seen[fr] and fr.IsShown and fr:IsShown() and not (self.hidden and self.hidden[fr])
            and fr ~= self.MainFrame and (fr:GetAlpha() or 1) > 0.05 then
            seen[fr] = true
            list[#list + 1] = fr
        end
    end
    if GetUIPanel then
        for _, area in ipairs({ "left", "center", "right", "doublewide", "fullscreen" }) do
            local ok, fr = pcall(GetUIPanel, area)
            if ok then add(fr) end
        end
    end
    for _, n in ipairs(NPC_PANELS) do
        local fr = _G[n]
        if fr then add(fr) end
    end
    table.sort(list, function(a, b) return (a:GetLeft() or 0) < (b:GetLeft() or 0) end)
    return list
end

-- An NPC window opened while CraftSmart sits where the Professions window was:
-- by default it opens to the right of CraftSmart; with "npcRight" off it opens on
-- the left and pushes CraftSmart to its right, like the game does. Returns true
-- when it placed CraftSmart itself.
function ns:PushForNPCPanels(f, left, top)
    if InCombatLockdown() or not self:Opt("npcPush") then f.npcPushed = nil return end
    local panels = self:OpenNPCPanels()
    if #panels == 0 then f.npcPushed, f.npcBeside = nil, nil return end
    local function place(fr, prev, ...)
        if fr.IsProtected and fr:IsProtected() then return end
        fr:ClearAllPoints()
        if prev then fr:SetPoint("TOPLEFT", prev, "TOPRIGHT", 0, 0) else fr:SetPoint(...) end
    end
    if self:Opt("npcRight") then
        -- CraftSmart stays put; the window(s) line up after it
        f.npcPushed = nil
        f.npcBeside = true
        local prev
        for i, fr in ipairs(panels) do
            if i == 1 then place(fr, nil, "TOPLEFT", f, "TOPRIGHT", 4, 0) else place(fr, prev) end
            prev = fr
        end
        return false
    end
    -- the window manager put them to the right of the hidden Professions window: line
    -- them up from the left edge instead, then CraftSmart after the last one
    local prev
    for _, fr in ipairs(panels) do
        if prev then place(fr, prev) else place(fr, nil, "TOPLEFT", UIParent, "TOPLEFT", left, top) end
        prev = fr
    end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", prev, "TOPRIGHT", 4, 0)
    f.npcPushed, f.npcBeside = true, nil
    return true
end

-- returns true when it just hid the window
function ns:MaybeBackground(frame, force)
    if not frame or InCombatLockdown() then return end
    self.hidden = self.hidden or {}
    self:InstallPanelGuard()
    if self.hidden[frame] then
        -- reopened/switched profession: stay hidden (the game or TSM may move it back)
        hideFrame(frame)
        self.bgHost = frame
        return
    end
    if not force and not self:ShouldHideHost() then return end
    self.hidden[frame] = saveState(frame)
    self.bgHost = frame
    hideFrame(frame)
    if self.sideTab then self.sideTab:Hide() end
    -- TSM shows its own crafting window when a profession opens: hide it the same
    -- way (never closed - closing TSM's window would close the profession)
    if self:HasTSM() then
        if self:HasTSMAPI() then
            self:InstallTSMHooks()
            if self.tsmFrame then C_Timer.After(0, function() self:OnTSMWindow(true) end) end
        else
            for _, t in ipairs({ 0.1, 0.4, 1 }) do C_Timer.After(t, function() self:HideTSMWindow() end) end
        end
    end
    local f = self.MainFrame
    if f and f:IsShown() then self:PositionMain() end
    self:UpdateWowButton()
    return true
end

function ns:RestoreHost(frame)
    if not self.hidden then return end
    for h, saved in pairs(self.hidden) do
        if not frame or h == frame then
            self.hidden[h] = nil
            if InCombatLockdown() then
                self.bgRestoreLater = self.bgRestoreLater or {}
                self.bgRestoreLater[h] = saved
            else
                self.restoringPanel = true
                restoreFrame(h, saved, true)
                self.restoringPanel = nil
            end
        end
    end
    self.bgHost = nil
    for h in pairs(self.hidden) do if h:IsShown() then self.bgHost = h end end
end

function ns:RestoreAfterCombat()
    local later = self.bgRestoreLater
    self.bgRestoreLater = nil
    for h, saved in pairs(later or {}) do restoreFrame(h, saved, true) end
end

---------------------------------------------------------------------------
-- TSM's crafting window. TSM has no public API for it, so CraftSmart presses
-- TSM's own switch buttons: "TSM4" on the game's window and the WoW UI button
-- in TSM's window.
---------------------------------------------------------------------------
local function textOf(f)
    local ok, t = pcall(function()
        if f.GetText then local x = f:GetText() if type(x) == "string" and x ~= "" then return x end end
        for _, r in ipairs({ f:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "FontString" then
                local x = r:GetText()
                if type(x) == "string" and x ~= "" then return x end
            end
        end
    end)
    return ok and t or nil
end

local function findButton(root, patterns, depth)
    if not root or (depth or 0) > 7 then return end
    local ok, kids = pcall(function()
        if root.IsForbidden and root:IsForbidden() then return {} end
        return { root:GetChildren() }
    end)
    if not ok then return end
    for _, c in ipairs(kids) do
        local shown = pcall(function() return c:IsShown() end) and c:IsShown()
        if shown then
            local t = textOf(c)
            if t then
                local low = t:lower():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                for _, pat in ipairs(patterns) do
                    if low:find(pat) then
                        -- the text may sit on a child of the actual button
                        local b, n = c, 0
                        while b and n < 4 do
                            local okc, clickable = pcall(function()
                                return (b.IsObjectType and b:IsObjectType("Button")) or type(rawget(b, "Click")) == "function" or b:GetScript("OnClick") or b:GetScript("OnMouseUp")
                            end)
                            if okc and clickable then return b end
                            b = b:GetParent()
                            n = n + 1
                        end
                    end
                end
            end
            local found = findButton(c, patterns, (depth or 0) + 1)
            if found then return found end
        end
    end
end

local function press(b)
    if b.Click then b:Click("LeftButton") return true end
    local h = b:GetScript("OnClick") or b:GetScript("OnMouseUp")
    if h then h(b, "LeftButton", false) return true end
end

-- TSM's window, even while CraftSmart has moved it off the screen
function ns:TSMWindow()
    local c = self.tsmWindowCache
    if c then
        local ok, shown = pcall(function() return c:IsShown() end)
        if ok and shown then return c end
        if ok then return nil end
    end
    return self:FindReplacementWindow()
end

-- Big top-level windows on screen right now (to spot TSM's window by what appears)
local function bigWindows()
    local set = {}
    local function top(f)
        local n = 0
        while f and n < 10 do
            local ok, p = pcall(f.GetParent, f)
            if not ok or not p or p == UIParent then return f end
            f = p
            n = n + 1
        end
        return f
    end
    local function add(f)
        local ok, big = pcall(function()
            if f.IsForbidden and f:IsForbidden() then return false end
            return f:IsVisible() and (f:GetWidth() or 0) > 400 and (f:GetHeight() or 0) > 300
        end)
        if ok and big then set[top(f)] = true end
    end
    for _, c in ipairs({ UIParent:GetChildren() }) do add(c) end
    if EnumerateFrames then
        local f, n = EnumerateFrames(), 0
        while f and n < 20000 do
            n = n + 1
            local ok, name = pcall(f.GetName, f)
            if ok and type(name) == "string" and name:find("TSM") then add(f) end
            f = EnumerateFrames(f)
        end
    end
    return set
end

-- Press TSM's button and learn which window it opened
function ns:OpenTSMAndLearn(openBtn)
    local before = bigWindows()
    press(openBtn)
    local host = self:ProfessionHost()
    for _, t in ipairs({ 0.15, 0.4, 0.9 }) do
        C_Timer.After(t, function()
            if not self.tsmWindowCache or not self.tsmWindowCache:IsShown() then
                local best, area
                for f in pairs(bigWindows()) do
                    if not before[f] and f ~= host and f ~= self.MainFrame and OnScreen(f) then
                        local a = (f:GetWidth() or 0) * (f:GetHeight() or 0)
                        if not area or a > area then best, area = f, a end
                    end
                end
                if best then self.tsmWindowCache = best end
            end
            self:PositionMain()
            self:UpdateWowButton()
        end)
    end
end

local TSM_OPEN = { "^tsm" }                                     -- on the game's window
local TSM_CLOSE = { "wow ui", "blizzard", "default ui" }        -- in TSM's window

function ns:FindTSMButtons()
    local host = self:ProfessionHost()
    local tsm = self:TSMWindow()
    return host and findButton(host, TSM_OPEN), tsm and findButton(tsm, TSM_CLOSE), tsm
end

---------------------------------------------------------------------------
-- TSM's own API (TSM_API, the version for WoW: Forever):
--   TSM_API.RegisterUICallback("CRAFTING", tag, fn(shown, frame)) tells us when
--   TSM's crafting window opens/closes and hands us the window itself;
--   TSM_API.IsUIVisible("CRAFTING"); and "/tsm crafting" switches TSM from the
--   game's window to TSM's. TSM's window has a "WoW UI" button that switches
--   back (TSM remembers the choice, so it stops opening its window).
---------------------------------------------------------------------------
function ns:HasTSMAPI()
    return type(TSM_API) == "table" and type(TSM_API.RegisterUICallback) == "function"
end

function ns:TSMVisible()
    if self:HasTSMAPI() and TSM_API.IsUIVisible then
        local ok, v = pcall(TSM_API.IsUIVisible, "CRAFTING")
        if ok then return v and true or false end
    end
    return self:TSMWindow() ~= nil
end

function ns:InstallTSMHooks()
    if self.tsmHooked or not self:HasTSMAPI() then return end
    self.tsmHooked = true
    pcall(TSM_API.RegisterUICallback, "CRAFTING", "CraftSmart:Window", function(shown, frame)
        ns.tsmFrame = shown and frame or nil
        if shown and frame then ns.tsmWindowCache = frame end
        C_Timer.After(0, function() ns:OnTSMWindow(shown) end)
    end)
end

-- TSM opened or closed its crafting window
function ns:Trace(msg)
    if self.db and self.db.trace then print("|cffd4a017CraftSmart trace|r: " .. msg) end
end

-- a profession just opened: finish a TSM switch that was waiting for it
-- After the TSM button opened a profession: watch for it to be open (the
-- "profession opened" event isn't always sent when the window switches from the
-- professions overview to a profession).
function ns:WatchPendingTSM()
    local tries = 0
    local function check()
        tries = tries + 1
        if not self.pendingTSM then return end
        if self:ProfessionOpen() then self:CheckPendingTSM() return end
        if tries < 24 then C_Timer.After(0.25, check)
        else self:Trace("TSM: the profession didn't open (no trade skill after 6s)") end
    end
    C_Timer.After(0.25, check)
end

-- Forever's Professions window shows the professions overview (BookPage) in the
-- same window: when it goes away, a profession has opened
function ns:HookBookPage()
    local page = ProfessionsFrame and ProfessionsFrame.BookPage
    if self.bookPageHooked or type(page) ~= "table" or not page.HookScript then return end
    self.bookPageHooked = true
    page:HookScript("OnHide", function()
        C_Timer.After(0.1, function()
            if ns:ProfessionOpen() then ns:CheckPendingTSM() ns:RefreshUI() end
        end)
    end)
    page:HookScript("OnShow", function() C_Timer.After(0, function() ns:UpdateWowButton() end) end)
end

function ns:CheckPendingTSM()
    if not self.pendingTSM then return end
    if GetTime() - self.pendingTSM > 15 then self.pendingTSM = nil return end
    if not self:ProfessionOpen() then return end
    self.pendingTSM = nil
    self:Trace("TSM: profession open, switching to TSM")
    if self:UIMode() == "tsm" and not self:TSMVisible() then
        C_Timer.After(0.3, function() if not self:TSMVisible() then self:OpenTSM() end self:SettleUI() end)
    end
end

function ns:OnTSMWindow(shown)
    self:Trace("TSM reports its window " .. (shown and "shown" or "hidden") .. " (mode " .. self:UIMode() .. ")")
    if shown and self:ProfessionOpen() then
        local mode = self:UIMode()
        if mode == "wow" and not self:IsSwitching() then
            -- you pressed TSM's own button on the game's window: TSM it is
            self.char.uiMode = "tsm"
        elseif mode == "cs" then
            -- TSM opened its window by itself (it remembers its last choice): CraftSmart only
            self:TSMToDefault()
        end
    end
    self:SettleUI()
end

-- press TSM's "WoW UI" button (TSM restores the game's window and remembers it)
function ns:TSMToDefault()
    if InCombatLockdown() then return end
    local win = self.tsmFrame or self:TSMWindow()
    if not win then return true end
    local btn = findButton(win, { "^wow ui$", "wow ui" })
    if btn and press(btn) then
        -- TSM puts the game's window back on screen: hide it again for CraftSmart only
        C_Timer.After(0.05, function()
            local host = self:ProfessionHost()
            if host and self:UIMode() == "cs" then
                self.hidden = self.hidden or {}
                self.hidden[host] = nil
                self:MaybeBackground(host, true)
            end
            self:SettleUI()
        end)
        return true
    end
    -- fallback: keep TSM's window open but out of sight
    self:HideTSMWindow(true)
    return false
end

-- switch TSM to its own crafting window
function ns:OpenTSM(attempt)
    if self:TSMVisible() then
        if self.tsmHidden then self:ShowTSMWindow() end
        return
    end
    if self.tsmHidden then self:ShowTSMWindow() return end
    if not self:ProfessionOpen() then
        -- no profession open yet: switch as soon as one opens
        self:Trace("TSM: no profession open yet, waiting for it")
        self.pendingTSM = GetTime()
        return
    end
    if SlashCmdList and SlashCmdList.TSM then
        local ok, err = pcall(SlashCmdList.TSM, "crafting")
        self:Trace("TSM: /tsm crafting sent" .. (ok and "" or (" - error: " .. tostring(err))))
        if ok then
            -- right after a reload TSM may still be setting up for the profession that
            -- just opened and ignore the switch: check, and ask again (only while its
            -- window really isn't open - asking while it is would close it)
            self.tsmTries = (attempt or 1)
            C_Timer.After(0.1, function() self:SettleUI() end)
            C_Timer.After(0.6, function()
                if self:UIMode() ~= "tsm" or not self:ProfessionOpen() then return end
                if self:TSMVisible() then self:Trace("TSM: window open") self:SettleUI() return end
                if (attempt or 1) < 4 then
                    self:Trace("TSM: window not open yet, asking again")
                    self:OpenTSM((attempt or 1) + 1)
                else
                    self.Print(L["TSM didn't open its crafting window - press TSM again, or use TSM's own button."])
                end
            end)
            return
        end
    end
    local openBtn = self:FindTSMButtons()
    if openBtn then self:OpenTSMAndLearn(openBtn)
    else self.Print(L["Couldn't switch TSM to its crafting window - use TSM's button on the Professions window."]) end
end

-- CraftSmart only: keep TSM's window open (so the profession stays open) but invisible
function ns:HideTSMWindow(force)
    if InCombatLockdown() or (not force and self:UIMode() ~= "cs") then return end
    if self.tsmHidden then hideFrame(self.tsmHidden.win) return end
    local win = self:TSMWindow()
    if not win then return end
    self.tsmHidden = { win = win, saved = saveState(win) }
    hideFrame(win)
    self:PositionMain()
end

function ns:ShowTSMWindow()
    local h = self.tsmHidden
    if not h or InCombatLockdown() then return end
    self.tsmHidden = nil
    restoreFrame(h.win, h.saved, false)
end

-- texts in TSM's window, to tell which button switches to the WoW UI
local function listTexts(root, out, depth)
    if not root or depth > 7 or #out >= 30 then return end
    local ok, kids = pcall(function() return { root:GetChildren() } end)
    if not ok then return end
    for _, c in ipairs(kids) do
        local t = textOf(c)
        if t and #t < 30 then out[#out + 1] = t end
        listTexts(c, out, depth + 1)
    end
end

-- WoW UI from TSM: press TSM's own switch button (TSM then shows the game's window)
function ns:LeaveTSM()
    if InCombatLockdown() then return end
    self:ShowTSMWindow()
    local _, closeBtn, win = self:FindTSMButtons()
    if not win then return end
    if closeBtn and press(closeBtn) then return end
    -- not found: keep TSM's window invisible and put the game's window back ourselves
    self.tsmHidden = { win = win, saved = saveState(win) }
    hideFrame(win)
    local host = self:ProfessionHost()
    if host and UpdateUIPanelPositions then pcall(UpdateUIPanelPositions, host) end
    if not self.tsmCloseWarned then
        self.tsmCloseWarned = true
        local texts = {}
        listTexts(win, texts, 0)
        self.Print(L["Couldn't find TSM's button for the WoW UI. Texts seen in TSM's window: "] .. table.concat(texts, ", "))
    end
end
function ns:CloseTSMWindow() self:LeaveTSM() end

-- after switching windows, make sure CraftSmart is shown and docked in the right place
function ns:SettleUI()
    local f = self:CreateMainFrame()
    local mode = self:UIMode()
    local open = self:ProfessionHost() or self:FindReplacementWindow()
    if open and mode ~= "cs" and not f.embedded and self.char.sideOpen ~= false then
        if not f:IsShown() then f.autoShown = true f:Show() end
    end
    if f:IsShown() then self:PositionMain() end
    if self.UpdateSideTab then self:UpdateSideTab() end
    self:UpdateWowButton()
end

function ns:IsSwitching()
    return self.switchingUntil ~= nil and GetTime() < self.switchingUntil
end

function ns:SetUIMode(mode)
    if InCombatLockdown() then self.Print(L["Can't change windows in combat."]) return end
    -- a switch takes a moment (TSM and the game close and reopen windows): ignore
    -- window closes for a tenth of a second. A time stamp, so it can never get stuck.
    self.switchingUntil = GetTime() + 0.1
    C_Timer.After(0.2, function() self:SettleUI() end)
    for _, t in ipairs({ 0.35, 0.8 }) do C_Timer.After(t, function() self:SettleUI() end) end
    local old = self:UIMode()
    self.char.uiMode = mode
    local host = self:ProfessionHost()
    if mode == "cs" then
        if self:TSMVisible() and not self.tsmHidden then self:TSMToDefault() end
        if host then
            self:MaybeBackground(host, true)
            -- CraftSmart is now the only crafting window: make sure it's open
            local f = self:CreateMainFrame()
            if not f:IsShown() then f.autoShown = true f:Show() end
        end
    else
        self.char.sideOpen = true
        if mode == "wow" then
            self:RestoreHost()
            if self.tsmHidden then self:ShowTSMWindow() end
            if self:TSMVisible() then self:TSMToDefault() end   -- TSM puts the game's window back itself
        else
            self:OpenTSM()   -- TSM keeps the game's window out of sight itself
        end
    end
    self:PositionMain()
    if self.UpdateSideTab then self:UpdateSideTab() end
    self:UpdateWowButton()
end

-- header buttons: each one toggles its window on, or back to CraftSmart only
function ns:ShowWowUI() self:SetUIMode(self:UIMode() == "wow" and "cs" or "wow") end
function ns:ToggleTSMUI() self:SetUIMode(self:UIMode() == "tsm" and "cs" or "tsm") end
function ns:HideWowUI() self:SetUIMode("cs") end

function ns:UpdateWowButton()
    local f = self.MainFrame
    if not f or not f.wowBtn then return end
    local host = self:ProfessionHost()
    local show = host and not f.embedded and self:Opt("background") and self.char.layout ~= "tab"
    local mode = self:UIMode()
    f.wowBtn:SetShown(show and true or false)
    f.wowBtn:SetText(mode == "wow" and L["Hide WoW UI"] or L["WoW UI"])
    f.tsmBtn:SetShown((show and self:HasTSM()) and true or false)
    f.tsmBtn:SetText(mode == "tsm" and L["Hide TSM"] or "TSM")
    -- TSM can only switch once a profession is open
    local prof = self:GetSelectedProf()
    f.tsmBtn.openKey = (not self:ProfessionOpen() and mode ~= "tsm" and prof and self.char.skills[prof.key] and not InCombatLockdown()) and prof.key or nil
end

-- /cs showprof: bring the hidden Professions window back
function ns:ShowBackgroundHost()
    if not self.bgHost then self.Print(L["The Professions window isn't hidden."]) return end
    self:SetUIMode("wow")
end

-- CraftSmart closed: close the hidden profession with it
function ns:CloseBackgroundHost()
    local h = self.bgHost
    if not h then return end
    self:RestoreHost()
    C_Timer.After(0, function()
        if InCombatLockdown() or not h:IsShown() then return end
        if HideUIPanel then pcall(HideUIPanel, h) end
        if h:IsShown() and C_TradeSkillUI and C_TradeSkillUI.CloseTradeSkill then pcall(C_TradeSkillUI.CloseTradeSkill) end
    end)
end
