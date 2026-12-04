local _, ns = ...
local L = ns.L
local Print = ns.Print

local function AHOpen() return AuctionHouseFrame and AuctionHouseFrame:IsShown() end
ns.AHOpen = AHOpen

local function PriceSorts()
    local order = Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price or 0
    return { { sortOrder = order, reverseSort = false } }
end

---------------------------------------------------------------------------
-- Searching
---------------------------------------------------------------------------
function ns:SearchAH(row)
    if not AHOpen() then
        Print((L["Open the Auction House to search for %s."]):format(row.name or "this item"))
        return
    end
    local qty = (row.missing and row.missing > 0) and row.missing or row.need
    local id = row.id or self:ResolveItemID(row.name)
    self.pending = { id = id, name = self:IN(row.name, id), qty = qty, t = GetTime() }
    if id and C_AuctionHouse.MakeItemKey then
        local key = C_AuctionHouse.MakeItemKey(id)
        local info = C_AuctionHouse.GetItemKeyInfo and C_AuctionHouse.GetItemKeyInfo(key)
        if info and AuctionHouseFrame.SelectBrowseResult then
            if pcall(AuctionHouseFrame.SelectBrowseResult, AuctionHouseFrame, { itemKey = key }) then return end
        end
    end
    self:TextSearchAH(self:IN(row.name, id), true)
end

function ns:TextSearchAH(name, exact)
    local sb = AuctionHouseFrame and AuctionHouseFrame.SearchBar
    if not name or not sb then return end
    if AuctionHouseFrame.SetDisplayMode and AuctionHouseFrameDisplayMode and AuctionHouseFrameDisplayMode.Buy then
        pcall(AuctionHouseFrame.SetDisplayMode, AuctionHouseFrame, AuctionHouseFrameDisplayMode.Buy)
    end
    if self.pending then self.pending.text = true self.pending.exact = exact end
    if sb.SearchBox then sb.SearchBox:SetText(exact and ('"' .. name .. '"') or name) end
    if sb.StartSearch then pcall(sb.StartSearch, sb) end
end

function ns:AUCTION_HOUSE_BROWSE_RESULTS_UPDATED()
    if not C_AuctionHouse.GetBrowseResults then return end
    local results = C_AuctionHouse.GetBrowseResults() or {}
    local pending = self.pending
    local match
    for _, r in ipairs(results) do
        local key = r.itemKey
        local info = key and C_AuctionHouse.GetItemKeyInfo(key)
        if info and info.itemName then
            self.db.items[info.itemName] = self.db.items[info.itemName] or key.itemID
            if pending and pending.text and info.itemName == pending.name then match = r end
        end
    end
    if pending and pending.text then
        if match then
            pending.text = nil
            pending.id = match.itemKey.itemID
            pcall(AuctionHouseFrame.SelectBrowseResult, AuctionHouseFrame, match)
        elseif #results == 0 and pending.exact and GetTime() - pending.t < 5 then
            -- quoted search found nothing: retry without quotes
            pending.exact = false
            self:TextSearchAH(pending.name, false)
        end
    end
    self:RefreshSoon()
end

function ns:PrefillQuantity(qty)
    local function T(v) return type(v) == "table" and v or nil end
    local cbf = T(AuctionHouseFrame) and T(AuctionHouseFrame.CommoditiesBuyFrame)
    local bd = cbf and T(cbf.BuyDisplay)
    local qi = bd and T(bd.QuantityInput)
    if not qi or not qty or qty <= 0 then return end
    if qi.SetQuantity then pcall(qi.SetQuantity, qi, qty) end
    local box = T(qi.InputBox)
    if box and box.SetNumber then
        pcall(box.SetNumber, box, qty)
        local h = box:GetScript("OnTextChanged")
        if h then pcall(h, box, true) end
    end
end

---------------------------------------------------------------------------
-- Price capture
---------------------------------------------------------------------------
function ns:StorePrice(id, unit)
    if id and unit and unit > 0 then self.db.prices[id] = { unit = unit, t = time() } end
end

