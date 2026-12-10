local _, ns = ...
-- Source: https://www.wow-professions.com/forever/leatherworking-leveling-guide
-- The guide lists reagent totals; per-craft amounts below are totals / crafts.
ns:RegisterProfession({
    key = "Leatherworking", skillLine = 165, icon = "Interface\\Icons\\INV_Misc_ArmorKit_17",
    source = "https://www.wow-professions.com/forever/leatherworking-leveling-guide",
    trainers = {
        { at = 1, title = "Apprentice Leatherworking", text = "No level requirement.", skill = 1, level = 1, cap = 75, who = { "Aayndia Floralwind", "Adele Fielder", "Arthur Moore", "Brawn", "Chaw Stronghide", "Dan Golthas", "Darianna", "Drakk Stonehand", "Emerii Tallgust", "Faldron", "Fimble Finespindle", "Gretta Finespindle", "Hahrana Ironhide", "Indari Sunseam", "Jarael", "Kamari", "Karolek", "Krulmoo Fullmoon", "Mak", "Nadyia Maneweaver", "Narv Hidecrafter", "Randal Worth", "Shelene Rhobart", "Simon Tanner", "Tarn", "Telonis", "Thuwd", "Una", "Waldor" } },
        { at = 55, title = "Journeyman", skill = 50, level = 10, cap = 150, cost = 500, who = { "Aayndia Floralwind", "Arthur Moore", "Brawn", "Drakk Stonehand", "Emerii Tallgust", "Faldron", "Fimble Finespindle", "Hahrana Ironhide", "Jarael", "Karolek", "Krulmoo Fullmoon", "Narv Hidecrafter", "Simon Tanner", "Tarn", "Telonis", "Una" } },
        { at = 130, title = "Expert", text = "Needed to go past 150.", skill = 125, level = 20, cap = 225, cost = 5000, who = { "Drakk Stonehand", "Hahrana Ironhide", "Jarael", "Telonis", "Una" } },
        { at = 205, title = "Artisan", text = "Nightscape Pants are only taught here. 225-300 is untested on Forever (skill ranges from game data).", skill = 200, level = 35, cap = 300, cost = 50000, who = { "Drakk Stonehand", "Hahrana Ironhide" } },
    },
    changes = {
        "Many skill ranges changed from Classic Era: most recipes turn grey 25 points earlier, so don't follow Classic guides.",
        "225-300 is untested on Forever; its skill ranges come from game data and the shopping list isn't final.",
    },
    steps = {
        { 1, 30, "Light Leather", 35, { { "Ruined Leather Scraps", 3 } }, noExpand = true, yellow = 20, note = "Yellow at 20. Bought Light Leather instead? Make Light Armor Kit to 30 (1 Light Leather each)." },
        { 30, 40, "Cured Light Hide", 10, { { "Light Hide", 1 }, { "Salt", 1, v = 1 } }, group = "l30", note = "Keep all 10 for the Embossed Leather Pants at 70. Salt and threads: the Leatherworking Supply vendor near your trainer." },
        { 30, 40, "Light Armor Kit", 14, { { "Light Leather", 1 } }, group = "l30", note = "Use if you have no hides." },
        { 40, 70, "Embossed Leather Gloves", 30, { { "Light Leather", 3 }, { "Coarse Thread", 2, v = 1 } } },
        { 70, 80, "Embossed Leather Pants", 10, { { "Cured Light Hide", 1 }, { "Light Leather", 6 }, { "Coarse Thread", 2, v = 1 } }, group = "l70", note = "Learn Journeyman Leatherworking first - no points above 75 without it." },
        { 70, 80, "Embossed Leather Gloves", 14, { { "Light Leather", 3 }, { "Coarse Thread", 2, v = 1 } }, group = "l70", note = "Use if you have no hides." },
        { 80, 95, "Cured Medium Hide", 20, { { "Medium Hide", 1 }, { "Salt", 1, v = 1 } }, group = "l80", note = "Keep all 20 for the Dark Leather Belts at 105." },
        { 80, 95, "Fine Leather Belt", 19, { { "Light Leather", 6 }, { "Coarse Thread", 2, v = 1 } }, group = "l80", note = "Use if you have no hides." },
        { 95, 105, "Fine Leather Belt", 22, { { "Light Leather", 6 }, { "Coarse Thread", 2, v = 1 } }, note = "Keep 20 for the Dark Leather Belts at 105." },
        { 105, 125, "Dark Leather Belt", 20, { { "Fine Leather Belt", 1 }, { "Cured Medium Hide", 1 }, { "Fine Thread", 2, v = 1 }, { "Gray Dye", 1, v = 1 } }, group = "l105" },
        { 105, 120, "Dark Leather Pants", 16, { { "Medium Leather", 12 }, { "Gray Dye", 1, v = 1 }, { "Fine Thread", 1, v = 1 } }, group = "l105", option = "Dark Leather Pants + Hillman's Leather Gloves", note = "Use if you have no hides." },
        { 120, 125, "Hillman's Leather Gloves", 5, { { "Medium Leather", 14 }, { "Fine Thread", 4, v = 1 } }, group = "l105", option = "Dark Leather Pants + Hillman's Leather Gloves" },
        { 125, 130, "Heavy Leather", 8, { { "Medium Leather", 5 } }, noExpand = true },
        { 130, 143, "Cured Heavy Hide", 25, { { "Heavy Hide", 1 }, { "Salt", 3, v = 1 } }, group = "l130", option = "Cured Heavy Hide", note = "Keep them: 15 for the Barbaric Shoulders at 150 and 10 for the Guardian Gloves at 165." },
        { 143, 150, "Hillman's Leather Gloves", 8, { { "Medium Leather", 14 }, { "Fine Thread", 4, v = 1 } }, group = "l130", option = "Cured Heavy Hide" },
        { 130, 150, "Hillman's Leather Gloves", 21, { { "Medium Leather", 14 }, { "Fine Thread", 4, v = 1 } }, group = "l130", option = "Hillman's Leather Gloves", note = "Use if you have no hides." },
        { 150, 165, "Barbaric Shoulders", 15, { { "Heavy Leather", 8 }, { "Cured Heavy Hide", 1 }, { "Fine Thread", 2, v = 1 } }, group = "l150", note = "Only the Expert trainers teach it - learn Expert Leatherworking there too." },
        { 150, 165, "Barbaric Leggings", 15, { { "Heavy Leather", 10 }, { "Moss Agate", 1 }, { "Fine Thread", 2, v = 1 } }, group = "l150", note = "Use if you have no hides. Pattern: Jandia (Freewind Post) or Lardan (Astranaar). Moss Agate: Auction House." },
        { 165, 175, "Guardian Gloves", 10, { { "Heavy Leather", 4 }, { "Cured Heavy Hide", 1 }, { "Silken Thread", 1, v = 1 } }, group = "l165", note = "Orange until 185 - with more Cured Heavy Hides, keep making them to 185 and skip the Barbaric Harness." },
        { 165, 175, "Barbaric Harness", 10, { { "Heavy Leather", 14 }, { "Fine Thread", 2, v = 1 }, { "Iron Buckle", 1 } }, group = "l165", note = "Use if you have no hides." },
        { 175, 185, "Barbaric Harness", 10, { { "Heavy Leather", 14 }, { "Fine Thread", 2, v = 1 }, { "Iron Buckle", 1 } }, group = "l175", note = "Iron Buckles are made by Blacksmiths - buy them on the Auction House." },
        { 175, 185, "Thick Armor Kit", 10, { { "Thick Leather", 5 }, { "Silken Thread", 1, v = 1 } }, group = "l175", note = "Use if there are no Iron Buckles on the Auction House." },
        { 185, 205, "Nightscape Headband", 22, { { "Thick Leather", 5 }, { "Silken Thread", 2, v = 1 } } },
        { 205, 235, "Nightscape Pants", 36, { { "Thick Leather", 14 }, { "Silken Thread", 4, v = 1 } }, note = "Only taught by the Artisan trainers (Artisan Leatherworking now starts at 205)." },
        { 235, 265, "Wicked Leather Gauntlets", 36, { { "Rugged Leather", 8 }, { "Black Dye", 1, v = 1 }, { "Rune Thread", 1, v = 1 } }, group = "l235", untested = true, note = "Pattern: Werg Thickblade (Tirisfal Glades, Horde) or Leonard Porter (Western Plaguelands, Alliance)." },
        { 235, 265, "Blue Suede Shoes", 36, { { "Rugged Leather", 8 }, { "Blue Dye", 1, v = 1 }, { "Rune Thread", 1, v = 1 } }, group = "l235", untested = true, note = "Same leather but they sell for more to a vendor (about 13 gold saved) - worth it if the pattern costs less than that on the Auction House." },
        { 265, 300, "Runic Leather Headband", 49, { { "Rugged Leather", 14 }, { "Runecloth", 10 }, { "Rune Thread", 1, v = 1 } }, untested = true, note = "Pattern: Jase Farlane (Light's Hope Chapel, Eastern Plaguelands). With the patterns you can switch to 27x Blue Suede Bracers from 275, or 20x Blue Suede Hat from 280 - the hat needs a Sewing Machine, which only a Leatherworker at 300 can place for you. Tribal Leatherworkers: 49x Chimeric Vest is cheaper if Chimera Leather costs less than half as much as Rugged Leather." },
    },
    candidates = {
        { "Light Armor Kit", 1, nil, nil, { { "Light Leather", 1 } }, to = 30, kind = "alt", source = "Guide alternative if you bought Light Leather instead of scraps" },
    },
})
