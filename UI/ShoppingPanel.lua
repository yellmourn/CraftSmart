local _, ns = ...
local L = ns.L

local ROW_H = 20
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

local function CreateShopRow(parent)
    local row = CreateFrame("Button", nil, parent)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    ns.AddRowTextures(row)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("LEFT", 4, 0)
    row.price = ns.Font(row, "GameFontHighlightSmall", "RIGHT")
    row.price:SetPoint("RIGHT", -2, 0)
    row.price:SetWidth(66)
    row.count = ns.Font(row, "GameFontHighlightSmall", "RIGHT")
    row.count:SetPoint("RIGHT", row.price, "LEFT", -4, 0)
    row.count:SetWidth(58)
    row.name = ns.Font(row, "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
    row.name:SetPoint("RIGHT", row.count, "LEFT", -4, 0)
    row.name:SetWordWrap(false)

    row:SetScript("OnClick", function(self, button)
        local d = self.data
        if d and d.kind == "entry" then
            if button == "RightButton" then ns:RemoveFromList(d.entry) end
            return
        end
        if not d or d.kind == "craft" then return end
        if button == "RightButton" then
            ns:ToggleExcluded(d)
        elseif IsAltKeyDown and IsAltKeyDown() then
            ns:ToggleTracked(d)
        elseif IsModifiedClick("CHATLINK") and d.id then
            local link = select(2, C_Item.GetItemInfo(d.id))
            if link then ChatEdit_InsertLink(link) end
        else
            self.panel.lastIndex = self.index - (self.panel.rowOffset or 0)
            ns:SearchAH(d)
        end
    end)
    row:SetScript("OnEnter", function(self)
        local d = self.data
        if not d then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if d.kind == "entry" then
            GameTooltip:SetText(L["My list"], 1, 1, 1)
            GameTooltip:AddLine(ns:ListEntryText(d.entry), 1, 0.82, 0, true)
            if d.entry.kind == "range" then
                GameTooltip:AddLine(L["Every guide step from your current skill up to this skill. It shrinks as you level."], 0.8, 0.8, 0.8, true)
            end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(L["Right-click: remove from My list"], 0.6, 0.6, 0.6)
            GameTooltip:Show()
            return
        end
        if d.kind == "craft" then
            GameTooltip:SetText(ns:IN(d.name, d.id) or "?")
            GameTooltip:AddLine((L["Craft %d extra (%s) - their reagents are already in this list."]):format(d.crafts, ns:RN(d.recipe)), 1, 1, 1, true)
            GameTooltip:Show()
            return
        end
        if d.id then GameTooltip:SetItemByID(d.id) else GameTooltip:SetText(ns:IN(d.name) or "?") end
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine(L["Need"], d.need, 1, 0.82, 0, 1, 1, 1)
        local _, bags, bank, mail = ns:ItemCounts(d.id, d.name)
        local parts = { (L["bags %d"]):format(bags or 0) }
        if (bank or 0) > 0 then parts[#parts + 1] = (L["bank %d"]):format(bank) end
        if (mail or 0) > 0 then parts[#parts + 1] = (L["mail %d"]):format(mail) end
        GameTooltip:AddDoubleLine(L["Have"], ("%d  |cff999999(%s)|r"):format(d.have, table.concat(parts, ", ")), 1, 0.82, 0, 1, 1, 1)
        if not (ns.char.bank and ns.char.bank.t) then GameTooltip:AddLine(L["Visit your bank once so CraftSmart can count it."], 0.6, 0.6, 0.6, true) end
        GameTooltip:AddDoubleLine(L["To buy"], d.missing, 1, 0.82, 0, 1, 1, 1)
        if d.vendor then
            GameTooltip:AddLine(L["Sold by vendors"], 0.5, 0.8, 1)
            if d.vendorUnit then
                GameTooltip:AddDoubleLine(L["Vendor price (each)"], ns.FormatMoney(d.vendorUnit), 1, 0.82, 0, 1, 1, 1)
                if d.missing > 0 then GameTooltip:AddDoubleLine(L["Vendor cost for "] .. d.missing, ns.FormatMoney(d.vendorUnit * d.missing), 1, 0.82, 0, 1, 1, 1) end
                GameTooltip:AddLine(d.vendorEstimate and L["Estimated - open a vendor that sells it to record the exact price."] or L["Recorded at a vendor."], 0.6, 0.6, 0.6, true)
            end
        end
        if d.unit then
            local age = d.priceTime and math.floor((time() - d.priceTime) / 60)
            GameTooltip:AddDoubleLine(L["AH price (each)"], ns.FormatMoney(d.unit), 1, 0.82, 0, 1, 1, 1)
            if d.priceSource then GameTooltip:AddLine(L["Source: "] .. d.priceSource, 0.6, 0.6, 0.6) end
            if age then GameTooltip:AddLine(age < 60 and (L["seen %d min ago"]):format(age) or (L["seen %d h ago"]):format(math.floor(age / 60)), 0.6, 0.6, 0.6) end
        end
        local used = {}
        for u in pairs(d.usedBy or {}) do used[#used + 1] = u end
        table.sort(used)
        if #used > 0 then GameTooltip:AddLine(L["Used by: "] .. table.concat(used, ", "), 0.8, 0.8, 0.8, true) end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L["Click: search the Auction House"], 0.6, 0.6, 0.6)
        GameTooltip:AddLine(L["Right-click: ignore / un-ignore"], 0.6, 0.6, 0.6)
        GameTooltip:AddLine(d.tracked and L["Alt-click: stop tracking"] or L["Alt-click: track this item (have / need)"], 0.6, 0.6, 0.6)
        GameTooltip:AddLine(L["Shift-click: link in chat"], 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    return row
end

local function UpdateShopRow(row, d, i)
    row.data, row.index = d, i
    row.sel:Hide()
    row.cur:SetShown(d.kind ~= "craft" and d.kind ~= "entry" and row.panel.lastIndex == i - (row.panel.rowOffset or 0))
    if d.kind == "entry" then
        local prof = d.entry.prof and ns.professions[d.entry.prof]
        row.icon:SetTexture((prof and prof.icon) or (d.entry.id and C_Item.GetItemIconByID(d.entry.id)) or "Interface\\Icons\\INV_Misc_Note_01")
        row.icon:SetDesaturated(false)
        row.name:SetText("|cffffd100" .. ns:ListEntryText(d.entry) .. "|r")
        row.count:SetText("")
        row.price:SetText("")
        return
    end
    if d.kind == "craft" then
        row.icon:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
        row.icon:SetDesaturated(false)
        row.name:SetText((L["|cff999999Craft +%d %s|r"]):format(d.crafts, ns:IN(d.name, d.id) or "?"))
        row.count:SetText("")
        row.price:SetText("")
        return
    end
    row.icon:SetTexture((d.id and C_Item.GetItemIconByID(d.id)) or QUESTION)
    row.icon:SetDesaturated(d.excluded or d.missing == 0)
    local name = (ns:IN(d.name, d.id) or "Loading...") .. (d.tracked and " |cff80c0ff(T)|r" or "")
    if d.excluded then
        row.name:SetText("|cff666666" .. name .. L[" (ignored)|r"])
    elseif d.missing == 0 then
        row.name:SetText("|cff40c040" .. name .. "|r")
    else
        row.name:SetText(name)
    end
    local c = d.missing == 0 and "|cff40ff40" or "|cffffffff"
    row.count:SetText(("%s%d|r/%d"):format(c, d.have, d.need))
    if not ns:Opt("shopPrices") then
        row.price:SetText(d.vendor and L["|cff80c0ffvendor|r"] or "")
    elseif d.vendor then
        -- vendor items: what they cost at the vendor (blue), ~ = estimated
        local est = d.vendorEstimate and "~" or ""
        if d.vendorUnit and d.missing > 0 then
            row.price:SetText("|cff80c0ff" .. est .. ns.CompactMoney(d.vendorUnit * d.missing) .. "|r")
        elseif d.vendorUnit then
            row.price:SetText("|cff666666" .. est .. ns.CompactMoney(d.vendorUnit) .. "|r")
        else
            row.price:SetText(L["|cff80c0ffvendor|r"])
        end
    elseif d.unit and d.missing > 0 then
        row.price:SetText(ns.FormatMoney(d.unit * d.missing))
    elseif d.unit then
        row.price:SetText("|cff666666" .. ns.FormatMoney(d.unit) .. "|r")
    else
        row.price:SetText("|cff666666-|r")
    end
end

local function ProfLabel(key)
    if key == "ALL" then return "All my professions" end
    local p = ns.professions[key]
    return p and p.name or key
end

-- the "what to shop for" menu under the scope button
local function ShowModeMenu(p)
    if p.menu and p.menu:IsShown() then p.menu:Hide() return end
    local modes = ns.SHOP_MODES
    if not p.menu then
        local m = CreateFrame("Frame", nil, p, "BackdropTemplate")
        ns.SkinPanel(m, 0.97)
        m:SetFrameStrata("DIALOG")
        m:SetSize(236, #modes * 38 + 10)
        m.btns = {}
        for i, mode in ipairs(modes) do
            local b = CreateFrame("Button", nil, m)
            b:SetSize(228, 36)
            b:SetPoint("TOPLEFT", 4, -5 - (i - 1) * 38)
            b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
            b.title = ns.Font(b, "GameFontNormal")
            b.title:SetPoint("TOPLEFT", 6, -3)
            b.text = ns.Font(b, "GameFontHighlightSmall")
            b.text:SetPoint("TOPLEFT", b.title, "BOTTOMLEFT", 0, -2)
            b.text:SetPoint("RIGHT", -4, 0)
            b.text:SetWordWrap(false)
            b:SetScript("OnClick", function()
                ns.char.shopMode = mode
                m:Hide()
                ns:RefreshUI()
            end)
            b.mode = mode
            m.btns[i] = b
        end
        -- closes by itself once the mouse has left it for a moment
        m:SetScript("OnUpdate", function(self, elapsed)
            if self:IsMouseOver() or p.modeBtn:IsMouseOver() then
                self.away = 0
            else
                self.away = (self.away or 0) + elapsed
                if self.away > 1.5 then self:Hide() end
            end
        end)
        p.menu = m
    end
    local cur = ns.char.shopMode or "tier"
    for _, b in ipairs(p.menu.btns) do
        local on = b.mode == cur
        b.title:SetText((on and "|cff40ff40> |r" or "") .. ns.SHOP_MODE_LABELS[b.mode])
        b.text:SetText(ns.SHOP_MODE_HELP[b.mode])
    end
    p.menu.away = 0
    p.menu:ClearAllPoints()
    p.menu:SetPoint("TOPRIGHT", p.modeBtn, "BOTTOMRIGHT", 0, -2)
    p.menu:Show()
end

-- one line under the header saying what the list covers right now
local function ScopeText(p, mode, profs, sel)
    if mode == "list" then
        local n = #ns:MyList()
        return n == 0 and L["Nothing added yet"] or (L["%d thing(s) added - right-click one to remove it"]):format(n)
    elseif mode == "range" then
        if #profs == 1 then
            return (L["From skill |cffffffff%d|r up to:"]):format(ns:GetSkill(profs[1]))
        end
        return L["Each profession up to its own target:"]
    elseif mode == "step" then
        if not sel then return "Select a recipe on the left, then press Shop." end
        local n = (sel == ns.shopQtyFor and ns.shopQtyN) or ns:RemainingCrafts(sel, ns:GetSkill(profs[1]))
        return (L["For: |cffffffff%s|r x%d"]):format(ns:RN(sel.recipe), n)
    elseif mode == "tier" then
        return (L["Guide steps up to skill |cffffffff%d|r"]):format(ns:NextCap(ns:GetSkill(profs[1])))
    elseif mode == "all" then
        return "Every guide step left, up to 300"
    elseif mode == "queue" then
        return "Everything in your craft queue"
    end
    return "Items you're tracking"
end

function ns:CreateShopPanel(parent, isAH)
    local p = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    ns.SkinPanel(p, isAH and 0.95 or 0.75)
    p.isAH = isAH
    if isAH then p:SetFrameStrata("HIGH") end

    p.title = ns.Font(p, "GameFontNormal")
    p.title:SetPoint("TOPLEFT", 10, -10)
    p.title:SetText(isAH and L["CraftSmart Shopping List"] or L["Shopping List"])

    if isAH then
        local close = CreateFrame("Button", nil, p, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -2, -2)
        close:SetScript("OnClick", function() ns.char.ahPanel = false p:Hide() end)

        p.profBtn = ns.Button(p, "", 150, 20, function()
            local keys = { "ALL" }
            for _, prof in ipairs(ns:LearnedProfessions()) do keys[#keys + 1] = prof.key end
            local sel = ns.char.selected
            local seenSel = false
            for _, k in ipairs(keys) do if k == sel then seenSel = true end end
            if sel and not seenSel then keys[#keys + 1] = sel end
            local cur = ns.char.ahProf or "ALL"
            local nextKey = keys[1]
            for i, k in ipairs(keys) do if k == cur then nextKey = keys[i + 1] or keys[1] end end
            ns.char.ahProf = nextKey
            p:Refresh()
        end)
        p.profBtn:SetPoint("TOPLEFT", 8, -28)
    end

    p.modeBtn = ns.Button(p, "", isAH and 150 or 160, 20, function() ShowModeMenu(p) end)
    p.modeBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["What to shop for"], 1, 1, 1)
        for _, m in ipairs(ns.SHOP_MODES) do
            GameTooltip:AddDoubleLine(ns.SHOP_MODE_LABELS[m], ns.SHOP_MODE_HELP[m], 1, 0.82, 0, 1, 1, 1)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L["Tip: select a recipe on the left and press Shop (next to Queue) to shop for just that recipe."], 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    p.modeBtn:SetScript("OnLeave", GameTooltip_Hide)
    if isAH then p.modeBtn:SetPoint("LEFT", p.profBtn, "RIGHT", 4, 0) else p.modeBtn:SetPoint("TOPRIGHT", -8, -6) end

    p.list = ns.CreateScrollList(p, ROW_H, function(content)
        local r = CreateShopRow(content)
        r.panel = p
        return r
    end, UpdateShopRow)
    p.scope = ns.Font(p, "GameFontNormalSmall")
    p.scope:SetPoint("TOPLEFT", 10, isAH and -54 or -32)
    p.scope:SetWordWrap(false)

    -- "+ List" (or "Clear" in My list) at the right end of the scope line
    p.addBtn = ns.Button(p, L["+ List"], 54, 18, function()
        local mode = ns.char.shopMode or "tier"
        if mode == "list" then
            if #ns:MyList() == 0 then return end
            StaticPopup_Show("CRAFTSMART_CLEAR_LIST")
        else
            ns:AddScopeToList(p.shownProfs or p:Profs(), mode, ns:SelectedStep(ns:GetSelectedProf()))
        end
    end)
    p.addBtn:SetPoint("TOPRIGHT", -8, isAH and -50 or -28)
    p.addBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if (ns.char.shopMode or "tier") == "list" then
            GameTooltip:SetText(L["Clear My list"], 1, 1, 1)
            GameTooltip:AddLine(L["Removes everything you added. Right-click a line to remove just that one."], nil, nil, nil, true)
        else
            GameTooltip:SetText(L["Add to My list"], 1, 1, 1)
            GameTooltip:AddLine(L["Adds what this list shows now to My list, so you can buy everything from several scopes, recipes and professions in one go. Pick My list in the menu above to see it."], nil, nil, nil, true)
        end
        GameTooltip:Show()
    end)
    p.addBtn:SetScript("OnLeave", GameTooltip_Hide)

    -- target skill for "Up to skill..."
    p.target = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
    p.target:SetSize(34, 18)
    p.target:SetPoint("RIGHT", p.addBtn, "LEFT", -6, 0)
    p.target:SetAutoFocus(false)
    p.target:SetNumeric(true)
    p.target:SetMaxLetters(3)
    p.target:SetJustifyH("CENTER")
    local function applyTarget(self)
        self:ClearFocus()   -- OnEditFocusLost applies it
    end
    p.target:SetScript("OnEnterPressed", applyTarget)
    p.target:SetScript("OnEscapePressed", function(self) self.cancel = true self:ClearFocus() end)
    p.target:SetScript("OnEditFocusLost", function(self)
        if self.cancel then self.cancel = nil p:Refresh() return end
        local n = tonumber(self:GetText())
        if n then for _, prof in ipairs(p.shownProfs or p:Profs()) do ns:SetShopTarget(prof, n) end end
    end)
    p.target:EnableMouseWheel(true)
    p.target:SetScript("OnMouseWheel", function(self, delta)
        local profs = p.shownProfs or p:Profs()
        local cur = tonumber(self:GetText()) or 150
        local n = delta > 0 and cur + 5 or cur - 5
        for _, prof in ipairs(profs) do ns:SetShopTarget(prof, n) end
    end)
    p.target:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Skill to reach"], 1, 1, 1)
        GameTooltip:AddLine(L["Type a skill (1-300) and press Enter, or use the mouse wheel. The list shows every guide step from your skill up to it - for example 150 or 225 for Legacy points on an alt."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    p.target:SetScript("OnLeave", GameTooltip_Hide)
    p.scope:SetPoint("RIGHT", p.target, "LEFT", -8, 0)
    p.list.sf:SetPoint("TOPLEFT", 6, isAH and -68 or -46)
    p.list.sf:SetPoint("BOTTOMRIGHT", -26, isAH and 116 or 100)
    if isAH then
        -- when the last full Auction House scan finished; the age ticks while the panel is open
        p.lastScan = ns.Font(p, "GameFontHighlightSmall")
        p.lastScan:SetPoint("BOTTOMLEFT", 12, 100)
        p.lastScan:SetPoint("RIGHT", -10, 0)
        p.lastScan:SetWordWrap(false)
        p.lastScanTick = 0
        p:HookScript("OnUpdate", function(self, el)
            self.lastScanTick = self.lastScanTick + (el or 0)
            if self.lastScanTick >= 15 then
                self.lastScanTick = 0
                self.lastScan:SetText((ns:LastFullScanText()))
            end
        end)
    end

    p.empty = ns.Font(p, "GameFontDisable", "CENTER")
    p.empty:SetPoint("TOPLEFT", p.list.sf, "TOPLEFT", 10, -30)
    p.empty:SetPoint("RIGHT", p, "RIGHT", -20, 0)
    p.empty:SetWordWrap(true)

    p.total = ns.Font(p, "GameFontHighlight")
    p.total:SetPoint("BOTTOMLEFT", 12, 80)
    p.total:SetPoint("RIGHT", -10, 0)
    p.status = ns.Font(p, "GameFontDisableSmall")
    p.status:SetPoint("TOPLEFT", p.total, "BOTTOMLEFT", 0, -3)
    p.status:SetPoint("RIGHT", -10, 0)
    p.status:SetWordWrap(false)   -- one line, so it never runs into the checkbox below

    p.check = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
    p.check:SetSize(22, 22)
    p.check:SetPoint("BOTTOMLEFT", 8, 34)
    p.checkLabel = ns.Font(p, "GameFontHighlightSmall")
    p.checkLabel:SetPoint("LEFT", p.check, "RIGHT", 2, 0)
    p.checkLabel:SetText(L["Craft intermediates (bolts, stones...)"])
    p.check:SetScript("OnClick", function(self)
        ns.char.craftIntermediates = self:GetChecked() and true or false
        ns:RefreshUI()
    end)
    p.check:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Craft intermediates"], 1, 1, 1)
        GameTooltip:AddLine(L["On: if a step needs more of something your profession makes (Bolts of Woolen Cloth, Grinding Stones, Fire Oil...) the list shows the raw materials for the extra crafts.\nOff: the list shows the intermediate item itself so you can buy it."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    p.check:SetScript("OnLeave", GameTooltip_Hide)

    if isAH then
        p.nextBtn = ns.Button(p, L["Search Next"], 76, 22, function() p:SearchNext() end)
        p.nextBtn:SetPoint("BOTTOMLEFT", 8, 10)
        p.scanBtn = ns.Button(p, L["Scan Prices"], 74, 22, function()
            if ns.scan then ns:StopScan() ns:RefreshUI() else ns:StartPriceScan(p.rows or {}) end
        end)
        p.scanBtn:SetPoint("LEFT", p.nextBtn, "RIGHT", 4, 0)
        p.fullBtn = ns.Button(p, L["Full Scan"], 66, 22, function() ns:StartFullScan() end)
        p.fullBtn:SetPoint("LEFT", p.scanBtn, "RIGHT", 4, 0)
        p.fullBtn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(L["Full Scan"], 1, 1, 1)
            GameTooltip:AddLine(L["Reads the whole Auction House in one go and saves the lowest price of every item - not just your list. The game allows one every 15 minutes."], nil, nil, nil, true)
            local wait = ns:FullScanReadyIn()
            if wait > 0 then GameTooltip:AddLine((L["Ready again in %d:%02d."]):format(math.floor(wait / 60), wait % 60), 1, 0.5, 0.5) end
            local txt, d = ns:LastFullScanText()
            GameTooltip:AddLine(txt)
            if d and d.items then GameTooltip:AddLine((L["%d items from %d auctions"]):format(d.items, d.auctions or 0), 0.6, 0.6, 0.6) end
            GameTooltip:Show()
        end)
        p.fullBtn:SetScript("OnLeave", GameTooltip_Hide)
        p.exportBtn = ns.Button(p, L["Auctionator"], 80, 22)
        p.exportBtn:SetPoint("LEFT", p.fullBtn, "RIGHT", 4, 0)
    else
        p.exportBtn = ns.Button(p, L["Auctionator"], 100, 22)
        p.exportBtn:SetPoint("BOTTOMLEFT", 8, 10)
        p.ahBtn = ns.Button(p, L["Search Next"], 100, 22, function() p:SearchNext() end)
        p.ahBtn:SetPoint("LEFT", p.exportBtn, "RIGHT", 4, 0)
    end
    p.exportBtn:SetScript("OnClick", function()
        ns:ExportAuctionator(p.rows or {}, "CraftSmart - " .. (p.listName or "Leveling"))
    end)
    p.exportBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Export to Auctionator"], 1, 1, 1)
        GameTooltip:AddLine(L["Creates an Auctionator shopping list with exact-name searches and quantities (needs Auctionator)."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    p.exportBtn:SetScript("OnLeave", GameTooltip_Hide)

    function p:Profs()
        if not self.isAH then return { ns:GetSelectedProf() } end
        local key = ns.char.ahProf or "ALL"
        if key ~= "ALL" and ns.professions[key] then return { ns.professions[key] } end
        local learned = ns:LearnedProfessions()
        if #learned == 0 then return { ns:GetSelectedProf() } end
        return learned
    end

    function p:SearchNext()
        local rows = self.rows or {}
        if #rows == 0 then return end
        local start = self.lastIndex or 0
        for k = 1, #rows do
            local i = ((start + k - 1) % #rows) + 1
            local r = rows[i]
            if r.kind ~= "craft" and not r.excluded and not r.vendor and r.missing > 0 then
                self.lastIndex = i
                ns:SearchAH(r)
                ns:RefreshSoon()
                return
            end
        end
        ns.Print(L["Everything on the list is covered."])
    end

    function p:Refresh()
        local profs = self:Profs()
        local mode = ns.char.shopMode or "tier"
        if not ns.SHOP_MODE_LABELS[mode] then mode = "tier" ns.char.shopMode = mode end
        if mode == "queue" then profs = ns:QueueProfessions() end
        local sel = ns:SelectedStep(ns:GetSelectedProf())
        if mode == "step" and self.isAH then profs = { ns:GetSelectedProf() } end
        self.shownProfs = profs
        local rows, extra, totals = ns:ComputeShopping(profs, mode, sel)
        self.rows = rows
        local data = {}
        if mode == "list" then
            for _, e in ipairs(ns:MyList()) do data[#data + 1] = { kind = "entry", entry = e } end
        end
        self.rowOffset = #data
        for _, r in ipairs(rows) do data[#data + 1] = r end
        for _, x in ipairs(extra) do data[#data + 1] = x end
        self.list:SetData(data)

        local names = {}
        for _, pr in ipairs(profs) do names[#names + 1] = pr.name end
        self.listName = table.concat(names, " + ")
        if self.profBtn then self.profBtn:SetText(ProfLabel(ns.char.ahProf or "ALL")) end
        self.modeBtn:SetText(ns.SHOP_MODE_LABELS[mode] .. "  |cffaaaaaav|r")
        -- size the scope button to its text (capped so it never covers the buttons beside it)
        local fs = self.modeBtn:GetFontString()
        if fs and fs.GetStringWidth then
            local w = math.max(self.modeMinW or 110, math.ceil(fs:GetStringWidth() or 0) + 28)
            if self.modeMaxW then w = math.min(w, self.modeMaxW) end
            self.modeBtn:SetWidth(w)
        end
        self.scope:SetText(ScopeText(self, mode, profs, sel))

        -- scope-line widgets
        self.addBtn:SetText(mode == "list" and L["Clear"] or L["+ List"])
        self.addBtn:SetEnabled(mode ~= "list" or #ns:MyList() > 0)
        self.target:SetShown(mode == "range")
        if mode == "range" and not self.target:HasFocus() then
            self.target:SetText(profs[1] and tostring(ns:ShopTarget(profs[1])) or "")
        end
        if mode == "list" then
            local names = {}
            for _, e in ipairs(ns:MyList()) do
                local pr = e.prof and ns.professions[e.prof]
                if pr and not names[pr.name] then names[pr.name] = true names[#names + 1] = pr.name end
            end
            self.listName = #names > 0 and table.concat(names, " + ") or L["My list"]
        end

        if #data == 0 then
            if mode == "list" then self.empty:SetText(L["My list is empty.\nPick a scope in the menu above (a skill range, a recipe, your queue...) and press + List. Add as many as you like, then come back here to buy everything at once."])
            elseif mode == "queue" then self.empty:SetText(L["The craft queue is empty, or you already have everything it needs."])
            elseif mode == "step" then self.empty:SetText(sel and L["You have everything for this recipe - nothing to buy."] or L["Select a recipe on the left, then press Shop (next to Queue) to see what it needs."])
            elseif mode == "tracked" then self.empty:SetText(L["No tracked items.\nAlt-click an item in any shopping list to track how many you have."])
            else self.empty:SetText(L["Nothing to buy for this scope.\nYou're all set!"]) end
            self.empty:Show()
        else
            self.empty:Hide()
        end

        local cost = totals.cost > 0 and ns.FormatMoney(totals.cost) or "-"
        local vend = totals.vendorCost > 0 and (L["  +  vendor |cff80c0ff%s|r"]):format(ns.CompactMoney(totals.vendorCost)) or ""
        self.total:SetText((L["To buy: |cffffffff%d|r   AH |cffffffff%s|r%s"]):format(totals.missing, cost, vend))
        local status = ns:ScanStatus()
        if not status then
            if totals.unpriced > 0 then
                status = (L["%d items have no price yet%s"]):format(totals.unpriced, ns.AHOpen() and L[" - press Scan Prices"] or (ns:HasTSM() and L[" in TSM - scan at the Auction House"] or L[" - scan at the Auction House or install TSM"]))
            else
                status = (mode == "tier" and ("Up to skill " .. ns:NextCap(ns:GetSkill(profs[1])) .. "  |  ") or "") .. "Prices: " .. ns:PriceSourceShort()
            end
        end
        self.status:SetText(status)
        self.check:SetChecked(ns.char.craftIntermediates ~= false)
        if self.scanBtn then self.scanBtn:SetText(ns.scan and L["Stop Scan"] or L["Scan Prices"]) end
        if self.fullBtn then self.fullBtn:SetEnabled(not ns.fullScan) end
        if self.lastScan then self.lastScan:SetText((ns:LastFullScanText())) end
        local hasAuctionator = Auctionator and Auctionator.API and Auctionator.API.v1 and true or false
        self.exportBtn:SetEnabled(hasAuctionator)
        if self.ahBtn then self.ahBtn:SetEnabled(ns.AHOpen()) end
    end

    return p
end

StaticPopupDialogs["CRAFTSMART_CLEAR_LIST"] = {
    text = L["Clear everything from your CraftSmart shopping list (My list)?"],
    button1 = YES or "Yes",
    button2 = NO or "No",
    OnAccept = function() ns:ClearList() end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}
