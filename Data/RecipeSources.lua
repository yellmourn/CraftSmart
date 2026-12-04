local _, ns = ...
-- Where to get recipes that aren't taught by a trainer, shown as "Recipe source"
-- in the recipe details panel. Formats:
--   "World Drop"                         random drop from many mobs
--   "Zone Drop: <Zone>"                  drops from mobs in one zone
--   "Drop: <NPC> (<Zone>)"               drops from specific mobs
--   "Dungeon Drop: <NPC> (<Dungeon>)"    drops from mobs in a dungeon
--   "Vendor: <NPC> (<Place>)"            sold by a vendor
--   "Quest: <Quest>" or "Quest: <A> / <B>"  quest reward (giver, zone and level come from Quests.lua)
-- Sources: wowhead.com/forever and wow-professions.com/forever (Forever guides),
-- with drop and vendor lists checked against the Forever 1.60.1 client data.
-- Drop sources come from Classic data and may still change in Forever.

ns.recipeSources = {
    Blacksmithing = {
        ["Mithril Spurs"] = "World Drop",
        ["Radiant Belt"] = "World Drop",
        ["Thorium Bracers"] = "World Drop",
        ["Ebon Shiv"] = "Vendor: Magnus Frostwake (Caer Darrow, Western Plaguelands)",
        ["Ornate Thorium Handaxe"] = "Vendor: Magnus Frostwake (Caer Darrow, Western Plaguelands)",
        ["Imperial Plate Belt"] = "Quest: Imperial Plate Belt",
        ["Imperial Plate Bracers"] = "Quest: Imperial Plate Bracer",
        ["Imperial Plate Boots"] = "Quest: Imperial Plate Boots",
        ["Imperial Plate Leggings"] = "Quest: Imperial Plate Leggings",
    },
    Alchemy = {
        ["Nature Protection Potion"] = "Vendor: Logannas or Bronk (Feralas), Glyx Brewright (Booty Bay, Stranglethorn Vale), Alchemist Pestlezugg (Tanaris)",
        ["Superior Mana Potion"] = "Vendor: Algernon (Undercity) or Ulthir (Darnassus)",
        ["Elixir of Shadow Power"] = "Vendor: Algernon (Undercity) or Maria Lumere (Stormwind)",
        ["Major Frenzy Potion"] = "Vendor: Apothecary Durelle (The Barrens, Horde) or Nina Surefire (Redridge Mountains, Alliance) - Merchant's Favor",
        ["Elixir of the Sages"] = "Zone Drop: Eastern Plaguelands (Scarlet Inquisitors, Clerics and Curates at Tyr's Hand)",
        ["Elixir of Brute Force"] = "Found in Small Brown-wrapped Package",
        ["Elixir of the Mongoose"] = "Drop: Legashi Rogue (Azshara) or Jadefire Rogue (Felwood)",
        ["Greater Stoneshield Potion"] = "World Drop",
        ["Greater Arcane Elixir"] = "World Drop",
        ["Purification Potion"] = "World Drop",
        ["Greater Arcane Protection Potion"] = "Drop: Cobalt Mageweaver (Winterspring)",
        ["Greater Fire Protection Potion"] = "Dungeon Drop: Firebrand Invoker or Firebrand Pyromancer (Lower Blackrock Spire)",
        ["Greater Frost Protection Potion"] = "Drop: Frostmaul Giant (Winterspring)",
        ["Greater Holy Protection Potion"] = "Not in the game data yet - likely a drop",
        ["Greater Nature Protection Potion"] = "Drop: Rotting Behemoth or Decaying Horror (Western Plaguelands)",
        ["Greater Shadow Protection Potion"] = "Drop: Shadowmage or Dark Adept (Eastern Plaguelands)",
        ["Greater Dreamless Sleep Potion"] = "Vendor: Rin'wosho the Trader (Yojamba Isle, Stranglethorn Vale) - Zandalar Tribe Friendly",
        ["Mageblood Elixir"] = "Vendor: Rin'wosho the Trader (Yojamba Isle, Stranglethorn Vale) - Zandalar Tribe Revered",
        ["Living Action Potion"] = "Vendor: Rin'wosho the Trader (Yojamba Isle, Stranglethorn Vale) - Zandalar Tribe Exalted",
        ["Major Troll's Blood Elixir"] = "Vendor: Rin'wosho the Trader (Yojamba Isle, Stranglethorn Vale) - Zandalar Tribe Honored",
        ["Major Mana Potion"] = "Vendor: Magnus Frostwake (Caer Darrow, Western Plaguelands)",
    },
    Enchanting = {
        ["Enchant 2H Weapon - Lesser Intellect"] = "Vendor: Kithas (Orgrimmar), Nata Dawnstrider (Thunder Bluff) or Tilli Thistlefuzz (Ironforge)",
        ["Minor Mana Oil"] = "Vendor: Jessara Cordell (Stormwind), Nata Dawnstrider (Thunder Bluff) or Kania (Cenarion Hold, Silithus)",
        ["Lesser Wizard Oil"] = "Vendor: Jessara Cordell (Stormwind), Nata Dawnstrider (Thunder Bluff) or Kania (Cenarion Hold, Silithus)",
        ["Lesser Mana Oil"] = "Vendor: Kania (Cenarion Hold, Silithus)",
        ["Enchant Shield - Greater Stamina"] = "Vendor: Daniel Bartlett (Undercity) or Mythrin'dir (Darnassus)",
        ["Runed Arcanite Rod"] = "Vendor: Lorelae Wintersong (Nighthaven, Moonglade)",
        ["Enchant Cloak - Superior Defense"] = "Vendor: Lorelae Wintersong (Nighthaven, Moonglade)",
    },
    Engineering = {
        ["Thorium Widget"] = "Vendor: Sovik (Orgrimmar) or Gearcutter Cogspinner (Ironforge)",
        ["Thorium Tube"] = "Vendor: Xizzer Fizzbolt (Everlook, Winterspring)",
    },
    Leatherworking = {
        ["Barbaric Leggings"] = "Vendor: Keena or Hammon Karwn (Arathi Highlands), Jandia (Thousand Needles) or Lardan (Ashenvale)",
        ["Wicked Leather Gauntlets"] = "Vendor: Werg Thickblade (Tirisfal Glades) or Leonard Porter (Western Plaguelands)",
        ["Runic Leather Headband"] = "Vendor: Jase Farlane (Light's Hope Chapel, Eastern Plaguelands)",
    },
    Tailoring = {
        ["Runecloth Gloves"] = "Vendor: Qia (Everlook, Winterspring)",
        ["Runecloth Shoulders"] = "World Drop",
        ["Wizardweave Turban"] = "Drop: Dark Caster (Plaguelands)",
    },
    FirstAid = {
        ["Heavy Silk Bandage"] = "Vendor: Deneb Walker (Stromgarde, Arathi Highlands) or Balai Lok'Wein (Brackenwall Village, Dustwallow Marsh)",
        ["Mageweave Bandage"] = "Vendor: Deneb Walker (Stromgarde, Arathi Highlands) or Balai Lok'Wein (Brackenwall Village, Dustwallow Marsh)",
        ["Superior Healing Potion"] = "Manual: Superior Healing Potion - not in the game data yet, likely a drop",
        ["Major Healing Potion"] = "Manual: Major Healing Potion - not in the game data yet, likely a drop",
    },
    Cooking = {
        ["Brilliant Smallfish"] = "Vendor: Tharynn Bouden (Goldshire, Elwynn Forest), Khara Deepwater (Loch Modan) or Sewa Mistrunner (Thunder Bluff)",
        ["Slitherskin Mackerel"] = "Vendor: Kriggon Talsone (Westfall), Tansy Puddlefizz (Ironforge) or Martine Tramblay (Tirisfal Glades)",
        ["Longjaw Mud Snapper"] = "Vendor: Tharynn Bouden (Goldshire, Elwynn Forest), Khara Deepwater (Loch Modan) or Naal Mistrunner (Thunder Bluff)",
        ["Rainbow Fin Albacore"] = "Vendor: Stuart Fleming (Menethil Harbor, Wetlands), Shankys (Orgrimmar) or Kilxx (Ratchet, The Barrens)",
        ["Bristle Whisker Catfish"] = "Vendor: Lindea Rabonne (Southshore) or Derak Nightfall (Tarren Mill), Hillsbrad Foothills; Kilxx (Ratchet, The Barrens)",
        ["Mithril Headed Trout"] = "Vendor: Lindea Rabonne (Southshore, Hillsbrad Foothills), Shankys (Orgrimmar) or Kelsey Yance (Booty Bay)",
        ["Crispy Bat Wing"] = "Vendor: Abigail Shiel (Brill, Tirisfal Glades)",
        ["Scorpid Surprise"] = "Vendor: Grimtak (Razor Hill, Durotar)",
        ["Kaldorei Spider Kabob"] = "Quest: Recipe of the Kaldorei",
        ["Smoked Bear Meat"] = "Vendor: Andrew Hilbert (Silverpine Forest) or Drac Roughcut (Loch Modan)",
        ["Strider Stew"] = "Vendor: Tari'qa (Crossroads, The Barrens); Alliance: Quest: Easy Strider Living (Darkshore)",
        ["Cooked Crab Claw"] = "Vendor: Kendor Kabonka (Stormwind); also a World Drop",
        ["Curiously Tasty Omelet"] = "Vendor: Kendor Kabonka (Stormwind), Nerrist (Grom'gol, Stranglethorn Vale) or Keena (Arathi Highlands)",
        ["Hot Lion Chops"] = "Vendor: Zargh (Crossroads, The Barrens) or Vendor-Tron 1000 (Desolace)",
        ["Roast Raptor"] = "Vendor: Nerrist or Corporal Bluth (Stranglethorn Vale), Hammon Karwn or Keena (Arathi Highlands), Vendor-Tron 1000 (Desolace)",
        ["Soothing Turtle Bisque"] = "Quest: Soothing Turtle Bisque",
        ["Spotted Yellowtail"] = "Vendor: Gikkix (Steamwheedle Port, Tanaris)",
        ["Filet of Redgill"] = "Vendor: Kelsey Yance (Booty Bay, Stranglethorn Vale)",
        ["Undermine Clam Chowder"] = "Vendor: Jabbey (Steamwheedle Port, Tanaris)",
        ["Monster Omelet"] = "Vendor: Malygen or Bale (Felwood), Himmik (Everlook, Winterspring)",
        ["Tender Wolf Steak"] = "Vendor: Dirge Quikcleave or Innkeeper Fizzgrimble (Gadgetzan, Tanaris), Truk Wildbeard (Aerie Peak, The Hinterlands)",
        ["Poached Sunscale Salmon"] = "Vendor: Gikkix (Steamwheedle Port, Tanaris)",
        ["Nightfin Soup"] = "Vendor: Gikkix (Steamwheedle Port, Tanaris)",
        ["Smoked Desert Dumplings"] = "Quest: Desert Recipe / Sharing the Knowledge",
    },
}

