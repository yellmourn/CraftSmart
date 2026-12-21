-- CraftSmart: profession leveling planner for WoW: Forever
-- Route data adapted from https://www.wow-professions.com/forever.
local ADDON, ns = ...
local L = ns.L
_G.CraftSmart = ns

ns.version = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "1.60.1t"
ns.professions, ns.order, ns.bySkillLine, ns.byName, ns.VENDOR, ns.VENDOR_ID = {}, {}, {}, {}, {}, {}
ns.live = {}          -- [profKey][normName] = recipeInfo snapshot from the open profession window
ns.loading = {}
ns.TIER_CAPS = { 75, 150, 225, 300 }
ns.DIFF_COLORS = {
    [0] = { 1.00, 0.50, 0.25 }, -- optimal / orange
    [1] = { 1.00, 1.00, 0.00 }, -- medium / yellow
    [2] = { 0.25, 0.75, 0.25 }, -- easy / green
    [3] = { 0.55, 0.55, 0.55 }, -- trivial / grey
}
ns.DIFF_NAMES = {
    [0] = "Orange - guaranteed skill-up",
    [1] = "Yellow - usually a skill-up",
    [2] = "Green - occasional skill-up",
    [3] = "Grey - no more skill-ups",
}

BINDING_HEADER_CRAFTSMART = "CraftSmart"
_G["BINDING_NAME_CLICK CraftSmartQueueStart:LeftButton"] = "Start / resume / continue the craft queue"

local function Print(...) print("|cffd4a017CraftSmart|r:", ...) end
ns.Print = Print

local function norm(s)
    if not s then return "" end
    return (s:lower():gsub("[^%w]", ""))
end
ns.norm = norm

