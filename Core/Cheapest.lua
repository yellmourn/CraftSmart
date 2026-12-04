local _, ns = ...
local L = ns.L
local norm = ns.norm

---------------------------------------------------------------------------
-- Prices
---------------------------------------------------------------------------
-- Cheapest known price for one unit: vendor price seen at a merchant, last AH
-- price, or (for vendor-sold items) an estimate of 4x the item's sell price.
function ns:UnitCost(id, name, vendor)
    id = id or self:ResolveItemID(name)
    if not id then return nil end
    local v = self.db.vendor[id]
    local ah = self:AuctionPrice(id)
    if v and ah then return math.min(v, ah) end
    if v or ah then return v or ah end
    if vendor or (name and self.VENDOR[name]) then
        local sell = C_Item and C_Item.GetItemInfo and select(11, C_Item.GetItemInfo(id))
        if sell and sell > 0 then return sell * 4, true end
    end
end

-- Vendor price for one unit: what you paid at a merchant (recorded when you
-- open one), else an estimate of 4x the item's sell price. Returns price, isEstimate.
function ns:VendorPrice(id, name)
    id = id or self:ResolveItemID(name)
    if not id then return nil end
    local v = self.db.vendor[id]
    if v then return v, false end
    local sell = C_Item and C_Item.GetItemInfo and select(11, C_Item.GetItemInfo(id))
    if sell and sell > 0 then return sell * 4, true end
end

-- Which step of this profession makes an item (by name), for pricing intermediates.
function ns:ProducerOf(prof, name)
    if not name then return end
    prof._producers = prof._producers or {}
    local k = norm(name)
    if prof._producers[k] == nil then
        prof._producers[k] = false
        for _, s in ipairs(prof.steps) do
            if norm(s.makes) == k then prof._producers[k] = s break end
        end
        if not prof._producers[k] then
            for _, m in ipairs(prof.makers or {}) do
                if norm(m.makes) == k then prof._producers[k] = m break end
            end
        end
    end
    return prof._producers[k] or nil
end

-- Cost of a reagent list for one craft. Returns cost, unpricedCount.
function ns:ReagentCost(prof, reagents, depth)
    depth = depth or 0
    local cost, unpriced = 0, 0
    for _, r in ipairs(reagents) do
        local unit = self:UnitCost(r.id, r.name, r.vendor)
        if not unit and depth < 3 then
            local ps = self:ProducerOf(prof, r.name)
            if ps then
                local sub, subYield = self:GetStepReagents(prof, ps)
                local c, u = self:ReagentCost(prof, sub, depth + 1)
                if u == 0 then unit = c / math.max(1, subYield or 1) end
            end
        end
        if unit then cost = cost + unit * r.qty else unpriced = unpriced + 1 end
    end
    return cost, unpriced
end

function ns:StepCraftCost(prof, s)
    local reagents, yield = self:GetStepReagents(prof, s)
    if #reagents == 0 then return nil, 1, reagents, yield end
    local cost, unpriced = self:ReagentCost(prof, reagents)
    return cost, unpriced, reagents, yield
end

function ns:OutputValue(prof, recipeName)
    local sc = self.db.schem[prof.key] and self.db.schem[prof.key][norm(recipeName)]
    local id = sc and sc.outputID
    return id and self:AuctionPrice(id)
end

function ns.ShortMoney(c)
    if not c then return "?" end
    if c >= 1000000 then return ("%dg"):format(math.floor(c / 10000 + 0.5)) end
    if c >= 10000 then return ("%.1fg"):format(c / 10000) end
    if c >= 100 then return ("%ds"):format(math.floor(c / 100 + 0.5)) end
    return ("%dc"):format(math.floor(c + 0.5))
end

---------------------------------------------------------------------------
-- Skill-up chance
---------------------------------------------------------------------------
-- t may carry learn / yellow / green / grey thresholds from the guide.
-- live is the game's recipe info (relativeDifficulty: 0 orange .. 3 grey).
local LIVE_CHANCE = { [0] = 1, [1] = 0.75, [2] = 0.3, [3] = 0 }