-- The full recipe list (Data\RecipeDB.lua): every recipe, pattern, plan, formula,
-- schematic and manual in Forever with the skill it needs, where it comes from,
-- and any reputation or specialization it needs.
local SHORT = {
    W = "World Drop",
    F = "Fished up (fishing pools and floating crates)",
    P = "Pickpocketed or found in lockboxes",
    Vendor = "Vendor (seller not known yet)",
}

local dbIndex = {}
local function lower(s) return (s:lower():gsub("[%s%p]", "")) end

-- the RecipeDB entry for `name`, matched without case or punctuation
function ns:RecipeDBEntry(prof, name)
    local key = prof and prof.key
    local t = key and name and self.recipeDB and self.recipeDB[key]
    if not t then return nil end
    if t[name] then return t[name] end
    local idx = dbIndex[key]
    if not idx then
        idx = {}
        for n, e in pairs(t) do idx[lower(n)] = e end
        dbIndex[key] = idx
    end
    return idx[lower(name)]
end

local function factionLetter()
    local f = ns:PlayerFaction()
    return f == "Horde" and "H" or (f == "Alliance" and "A") or nil
end

-- true if the recipe can be had by your faction (unknown faction: always)
function ns:RecipeDBForMe(e)
    local me = factionLetter()
    if not me or not e then return true end
    if e.f and e.f ~= me then return false end
    if type(e[2]) == "table" then
        for _, i in ipairs(e[2]) do
            local v = self.rdbVendors[i]
            if v and (not v[3] or v[3] == me) then return true end
        end
        return #e[2] == 0
    end
    return true