---------------------------------------------------------------------------
-- Profession registration (called by Data\*.lua)
---------------------------------------------------------------------------
function ns:RegisterProfession(p)
    for i, s in ipairs(p.steps) do
        s.from, s.to, s.recipe, s.crafts = s[1], s[2], s[3], s[4]
        s.reagents = {}
        for _, r in ipairs(s[5] or {}) do
            s.reagents[#s.reagents + 1] = { name = r[1], qty = r[2], vendor = r.v and true or false }
            if r.v then ns.VENDOR[r[1]] = true if ns.itemIDs and ns.itemIDs[r[1]] then ns.VENDOR_ID[ns.itemIDs[r[1]]] = true end end
        end
        s.makes = s.makes or s.recipe
        s.yield = s.yield or 1
        if s.group and not s.option then s.option = s.recipe end
        s.index = i
    end
    for _, c in ipairs(p.candidates or {}) do
        c.recipe, c.learn, c.yellow, c.grey = c[1], c[2], c[3], c[4]
        local list = {}
        for _, r in ipairs(c[5] or {}) do
            list[#list + 1] = { name = r[1], qty = r[2], vendor = r.v and true or false }
            if r.v then ns.VENDOR[r[1]] = true end
        end
        c.reagents, c.makes, c.yield = list, c.makes or c.recipe, c.yield or 1
    end
    -- crafted reagents that aren't route steps (e.g. Bolt of Runecloth)
    for _, m in ipairs(p.makers or {}) do
        local list = {}
        for _, r in ipairs(m.reagents or {}) do
            list[#list + 1] = { name = r[1] or r.name, qty = r[2] or r.qty, vendor = r.v and true or false }
        end
        m.reagents, m.makes, m.yield, m.crafts, m.from, m.to = list, m.makes or m.recipe, m.yield or 1, 0, 0, 0
    end
    p.makers = p.makers or {}
    table.sort(p.trainers or {}, function(a, b) return a.at < b.at end)
    p.trainers = p.trainers or {}
    p.name = p.name or p.key
    self.professions[p.key] = p
    self.order[#self.order + 1] = p.key
    if p.skillLine then self.bySkillLine[p.skillLine] = p end
    self.byName[norm(p.name)] = p
    if p.craftSpell then self.byName[norm(p.craftSpell)] = p end   -- "Tanning" is Skinning's window
end

---------------------------------------------------------------------------
-- Saved variables
---------------------------------------------------------------------------
local function defaults(t, d)
    for k, v in pairs(d) do
        if t[k] == nil then
            if type(v) == "table" then t[k] = {} defaults(t[k], v) else t[k] = v end
        end
    end
    return t
end

function ns:InitDB()
    CraftSmartDB = CraftSmartDB or {}
    CraftSmartCharDB = CraftSmartCharDB or {}
    self.db = defaults(CraftSmartDB, { items = {}, prices = {}, recipes = {}, schem = {}, vendor = {} })
    if CraftSmartCharDB.docked == false and not CraftSmartCharDB.layout then CraftSmartCharDB.layout = "window" end
    CraftSmartCharDB.docked = nil
    -- 1.3: Forever's Professions window hides the bottom tab bar, so default to the side tab
    if not CraftSmartCharDB.layoutV2 then
        if CraftSmartCharDB.layout == "tab" or CraftSmartCharDB.layout == nil then CraftSmartCharDB.layout = "side" end
        CraftSmartCharDB.layoutV2 = true
    end
    if CraftSmartCharDB.showWowUI then CraftSmartCharDB.uiMode = "wow" CraftSmartCharDB.showWowUI = nil end
    if CraftSmartCharDB.leftMode == "cheap" then CraftSmartCharDB.leftMode = "mats" end
    -- 1.3.2: dragging the docked panel used to switch to window mode by accident; reset once
    if not CraftSmartCharDB.layoutV3 then
        CraftSmartCharDB.layout = "side"
        CraftSmartCharDB.sideOpen = true
        CraftSmartCharDB.layoutV3 = true
    end
    self.char = defaults(CraftSmartCharDB, {
        choices = {}, optional = {}, skills = {}, sel = {}, excluded = {},
        learned = {}, known = {}, collapsed = {}, queue = {}, rightView = "shop", myList = {}, shopTarget = {},
        selected = nil, shopMode = "tier", ahProf = "ALL", leftMode = "route", subtractResale = false,
        craftIntermediates = true, autoShow = true, layout = "side", sideOpen = true, showShop = true,
        ahPanel = true, tooltip = true, marks = true,
    })
    self.db.trace = nil   -- development tracing is off in releases
    -- a test build could save another profession's recipes under Herbalism / Skinning /
    -- Fishing: forget those once (they are re-read when each one is opened)
    if not self.char.gatherFix1 then
        for _, k in ipairs({ "Herbalism", "Skinning", "Fishing" }) do
            if self.char.known then self.char.known[k] = nil end
            if self.char.learned then self.char.learned[k] = nil end
            if self.db.recipes then self.db.recipes[k] = nil end
            if self.db.schem then self.db.schem[k] = nil end
        end
        self.db.profIDs = nil
        self.char.castSpell = nil
        self.char.gatherFix1 = true
    end
end

---------------------------------------------------------------------------
-- Skills
---------------------------------------------------------------------------
function ns:GetSkill(prof)
    local s = prof and self.char.skills[prof.key]
    if s then return s.level or 0, s.max or 0, true end
    return 0, 0, false
end

function ns:SetSkill(prof, level, max)
    if not prof or not level then return end
    self.char.skills[prof.key] = { level = level, max = max or 0 }
end

function ns:ProfessionFromInfo(info)
    if type(info) ~= "table" then return end
    for _, id in ipairs({ info.professionID or 0, info.parentProfessionID or 0 }) do
        if self.bySkillLine[id] then return self.bySkillLine[id] end
    end
    for _, n in ipairs({ info.professionName or "", info.parentProfessionName or "" }) do
        if self.byName[norm(n)] then return self.byName[norm(n)] end
    end
    -- a crafting window CraftSmart learned belongs to a profession (Tanning -> Skinning)
    local learned = self.db and self.db.profIDs
    local p = learned and (learned[info.professionID or 0] or learned[norm(info.professionName)])
    return p and self.professions[p]
end

function ns:UpdateSkillsFromSpellbook()
    if not GetProfessions or not GetProfessionInfo then return end
    local a, b, c, d, e, f, g = GetProfessions()
    local found = {}
    for _, index in pairs({ a, b, c, d, e, f, g }) do
        local name, icon, lvl, max, numAbilities, spellOffset, skillLine = GetProfessionInfo(index)
        local prof = self.bySkillLine[skillLine or 0] or self.byName[norm(name)]
        if prof then
            found[prof.key] = true
            self:SetSkill(prof, lvl or 0, max or 0)
            self.profSpell = self.profSpell or {}
            self.profSpell[prof.key] = name   -- localized; "/cast <name>" opens its crafting page
            self.profIcon = self.profIcon or {}
            self.profIcon[prof.key] = icon     -- to find its tab on the game's Professions window
            -- where its abilities sit in the spellbook (slots offset+1 .. offset+num)
            self.profBook = self.profBook or {}
            self.profBook[prof.key] = { name = name, offset = spellOffset, num = numAbilities }
            -- gathering professions open their crafting window with a separate ability
            -- (Skinning: Tanning, Fishing: Bait and Tackle...): find it in the spellbook
            if prof.noGuide then
                -- never "/cast Skinning" / "/cast Fishing": that starts gathering
                self.profSpell[prof.key] = self:FindCraftAbility(name, numAbilities, spellOffset) or prof.craftSpell
            end
        end
    end
    -- forget professions that were unlearned
    if a or b or c or d or e or f or g then
        for key in pairs(self.char.skills) do
            if not found[key] then self.char.skills[key] = nil end
        end
    end
end

-- The crafting ability among a gathering profession's spellbook abilities: not the
-- profession itself, not passive, not a "Find ..." tracking spell
function ns:FindCraftAbility(profName, num, offset)
    local learned = self.char.castSpell and self.char.castSpell[norm(profName)]
    if learned then return learned end
    if not (num and offset and C_SpellBook and C_SpellBook.GetSpellBookItemName) then return nil end
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or "spell"
    for i = 1, num do
        local slot = offset + i
        local ok, spellName = pcall(C_SpellBook.GetSpellBookItemName, slot, bank)
        local okP, passive = pcall(function() return C_SpellBook.IsSpellBookItemPassive and C_SpellBook.IsSpellBookItemPassive(slot, bank) end)
        if ok and type(spellName) == "string" and spellName ~= profName and not (okP and passive)
            and not spellName:find("^Find ") and spellName ~= "Fishing" and spellName ~= "Skinning" and spellName ~= "Herbalism" then
            return spellName
        end
    end
end

function ns:NextCap(skill)
    for _, cap in ipairs(self.TIER_CAPS) do
        if skill < cap then return cap end
    end
    return 300
end

---------------------------------------------------------------------------
-- Route logic
---------------------------------------------------------------------------
-- true / false when known (from the profession window, remembered per character), nil if never seen
function ns:IsLearned(prof, recipeName)
    local k = norm(recipeName)
    local live = self.live[prof.key]
    if live and live[k] then return live[k].learned and true or false end
    local saved = self.char.learned[prof.key]
    if saved and saved[k] ~= nil then return saved[k] end
end

function ns:OptionLearned(prof, group, option)
    local any = false
    for _, s in ipairs(prof.steps) do
        if s.group == group and s.option == option then
            any = true
            if self:IsLearned(prof, s.recipe) ~= true then return false end
        end
    end
    return any
end

-- The chosen option for a range. A recipe you already know wins over an
-- unlearned one, so learned alternatives (e.g. Charred Wolf Meat) become the route.
function ns:GetChoice(prof, group)
    local c = self.char.choices[prof.key]
    local chosen = c and c[group]
    local first, learned, valid
    for _, s in ipairs(prof.steps) do
        if s.group == group then
            first = first or s.option
            if s.option == chosen then valid = true end
            if not learned and self:OptionLearned(prof, group, s.option) then learned = s.option end
        end
    end
    -- a saved choice the guide no longer has (the route changed): use the default
    if not valid then chosen = nil end
    chosen = chosen or first
    if learned and not self:OptionLearned(prof, group, chosen) then return learned end
    return chosen
end

function ns:SetChoice(prof, group, option)
    self.char.choices[prof.key] = self.char.choices[prof.key] or {}
    self.char.choices[prof.key][group] = option
end

function ns:IsOptionalOn(prof, s)
    local o = self.char.optional[prof.key]
    return o and o[s.index] or false
end

function ns:SetOptional(prof, s, on)
    self.char.optional[prof.key] = self.char.optional[prof.key] or {}
    self.char.optional[prof.key][s.index] = on or nil
end

function ns:IsActive(prof, s)
    if s.optional and not self:IsOptionalOn(prof, s) then return false end
    if not s.group then return true end
    return self:GetChoice(prof, s.group) == s.option
end

function ns:RemainingCrafts(s, skill)
    if s.fixed then return s.crafts end   -- queued amounts don't depend on skill
    if skill >= s.to then return 0 end
    if skill <= s.from or s.to <= s.from then return s.crafts end
    return math.ceil(s.crafts * (s.to - skill) / (s.to - s.from))
end

function ns:CurrentStep(prof)
    local skill = self:GetSkill(prof)
    for _, s in ipairs(prof.steps) do
        if self:IsActive(prof, s) and skill < s.to then return s end
    end
end

function ns:GetSelectedProf()
    local p = self.char.selected and self.professions[self.char.selected]
    if p and (self.char.skills[p.key] or not next(self.char.skills) or self:OptOn("allProfs")) then return p end
    for _, key in ipairs(self.order) do
        if self.char.skills[key] then return self.professions[key] end
    end
    return p or self.professions[self.order[1]]
end

function ns:LearnedProfessions()
    local out = {}
    for _, key in ipairs(self.order) do
        if self.char.skills[key] then out[#out + 1] = self.professions[key] end
    end
    return out
end

---------------------------------------------------------------------------
-- Items
---------------------------------------------------------------------------
function ns:ResolveItemID(name)
    if not name then return end
    if self.itemIDs and self.itemIDs[name] then return self.itemIDs[name] end
    local id = self.db.items[name]
    if id then return id end
    if C_Item and C_Item.GetItemInfoInstant then
        local ok, iid = pcall(C_Item.GetItemInfoInstant, name)
        if ok and iid then self.db.items[name] = iid return iid end
    end
end

function ns:ItemName(id)
    if not id then return end
    local n = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    if n then self.db.items[n] = self.db.items[n] or id else self:LoadItem(id) end
    return n
end

function ns:LoadItem(id)
    if not id or self.loading[id] or not (Item and Item.CreateFromItemID) then return end
    self.loading[id] = true
    local item = Item:CreateFromItemID(id)
    item:ContinueOnItemLoad(function()
        self.loading[id] = nil
        local n = item:GetItemName()
        if n then self.db.items[n] = self.db.items[n] or id end
        self:RefreshSoon()
    end)
end

-- Names in the game's language. CraftSmart's data uses English names; these
-- turn them into what the game shows (recipe spell name, item name) via their IDs.
local englishLocale = (GetLocale and (GetLocale() == "enUS" or GetLocale() == "enGB")) or not GetLocale
-- recipeIDs has one table per profession, so the same name can mean a different
-- spell in two professions (Radiant Gloves). prof: profession table or key; without
-- one, the profession shown in the window is tried first, then every other one.
local recipeOrder = { "Alchemy", "Blacksmithing", "Enchanting", "Engineering", "Leatherworking", "Tailoring",
    "Cooking", "FirstAid", "Mining", "Herbalism", "Skinning", "Fishing" }
function ns:RecipeSpellID(name, prof)
    local ids = self.recipeIDs
    if not name or not ids then return nil end
    local k = norm(name)
    local pk = type(prof) == "table" and prof.key or prof
    if not pk and self.char and self.char.skills and self.professions and self.order then
        local p = self:GetSelectedProf()
        pk = p and p.key
    end
    local id = pk and ids[pk] and ids[pk][k]
    if id then return id end
    for _, key in ipairs(recipeOrder) do
        id = ids[key] and ids[key][k]
        if id then return id end
    end
end

-- spell ID -> normalized English name (for recognising the game's recipes)
function ns:RecipeKeyForID(id)
    if not self.recipeByID then
        self.recipeByID = {}
        for _, t in pairs(self.recipeIDs or {}) do
            for k, sid in pairs(t) do self.recipeByID[sid] = k end
        end
    end
    return id and self.recipeByID[id]
end

-- normalized key -> the English name CraftSmart's data uses
function ns:EnglishRecipeName(k)
    if not self.englishNames then
        local t = {}
        local function add(n) if type(n) == "string" then t[norm(n)] = t[norm(n)] or n end end
        for key, p in pairs(self.professions) do
            for _, st in ipairs(p.steps) do add(st.recipe) end
            for _, c in ipairs(p.candidates or {}) do add(c.recipe) end
            for _, m in ipairs(p.makers or {}) do add(m.recipe) end
            for n in pairs(self.recipeDB and self.recipeDB[key] or {}) do add(n) end
            for n in pairs(self.recipeSources and self.recipeSources[key] or {}) do add(n) end
            for n in pairs(self.recipeLearnAt and self.recipeLearnAt[key] or {}) do add(n) end
        end
        self.englishNames = t
    end
    return self.englishNames[k] or k
end

local spellNameCache = {}
function ns:RN(name, prof)
    if not name or englishLocale then return name end
    local id = self:RecipeSpellID(name, prof)
    local c = spellNameCache[id or name]
    if c then return c end
    if not id and self.itemIDs and self.itemIDs[name] then return self:IN(name) end -- books (Expert Cookbook)
    local loc
    if id then
        if C_Spell and C_Spell.GetSpellName then
            local ok, n = pcall(C_Spell.GetSpellName, id)
            if ok and type(n) == "string" and n ~= "" then loc = n end
        end
        if not loc and GetSpellInfo then
            local ok, n = pcall(GetSpellInfo, id)
            if ok and type(n) == "string" and n ~= "" then loc = n end
        end
    end
    if loc then spellNameCache[id or name] = loc end
    return loc or name
end

-- profession name in the game's language
function ns:PN(prof)
    return prof and ns.L[prof.name] or ""
end

function ns:IN(name, id)
    if englishLocale then return name end
    id = id or (name and self.itemIDs and self.itemIDs[name])
    if id then
        local n = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
        if n then return n end
        self:LoadItem(id)
    end
    return name
end

function ns:ItemKey(name, id)
    id = id or self:ResolveItemID(name)
    if id then return "i" .. id end
    return "n" .. norm(name)
end

-- How many of an item you have: bags, bank and mailbox (Auction House purchases
-- wait in the mailbox). The bank and mailbox are remembered from your last visit,
-- so they count even when you are away from them.
local function rawCount(key, includeBank)
    if C_Item and C_Item.GetItemCount then
        local ok, n = pcall(C_Item.GetItemCount, key, includeBank, false, includeBank)
        if ok and type(n) == "number" then return n end
    end
    if GetItemCount then
        local ok, n = pcall(GetItemCount, key, includeBank)
        if ok and type(n) == "number" then return n end
    end
    return 0
end

local function snapCount(snap, id, name)
    if not snap then return 0 end
    return (id and snap.ids and snap.ids[id]) or (name and snap.names and snap.names[norm(name)]) or 0
end

-- bags, bank, mail (and the total) for one item
function ns:ItemCounts(id, name)
    id = id or self:ResolveItemID(name)
    local key = id or name
    if not key then return 0, 0, 0, 0 end
    local bags = rawCount(key, false)
    local bank
    if self.bankOpen then
        bank = math.max(0, rawCount(key, true) - bags)
    else
        bank = snapCount(self.char and self.char.bank, id, name)
    end
    local mail = 0
    if self:Opt("countMail") then mail = snapCount(self.char and self.char.mail, id, name) end
    return bags + bank + mail, bags, bank, mail
end

function ns:CountItem(id, name)
    return (self:ItemCounts(id, name))
end

-- every container that belongs to the bank (character bank, bank bags, tabs, reagent bank)
local function bankContainers()
    local list, seen = {}, {}
    local function add(i) if i and not seen[i] then seen[i] = true list[#list + 1] = i end end
    add(BANK_CONTAINER or -1)
    if REAGENTBANK_CONTAINER then add(REAGENTBANK_CONTAINER) end
    if Enum and Enum.BagIndex then
        for k, v in pairs(Enum.BagIndex) do
            if type(v) == "number" and type(k) == "string" and (k:find("Bank") or k:find("Reagentbank")) and not k:find("Account") then add(v) end
        end
    end
    local first = (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) + 1
    for i = first, first + (NUM_BANKBAGSLOTS or 7) - 1 do add(i) end
    return list
end

-- remember what is in your bank (called while the bank is open)
function ns:ScanBank()
    if not (C_Container and C_Container.GetContainerNumSlots) then return end
    local snap = { ids = {}, names = {}, t = time and time() or 0 }
    for _, bag in ipairs(bankContainers()) do
        local ok, n = pcall(C_Container.GetContainerNumSlots, bag)
        for slot = 1, (ok and n) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemID then
                local c = info.stackCount or 1
                snap.ids[info.itemID] = (snap.ids[info.itemID] or 0) + c
                local name = info.itemName or (C_Item.GetItemNameByID and C_Item.GetItemNameByID(info.itemID))
                if name then
                    snap.names[norm(name)] = (snap.names[norm(name)] or 0) + c
                    if not self.db.items[name] then self.db.items[name] = info.itemID end
                end
            end
        end
    end
    self.char.bank = snap
end

-- remember the items attached to your mail (Auction House purchases arrive here)
function ns:ScanMail()
    if not (GetInboxNumItems and GetInboxItem) then return end
    local snap = { ids = {}, names = {}, t = time and time() or 0 }
    local n = GetInboxNumItems() or 0
    for i = 1, n do
        for j = 1, (ATTACHMENTS_MAX_RECEIVE or 16) do
            local name, itemID, _, count = GetInboxItem(i, j)
            if name and (count or 0) > 0 then
                if itemID then snap.ids[itemID] = (snap.ids[itemID] or 0) + count end
                snap.names[norm(name)] = (snap.names[norm(name)] or 0) + count
                if itemID and not self.db.items[name] then self.db.items[name] = itemID end
            end
        end
    end
    self.char.mail = snap
end

function ns:BANKFRAME_OPENED() self.bankOpen = true self:ScanBank() self:RefreshSoon() end
function ns:BANKFRAME_CLOSED() if self.bankOpen then self:ScanBank() end self.bankOpen = false self:RefreshSoon() end
function ns:PLAYERBANKSLOTS_CHANGED() if self.bankOpen then self:ScanBank() self:RefreshSoon() end end
function ns:MAIL_INBOX_UPDATE() self:ScanMail() self:RefreshSoon() end

function ns:ScanBags()
    if not (C_Container and C_Container.GetContainerNumSlots) then return end
    local last = NUM_TOTAL_EQUIPPED_BAG_SLOTS or (NUM_BAG_SLOTS and NUM_BAG_SLOTS + 1) or 5
    for bag = 0, last do
        local n = C_Container.GetContainerNumSlots(bag) or 0
        for slot = 1, n do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemID then
                local name = C_Item.GetItemNameByID(info.itemID)
                if name and not self.db.items[name] then self.db.items[name] = info.itemID end
            end
        end
    end
end

---------------------------------------------------------------------------
-- Live data from the Professions window
---------------------------------------------------------------------------
function ns:GetRecipeID(prof, s)
    local map = self.db.recipes[prof.key]
    return map and map[norm(s.recipe)]
end

-- Recipe info for a profession: live from its open window, or else what was saved
-- the last time it was open (so Have Mats / All / Profit work right after a
-- reload, before the profession has been opened this session)
function ns:LiveRecipes(prof)
    local live = self.live[prof.key]
    if live and next(live) then return live end
    local known = self.char.known and self.char.known[prof.key]
    if not known or #known == 0 then return {} end
    self.liveCache = self.liveCache or {}
    local c = self.liveCache[prof.key]
    if c and c.src == known then return c.map end
    local map = {}
    for _, r in ipairs(known) do
        if r.name then
            map[norm(r.name)] = { recipeID = r.id, name = r.name, learned = true, relativeDifficulty = r.diff, icon = r.icon, categoryID = r.cat, saved = true }
        end
    end
    self.liveCache[prof.key] = { src = known, map = map }
    return map
end

-- Tooltip for what a recipe makes: the crafted item if CraftSmart knows it
-- (saved schematic, live schematic, or an item with the recipe's name),
-- otherwise the recipe itself (enchants and other recipes with no item).
function ns:RecipeTooltip(tt, prof, name, live)
    if not (tt and prof and name) then return end
    local sch = self.db.schem[prof.key] and self.db.schem[prof.key][norm(name)]
    local id = sch and sch.outputID
    local rid = (live and live.recipeID) or self:GetRecipeID(prof, { recipe = name })
    local T = C_TradeSkillUI
    if not id and rid and T and T.GetRecipeSchematic then
        local ok, s = pcall(T.GetRecipeSchematic, rid, false)
        if ok and type(s) == "table" and s.outputItemID and s.outputItemID > 0 then id = s.outputItemID end
    end
    if not id and rid and T and T.GetRecipeOutputItemData then
        local ok, o = pcall(T.GetRecipeOutputItemData, rid)
        if ok and type(o) == "table" then
            id = o.itemID
            if not id and o.hyperlink then id = tonumber(o.hyperlink:match("item:(%d+)")) end
        end
    end
    if not id and rid and T and T.GetRecipeItemLink then
        local ok, link = pcall(T.GetRecipeItemLink, rid)
        if ok and type(link) == "string" then id = tonumber(link:match("item:(%d+)")) end
    end
    if not id then id = self.db.items[name] end
    if not id and C_Item and C_Item.GetItemInfoInstant then
        local ok, iid = pcall(C_Item.GetItemInfoInstant, name)
        if ok and type(iid) == "number" then id = iid end
    end
    if id and sch and not sch.outputID then sch.outputID = id end
    if id and tt.SetItemByID then
        tt:SetItemByID(id)
        return id
    end
    if rid then
        if tt.SetRecipeResultItem and pcall(tt.SetRecipeResultItem, tt, rid) and tt:NumLines() > 0 then return end
        if tt.SetSpellByID and pcall(tt.SetSpellByID, tt, rid) then return end
    end
    tt:SetText(name, 1, 1, 1)
end

function ns:GetLiveInfo(prof, s)
    return self:LiveRecipes(prof)[norm(s.recipe)]
end

function ns:IsOwnTradeSkill()
    local T = C_TradeSkillUI
    if not T then return false end
    if T.IsTradeSkillLinked and T.IsTradeSkillLinked() then return false end
    if T.IsTradeSkillGuild and T.IsTradeSkillGuild() then return false end
    if T.IsNPCCrafting and T.IsNPCCrafting() then return false end
    return true
end

function ns:CacheSchematic(prof, recipeName, id)
    local ok, sch = pcall(C_TradeSkillUI.GetRecipeSchematic, id, false)
    if not ok or type(sch) ~= "table" or not sch.reagentSlotSchematics then return end
    local out = {}
    local basic = Enum.CraftingReagentType and Enum.CraftingReagentType.Basic
    for _, slot in ipairs(sch.reagentSlotSchematics) do
        local isBasic = slot.required
        if isBasic == nil then isBasic = (basic ~= nil and slot.reagentType == basic) end
        local r = slot.reagents and slot.reagents[1]
        if isBasic and r and r.itemID then
            out[#out + 1] = { id = r.itemID, qty = slot.quantityRequired or 1, name = self:ItemName(r.itemID) }
        end
    end
    if #out == 0 then return end
    self.db.schem[prof.key] = self.db.schem[prof.key] or {}
    local outID = sch.outputItemID
    if outID and outID > 0 then self:ItemName(outID) end
    self.db.schem[prof.key][norm(recipeName)] = {
        reagents = out,
        yield = (sch.quantityMin and sch.quantityMin > 0) and sch.quantityMin or nil,
        outputID = (outID and outID > 0) and outID or nil,
    }
end

-- category name / parent / order, as the game's recipe list groups them
function ns:CacheCategory(id)
    if not id or not (C_TradeSkillUI and C_TradeSkillUI.GetCategoryInfo) then return end
    local depth = 0
    while id and id > 0 and depth < 4 do
        local c = self.db.cats[id]
        if not c then
            local ok, info = pcall(C_TradeSkillUI.GetCategoryInfo, id)
            if not ok or type(info) ~= "table" or not info.name then return end
            c = { name = info.name, parent = info.parentCategoryID, order = info.uiOrder or 0 }
            self.db.cats[id] = c
        end
        id = c.parent
        depth = depth + 1
    end
end

function ns:ScanOpenProfession()
    if not (C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo) or not self:IsOwnTradeSkill() then
        self.openProf = nil
        return
    end
    local base = C_TradeSkillUI.GetBaseProfessionInfo()
    local child = C_TradeSkillUI.GetChildProfessionInfo and C_TradeSkillUI.GetChildProfessionInfo()
    local prof = self:ProfessionFromInfo(base) or self:ProfessionFromInfo(child)
    -- unknown window opened right after you picked a profession in CraftSmart: it's that
    -- one (Skinning's Tanning and Fishing's Bait and Tackle have their own window ids)
    local picked = self.pickedProf and GetTime() - self.pickedProf.t < 5 and self.professions[self.pickedProf.key]
    if not prof and picked and base then
        prof = picked
        self.db.profIDs = self.db.profIDs or {}
        if base.professionID and base.professionID > 0 then self.db.profIDs[base.professionID] = prof.key end
        if base.professionName then self.db.profIDs[norm(base.professionName)] = prof.key end
    end
    self.openProf = prof
    if not prof then return end
    -- a gathering profession's window was just opened by a spell: remember which one
    if prof.noGuide and self.openedBy then
        local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(self.openedBy)
        if name then
            self.char.castSpell = self.char.castSpell or {}
            self.char.castSpell[norm(prof.name)] = name
            self.profSpell = self.profSpell or {}
            self.profSpell[prof.key] = name
        end
        self.openedBy = nil
    end

    local lvl, max = base and base.skillLevel, base and base.maxSkillLevel
    if child and child.skillLevel and (not lvl or child.skillLevel > lvl) then
        lvl, max = child.skillLevel, child.maxSkillLevel
    end
    if lvl and lvl > 0 then self:SetSkill(prof, lvl, max) end

    local ids = C_TradeSkillUI.GetAllRecipeIDs and C_TradeSkillUI.GetAllRecipeIDs()
    if not ids or #ids == 0 then return end
    local map = self.db.recipes[prof.key] or {}
    self.db.recipes[prof.key] = map
    local live = {}
    for _, id in ipairs(ids) do
        local info = C_TradeSkillUI.GetRecipeInfo(id)
        if info and info.name then
            -- recognise the recipe by its ID, so the English guide data matches on every language
            local k = self:RecipeKeyForID(id) or norm(info.name)
            map[k] = id
            live[k] = info
        end
    end
    self.live[prof.key] = live
    local saved = {}
    for k, info in pairs(live) do saved[k] = info.learned and true or false end
    self.char.learned[prof.key] = saved
    -- every known recipe with its in-game category (for the "All" list)
    local known = {}
    self.db.cats = self.db.cats or {}
    for k, info in pairs(live) do
        if info.learned then
            known[#known + 1] = { id = map[k], name = self:RecipeKeyForID(map[k]) and self:EnglishRecipeName(k) or info.name, localName = info.name, cat = info.categoryID, icon = info.icon, diff = info.relativeDifficulty }
            self:CacheCategory(info.categoryID)
        end
    end
    self.char.known[prof.key] = known
    -- recipes the window lists that you haven't learned yet, with the game's own
    -- "how to learn" text (for the All list's unlearned recipes)
    local unlearned = {}
    for k, info in pairs(live) do
        if not info.learned then
            local src
            if C_TradeSkillUI.GetRecipeSourceText then
                local ok, t = pcall(C_TradeSkillUI.GetRecipeSourceText, map[k])
                if ok and type(t) == "string" and t ~= "" then src = self:CleanSourceText(t) end
            end
            unlearned[#unlearned + 1] = { id = map[k], name = self:RecipeKeyForID(map[k]) and self:EnglishRecipeName(k) or info.name, localName = info.name, cat = info.categoryID, icon = info.icon, src = src }
            self:CacheCategory(info.categoryID)
        end
    end
    self.char.unlearned = self.char.unlearned or {}
    self.char.unlearned[prof.key] = unlearned
    -- reagent data for route steps, guide extras and any known recipe that still gives skill
    local want = {}
    for _, s in ipairs(prof.steps) do want[norm(s.recipe)] = true end
    for _, c in ipairs(prof.candidates or {}) do want[norm(c.recipe)] = true end
    for _, m in ipairs(prof.makers) do want[norm(m.recipe)] = true end
    local schem = self.db.schem[prof.key] or {}
    for k, info in pairs(live) do
        if info.learned and ((info.relativeDifficulty and info.relativeDifficulty < 3) or not schem[k]) then want[k] = true end
    end
    for k in pairs(want) do
        local id = map[k]
        if id then self:CacheSchematic(prof, k, id) end
    end
end

-- Reagents for one craft of a step. Live schematic data wins over guide data.
function ns:GetStepReagents(prof, s)
    local sc = self.db.schem[prof.key] and self.db.schem[prof.key][norm(s.recipe)]
    if sc and sc.reagents and #sc.reagents > 0 then
        local out = {}
        for i, r in ipairs(sc.reagents) do
            local name = r.name or self:ItemName(r.id)
            if name then r.name = name end
            out[i] = { id = r.id, name = name, qty = r.qty, vendor = (name and self.VENDOR[name]) or (r.id and self.VENDOR_ID[r.id]) or false }
        end
        return out, sc.yield or s.yield, true
    end
    local out = {}
    for i, r in ipairs(s.reagents) do
        out[i] = { name = r.name, id = self:ResolveItemID(r.name), qty = r.qty, vendor = r.vendor }
    end
    if #out == 0 then
        local st, y = self:StaticReagents(s.recipe, prof)
        if st then return st, y or s.yield, false end
    end
    return out, s.yield, false
end

-- reagents for any recipe from Data\Reagents.lua (wowhead.com/forever), by its spell ID,
-- so recipes you haven't learned (or of professions you don't have) show what they need
function ns:StaticReagents(name, prof)
    local id = self:RecipeSpellID(name, prof)
    local e = id and self.recipeReagents and self.recipeReagents[id]
    if not e then return nil end
    local out = {}
    for i, r in ipairs(e) do
        local iid, qty = r[1], r[2]
        local en = self.reagentNames and self.reagentNames[iid]
        out[i] = { id = iid, name = en or self:ItemName(iid), qty = qty, vendor = (en and self.VENDOR[en]) or self.VENDOR_ID[iid] or false }
    end
    return out, e.y
end

function ns:StepOutputKey(prof, s)
    local sc = self.db.schem[prof.key] and self.db.schem[prof.key][norm(s.recipe)]
    return self:ItemKey(s.makes, sc and sc.outputID)
end

---------------------------------------------------------------------------
-- Crafting helpers
---------------------------------------------------------------------------
function ns:OpenRecipe(prof, s)
    local id = self:GetRecipeID(prof, s)
    if not id then
        Print((L["Open your %s window once so CraftSmart can find \"%s\"."]):format(prof.name, s.recipe))
        return
    end
    if ProfessionsFrame and ProfessionsFrame:IsShown() and self.openProf == prof then
        local list = ProfessionsFrame.CraftingPage and ProfessionsFrame.CraftingPage.RecipeList
        local info = C_TradeSkillUI.GetRecipeInfo(id)
        if info and list and list.SelectRecipe and pcall(list.SelectRecipe, list, info, true) then return end
    end
    if C_TradeSkillUI.OpenRecipe then pcall(C_TradeSkillUI.OpenRecipe, id) end
end

-- How many crafts the reagents in your bags allow. Forever doesn't always fill in
-- the game's own numAvailable, so count it from the recipe's reagents.
function ns:BagCount(id, name)
    local key = id or self:ResolveItemID(name) or name
    if not key then return 0 end
    if C_Item and C_Item.GetItemCount then
        local ok, n = pcall(C_Item.GetItemCount, key, false, false, true)
        if ok and type(n) == "number" then return n end
    end
    if GetItemCount then
        local ok, n = pcall(GetItemCount, key)
        if ok and type(n) == "number" then return n end
    end
    return 0
end

function ns:CraftableCount(prof, s, info)
    local reagents = self:GetStepReagents(prof, s)
    local n
    for _, r in ipairs(reagents) do
        if r.qty and r.qty > 0 then
            local can = math.floor(self:BagCount(r.id, r.name) / r.qty)
            n = n and math.min(n, can) or can
        end
    end
    local game = info and type(info.numAvailable) == "number" and info.numAvailable or 0
    return math.max(n or 0, game)
end

-- What the Craft button can do for a recipe.
-- code: "ok", "closed" (profession not open), "enchant", "missing", "learn", "nomats"
-- max = how many your bags allow, suggested = what this step still needs (capped by max)
function ns:CraftState(prof, s)
    if s.recipe:find("^Enchant ") then
        return { code = "enchant", why = "Enchants need a target item - use the profession window." }
    end
    if not self:ProfessionOpen() or self.openProf ~= prof then
        return { code = "closed", why = "Opens your " .. prof.name .. " window so you can craft from here." }
    end
    local id = self:GetRecipeID(prof, s)
    local info = id and C_TradeSkillUI.GetRecipeInfo(id)
    if not info then return { code = "missing", why = "Recipe not found in your profession window." } end
    if not info.learned then return { code = "learn", why = "Recipe not learned yet - visit a trainer or recipe vendor." } end
    local max = self:CraftableCount(prof, s, info)
    if max <= 0 then return { code = "nomats", why = "Missing reagents.", max = 0, id = id } end
    local remaining = self:RemainingCrafts(s, self:GetSkill(prof))
    local suggested = remaining > 0 and math.min(remaining, max) or max
    return { code = "ok", id = id, max = max, suggested = suggested }
end

function ns:CanCraft(prof, s)
    local st = self:CraftState(prof, s)
    if st.code ~= "ok" then return false, st.why, 0 end
    return true, nil, st.suggested, st.id
end

-- Crafts through the same game function the Professions window and TSM use.
function ns:CraftStep(prof, s, qty)
    local st = self:CraftState(prof, s)
    if st.code ~= "ok" then Print(st.why) return end
    qty = math.max(1, math.min(math.floor(tonumber(qty) or st.suggested), st.max))
    local ok, err = pcall(C_TradeSkillUI.CraftRecipe, st.id, qty)
    if not ok then Print(L["Couldn't start crafting: "] .. tostring(err)) return end
    self.craftingRecipe = st.id
    self:RefreshSoon()
end

-- Crafts still queued in the current batch (0 when idle)
function ns:CraftsRemaining()
    if C_TradeSkillUI and C_TradeSkillUI.GetRemainingRecasts then
        local ok, n = pcall(C_TradeSkillUI.GetRemainingRecasts)
        if ok and type(n) == "number" and not (issecretvalue and issecretvalue(n)) then return n end
    end
    return 0
end

function ns:IsCrafting()
    if not self.craftingRecipe then return false end
    if self:CraftsRemaining() > 0 then return true end
    local ok, _, _, _, _, _, isTrade = pcall(UnitCastingInfo, "player")
    if ok and isTrade == true then return true end
    self.craftingRecipe = nil
    return false
end

function ns:StopCrafting()
    if C_TradeSkillUI and C_TradeSkillUI.StopRecipeRepeat then pcall(C_TradeSkillUI.StopRecipeRepeat) end
    -- addons can't cancel a craft in progress: only moving or jumping does
    if self.run and self.run.state == "running" then self.run.state = "stopped" self.run.stopping = true end
    self.craftingRecipe = nil
    self:RefreshSoon()
end

---------------------------------------------------------------------------
-- Refresh plumbing
---------------------------------------------------------------------------
function ns:RefreshUI()
    if self.UpdateWowButton then self:UpdateWowButton() end
    self.needMap = nil
    if self.UpdateBroker then self:UpdateBroker() end
    if self.MainFrame and self.MainFrame:IsVisible() then self.MainFrame:Refresh() end
    if self.AHPanel and self.AHPanel:IsVisible() then self.AHPanel:Refresh() end
    if self.UpdateRecipeMarks then self:UpdateRecipeMarks() end
end

function ns:RefreshSoon()
    if self.refreshPending then return end
    self.refreshPending = true
    C_Timer.After(0.2, function()
        self.refreshPending = false
        self:RefreshUI()
    end)
end

function ns:QueueScan(thenShow)
    if thenShow then self.showAfterScan = true end
    if self.scanPending then return end
    self.scanPending = true
    C_Timer.After(0.3, function()
        self.scanPending = false
        self:ScanOpenProfession()
        if self.showAfterScan then
            self.showAfterScan = false
            if self.OnTradeSkillShown then self:OnTradeSkillShown() end
        end
        self:RefreshUI()
    end)
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ns.eventFrame = ev
ev:SetScript("OnEvent", function(_, e, ...) if ns[e] then ns[e](ns, ...) end end)
for _, e in ipairs({
    "ADDON_LOADED", "PLAYER_LOGIN", "SKILL_LINES_CHANGED", "BAG_UPDATE_DELAYED",
    "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE", "PLAYER_REGEN_ENABLED", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED",
    "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "COMMODITY_SEARCH_RESULTS_UPDATED", "REPLICATE_ITEM_LIST_UPDATE",
    "ITEM_SEARCH_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "MERCHANT_SHOW", "MERCHANT_UPDATE",
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_INTERRUPTED",
    "UI_ERROR_MESSAGE", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "MAIL_INBOX_UPDATE",
}) do pcall(ev.RegisterEvent, ev, e) end

function ns:ADDON_LOADED(name)
    if name == ADDON then
        self:InitDB()
    elseif name == "Blizzard_Professions" and self.HookRecipeList then
        C_Timer.After(0, function() self:HookRecipeList() end)
    end
    if self.DiscoverHosts and type(name) == "string" and name:lower():find("prof") then
        C_Timer.After(0, function() self:DiscoverHosts() end)
    end
end

function ns:PLAYER_LOGIN()
    self:UpdateSkillsFromSpellbook()
    self:ScanBags()
    if self.InstallTooltipHook then self:InstallTooltipHook() end
    if self.InstallHostHooks then self:InstallHostHooks() end
    if self.InstallLaunchers then self:InstallLaunchers() end
    if self.InstallTSMHooks then self:InstallTSMHooks() end
end

function ns:SKILL_LINES_CHANGED()
    self:UpdateSkillsFromSpellbook()
    if self.UpdateSideTab then C_Timer.After(0.2, function() self:UpdateSideTab() end) end
    self:RefreshSoon()
end

local function castEvent(self, unit)
    if unit == "player" and self.craftingRecipe then self:RefreshSoon() end
end
ns.UNIT_SPELLCAST_START = castEvent
ns.UNIT_SPELLCAST_STOP = castEvent
function ns:UNIT_SPELLCAST_SUCCEEDED(unit, _, spellID)
    if unit ~= "player" then return end
    if type(spellID) == "number" and not (issecretvalue and issecretvalue(spellID)) then self.lastCast = { id = spellID, t = GetTime() } end
    if self.OnCraftSucceeded then self:OnCraftSucceeded(spellID) end
    if self.craftingRecipe then self:RefreshSoon() end
end
function ns:UNIT_SPELLCAST_INTERRUPTED(unit, _, spellID)
    if unit ~= "player" then return end
    if self.OnCraftInterrupted then self:OnCraftInterrupted(spellID) end
    if self.craftingRecipe then self:RefreshSoon() end
end

function ns:BAG_UPDATE_DELAYED()
    self:ScanBags()
    if self.bankOpen then self:ScanBank() end
    if self.CheckTracked then self:CheckTracked() end
    self:RefreshSoon()
end

function ns:TRADE_SKILL_SHOW()
    if self.MainFrame then self.MainFrame.browsing = nil end
    self.tradeOpen = true
    self.openedBy = self.lastCast and GetTime() - self.lastCast.t < 3 and self.lastCast.id or nil
    if self.CheckPendingTSM then self:CheckPendingTSM() end
    if self.MaybeBackground and ProfessionsFrame and ProfessionsFrame:IsShown() then self:MaybeBackground(ProfessionsFrame) end
    self:QueueScan(true)
    if self.ProfessionHost then
        C_Timer.After(0.2, function()
            local host = self:ProfessionHost()
            if host then self:OnHostShown(host) end
        end)
    end
end

-- Is a profession open right now? The TRADE_SKILL_SHOW event can be missed when the
-- game's window manager closes and reopens the Professions window (first open after
-- a reload), so ask the game too.
function ns:ProfessionOpen()
    if self.tradeOpen then return true end
    -- the game keeps reporting the last profession after it closes, so only ask it
    -- while the Professions window is actually on screen (or hidden by CraftSmart)
    if not (self.ProfessionHost and self:ProfessionHost()) then return false end
    local T = C_TradeSkillUI
    if not (T and T.IsTradeSkillReady) then return false end
    local ok, ready = pcall(T.IsTradeSkillReady)
    if not (ok and ready) then return false end
    local ok2, info = pcall(T.GetBaseProfessionInfo)
    if not (ok2 and type(info) == "table" and (info.professionID or 0) > 0) then return false end
    -- the event was missed: catch up
    self.tradeOpen = true
    self:QueueScan()
    return true
end

function ns:TRADE_SKILL_LIST_UPDATE() if self:ProfessionOpen() then self:QueueScan() end end
function ns:TRADE_SKILL_DATA_SOURCE_CHANGED() if self:ProfessionOpen() then self:QueueScan() end end

function ns:PLAYER_REGEN_ENABLED()
    if self.RestoreAfterCombat then self:RestoreAfterCombat() end
end

function ns:TRADE_SKILL_CLOSE()
    self.tradeOpen = false
    if self.UpdateWowButton then C_Timer.After(0, function() self:UpdateWowButton() end) end
    if self.bgHost then self:RestoreHost() end
    self.openProf = nil
    if self.ShowTSMWindow then self:ShowTSMWindow() end
    if self.CloseWithProfession then self:CloseWithProfession("profession closed") end
    self:RefreshSoon()
end

---------------------------------------------------------------------------
-- Slash commands & addon compartment
---------------------------------------------------------------------------
function ns:Toggle()
    -- CraftSmart is replacing the hidden Professions window
    if self.bgHost then
        local f = self:CreateMainFrame()
        if f:IsShown() then f.userClose = true f:Hide() f.userClose = nil else f:Show() self:PositionMain() end
        return
    end
    -- Inside the Professions window: flip between Recipes and the CraftSmart tab
    if self.char.layout == "tab" and ProfessionsFrame and ProfessionsFrame:IsShown() and self:EnsureProfessionsTab() then
        self:ToggleProfessionsTab()
        return
    end
    if self.char.layout == "side" and self:ProfessionHost() then
        self:ToggleSidePanel()
        return
    end
    local f = self:CreateMainFrame()
    if f.embedded then f:SetEmbedded(nil) f:Hide() end
    if f:IsShown() then f.userClose = true f:Hide() f.userClose = nil else f.autoShown = nil f.standalone = true f:Show() self:PositionMain() end
end

local function onoff(v) return v and ("|cff40ff40" .. L["on"] .. "|r") or ("|cffff4040" .. L["off"] .. "|r") end

SLASH_CRAFTSMART1, SLASH_CRAFTSMART2 = "/craftsmart", "/cs"
SlashCmdList.CRAFTSMART = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    local c = ns.char
    if msg == "" then ns:Toggle()
    elseif msg == "dock" or msg == "layout side" then c.layout = "side" ns:Detach() Print(L["Layout: docked beside the Professions window."])
    elseif msg == "layout tab" then c.layout = "tab" ns:Detach() Print(L["Layout: bottom tab inside the Professions window (only works if your Professions window shows Recipes/Specializations tabs - reopen it)."])
    elseif msg == "layout window" then c.layout = "window" ns:Detach() Print(L["Layout: free-floating window (open with /cs)."])
    elseif msg == "autoshow" then c.autoShow = not c.autoShow Print(L["Auto-open with Professions window: "] .. onoff(c.autoShow))
    elseif msg == "marks" then c.marks = not c.marks ns:RefreshUI() Print(L["Recipe list markers: "] .. onoff(c.marks))
    elseif msg == "tooltip" then c.tooltip = not c.tooltip Print(L["Item tooltip line: "] .. onoff(c.tooltip))
    elseif msg == "ah" then c.ahPanel = not c.ahPanel if ns.AHPanel then ns.AHPanel:SetShown(c.ahPanel) end Print(L["Auction House panel: "] .. onoff(c.ahPanel))
    elseif msg == "reset" then wipe(c.choices) wipe(c.optional) wipe(c.excluded) wipe(c.sel) ns:RefreshUI() Print(L["Route choices and ignored items reset."])
    elseif msg == "resetpos" then
        c.pos, c.slotPos = nil, nil
        if ns.MainFrame then ns.MainFrame.slotSession, ns.MainFrame.freeSession = nil, nil end
        if ns.PositionMain then ns:PositionMain() end
        if ns.PlaceOptions then ns:PlaceOptions() end
        Print(L["Window position reset."])
    elseif msg == "pin" or msg == "trainer" then ns:PinNextTrainer()
    elseif msg == "minimap" then ns:ToggleMinimapButton()
    elseif msg == "options" or msg == "config" then ns:ToggleOptions()
    elseif msg == "showprof" then ns:ShowBackgroundHost()
    elseif msg == "mini" or msg == "minimal" then ns:SetMinimal(not ns:IsMinimal()) ns:RefreshUI() Print(L["Minimalist view: "] .. onoff(ns:IsMinimal()))
    elseif msg == "price" or msg:find("^price ") then ns:PriceCommand(msg:match("^price%s+(%S+)"))
    elseif msg == "tsm" or msg:find("^tsm ") then ns:TSMSourceCommand(msg:match("^tsm%s+(%S+)"))
    elseif msg == "prices" then wipe(ns.db.prices) ns:RefreshUI() Print(L["Saved Auction House prices cleared."])
    else
        Print(L["commands:"])
        print("  /cs - " .. L["toggle the window"])
        print("  /cs layout side - " .. L["side tab + panel on the Professions window"] .. " (" .. (c.layout == "side" and L["current"] or L["default"]) .. ")")
        print("  /cs layout tab - " .. L["bottom tab inside the Professions window (needs the Recipes/Specializations tab bar)"])
        print("  /cs layout window - " .. L["free-floating window"])
        print("  /cs autoshow - " .. L["auto-open with the Professions window"] .. " (" .. onoff(c.autoShow) .. ")")
        print("  /cs marks - " .. L["star recommended recipes in the recipe list"] .. " (" .. onoff(c.marks) .. ")")
        print("  /cs ah - " .. L["show the shopping panel at the Auction House"] .. " (" .. onoff(c.ahPanel) .. ")")
        print("  /cs tooltip - " .. L["add 'needed for leveling' to item tooltips"] .. " (" .. onoff(c.tooltip) .. ")")
        print("  /cs reset - " .. L["reset route choices and ignored items"])
        print("  /cs resetpos - " .. L["move the CraftSmart window back to its default spot"])
        print("  /cs pin - " .. L["map pin on the nearest trainer for your next rank"])
        print("  /cs prices - " .. L["clear saved Auction House prices"])
        print("  /cs price - " .. L["choose where prices come from (CraftSmart scans, Auctionator, TSM)"])
        print("  /cs tsm <source> - " .. L["which TSM value to use (default DBMarket)"])
        print("  /cs options - " .. L["open the options panel"])
        print("  /cs showprof - " .. L["show the Professions window if CraftSmart opened it in the background"])
        print("  /cs mini - " .. L["switch the minimalist view on or off"])
        print("  /cs minimap - " .. L["hide or show the minimap button"])
    end
end

function CraftSmart_OnCompartmentClick(_, button) if button == "RightButton" then ns:OpenStandalone() else ns:Toggle() end end
function CraftSmart_OnCompartmentEnter(_, button)
    GameTooltip:SetOwner(button or UIParent, "ANCHOR_LEFT")
    GameTooltip:SetText(L["CraftSmart"])
    GameTooltip:AddLine(L["Click to open the profession leveling planner."], 1, 1, 1)
    GameTooltip:Show()
end
function CraftSmart_OnCompartmentLeave() GameTooltip:Hide() end
