local _, ns = ...
local L = ns.L
-- Recipe categories for recipes you haven't learned yet (the All tab).
-- The game only tells us the category of recipes you know, so for the rest we
-- learn from those: each word of a known recipe's name votes for its category
-- ("Bracers" -> "Leather Bracers"), and a recipe you don't know goes to the
-- category its words vote for most. With nothing to learn from (or no votes) a
-- keyword list gives a plain category such as "Boots" or "Potions".

local SLOT_WORDS = {
    { "Cloaks", { "cloak", "cape" } },
    { "Bags", { "bag", "pouch", "satchel", "pack", "quiver", "knapsack" } },
    { "Shirts", { "shirt" } },
    { "Boots", { "boots", "shoes", "slippers", "sandals", "treads", "greaves", "sabatons", "stompers", "footpads", "footwraps", "hoofwarmers", "treaders", "spurs" } },
    { "Gloves", { "gloves", "gauntlets", "gauntlet", "handwraps", "handguards", "grips", "mitts", "clenchers", "fists", "knuckles" } },
    { "Belts", { "belt", "girdle", "cord", "sash", "waistguard", "waistcord", "strap", "support", "waistband" } },
    { "Bracers", { "bracers", "bracer", "cuffs", "wristguards", "wrists", "armguards", "wristlinks", "bindings" } },
    { "Helms", { "helm", "hood", "mask", "circlet", "crown", "cowl", "hat", "headband", "coif", "cover", "turban", "goggles", "helmet", "monocle" } },
    { "Shoulders", { "shoulders", "pauldrons", "mantle", "spaulders", "epaulets", "shoulderpads", "drapes", "shoulderguards", "amice" } },
    { "Legs", { "pants", "leggings", "legguards", "legplates", "kilt", "trousers", "britches", "pantaloons" } },
    { "Chest", { "vest", "robe", "tunic", "armor", "breastplate", "harness", "jerkin", "chestguard", "chainmail", "gown", "dress", "hauberk", "cuirass", "vestments", "chestpiece", "raiment", "mail", "suit" } },
    { "Armor Kits", { "kit" } },
    { "Shields", { "shield", "disk" } },
    { "Wands", { "wand" } },
    { "Weapons", { "axe", "sword", "blade", "hammer", "mace", "dagger", "shiv", "claymore", "greatsword", "battleaxe", "warhammer", "maul", "poleaxe", "glaive", "spear", "claws", "rapier", "pulverizer", "sunderer", "reaver", "destroyer", "handaxe", "shortsword", "stiletto", "dirk", "poniard", "morningstar", "greatmace", "cestus", "edge", "champion", "reaper", "annihilator", "persuader", "sageblade", "serenity", "corruption", "heartseeker", "frostguard", "nightfall", "blackguard", "blackfury", "amnesty", "dory", "stormhammer", "rifle", "gun", "boomstick", "blunderbuss", "shotgun", "staff", "orb" } },
    { "Ammunition", { "shot", "shells", "slugs", "arrow", "bullets" } },
    { "Scopes", { "scope", "accurascope", "lens" } },
    { "Potions", { "potion", "draught" } },
    { "Elixirs", { "elixir" } },
    { "Flasks", { "flask" } },
    { "Transmutes", { "transmute" } },
    { "Oils", { "oil" } },
    { "Bandages", { "bandage" } },
    { "Explosives", { "bomb", "dynamite", "grenade", "charge", "powder", "mortar", "sheep" } },
    { "Fireworks", { "firework", "rocket", "launcher" } },
    { "Rods", { "rod" } },
    { "Stones", { "stone", "weightstone" } },
    { "Parts", { "tube", "casing", "bolts", "contact", "framework", "gizmo", "widget", "trigger", "fuse", "cylinder", "strut", "gyrochronatom", "adjustor", "plates" } },
}
local SLOT_OF = {}
for i, s in ipairs(SLOT_WORDS) do
    for _, w in ipairs(s[2]) do SLOT_OF[w] = { name = s[1], order = 100000 + i } end
end