end

-- "Vendor: A (Zone), B (Zone)" with only the vendors your faction can use
local function vendorText(list)
    local me = factionLetter()
    local mine, other = {}, {}
    for _, i in ipairs(list) do
        local v = ns.rdbVendors[i]
        if v then
            local s = v[2] ~= "" and (v[1] .. " (" .. v[2] .. ")") or v[1]
            if not v[3] or not me or v[3] == me then mine[#mine + 1] = s else other[#other + 1] = s end
        end
    end
    local use = #mine > 0 and mine or other
    if #use == 0 then return "Vendor" end
    local extra = ""
    if #use > 4 then
        extra = (" and %d more"):format(#use - 4)
        for i = #use, 5, -1 do use[i] = nil end
    end
    return "Vendor: " .. table.concat(use, ", ") .. extra
end

function ns:RecipeDBSource(prof, name)
    local e = self:RecipeDBEntry(prof, name)
    if not e then return nil end
    local s = e[2]
    if type(s) == "table" then return vendorText(s) end
    return SHORT[s] or s
end

-- Quest givers (Data\Quests.lua): the givers your faction can use, or all of them
local function questGivers(q)
    local info = ns.questInfo and ns.questInfo[q]
    if not info then return nil end
    local me = factionLetter()
    local use = {}
    for _, g in ipairs(info) do
        if not g[4] or not me or g[4] == me then use[#use + 1] = g end
    end
    if #use == 0 then use = info end
    local names, seen, lvl = {}, {}, nil
    for _, g in ipairs(use) do
        local s = (g[2] and g[2] ~= "") and (g[1] .. " (" .. g[2] .. ")") or g[1]
        if not seen[s] then seen[s] = true; names[#names + 1] = s end
        if g[3] and g[3] > 0 and (not lvl or g[3] < lvl) then lvl = g[3] end
    end
    return table.concat(names, " or "), lvl
end

-- "Quest: A / B" -> "Quest: A - from Giver (Zone), requires level 30"
function ns:QuestSourceText(text)
    if not text or not text:find("Quest", 1, true) then return text end
    local body = text:match("^Quest: (.+)$")
    if body and not body:find("(", 1, true) then
        local parts, me = {}, factionLetter()
        for q in (body .. " / "):gmatch("(.-) / ") do
            local givers, lvl = questGivers(q)
            local mine = true
            if me and self.questInfo and self.questInfo[q] then
                mine = false
                for _, g in ipairs(self.questInfo[q]) do if not g[4] or g[4] == me then mine = true end end
            end
            if not mine then
                -- the other faction's quest: left out
            elseif givers then
                local item = self.questItems and self.questItems[q]
                local how = item and (" - starts from " .. (item.count and (item.count .. "x ") or "") .. item.name .. ", turn in to ") or " - from "
                parts[#parts + 1] = q .. how .. givers .. (lvl and lvl > 1 and (", requires level " .. lvl) or "")
            else
                parts[#parts + 1] = q
            end
        end
        if #parts == 0 then return text end
        return "Quest: " .. table.concat(parts, "; or ")
    end
    -- hand-written text already names the giver: add the level it needs
    for q in pairs(self.questInfo or {}) do
        if text:find(q, 1, true) then
            local _, lvl = questGivers(q)
            if lvl and lvl > 1 and not text:find("requires level", 1, true) then
                return text .. " - requires level " .. lvl
            end
            break
        end
    end
    return text
end

-- the item that starts a quest named in a recipe's source, or nil:
-- { id, name, count, from, quest }
function ns:RecipeQuestItem(prof, name)
    local text = self:RecipeSource(prof, name)
    if not text or not self.questItems then return nil end
    local best, bestQ
    for q, item in pairs(self.questItems) do
        -- longest match wins ("Volume III" also contains "Volume I")
        if text:find(q, 1, true) and (not bestQ or #q > #bestQ) then best, bestQ = item, q end
    end
    if best then best.quest = bestQ end
    return best
end

-- false when every quest named in a "Quest: A / B" source is for the other faction
function ns:QuestSourceForMe(text)
    local body = text and text:match("^Quest: (.+)$")
    local me = factionLetter()
    if not body or not me or not self.questInfo then return true end
    for q in (body .. " / "):gmatch("(.-) / ") do
        local info = self.questInfo[q]
        if not info then return true end
        for _, g in ipairs(info) do if not g[4] or g[4] == me then return true end end
    end
    return false
end

-- Where to get the recipe for `name` in `prof`, or nil for trainer recipes
function ns:RecipeSource(prof, name)
    local t = prof and name and self.recipeSources[prof.key]
    return self:QuestSourceText((t and t[name]) or self:RecipeDBSource(prof, name))
end

-- the skill level a recipe can be learned at, or nil when unknown
function ns:RecipeLearnAt(prof, name)
    local t = prof and name and self.recipeLearnAt and self.recipeLearnAt[prof.key]
    if t and t[name] then return t[name] end
    local e = self:RecipeDBEntry(prof, name)
    return e and e[1]
end

-- "Thorium Brotherhood - Honored" or nil
function ns:RecipeRep(prof, name)
    local e = self:RecipeDBEntry(prof, name)
    return e and e.rep
end

-- the reputation and specialization a recipe needs, one per line, or nil
function ns:RecipeRequirements(prof, name, color)
    local e = self:RecipeDBEntry(prof, name)
    if not e then return nil end
    local gold, w = color and "|cffffd100" or "", color and "|r" or ""
    local out = {}
    local L = ns.L
    if e.rep then out[#out + 1] = gold .. L["Reputation:"] .. w .. " " .. (ns.RepText and ns:RepText(e.rep) or e.rep) end
    if e.spec then out[#out + 1] = gold .. L["Specialization:"] .. w .. " " .. (ns.SpecText and ns:SpecText(e.spec) or e.spec) end
    return #out > 0 and table.concat(out, "\n") or nil
end
