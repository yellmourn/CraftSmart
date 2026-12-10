local _, ns = ...
local L = ns.L
-- Shows CraftSmart's English source texts ("Drop: X (Zone)", "Vendor: ...",
-- "Thorium Brotherhood - Honored") in the game's language: the fixed words come
-- from the translations, zone, faction and specialization names from the game
-- itself (by their IDs), NPC and quest names from Data\Names.lua (wowhead.com).

local english = not GetLocale or GetLocale() == "enUS" or GetLocale() == "enGB"

-- area IDs (wowhead.com/forever); the game gives their names in its language
local ZONES = {
    ["Ahn'Qiraj"] = 3428, ["Alterac Mountains"] = 36, ["Arathi Highlands"] = 45, ["Ashenvale"] = 16169,
    ["Azshara"] = 16003, ["Badlands"] = 3, ["Blackfathom Deeps"] = 719, ["Blackmaw Hold"] = 16554,
    ["Blackrock Depths"] = 17803, ["Blackrock Spire"] = 17804, ["Blasted Lands"] = 16115, ["Burning Steppes"] = 16508,
    ["Darkshore"] = 148, ["Darnassus"] = 1657, ["Deadwind Pass"] = 16114, ["Desolace"] = 16017, ["Dire Maul"] = 2557,
    ["Dun Morogh"] = 1, ["Durotar"] = 14, ["Duskwood"] = 16148, ["Dustwallow Marsh"] = 15, ["Eastern Plaguelands"] = 16028,
    ["Elwynn Forest"] = 16147, ["Felwood"] = 15809, ["Feralas"] = 16018, ["Gnomeregan"] = 721, ["Hillsbrad Foothills"] = 16562,
    ["Ironforge"] = 1537, ["Loch Modan"] = 38, ["Moonglade"] = 493, ["Mount Hyjal"] = 16004, ["Mulgore"] = 215,
    ["Orgrimmar"] = 1637, ["Razorfen Downs"] = 722, ["Redridge Mountains"] = 16113, ["Ruins of Ahn'Qiraj"] = 3429,
    ["Scarlet Monastery"] = 796, ["Scholomance"] = 2057, ["Searing Gorge"] = 51, ["Shadowfang Keep"] = 209, ["Silithus"] = 1377,
    ["Silverpine Forest"] = 130, ["Stonetalon Mountains"] = 406, ["Stormwind City"] = 16509, ["Stranglethorn Vale"] = 16117,
    ["Stratholme"] = 2017, ["Swamp of Sorrows"] = 16116, ["Tanaris"] = 440, ["Teldrassil"] = 141, ["The Barrens"] = 17,
    ["The Deadmines"] = 1581, ["The Hinterlands"] = 16029, ["The Temple of Atal'Hakkar"] = 1477, ["Thousand Needles"] = 400,
    ["Thunder Bluff"] = 1638, ["Tirisfal Glades"] = 85, ["Uldaman"] = 1337, ["Un'Goro Crater"] = 490, ["Undercity"] = 1497,
    ["Wailing Caverns"] = 718, ["Western Plaguelands"] = 28, ["Westfall"] = 16149, ["Wetlands"] = 11, ["Winterspring"] = 618,
    ["Zephras Isle"] = 16593, ["Riverglades"] = 16591, ["Shen'dralas"] = 16651,
    -- towns and other places inside a zone
    ["Booty Bay"] = 35, ["Gadgetzan"] = 976, ["Everlook"] = 2255, ["Ratchet"] = 392, ["Crossroads"] = 380, ["Brill"] = 159,
    ["Goldshire"] = 87, ["Razor Hill"] = 362, ["Southshore"] = 271, ["Tarren Mill"] = 272, ["Menethil Harbor"] = 150,
    ["Light's Hope Chapel"] = 2268, ["Cenarion Hold"] = 3425, ["Aerie Peak"] = 348, ["Caer Darrow"] = 2297,
    ["Brackenwall Village"] = 496, ["Stormwind"] = 1519, ["Kharanos"] = 131, ["Stonard"] = 75,
    ["Hammerfall"] = 321, ["Theramore Isle"] = 513, ["Sun Rock Retreat"] = 460, ["Tower of Azora"] = 93,
    ["Shadowprey Village"] = 2408, ["Feathermoon Stronghold"] = 1116, ["Camp Mojache"] = 1099,
    ["Nighthaven"] = 2361, ["Molten Core"] = 2717,
}
local FACTIONS = {
    ["Argent Dawn"] = 529, ["Cenarion Circle"] = 609, ["Thorium Brotherhood"] = 59, ["Timbermaw Hold"] = 576,
    ["Zandalar Tribe"] = 270,
}
local STANDING = { Hated = 1, Hostile = 2, Unfriendly = 3, Neutral = 4, Friendly = 5, Honored = 6, Revered = 7, Exalted = 8 }
local SPECS = {
    ["Armorsmith"] = 9788, ["Weaponsmith"] = 9787, ["Master Axesmith"] = 17041, ["Master Hammersmith"] = 17040,
    ["Master Swordsmith"] = 17039, ["Dragonscale Leatherworking"] = 10656, ["Elemental Leatherworking"] = 10658,
    ["Tribal Leatherworking"] = 10660, ["Gnomish Engineer"] = 20219, ["Goblin Engineer"] = 20222,
}

local cache = {}
local function zoneName(en)
    if cache[en] ~= nil then return cache[en] or nil end
    local id, loc = ZONES[en], nil
    if id and C_Map and C_Map.GetAreaInfo then
        local ok, n = pcall(C_Map.GetAreaInfo, id)
        if ok and type(n) == "string" and n ~= "" then loc = n end
    end
    cache[en] = loc or false
    return loc