function ns:SkillChance(skill, t, live)
    local d = live and live.relativeDifficulty
    if d == 3 then return 0, 3 end
    if d == 0 then return 1, 0 end
    if t and t.grey then
        if skill >= t.grey then return 0, 3 end
        local y = t.yellow or t.learn or 0
        if skill < y then return 1, 0 end
        local c = (t.grey - skill) / math.max(1, t.grey - y)
        return math.max(0.05, math.min(1, c)), d or ((t.green and skill >= t.green) and 2 or 1)
    end
    if d and LIVE_CHANCE[d] then return LIVE_CHANCE[d], d end
    if t and t.green and skill >= t.green then return 0.3, 2 end
    if t and t.yellow then
        if skill < t.yellow then return 1, 0 end
        return 0.75, 1
    end
    return 1, nil
end

---------------------------------------------------------------------------
-- Cheapest skill-ups for the current skill
---------------------------------------------------------------------------
local KIND_LABEL = { route = "Leveling route", ah = "Recipe from the Auction House", vendor = "Recipe from a vendor", known = "Recipe you already know", alt = "Guide alternative" }
ns.CAND_KIND_LABEL = KIND_LABEL

function ns:GetCheapest(prof)
    local skill = self:GetSkill(prof)
    local live = self:LiveRecipes(prof)
    local out, seen = {}, {}

    local function add(step, kind, source, t)
        local k = norm(step.recipe)
        if seen[k] then return end
        local info = live[k]
        if kind == "known" and not (info and info.learned) then return end
        local chance, diff = self:SkillChance(skill, t, info)
        if chance <= 0 then return end
        local cost, unpriced, reagents, yield = self:StepCraftCost(prof, step)
        if not cost then return end
        seen[k] = true
        local resale = 0
        if false then
            local v = self:OutputValue(prof, step.recipe)
            if v then resale = v * (yield or 1) * 0.95 end -- AH cut
        end
        local net = math.max(0, cost - resale)
        local points = 5
        local crafts = math.ceil(points / chance)
        out[#out + 1] = {
            kind = "cand", key = "c" .. k, name = step.recipe, cat = kind, source = source,
            step = (kind == "route") and step or nil, t = t, live = info,
            chance = chance, diff = diff, cost = cost, resale = resale, unpriced = unpriced,
            perPoint = net / chance, reagents = reagents, yield = yield,
            pseudo = { recipe = step.recipe, makes = step.makes or step.recipe, reagents = step.reagents, yield = step.yield or 1,
                from = skill, to = skill + points, crafts = crafts, candidate = true },
        }
    end

    for _, s in ipairs(prof.steps) do
        if s.from <= skill and skill < s.to then
            add(s, "route", s.group and ("Route option: " .. s.option) or "Leveling route", s)
        end
    end
    for _, c in ipairs(prof.candidates or {}) do
        local hi = c.grey or c.to or 300
        if skill >= (c.learn or 0) and skill < hi then add(c, c.kind or "ah", c.source, c) end
    end
    for k, info in pairs(live) do
        if not seen[k] and info.learned and info.relativeDifficulty and info.relativeDifficulty < 3 then
            add({ recipe = info.name, reagents = {}, yield = 1 }, "known", KIND_LABEL.known, nil)
        end
    end

    table.sort(out, function(a, b)
        local pa, pb = a.unpriced == 0, b.unpriced == 0
        if pa ~= pb then return pa end
        if a.perPoint ~= b.perPoint then return a.perPoint < b.perPoint end
        return a.name < b.name
    end)
    self.lastCands = self.lastCands or {}
    local map = {}
    for _, c in ipairs(out) do map[c.key] = c end
    self.lastCands[prof.key] = map
    return out
end

