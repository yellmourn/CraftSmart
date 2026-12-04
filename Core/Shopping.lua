local _, ns = ...
local L = ns.L

-- Shopping list modes
ns.SHOP_MODES = { "tier", "all", "step", "queue", "tracked" }
ns.SHOP_MODE_LABELS = { tier = L["Current tier"], all = L["Whole route"], step = L["Selected recipe"], queue = L["Craft queue"], tracked = L["Tracked items"] }
ns.SHOP_MODE_HELP = {
    tier = L["Guide steps until your next training rank."],
    all = L["Every guide step left, up to 300."],
    step = L["The recipe you select on the left."],
    queue = L["Everything in your craft queue."],
    tracked = L["Items you track (Alt-click to track)."],
}

-- Shop for one recipe: the shopping list switches to "Selected recipe" for this amount
function ns:ShopFor(step, qty)
    self.shopQtyFor, self.shopQtyN = step, qty
    self.char.shopMode = "step"
    self.char.rightView = "shop"
    self.char.showShop = true
    if self.MainFrame and self.MainFrame.UpdateLayout then self.MainFrame:UpdateLayout() end
    self:RefreshUI()
end

local function includeStep(self, prof, s, mode, cap, selectedStep)
    if mode == "step" then return s == selectedStep end
    if not self:IsActive(prof, s) then return false end
    return mode == "all" or s.from < cap
end