local function words(name)
    local out = {}
    for w in name:lower():gmatch("[%a']+") do
        if w ~= "of" and w ~= "the" and w ~= "and" then out[#out + 1] = w end
    end
    return out
end

-- the word that names what the recipe is: "Bracer" in "Enchant Bracer - Minor Stamina",
-- otherwise the last word ("Boots" in "Wicked Leather Boots")
local function keyWord(name)
    local slot = name:match("^Enchant ([%w%s']-) %-")
    if slot then return (slot:lower():match("([%a']+)$")) end
    local ws = words(name:gsub("%b()", ""))
    return ws[#ws]
end

-- the keyword group of a recipe ("Boots" for "Blue Suede Shoes"), scanning from the last word
local function slotOf(name)
    if name:find("^Enchant ") then return nil end
    local ws = words(name:gsub("%b()", ""))
    for i = #ws, 1, -1 do
        if SLOT_OF[ws[i]] then return SLOT_OF[ws[i]] end
    end
end

local function leafOf(cats, id)
    return id and cats[id] and id or nil
end

-- The game's recipe list has a "Season of Discovery" section of recipes that
-- can't be learned in WoW: Forever. True for that category or one inside it.
function ns:IsSeasonCategory(id)
    local cats = self.db and self.db.cats or {}
    local depth = 0
    while id and cats[id] and depth < 5 do
        local n = cats[id].name
        if type(n) == "string" and n:lower():find("season of discovery", 1, true) then return true end
        id = cats[id].parent
        depth = depth + 1
    end
    return false
end

-- word -> { [categoryID] = count }, from the recipes you know (rebuilt when that list changes)
local cache = {}
local function wordIndex(self, prof)
    local known = self.char.known and self.char.known[prof.key] or {}
    local c = cache[prof.key]
    if c and c.n == #known then return c.idx, c.groups, c.catSlot end
    local cats = self.db.cats or {}
    local idx, groups = {}, {}
    for _, r in ipairs(known) do
        local id = leafOf(cats, r.cat)
        if id and self:IsSeasonCategory(id) then id = nil end
        if id then
            local key = keyWord(r.name)
            for _, w in ipairs(words(r.name)) do
                idx[w] = idx[w] or { total = 0 }
                local weight = (w == key) and 3 or 1
                idx[w][id] = (idx[w][id] or 0) + weight
                idx[w].total = idx[w].total + weight
            end
            -- which categories hold Boots, Bracers, Potions... (by keyword group)
            local slot = slotOf(r.name)
            if slot then
                groups[slot.name] = groups[slot.name] or {}
                groups[slot.name][id] = (groups[slot.name][id] or 0) + 1
            end
        end
    end
    -- the kind of item each category mostly holds (Helms, Chest...)
    local catSlot, best = {}, {}
    for slot, ids in pairs(groups) do
        for id, n in pairs(ids) do
            if n > (best[id] or 0) then best[id], catSlot[id] = n, slot end
        end
    end
    cache[prof.key] = { n = #known, idx = idx, groups = groups, catSlot = catSlot }
    return idx, groups, catSlot
end

local ARMOR = { Boots = 1, Gloves = 1, Belts = 1, Bracers = 1, Helms = 1, Shoulders = 1, Legs = 1, Chest = 1 }
local MAIL_WORDS = { scale = 1, scales = 1, chain = 1, mail = 1, scorpid = 1, dragonscale = 1, turtle = 1, chitin = 1, ringmail = 1 }
local PLATE_WORDS = { plate = 1, plated = 1, platemail = 1 }
local function ArmorMaterial(prof, name, slotName)
    if not ARMOR[slotName] then return nil end
    for _, w in ipairs(words(name)) do
        if PLATE_WORDS[w] then return "Plate" end
        if MAIL_WORDS[w] then return "Mail" end
    end
    local key = prof and prof.key
    if key == "Leatherworking" then return "Leather" end
    if key == "Tailoring" then return "Cloth" end
    if key == "Blacksmithing" then return "Mail" end
    return nil
end

-- the kind of item a section name holds: "Leather Helmets" -> Helms
local function slotOfSection(catName)
    if type(catName) ~= "string" then return nil end
    local ws = words(catName)
    for i = #ws, 1, -1 do
        local w = ws[i]
        local hit = SLOT_OF[w] or SLOT_OF[(w:gsub("es$", ""))] or SLOT_OF[(w:gsub("s$", ""))]
        if hit then return hit end
    end
end

local function materialOfSection(catName)
    local n = type(catName) == "string" and catName:lower() or ""
    if n:find("leather") then return "Leather" end
    if n:find("mail") then return "Mail" end
    if n:find("plate") then return "Plate" end
    if n:find("cloth") then return "Cloth" end
end

-- an existing section of this profession (known or not-yet-learned recipes) whose
-- name says it holds this kind of item, preferring one of the same material
local function sectionByName(self, prof, slotName, material)
    local cats = self.db.cats or {}
    local seen, best, bestScore = {}, nil, 0
    for _, list in ipairs({ self.char.known and self.char.known[prof.key] or {}, self.char.unlearned and self.char.unlearned[prof.key] or {} }) do
        for _, r in ipairs(list) do
            local id = r.cat
            if id and cats[id] and not seen[id] and not self:IsSeasonCategory(id) then
                seen[id] = true
                local sl = slotOfSection(cats[id].name)
                if sl and sl.name == slotName then
                    local m = materialOfSection(cats[id].name)
                    local score = (m == nil and 1) or (m == material and 2) or 0
                    if score > bestScore then best, bestScore = id, score end
                end
            end
        end
    end
    return best
end

-- name and sort order of the category a recipe belongs to
function ns:RecipeCategory(prof, name, gameCat)
    local cats = self.db.cats or {}
    if gameCat and self:IsSeasonCategory(gameCat) then gameCat = nil end
    if gameCat and cats[gameCat] then return cats[gameCat].name, cats[gameCat].order or 0 end
    local idx, groups, catSlot = wordIndex(self, prof)
    local key = keyWord(name)
    local slot = slotOf(name)
    -- only categories that already hold this kind of recipe may win ("Shoes" -> a Boots section)
    local allowed = slot and groups[slot.name]
    -- no known recipe of this kind: use a section the game already has for it ("Leather Helmets")
    if slot and not allowed then
        local id = sectionByName(self, prof, slot.name, ArmorMaterial(prof, name, slot.name))
        if id then return cats[id].name, cats[id].order or 0 end
    end
    local score = {}
    for _, w in ipairs(words(name)) do
        local e = idx[w]
        if e and e.total > 0 then
            local weight = (w == key) and 3 or 1
            for id, n in pairs(e) do
                -- with no known recipe of this kind, shared words ("Big Voodoo") must not pull a
                -- Mask into a category that holds another kind of item (a Robe's Chest section)
                local other = slot and not allowed and catSlot[id] and catSlot[id] ~= slot.name
                if id ~= "total" and (not allowed or allowed[id]) and not other then score[id] = (score[id] or 0) + weight * n / e.total end
            end
        end
    end
    if allowed then
        for id, n in pairs(allowed) do score[id] = (score[id] or 0) + 0.01 * n end
    end
    local best, bestScore = nil, 0
    for id, sc in pairs(score) do
        if sc > bestScore then best, bestScore = id, sc end
    end
    if best and (allowed or bestScore >= 1) then return cats[best].name, cats[best].order or 0 end
    local enchant = name:match("^Enchant ([%w%s']-) %-")
    if enchant then return (L["Enchant %s"]):format(enchant), 99000 end
    if slot then
        -- match the profession's own naming when it splits armor by material
        -- ("Leather Helms" next to your "Leather Boots" and "Leather Bracers")
        local material = ArmorMaterial(prof, name, slot.name)
        if material then
            for _, c in pairs(cats) do
                if type(c.name) == "string" and c.name:find("^" .. material .. " ") then
                    return L[material .. " " .. slot.name], slot.order
                end
            end
        end
        return L[slot.name], slot.order
    end
    return L["Other"], 999999
end