end

local function spellName(id)
    if C_Spell and C_Spell.GetSpellName then
        local ok, n = pcall(C_Spell.GetSpellName, id)
        if ok and type(n) == "string" and n ~= "" then return n end
    end
    if GetSpellInfo then
        local ok, n = pcall(GetSpellInfo, id)
        if ok and type(n) == "string" and n ~= "" then return n end
    end
end

-- "Thorium Brotherhood - Honored" in the game's language
function ns:RepText(rep)
    if english or type(rep) ~= "string" then return rep end
    local fac, standing = rep:match("^(.-) %- (%a+)$")
    if not fac then return rep end
    local fname = fac
    local fid = FACTIONS[fac]
    if fid then
        if C_Reputation and C_Reputation.GetFactionDataByID then
            local ok, d = pcall(C_Reputation.GetFactionDataByID, fid)
            if ok and type(d) == "table" and d.name then fname = d.name end
        elseif GetFactionInfoByID then
            local ok, n = pcall(GetFactionInfoByID, fid)
            if ok and type(n) == "string" then fname = n end
        end
    end
    local s = STANDING[standing] and _G["FACTION_STANDING_LABEL" .. STANDING[standing]] or standing
    return fname .. " - " .. s
end

function ns:SpecText(spec)
    if english or type(spec) ~= "string" then return spec end
    return (SPECS[spec] and spellName(SPECS[spec])) or spec
end

-- phrases in the source texts, longest first
local PHRASES = {
    "Fished up (fishing pools and floating crates)", "Pickpocketed or found in lockboxes", "Vendor (seller not known yet)",
    "Dungeon Drop: ", "Zone Drop: ", "World Drop", "Drop: ", "Vendor: ", "Quest: ", " - starts from ", ", turn in to ",
    ", requires level ", " - requires level ", " - from ", "; or ", " or ",
}
function ns:LS(text)
    if english or type(text) ~= "string" or text == "" then return text end
    if L[text] ~= text then return self:LN(L[text]) end
    local out = text
    for _, p in ipairs(PHRASES) do
        local t = L[p]
        if t ~= p then out = out:gsub(p:gsub("[%(%)%.%%%+%-%*%?%[%]%^%$]", "%%%0"), (t:gsub("%%", "%%%%"))) end
    end
    out = out:gsub(" and (%d+) more", function(n) return (L[" and %d more"]):format(tonumber(n)) end)
    out = out:gsub("^Quest %(", L["Quest ("])
    return self:LN(out)
end

-- English names inside a text -> the game's names: NPCs and quests (Data\Names.lua),
-- zones, items (by item ID) and recipes (by spell ID). Longest names first, whole
-- words only, and each piece replaced once (a translated name is never re-read).
local nameList, lnCache = nil, {}
local function buildNames()
    nameList = {}
    local seen = {}
    local function add(en, fn)
        if type(en) == "string" and #en > 2 and not seen[en] then
            seen[en] = true
            nameList[#nameList + 1] = { en, fn }
        end
    end
    local T = ns.nameL or {}
    local function fromT(en) return T[en] end
    for en in pairs(T) do add(en, fromT) end
    for en in pairs(ZONES) do add(en, zoneName) end
    local function item(en)
        local n = ns:IN(en)
        if n == en then return nil, true end -- not loaded yet: try again later
        return n
    end
    for en in pairs(ns.itemIDs or {}) do add(en, item) end
    for _, q in pairs(ns.questItems or {}) do
        if q.name and q.id and ns.itemIDs and not ns.itemIDs[q.name] then
            local id = q.id
            add(q.name, function(en)
                local n = ns:IN(en, id)
                if n == en then return nil, true end
                return n
            end)
        end
    end
    local function recipe(en)
        local n = ns:RN(en)
        if n ~= en then return n end
    end
    if ns.EnglishRecipeName then
        for _, t in pairs(ns.recipeIDs or {}) do
            for k in pairs(t) do
                local en = ns:EnglishRecipeName(k)
                if en ~= k then add(en, recipe) end
            end
        end
    end
    table.sort(nameList, function(a, b) return #a[1] > #b[1] end)
end

local function wordEdge(c) return c == "" or not c:find("^%w") end
function ns:LN(text)
    if english or type(text) ~= "string" or text == "" then return text end
    local hit = lnCache[text]
    if hit then return hit end
    if not nameList then buildNames() end
    local out, subs, pending = text, {}, false
    for _, e in ipairs(nameList) do
        local en = e[1]
        if out:find(en, 1, true) then
            local loc, wait = e[2](en)
            if wait then pending = true end
            if loc and loc ~= "" and loc ~= en then
                local pos = 1
                while true do
                    local a, b = out:find(en, pos, true)
                    if not a then break end
                    if wordEdge(out:sub(a - 1, a - 1)) and wordEdge(out:sub(b + 1, b + 1)) then
                        subs[#subs + 1] = loc
                        local tok = "\001" .. #subs .. "\002"
                        out = out:sub(1, a - 1) .. tok .. out:sub(b + 1)
                        pos = a + #tok
                    else
                        pos = b + 1
                    end
                end
            end
        end
    end
    out = out:gsub("\001(%d+)\002", function(i) return subs[tonumber(i)] end)
    if not pending then lnCache[text] = out end
    return out
end

-- a leveling-guide text (step note, trainer text, profession changes) in the game's language
function ns:GT(text)
    if english or type(text) ~= "string" or text == "" then return text end
    return self:LN(L[text])
end