-- Builds the list for one profession and merges it into acc.
function ns:ComputeForProfession(prof, mode, selectedStep, acc)
    local skill = self:GetSkill(prof)
    local cap = self:NextCap(skill)
    local need, order = {}, {}

    local function add(r, qty, usedBy)
        local key = self:ItemKey(r.name, r.id)
        local e = need[key]
        if not e then
            e = { key = key, name = r.name, id = r.id or self:ResolveItemID(r.name), qty = 0, vendor = r.vendor, usedBy = {} }
            need[key] = e
            order[#order + 1] = key
        end
        e.qty = e.qty + qty
        if r.vendor then e.vendor = true end
        if not e.name and r.name then e.name = r.name end
        if usedBy then e.usedBy[usedBy] = true end
    end

    -- which step produces which item (prefer an active step)
    local producers = {}
    for _, m in ipairs(prof.makers or {}) do producers[self:StepOutputKey(prof, m)] = m end
    for _, s in ipairs(prof.steps) do
        local k = self:StepOutputKey(prof, s)
        local cur = producers[k]
        if not cur or (self:IsActive(prof, s) and not self:IsActive(prof, cur)) then producers[k] = s end
    end

    local produced = {}
    local candidates = (mode == "step" and { selectedStep }) or (mode == "queue" and self:QueueSteps(prof)) or prof.steps
    for _, s in ipairs(candidates) do
        if mode == "step" or mode == "queue" or includeStep(self, prof, s, mode, cap, selectedStep) then
            local n = self:RemainingCrafts(s, skill)
            if mode == "step" and s == self.shopQtyFor and self.shopQtyN then n = self.shopQtyN end
            if n > 0 then
                local reagents, yield = self:GetStepReagents(prof, s)
                for _, r in ipairs(reagents) do add(r, r.qty * n, s.recipe) end
                local k = self:StepOutputKey(prof, s)
                produced[k] = (produced[k] or 0) + n * yield
            end
        end
    end

    -- Intermediates: cover shortfalls by crafting more (e.g. extra Bolts of Woolen Cloth)
    local extra = {}
    if self.char.craftIntermediates ~= false then
        for _ = 1, 6 do
            local changed = false
            local i = 1
            while i <= #order do
                local e = need[order[i]]
                local ps = producers[e.key]
                if ps and not ps.noExpand then
                    local avail = (produced[e.key] or 0) + self:CountItem(e.id, e.name)
                    local deficit = e.qty - avail
                    if deficit > 0 then
                        local reagents, yield = self:GetStepReagents(prof, ps)
                        local crafts = math.ceil(deficit / math.max(1, yield))
                        for _, r in ipairs(reagents) do add(r, r.qty * crafts, ps.recipe .. " (extra)") end
                        produced[e.key] = (produced[e.key] or 0) + crafts * yield
                        local x = extra[e.key] or { kind = "craft", key = "x" .. e.key, name = e.name or ps.makes, id = e.id, crafts = 0, recipe = ps.recipe, prof = prof.name }
                        x.crafts = x.crafts + crafts
                        extra[e.key] = x
                        changed = true
                    end
                end
                i = i + 1
            end
            if not changed then break end
        end
    end

    for _, key in ipairs(order) do
        local e = need[key]
        local buy = e.qty
        if producers[key] then
            e.intermediate = true
            buy = math.max(0, e.qty - (produced[key] or 0))
        end
        if buy > 0 then
            local a = acc.rows[key]
            if not a then
                a = { key = key, name = e.name, id = e.id, need = 0, vendor = e.vendor, usedBy = {}, profs = {}, intermediate = e.intermediate }
                acc.rows[key] = a
                acc.order[#acc.order + 1] = key
            end
            a.need = a.need + buy
            a.name = a.name or e.name
            a.id = a.id or e.id
            if e.vendor then a.vendor = true end
            for u in pairs(e.usedBy) do a.usedBy[u] = true end
            a.profs[prof.name] = true
        end
    end
    for _, x in pairs(extra) do acc.extra[#acc.extra + 1] = x end
end

-- profs: list of profession tables. Returns rows (sorted), extras, totals.
function ns:ComputeShopping(profs, mode, selectedStep)
    local acc = { rows = {}, order = {}, extra = {} }
    if mode == "tracked" then
        for k, t in pairs(self:Tracked()) do
            acc.rows[k] = { key = k, name = t.name, id = t.id, need = t.need, vendor = t.name and ns.VENDOR[t.name] or nil, usedBy = { Tracked = true } }
            acc.order[#acc.order + 1] = k
        end
    else
        for _, prof in ipairs(profs) do
            self:ComputeForProfession(prof, mode, selectedStep, acc)
        end
    end
    local rows = {}
    local totals = { cost = 0, vendorCost = 0, unpriced = 0, missing = 0, items = 0 }
    for _, key in ipairs(acc.order) do
        local r = acc.rows[key]
        r.id = r.id or self:ResolveItemID(r.name)
        if not r.name and r.id then r.name = self:ItemName(r.id) end
        r.have = self:CountItem(r.id, r.name)
        r.missing = math.max(0, r.need - r.have)
        r.excluded = self.char.excluded[r.name or key] and true or false
        r.tracked = self:IsTracked(r.id, r.name)
        if r.id then r.unit, r.priceSource, r.priceTime = self:AuctionPrice(r.id) end
        if r.vendor then r.vendorUnit, r.vendorEstimate = self:VendorPrice(r.id, r.name) end
        if not r.excluded and r.missing > 0 then
            totals.missing = totals.missing + 1
            if r.vendor then
                if r.vendorUnit then totals.vendorCost = totals.vendorCost + r.vendorUnit * r.missing end
            else
                if r.unit then totals.cost = totals.cost + r.unit * r.missing else totals.unpriced = totals.unpriced + 1 end
            end
        end
        totals.items = totals.items + 1
        rows[#rows + 1] = r
    end
    table.sort(rows, function(a, b)
        local ka = (a.excluded and 3) or (a.missing == 0 and 2) or (a.vendor and 1) or 0
        local kb = (b.excluded and 3) or (b.missing == 0 and 2) or (b.vendor and 1) or 0
        if ka ~= kb then return ka < kb end
        return (a.name or "") < (b.name or "")
    end)
    table.sort(acc.extra, function(a, b) return (a.name or "") < (b.name or "") end)
    return rows, acc.extra, totals
end

function ns:ToggleExcluded(row)
    local k = row.name or row.key
    self.char.excluded[k] = (not self.char.excluded[k]) or nil
    self:RefreshUI()
end

-- Map used by the item tooltip line (all learned professions, current tier)
function ns:GetNeedMap()
    if self.needMap and (GetTime() - (self.needMapTime or 0)) < 3 then return self.needMap end
    local map = {}
    local profs = self:LearnedProfessions()
    if #profs > 0 then
        local rows = self:ComputeShopping(profs, "tier")
        for _, r in ipairs(rows) do
            if r.id then
                local names = {}
                for n in pairs(r.profs) do names[#names + 1] = n end
                map[r.id] = { need = r.need, have = r.have, profs = table.concat(names, ", ") }
            end
        end
    end
    self.needMap, self.needMapTime = map, GetTime()
    return map
end

function ns.FormatMoney(c)
    if not c then return "" end
    c = math.floor(c + 0.5)
    local g, s, cp = math.floor(c / 10000), math.floor((c % 10000) / 100), c % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = ("|cffffd700%d|rg"):format(g) end
    if s > 0 then parts[#parts + 1] = ("|cffc7c7cf%d|rs"):format(s) end
    if cp > 0 or #parts == 0 then parts[#parts + 1] = ("|cffeda55f%d|rc"):format(cp) end
    return table.concat(parts, " ")
end