---------------------------------------------------------------------------
-- Comparing the guide's alternative options
---------------------------------------------------------------------------
function ns:OptionCosts(prof, group)
    local skill = self:GetSkill(prof)
    local byOpt, order = {}, {}
    for _, s in ipairs(prof.steps) do
        if s.group == group then
            local o = byOpt[s.option]
            if not o then
                o = { option = s.option, cost = 0, unpriced = 0, done = true, learned = self:OptionLearned(prof, group, s.option), ease = 0 }
                byOpt[s.option] = o
                order[#order + 1] = o
            end
            -- how hard the recipe is to get: 0 trainer, 1 vendor/quest, 2 drop
            local kind = self.RecipeSource and self:RecipeSource(prof, s.recipe) and self:SourceKind(self:RecipeSource(prof, s.recipe))
            local e = (kind == "Drop" or kind == "World Drop") and 2 or ((kind == "Vendor" or kind == "Quest" or kind == "Other") and 1 or 0)
            if self:IsLearned(prof, s.recipe) == true then e = 0 end
            if e > o.ease then o.ease, o.easeKind = e, kind end
            local n = self:RemainingCrafts(s, skill)
            if n > 0 then o.done = false else n = s.crafts end
            local c, u = self:StepCraftCost(prof, s)
            if c then o.cost = o.cost + c * n end
            o.unpriced = o.unpriced + (u or 1)
        end
    end
    -- cheapest among recipes you already know, if any of them are priced; then
    -- (with "Prefer easy-to-get recipes") those that aren't an unlearned drop;
    -- then anything priced
    local easy = self:Opt("easyRecipes")
    local best
    for _, o in ipairs(order) do
        if o.learned and o.unpriced == 0 and (not best or o.cost < best.cost) then best = o end
    end
    if not best and easy then
        for _, o in ipairs(order) do
            if o.ease < 2 and o.unpriced == 0 and (not best or o.cost < best.cost) then best = o end
        end
    end
    if not best then
        for _, o in ipairs(order) do
            if o.unpriced == 0 and (not best or o.cost < best.cost) then best = o end
        end
    end
    local priced = 0
    for _, o in ipairs(order) do if o.unpriced == 0 then priced = priced + 1 end end
    if best and priced >= 2 then best.cheapest = true end
    return order, (best and priced >= 2) and best or nil
end

function ns:CheapestOptionMap(prof)
    local map, groups = {}, {}
    for _, s in ipairs(prof.steps) do
        if s.group and not groups[s.group] then
            groups[s.group] = true
            local _, best = self:OptionCosts(prof, s.group)
            if best then map[s.group] = best.option end
        end
    end
    return map
end

function ns:PickCheapestOptions(prof)
    local changed, skipped, groups = 0, 0, {}
    local skill = self:GetSkill(prof)
    for _, s in ipairs(prof.steps) do
        if s.group and not groups[s.group] then
            groups[s.group] = true
            local opts, best = self:OptionCosts(prof, s.group)
            local allDone = true
            for _, o in ipairs(opts) do if not o.done then allDone = false end end
            if not allDone then
                if best then
                    if self:GetChoice(prof, s.group) ~= best.option then changed = changed + 1 end
                    self:SetChoice(prof, s.group, best.option)
                else
                    skipped = skipped + 1
                end
            end
        end
    end
    ns.Print((L["%s: switched %d range(s) to the cheapest option.%s"]):format(prof.name, changed,
        skipped > 0 and (L[" %d range(s) still need prices - press Scan Prices at the Auction House."]):format(skipped) or ""))
    self:RefreshUI()
end

---------------------------------------------------------------------------
-- Vendor prices (recorded whenever you open a merchant)
---------------------------------------------------------------------------
function ns:ScanMerchant()
    local n = GetMerchantNumItems and GetMerchantNumItems() or 0
    for i = 1, n do
        local id = GetMerchantItemID and GetMerchantItemID(i)
        local price, qty
        if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
            local info = C_MerchantFrame.GetItemInfo(i)
            if type(info) == "table" then price, qty = info.price, info.stackCount end
        elseif GetMerchantItemInfo then
            local _, _, p, q = GetMerchantItemInfo(i)
            price, qty = p, q
        end
        if id and price and price > 0 then self.db.vendor[id] = price / math.max(1, qty or 1) end
    end
end

function ns:MERCHANT_SHOW() self:ScanMerchant() self:RefreshSoon() end
function ns:MERCHANT_UPDATE() self:ScanMerchant() end

---------------------------------------------------------------------------
-- "Have Mats" and "Profit" lists (built on the same candidates)
---------------------------------------------------------------------------
local AH_CUT = 0.95   -- you keep 95% of the sale price

-- exact amount, no rounding: 1g23s45c / 6s75c / 17c (zero parts left out)
function ns.CompactMoney(c)
    if not c then return "?" end
    c = math.floor(math.abs(c) + 0.5)
    local g, s, cp = math.floor(c / 10000), math.floor((c % 10000) / 100), c % 100
    local out = ""
    if g > 0 then out = out .. g .. "g" end
    if s > 0 then out = out .. s .. "s" end
    if cp > 0 or out == "" then out = out .. cp .. "c" end
    return out
end

function ns.SignedMoney(c)
    if not c then return "?" end
    return (c < 0 and "-" or "+") .. ns.CompactMoney(c)
end

-- Only recipes you know that still give skill
local function KnownCandidates(self, prof)
    local out = {}
    for _, c in ipairs(self:GetCheapest(prof)) do
        if self:IsLearned(prof, c.name) == true then out[#out + 1] = c end
    end
    return out
end

-- Known recipes that give skill-ups and you have every reagent for (bags)
-- Have Mats: by default only recipes that still give skill-ups; with the option
-- "all recipes" (and for professions without a guide) every known recipe you have
-- the mats for, skill-ups first
function ns:GetHaveMatsList(prof)
    local out = {}
    local seen = {}
    for _, c in ipairs(KnownCandidates(self, prof)) do
        c.craftable = self:CraftableCount(prof, c.pseudo, c.live)
        seen[norm(c.name)] = true
        if c.craftable > 0 then out[#out + 1] = c end
    end
    if self:HaveMatsAll() then
        self:GetAllList(prof)   -- builds the candidates for every known recipe
        for _, c in pairs(self.allCands and self.allCands[prof.key] or {}) do
            if not seen[norm(c.name)] and (c.craftable or 0) > 0 then
                c.noSkill = (c.chance or 0) <= 0
                out[#out + 1] = c
            end
        end
    end
    table.sort(out, function(a, b)
        local sa, sb = (a.chance or 0) > 0, (b.chance or 0) > 0
        if sa ~= sb then return sa end                     -- skill-ups first
        if not sa then return a.name < b.name end
        local pa, pb = a.unpriced == 0, b.unpriced == 0
        if pa ~= pb then return pa end                     -- priced first
        if pa and a.perPoint ~= b.perPoint then return a.perPoint < b.perPoint end
        if a.chance ~= b.chance then return a.chance > b.chance end
        return a.name < b.name
    end)
    return out
end

-- Known recipes that give skill-ups, with what the result sells for after the AH cut.
-- Sorted by money back (resale after cut minus cost of mats), highest first.
function ns:GetProfitList(prof)
    local out = {}
    -- every recipe you know (skill-up or not), each counted once
    local list, seen = {}, {}
    for _, c in ipairs(KnownCandidates(self, prof)) do list[#list + 1] = c seen[norm(c.name)] = true end
    self:GetAllList(prof)
    for _, c in pairs(self.allCands and self.allCands[prof.key] or {}) do
        if not c.unlearned and not seen[norm(c.name)] then list[#list + 1] = c seen[norm(c.name)] = true end
    end
    for _, c in ipairs(list) do
        local each = self:OutputValue(prof, c.name)
        c.resaleEach = each and math.floor(each * AH_CUT + 0.5) or nil
        c.resaleCraft = c.resaleEach and c.resaleEach * (c.yield or 1) or nil
        c.profit = (c.resaleCraft and c.unpriced == 0) and (c.resaleCraft - c.cost) or nil
        c.craftable = self:CraftableCount(prof, c.pseudo, c.live)
        -- every recipe you know, mats or not: what's worth making to sell
        if self:IsLearned(prof, c.name) ~= false then out[#out + 1] = c end
    end
    table.sort(out, function(a, b)
        local ka = a.profit and 0 or (a.resaleCraft and 1 or 2)
        local kb = b.profit and 0 or (b.resaleCraft and 1 or 2)
        if ka ~= kb then return ka < kb end
        if a.profit and b.profit and a.profit ~= b.profit then return a.profit > b.profit end
        if a.resaleCraft and b.resaleCraft and a.resaleCraft ~= b.resaleCraft then return a.resaleCraft > b.resaleCraft end
        return a.name < b.name
    end)
    return out
end

---------------------------------------------------------------------------
-- "All": every recipe you know, grouped by the game's categories
---------------------------------------------------------------------------
function ns:GetAllList(prof)
    local skill = self:GetSkill(prof)
    local live = self:LiveRecipes(prof)
    local cats = self.db.cats or {}
    local map, tree, order = {}, {}, {}
    self.allCands = self.allCands or {}
    self.allCands[prof.key] = map

    -- tree: { id, name, order, kids = {}, recipes = {} }
    local root = { kids = {}, recipes = {} }
    local nodes = {}
    local function node(id)
        if nodes[id] then return nodes[id] end
        local c = cats[id]
        local n = { id = id, name = c and c.name or "Other", order = c and c.order or 9999, kids = {}, recipes = {} }
        nodes[id] = n
        local parent = (c and c.parent and cats[c.parent]) and node(c.parent) or root
        parent.kids[#parent.kids + 1] = n
        return n
    end

    for _, r in ipairs(self.char.known[prof.key] or {}) do
        local k = norm(r.name)
        local info = live[k] or { name = r.name, learned = true, relativeDifficulty = r.diff, icon = r.icon }
        local chance, diff = self:SkillChance(skill, nil, info)
        local step = { recipe = r.name, reagents = {}, yield = 1 }
        local cost, unpriced, reagents, yield = self:StepCraftCost(prof, step)
        local c = {
            kind = "cand", key = "a" .. k, name = r.name, cat = "known", all = true, live = info,
            source = cats[r.cat] and cats[r.cat].name or "Other",
            chance = chance or 0, diff = diff, cost = cost or 0, resale = 0, unpriced = unpriced or 1,
            perPoint = (chance and chance > 0) and ((cost or 0) / chance) or 0, reagents = reagents, yield = yield,
            pseudo = { recipe = r.name, makes = r.name, reagents = {}, yield = 1, from = skill, to = skill + 1, crafts = 1, candidate = true },
        }
        c.craftable = self:CraftableCount(prof, c.pseudo, info)
        map[c.key] = c
        local n = r.cat and cats[r.cat] and node(r.cat) or node(0)
        n.recipes[#n.recipes + 1] = c
    end

    -- optionally, recipes you haven't learned yet (see the Learn list)
    if self:OptOn("allUnlearned") then
        for _, c in ipairs(self:UnlearnedRecipes(prof)) do
            if not map[c.key] then
                map[c.key] = c
                local n = c.gameCat and cats[c.gameCat] and node(c.gameCat) or node(-1)
                n.recipes[#n.recipes + 1] = c
            end
        end
        if nodes[-1] then nodes[-1].name, nodes[-1].order = "Not learned yet (leveling guide)", 99999 end
    end

    -- the profession's own top section ("Leatherworking") repeats the header: drop it
    for i = #root.kids, 1, -1 do
        local kid = root.kids[i]
        if norm(kid.name) == norm(prof.name) or (prof.castName and norm(kid.name) == norm(prof.castName)) then
            table.remove(root.kids, i)
            for _, k in ipairs(kid.kids) do root.kids[#root.kids + 1] = k end
            for _, r in ipairs(kid.recipes) do root.recipes[#root.recipes + 1] = r end
        end
    end

    -- within each section: lowest skill first (the skill the recipe is learned at;
    -- recipes with no known skill go last, by name)
    local guideAt = {}
    for _, st in ipairs(prof.steps or {}) do
        local k = norm(st.recipe)
        if not guideAt[k] or st.from < guideAt[k] then guideAt[k] = st.from end
    end
    for _, cd in ipairs(prof.candidates or {}) do
        local k = norm(cd.recipe)
        if cd.learn and (not guideAt[k] or cd.learn < guideAt[k]) then guideAt[k] = cd.learn end
    end
    local function skillOf(c)
        if c.sortSkill == nil then
            local e = self:RecipeDBEntry(prof, c.name)
            c.sortSkill = c.learnAt or self:RecipeLearnAt(prof, c.name) or (e and e[1]) or guideAt[norm(c.name)] or false
        end
        return c.sortSkill or 9999
    end
    local function bySkill(a, b)
        local sa, sb = skillOf(a), skillOf(b)
        if sa ~= sb then return sa < sb end
        return a.name < b.name
    end
    local out = {}
    table.sort(root.recipes, bySkill)
    for _, c in ipairs(root.recipes) do out[#out + 1] = { kind = "cand", c = c, depth = 0 } end
    local function walk(n, depth)
        table.sort(n.kids, function(a, b) if a.order ~= b.order then return a.order < b.order end return a.name < b.name end)
        table.sort(n.recipes, bySkill)
        for _, kid in ipairs(n.kids) do
            local count = 0
            local function cnt(x) count = count + #x.recipes for _, y in ipairs(x.kids) do cnt(y) end end
            cnt(kid)
            if count > 0 then
                local collapsed = not self.searchText and self.char.collapsed[prof.key .. ":" .. tostring(kid.id)]
                out[#out + 1] = { kind = "cat", id = kid.id, name = kid.name, depth = depth, count = count, collapsed = collapsed, profKey = prof.key }
                if not collapsed then
                    table.sort(kid.recipes, bySkill)
                    for _, c in ipairs(kid.recipes) do out[#out + 1] = { kind = "cand", c = c, depth = depth + 1 } end
                    walk(kid, depth + 1)
                end
            end
        end
    end
    walk(root, 0)
    return out
end

function ns:ToggleCategory(profKey, id)
    local k = profKey .. ":" .. tostring(id)
    self.char.collapsed[k] = not self.char.collapsed[k] or nil
    self:RefreshUI()
end

---------------------------------------------------------------------------
-- Recipes you haven't learned yet, with how to get each one
---------------------------------------------------------------------------
-- From the profession window (with the game's own source text), the leveling
-- guide (steps and extra recipes) and CraftSmart's recipe source list. Recipes
-- only the other faction can get are left out.
function ns:UnlearnedRecipes(prof)
    local skill = self:GetSkill(prof)
    local out, seen = {}, {}
    for _, r in ipairs(self.char.known and self.char.known[prof.key] or {}) do seen[norm(r.name)] = true end
    local function add(name, opts)
        local k = norm(name)
        if seen[k] or self:IsLearned(prof, name) == true then return end
        seen[k] = true
        local how = self:HowToLearn(prof, name, opts.gameSrc)
        local e = self:RecipeDBEntry(prof, name)
        if e and not self:RecipeDBForMe(e) then return end
        local t = self.recipeSources and self.recipeSources[prof.key]
        if not self:QuestSourceForMe((t and t[name]) or self:RecipeDBSource(prof, name)) then return end
        if not self:SourceForMe(how, opts.note) then return end
        local c = {
            kind = "cand", key = "u" .. k, name = name, cat = "unlearned", all = true, unlearned = true,
            live = { name = name, learned = false, icon = opts.icon }, howToLearn = how or "Trainer",
            source = how and self:SourceKind(how) or "Trainer", learnAt = self:RecipeLearnAt(prof, name) or (e and e[1]) or opts.learnAt, gameCat = opts.cat,
            rep = e and e.rep, spec = e and e.spec, isNew = e and e.new,
            chance = 0, cost = 0, resale = 0, unpriced = 1, perPoint = 0, reagents = {}, yield = 1, craftable = 0,
            pseudo = { recipe = name, makes = name, reagents = {}, yield = 1, from = skill, to = skill + 1, crafts = 1, candidate = true },
        }
        -- what one craft needs (live data if the profession was opened, else Data\Reagents.lua)
        local reagents, yield = self:GetStepReagents(prof, c.pseudo)
        c.reagents, c.yield = reagents or {}, yield or 1
        out[#out + 1] = c
    end
    -- recipes CraftSmart knows a way to get in Forever (guide, trainer list, recipe data)
    local ours = {}
    for _, st in ipairs(prof.steps) do ours[norm(st.recipe)] = true end
    for _, cd in ipairs(prof.candidates or {}) do ours[norm(cd.recipe)] = true end
    local function inForever(name)
        local t = self.recipeSources and self.recipeSources[prof.key]
        return ours[norm(name)] or (t and t[name]) or self:RecipeDBEntry(prof, name) or self:RecipeLearnAt(prof, name)
    end
    for _, r in ipairs(self.char.unlearned and self.char.unlearned[prof.key] or {}) do
        if self.IsSeasonCategory and self:IsSeasonCategory(r.cat) then
            -- the game's "Season of Discovery" section: those recipes aren't in Forever,
            -- except the ordinary ones it also files there, which get a normal category
            if inForever(r.name) then add(r.name, { icon = r.icon, gameSrc = r.src }) end
        else
            add(r.name, { cat = r.cat, icon = r.icon, gameSrc = r.src })
        end
    end
    for _, st in ipairs(prof.steps) do add(st.recipe, { note = st.note, learnAt = st.from }) end
    for _, cd in ipairs(prof.candidates or {}) do add(cd.recipe, { note = cd.source, learnAt = cd.learn }) end
    for name in pairs(self.recipeSources and self.recipeSources[prof.key] or {}) do add(name, {}) end
    -- every trainer recipe in Forever (Data\RecipeSkill.lua), e.g. Basic Campfire
    for name, at in pairs(self.recipeLearnAt and self.recipeLearnAt[prof.key] or {}) do add(name, { learnAt = at }) end
    -- every drop, vendor and quest recipe in Forever (Data\RecipeDB.lua)
    for name in pairs(self.recipeDB and self.recipeDB[prof.key] or {}) do add(name, {}) end
    return out
end

local LEARN_GROUPS = {
    { key = "Trainer", title = L["Trainer"] },
    { key = "Vendor", title = L["Vendor"] },
    { key = "Quest", title = L["Quest reward"] },
    { key = "Drop", title = L["Drop"] },
    { key = "World Drop", title = L["World drop"] },
    { key = "Other", title = L["Other / not known yet"] },
}

-- The All list: unlearned recipes grouped by type (Cloaks, Leather Boots...) like
-- the Learned list, or by how you get them (option)
function ns:GetLearnList(prof)
    if not self:OptOn("learnBySource") then return self:GetLearnListByCategory(prof) end
    local list = self:UnlearnedRecipes(prof)
    local map = {}
    self.allCands = self.allCands or {}
    self.allCands[prof.key] = self.allCands[prof.key] or {}
    local byGroup = {}
    for _, c in ipairs(list) do
        self.allCands[prof.key][c.key] = c
        local g = c.source
        if g ~= "Trainer" and g ~= "Vendor" and g ~= "Quest" and g ~= "Drop" and g ~= "World Drop" then g = "Other" end
        if c.howToLearn and c.howToLearn:lower():find("not in the game data") then g = "Other" end
        byGroup[g] = byGroup[g] or {}
        table.insert(byGroup[g], c)
    end
    local out = {}
    for i, g in ipairs(LEARN_GROUPS) do
        local items = byGroup[g.key]
        if items and #items > 0 then
            table.sort(items, function(a, b)
                local la, lb = a.learnAt or 999, b.learnAt or 999
                if la ~= lb then return la < lb end
                return a.name < b.name
            end)
            local id = "learn" .. i
            local collapsed = not self.searchText and self.char.collapsed[prof.key .. ":" .. id]
            out[#out + 1] = { kind = "cat", id = id, name = g.title, depth = 0, count = #items, collapsed = collapsed, profKey = prof.key }
            if not collapsed then
                for _, c in ipairs(items) do out[#out + 1] = { kind = "cand", c = c, depth = 1 } end
            end
        end
    end
    return out, list
end

function ns:GetLearnListByCategory(prof)
    local list = self:UnlearnedRecipes(prof)
    self.allCands = self.allCands or {}
    self.allCands[prof.key] = self.allCands[prof.key] or {}
    local groups, order = {}, {}
    for _, c in ipairs(list) do
        self.allCands[prof.key][c.key] = c
        local name, sort = self:RecipeCategory(prof, c.name, c.gameCat)
        c.typeName = name
        local g = groups[name]
        if not g then
            g = { name = name, sort = sort, items = {} }
            groups[name] = g
            order[#order + 1] = g
        end
        table.insert(g.items, c)
    end
    table.sort(order, function(a, b)
        if a.sort ~= b.sort then return a.sort < b.sort end
        return a.name < b.name
    end)
    local out = {}
    for _, g in ipairs(order) do
        table.sort(g.items, function(a, b)
            local la, lb = a.learnAt or 999, b.learnAt or 999
            if la ~= lb then return la < lb end
            return a.name < b.name
        end)
        local id = "type:" .. g.name
        local collapsed = not self.searchText and self.char.collapsed[prof.key .. ":" .. id]
        out[#out + 1] = { kind = "cat", id = id, name = g.name, depth = 0, count = #g.items, collapsed = collapsed, profKey = prof.key }
        if not collapsed then
            for _, c in ipairs(g.items) do out[#out + 1] = { kind = "cand", c = c, depth = 1 } end
        end
    end
    return out, list
end

-- Have Mats lists every recipe you have mats for (option), always for professions without a guide
function ns:HaveMatsAll()
    local prof = self:GetSelectedProf()
    if prof and prof.noGuide then return true end
    return self.db and self.db.display and self.db.display.matsAll == true
end