function ns:COMMODITY_SEARCH_RESULTS_UPDATED(itemID)
    local r = C_AuctionHouse.GetCommoditySearchResultInfo and C_AuctionHouse.GetCommoditySearchResultInfo(itemID, 1)
    if r then self:StorePrice(itemID, r.unitPrice) end
    local p = self.pending
    if p and p.id == itemID and p.qty and GetTime() - p.t < 15 then
        local qty = p.qty
        p.qty = nil
        C_Timer.After(0.1, function() self:PrefillQuantity(qty) end)
    end
    self:OnScanResult(itemID)
    self:RefreshSoon()
end

function ns:ITEM_SEARCH_RESULTS_UPDATED(itemKey)
    if type(itemKey) ~= "table" then return end
    local r = C_AuctionHouse.GetItemSearchResultInfo and C_AuctionHouse.GetItemSearchResultInfo(itemKey, 1)
    if r and r.buyoutAmount then self:StorePrice(itemKey.itemID, r.buyoutAmount / math.max(1, r.quantity or 1)) end
    self:OnScanResult(itemKey.itemID)
    self:RefreshSoon()
end

---------------------------------------------------------------------------
-- Sequential price scan of the shopping list
---------------------------------------------------------------------------
function ns:StartPriceScan(rows)
    if not AHOpen() then Print(L["Open the Auction House first."]) return end
    local q, seen = {}, {}
    for _, r in ipairs(rows) do
        if r.id and not r.vendor and not r.excluded and r.kind ~= "craft" and not seen[r.id] then
            q[#q + 1] = r.id
            seen[r.id] = true
        end
    end
    if #q == 0 then Print(L["Nothing to scan yet - open your profession window once so item IDs are known."]) return end
    self.scan = { queue = q, i = 0, total = #q }
    if not self.scanTicker then
        self.scanTicker = C_Timer.NewTicker(0.25, function() self:ScanTick() end)
    end
    self:RefreshSoon()
end

function ns:ScanTick()
    local sc = self.scan
    if not sc then return end
    if not AHOpen() then self:StopScan() return end
    if sc.waiting and GetTime() < sc.deadline then return end
    sc.waiting = nil
    if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then return end
    sc.i = sc.i + 1
    local id = sc.queue[sc.i]
    if not id then
        self:StopScan()
        Print(L["Price scan complete."])
        self:RefreshSoon()
        return
    end
    sc.waiting, sc.deadline = id, GetTime() + 3
    pcall(C_AuctionHouse.SendSearchQuery, C_AuctionHouse.MakeItemKey(id), PriceSorts(), false)
    self:RefreshSoon()
end

function ns:OnScanResult(id)
    if self.scan and self.scan.waiting == id then self.scan.waiting = nil end
end

function ns:StopScan()
    if self.scanTicker then self.scanTicker:Cancel() self.scanTicker = nil end
    self.scan = nil
end

function ns:ScanStatus()
    local fs = self.fullScan
    if fs then
        if fs.total then return (L["Full scan: reading %d/%d auctions"]):format(fs.i, fs.total) end
        return L["Full scan: waiting for the Auction House..."]
    end
    local sc = self.scan
    if sc then return (L["Scanning %d/%d"]):format(math.min(sc.i, sc.total), sc.total) end
end

---------------------------------------------------------------------------
-- Full scan: the whole Auction House in one request (the game allows one
-- every 15 minutes). Keeps the lowest buyout per item.
---------------------------------------------------------------------------
local FULL_SCAN_COOLDOWN = 15 * 60

function ns:FullScanReadyIn()
    local last = self.db.fullScanAt
    if not last then return 0 end
    return math.max(0, FULL_SCAN_COOLDOWN - (time() - last))
end

function ns:StartFullScan()
    if not AHOpen() then Print(L["Open the Auction House first."]) return end
    if not (C_AuctionHouse and C_AuctionHouse.ReplicateItems and C_AuctionHouse.GetNumReplicateItems) then
        Print(L["This client doesn't support a full Auction House scan - use Scan Prices."]) return
    end
    if self.fullScan then return end
    local wait = self:FullScanReadyIn()
    if wait > 0 then
        Print((L["A full scan can only be done every 15 minutes - try again in %d:%02d, or use Scan Prices."]):format(math.floor(wait / 60), wait % 60))
        return
    end
    self:StopScan()
    self.fullScan = { requested = GetTime() }
    self.db.fullScanAt = time()
    C_AuctionHouse.ReplicateItems()
    Print(L["Full scan started - reading every auction, this takes a moment."])
    -- if the game never answers, give up after a minute
    C_Timer.After(60, function()
        local fs = self.fullScan
        if fs and not fs.total then self.fullScan = nil Print(L["Full scan got no answer from the Auction House."]) self:RefreshSoon() end
    end)
    self:RefreshSoon()
end

function ns:REPLICATE_ITEM_LIST_UPDATE()
    local fs = self.fullScan
    if not fs or fs.total then return end
    local n = C_AuctionHouse.GetNumReplicateItems() or 0
    fs.total, fs.i, fs.low = n, 0, {}
    local BATCH = 400
    fs.ticker = C_Timer.NewTicker(0, function()
        local last = math.min(fs.i + BATCH, n)
        for i = fs.i, last - 1 do
            local _, _, count, _, _, _, _, _, _, buyout, _, _, _, _, _, _, itemID = C_AuctionHouse.GetReplicateItemInfo(i)
            if itemID and buyout and buyout > 0 then
                local unit = buyout / math.max(1, count or 1)
                if not fs.low[itemID] or unit < fs.low[itemID] then fs.low[itemID] = unit end
            end
        end
        fs.i = last
        if fs.i >= n then
            fs.ticker:Cancel()
            local now, items = time(), 0
            for id, unit in pairs(fs.low) do
                self.db.prices[id] = { unit = math.floor(unit + 0.5), t = now }
                items = items + 1
            end
            self.fullScan = nil
            self.db.fullScanDone = { t = now, items = items, auctions = n }
            Print((L["Full scan complete: prices for %d items from %d auctions."]):format(items, n))
            self:RefreshUI()
        else
            self:RefreshSoon()
        end
    end)
end

-- "Last full scan: 2h 15m ago (Nov 12, 7:20 PM)" for the AH panel; nil-safe
function ns:LastFullScanText()
    local d = self.db and self.db.fullScanDone
    if not d or not d.t then return "|cff888888Last full scan: never - press Full Scan|r" end
    local age = math.max(0, time() - d.t)
    local ago
    if age < 60 then ago = "just now"
    elseif age < 3600 then ago = (L["%dm ago"]):format(math.floor(age / 60))
    elseif age < 86400 then ago = (L["%dh %dm ago"]):format(math.floor(age / 3600), math.floor(age % 3600 / 60))
    else ago = (L["%dd %dh ago"]):format(math.floor(age / 86400), math.floor(age % 86400 / 3600)) end
    local color = age < 3600 and "|cff40ff40" or (age < 86400 and "|cffffd100" or "|cffff8040")
    local fmt = date or (os and os.date)
    local when = fmt and fmt("%b %d, %I:%M %p", d.t):gsub(" 0", " ") or ""
    return (L["Last full scan: %s%s|r |cff888888(%s)|r"]):format(color, ago, when), d
end

---------------------------------------------------------------------------
-- Auctionator export (optional)
---------------------------------------------------------------------------
function ns:ExportAuctionator(rows, listName)
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if not (api and api.CreateShoppingList) then Print(L["Auctionator isn't loaded."]) return end
    local terms = {}
    for _, r in ipairs(rows) do
        if r.kind ~= "craft" and r.name and not r.excluded and not r.vendor and r.missing > 0 then
            local term
            if api.ConvertToSearchString then
                local ok, s = pcall(api.ConvertToSearchString, "CraftSmart", { searchString = ns:IN(r.name, r.id), isExact = true, quantity = r.missing })
                if ok then term = s end
            end
            terms[#terms + 1] = term or ('"' .. ns:IN(r.name, r.id) .. '"')
        end
    end
    if #terms == 0 then Print(L["Nothing left to buy."]) return end
    local ok, err = pcall(api.CreateShoppingList, "CraftSmart", listName, terms)
    if ok then Print((L["Created Auctionator shopping list \"%s\" (%d items)."]):format(listName, #terms))
    else Print(L["Auctionator export failed: "] .. tostring(err)) end
end

---------------------------------------------------------------------------
-- AH panel lifecycle
---------------------------------------------------------------------------
function ns:AUCTION_HOUSE_SHOW()
    C_Timer.After(0, function() self:ShowAHPanel() end)
end

function ns:AUCTION_HOUSE_CLOSED()
    self:StopScan()
    if self.fullScan then
        if self.fullScan.ticker then self.fullScan.ticker:Cancel() end
        self.fullScan = nil
    end
    self.pending = nil
end

function ns:ShowAHPanel()
    if not AuctionHouseFrame or not self.CreateShopPanel then return end
    if not self.AHPanel then
        local p = self:CreateShopPanel(AuctionHouseFrame, true)
        p:SetPoint("TOPLEFT", AuctionHouseFrame, "TOPRIGHT", 4, 0)
        p:SetPoint("BOTTOMLEFT", AuctionHouseFrame, "BOTTOMRIGHT", 4, 0)
        p:SetWidth(330)
        self.AHPanel = p

        self:CreateAHTab()
    end
    self.AHPanel:SetShown(self.char.ahPanel ~= false)
    if self.AHPanel:IsShown() then self.AHPanel:Refresh() end
    self:UpdateAHTab()
    -- other addons (TSM, Auctionator) add their tabs when the AH opens
    for _, d in ipairs({ 0.1, 0.5, 1, 2 }) do C_Timer.After(d, function() self:UpdateAHTab() end) end
end

---------------------------------------------------------------------------
-- "CraftSmart" tab along the bottom of the Auction House, next to the
-- Blizzard / Auctionator / TSM tabs. It only toggles the shopping list.
---------------------------------------------------------------------------
local TAB_TEMPLATES = { "AuctionHouseFrameTabTemplate", "AuctionHouseFrameDisplayModeTabTemplate", "CharacterFrameTabButtonTemplate" }

function ns:CreateAHTab()
    if self.AHTab then return self.AHTab end
    local t
    for _, tmpl in ipairs(TAB_TEMPLATES) do
        local ok, f = pcall(CreateFrame, "Button", "CraftSmartAHTab", AuctionHouseFrame, tmpl)
        if ok and f then t = f break end
    end
    if not t then
        t = CreateFrame("Button", "CraftSmartAHTab", AuctionHouseFrame, "UIPanelButtonTemplate")
        t:SetSize(90, 22)
    end
    t.isCraftSmart = true
    t:SetText(L["CraftSmart"])
    pcall(PanelTemplates_TabResize, t, 0)
    t:SetScript("OnClick", function()
        local p = self.AHPanel
        if not p then return end
        self.char.ahPanel = not p:IsShown()
        p:SetShown(self.char.ahPanel)
        if self.char.ahPanel then p:Refresh() end
        self:UpdateAHTab()
        if PlaySound and SOUNDKIT then pcall(PlaySound, SOUNDKIT.IG_CHARACTER_INFO_TAB) end
    end)
    t:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_TOP")
        GameTooltip:SetText(L["CraftSmart"])
        GameTooltip:AddLine(L["Show or hide the CraftSmart shopping list."], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    t:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.AHTab = t
    self:HookAHTabs()
    return t
end

-- Rightmost visible tab along the bottom of the AH. Addons put their tabs
-- in different places (Auctionator uses its own container frame, TSM its
-- own button), so instead of guessing names we take the AH's first tab as
-- a reference and look at every shown button sitting on the same row.
local function FirstAHTab()
    local frame = AuctionHouseFrame
    if type(frame.Tabs) == "table" and frame.Tabs[1] then return frame.Tabs[1] end
    return _G[(frame:GetName() or "AuctionHouseFrame") .. "Tab1"]
end

local function LastAHTab(mine)
    local ref = FirstAHTab()
    if not ref or not ref.GetBottom then return nil end
    local refB, refT, refL = ref:GetBottom(), ref:GetTop(), ref:GetLeft()
    if not (refB and refT and refL) then return nil end
    local refMid = (refB + refT) / 2
    local best, bestRight = ref, ref:GetRight()
    local function consider(c)
        if c == mine or not c:IsVisible() or c:GetObjectType() ~= "Button" then return end
        local b, t, l, r = c:GetBottom(), c:GetTop(), c:GetLeft(), c:GetRight()
        if not (b and t and l and r) then return end
        if math.abs((b + t) / 2 - refMid) > 6 or l < refL - 5 then return end
        if math.abs((t - b) - (refT - refB)) > 12 then return end -- tab-sized only
        if r > (bestRight or 0) then best, bestRight = c, r end
    end
    if EnumerateFrames then
        local f = EnumerateFrames()
        while f do
            if not (f.IsForbidden and f:IsForbidden()) then pcall(consider, f) end
            f = EnumerateFrames(f)
        end
    else
        for _, c in ipairs({ AuctionHouseFrame:GetChildren() }) do pcall(consider, c) end
    end
    return best
end

-- The tab template moves the label when a tab is (de)selected, and our
-- selection calls don't match the AH's own exactly. Copy the label offset
-- from an AH tab in the same state (selected AH tabs are the disabled ones).
local function TabText(tab)
    return tab and (tab.Text or (tab.GetFontString and tab:GetFontString()))
end

local function MatchTabText(t, selected)
    local mine = TabText(t)
    if not mine or type(AuctionHouseFrame.Tabs) ~= "table" then return end
    for _, ref in ipairs(AuctionHouseFrame.Tabs) do
        if ref ~= t and ref:IsShown() and (not ref:IsEnabled()) == (selected and true or false) then
            local txt = TabText(ref)
            local point, rel, relPoint, x, y = txt and txt:GetPoint(1)
            local target = t
            if rel and rel ~= ref then
                target = nil -- anchored to a piece of the AH tab: use our matching piece
                for k, v in pairs(ref) do if v == rel then target = t[k] break end end
            end
            if point and target then
                -- centred labels: keep the AH's vertical offset, no sideways nudge
                if point == "CENTER" or point == "TOP" or point == "BOTTOM" then x = 0 end
                mine:ClearAllPoints()
                mine:SetPoint(point, target, relPoint, x, y)
                -- same padding around the label as the AH tab, so it's centred
                local rw, tw = ref:GetWidth(), txt:GetStringWidth()
                local sw = mine:GetStringWidth()
                if rw and tw and sw and sw > 0 and rw > tw then
                    local w = math.floor(sw + (rw - tw) + 0.5)
                    pcall(PanelTemplates_TabResize, t, 0, w)
                    t:SetWidth(w)
                end
                return
            end
        end
    end
end

-- Same spacing the AH uses between its own tabs (Buy -> Sell).
local function AHTabGap()
    local tabs = AuctionHouseFrame.Tabs
    local a = type(tabs) == "table" and tabs[1] or _G["AuctionHouseFrameTab1"]
    local b = type(tabs) == "table" and tabs[2] or _G["AuctionHouseFrameTab2"]
    local ar, bl = a and a:GetRight(), b and b:GetLeft()
    if ar and bl then
        local gap = bl - ar
        if gap > -20 and gap < 20 then return gap end
    end
    return 2
end

function ns:UpdateAHTab()
    local t = self.AHTab
    if not t or not AuctionHouseFrame then return end
    local last = LastAHTab(t)
    t:ClearAllPoints()
    if last then
        t:SetPoint("LEFT", last, "RIGHT", AHTabGap(), 0)
    else
        t:SetPoint("TOPLEFT", AuctionHouseFrame, "BOTTOMLEFT", 20, 2)
    end
    local open = self.AHPanel and self.AHPanel:IsShown()
    if open then pcall(PanelTemplates_SelectTab, t) else pcall(PanelTemplates_DeselectTab, t) end
    -- SelectTab disables the button (a selected AH tab can't be clicked);
    -- ours is a toggle, so keep it clickable to close the list again.
    t:Enable()
    -- "CraftSmart" if it fits inside the AH frame, otherwise "CS"
    t:SetText(L["CraftSmart"])
    MatchTabText(t, open)
    local r, fr = t:GetRight(), AuctionHouseFrame:GetRight()
    if r and fr and r > fr then
        t:SetText("CS")
        MatchTabText(t, open)
    end
    t:SetFrameLevel((last and last:GetFrameLevel() or AuctionHouseFrame:GetFrameLevel()) + 2)
    t:Show()
end

-- Tabs other addons add later change the row; re-place ours whenever
-- the AH's tab count changes or the AH is shown.
local hooked
function ns:HookAHTabs()
    if hooked or not AuctionHouseFrame then return end
    hooked = true
    if PanelTemplates_SetNumTabs then
        hooksecurefunc("PanelTemplates_SetNumTabs", function(f)
            if f == AuctionHouseFrame and ns.AHTab then ns:UpdateAHTab() end
        end)
    end
    AuctionHouseFrame:HookScript("OnShow", function()
        for _, d in ipairs({ 0, 0.1, 0.5, 1, 2 }) do C_Timer.After(d, function() ns:UpdateAHTab() end) end
    end)
end
