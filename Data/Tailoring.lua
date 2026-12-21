local _, ns = ...
-- Source: https://www.wow-professions.com/forever/tailoring-leveling-guide
ns:RegisterProfession({
    key = "Tailoring", skillLine = 197, icon = "Interface\\Icons\\Trade_Tailoring",
    source = "https://www.wow-professions.com/forever/tailoring-leveling-guide",
    trainers = {
        { at = 1, title = "Apprentice Tailoring", text = "No level requirement. In Tirisfal, buy Coarse Thread from Abigail Shiel in Brill.", skill = 1, level = 1, cap = 75, who = { "Snang", "Victor Ward", "Vhan", "Lawrence Schneider", "Uthrar Threx", "Trianna", "Bowen Brisboise", "Kil'hala", "Eldrin", "Grondal Moonbreeze", "Othesia Evengale", "Taleen Shimmerthread" } },
        { at = 55, title = "Journeyman", text = "No skill-ups above 75 until you learn it.", skill = 50, level = 10, cap = 150, cost = 500, who = { "Magar", "Rhiannon Davis", "Tepa", "Sellandus", "Jormund Stonebrow", "Me'lynn", "Mahani", "Charles Worth", "Grarnik Goodstitch" } },
        { at = 125, title = "Expert", skill = 125, level = 20, cap = 225, cost = 5000, who = { "Josef Gregorian", "Georgio Bolero" } },
        { at = 200, title = "Artisan", text = "Needed for Black Mageweave Shoulders at 200. The route past 225 is untested on Forever. Recipes turn grey 25-45 points earlier than in Classic, so the Classic 265-300 route doesn't apply.", skill = 200, level = 35, cap = 300, cost = 50000, who = { "Daryl Stack", "Timothy Worthington" } },
    },
    changes = {
        "Recipes turn grey 25-45 points earlier than in Classic Era.",
        "Turn off 'Craft intermediates' in the shopping list to buy bolts (Silk, Mageweave, Runecloth) instead of cloth.",
        "Gloves of Meditation need Elixir of Wisdom - buy it or get it from an Alchemist.",
    },
    steps = {
        { 1, 30, "Bolt of Linen Cloth", 30, { { "Linen Cloth", 2 } }, note = "Keep the bolts for the belts." },
        { 30, 55, "Linen Belt", 28, { { "Bolt of Linen Cloth", 1 }, { "Coarse Thread", 1, v = 1 } } },
        { 55, 80, "Bolt of Woolen Cloth", 37, { { "Wool Cloth", 3 } }, note = "Learn Journeyman Tailoring first - no points above 75 without it. Keep the bolts." },
        { 80, 95, "Woolen Cape", 22, { { "Bolt of Woolen Cloth", 1 }, { "Fine Thread", 1, v = 1 } } },
        { 95, 100, "Double-stitched Woolen Shoulders", 5, { { "Bolt of Woolen Cloth", 3 }, { "Fine Thread", 2, v = 1 } } },
        { 100, 120, "Bolt of Silk Cloth", 55, { { "Silk Cloth", 4 } }, note = "Keep the bolts - 203 are needed through 185." },
        { 120, 125, "Azure Silk Hood", 5, { { "Bolt of Silk Cloth", 2 }, { "Blue Dye", 2, v = 1 }, { "Fine Thread", 1, v = 1 } } },
        { 125, 140, "Small Silk Pack", 15, { { "Bolt of Silk Cloth", 3 }, { "Heavy Leather", 2 }, { "Fine Thread", 3, v = 1 } } },
        { 140, 150, "Bolt of Mageweave", 23, { { "Mageweave Cloth", 5 } }, note = "Keep the bolts - 144 are needed through 225." },
        { 150, 171, "Crimson Silk Vest", 21, { { "Bolt of Silk Cloth", 4 }, { "Red Dye", 2, v = 1 }, { "Fine Thread", 2, v = 1 } }, group = "t150" },
        { 150, 171, "Azure Silk Cloak", 26, { { "Bolt of Silk Cloth", 3 }, { "Blue Dye", 2, v = 1 }, { "Fine Thread", 2, v = 1 } }, group = "t150", untested = true, note = "A bit cheaper, but you have to travel for the pattern: Jun'ha (Hammerfall, Arathi Highlands) or Norvin Alderman (Dalaran, Alterac Mountains). It binds when picked up." },
        { 171, 185, "Crimson Silk Pantaloons", 16, { { "Bolt of Silk Cloth", 4 }, { "Red Dye", 2, v = 1 }, { "Silken Thread", 2, v = 1 } }, yellow = 180, note = "Yellow at 180 - expect a few extra." },
        { 185, 200, "Black Mageweave Leggings", 22, { { "Bolt of Mageweave", 2 }, { "Silken Thread", 3, v = 1 } }, note = "Yellow the whole way, so you might need a few more." },
        { 200, 205, "Black Mageweave Shoulders", 5, { { "Bolt of Mageweave", 3 }, { "Heavy Silken Thread", 2, v = 1 } }, note = "Only the Artisan trainers teach it (Daryl Stack in Tarren Mill, Timothy Worthington in Theramore Isle), not the Expert trainers in Undercity and Stormwind." },
        { 205, 215, "Bolt of Runecloth", 23, { { "Runecloth", 5 } }, note = "Keep the bolts: you need 200 Bolt of Runecloth (1000 Runecloth) until 270, so you can make them all now." },
        { 215, 225, "Red Mageweave Bag", 17, { { "Bolt of Mageweave", 5 }, { "Red Dye", 2, v = 1 }, { "Heavy Silken Thread", 2, v = 1 } }, note = "Don't need the bags? With Artisan Tailoring (level 35) make 10x Runecloth Belt instead." },
        { 225, 240, "Runecloth Belt", 24, { { "Bolt of Runecloth", 3 }, { "Rune Thread", 1, v = 1 } }, untested = true, note = "Learn Artisan Tailoring first." },
        { 240, 250, "Runecloth Gloves", 11, { { "Bolt of Runecloth", 4 }, { "Rugged Leather", 4 }, { "Rune Thread", 1, v = 1 } }, group = "t240", untested = true, note = "Pattern: Qia (Winterspring)." },
        { 240, 250, "Brightcloth Cloak", 11, { { "Bolt of Runecloth", 4 }, { "Gold Bar", 2 }, { "Rune Thread", 1, v = 1 } }, group = "t240", untested = true, note = "Use if you have the Pattern: Brightcloth Cloak." },
        { 250, 270, "Runecloth Cuffs", 21, { { "Bolt of Runecloth", 5 }, { "Ironweb Spider Silk", 1 }, { "Rune Thread", 1, v = 1 } }, group = "t250", untested = true, note = "Pattern: Pexmit (Mount Hyjal) - bind on pickup, buy it on this character. Horde can also get it from the quest Threading a Solution (level 54, 6 Bolt of Runecloth) from Kal'tinzan in Elderwild." },
        { 250, 270, "Runecloth Headband", 21, { { "Bolt of Runecloth", 4 }, { "Ironweb Spider Silk", 2 }, { "Rune Thread", 1, v = 1 } }, group = "t250", untested = true, note = "Usually the cheapest - buy the pattern on the Auction House if it costs less than 10 gold." },
        { 250, 260, "Runecloth Gloves", 19, { { "Bolt of Runecloth", 4 }, { "Rugged Leather", 4 }, { "Rune Thread", 1, v = 1 } }, group = "t250", option = "Runecloth Gloves + Shoulders", untested = true },
        { 260, 270, "Runecloth Shoulders", 10, { { "Bolt of Runecloth", 7 }, { "Ironweb Spider Silk", 2 }, { "Rugged Leather", 4 }, { "Rune Thread", 1, v = 1 } }, group = "t250", option = "Runecloth Gloves + Shoulders", untested = true, note = "Costs more than the Headband or Cuffs. Runecloth Shoulders pattern: Auction House." },
        { 270, 300, "Runecloth Shoulders", 68, { { "Bolt of Runecloth", 7 }, { "Ironweb Spider Silk", 2 }, { "Rugged Leather", 4 }, { "Rune Thread", 1, v = 1 } }, group = "t280", untested = true, note = "World-drop pattern - look on the Auction House. Green at the end, so you might need a few more. Headbands and Cuffs turn grey sooner and end up costing more." },
        { 270, 300, "Wizardweave Turban", 68, { { "Bolt of Runecloth", 6 }, { "Dream Dust", 4 }, { "Star Ruby", 1 }, { "Rune Thread", 1, v = 1 } }, group = "t280", untested = true, note = "Rare world-drop pattern - grab it if you see it on the Auction House." },
    },
    -- crafted reagents that aren't a route step themselves (used for shopping and pricing)
    makers = {
        { recipe = "Bolt of Runecloth", reagents = { { "Runecloth", 5 } } },
    },
    -- world-drop patterns the guide lists for 265-300 (skill thresholds not published)
    candidates = {
        { "Runecloth Shoulders", 265, nil, nil, { { "Bolt of Runecloth", 7 }, { "Ironweb Spider Silk", 2 }, { "Rugged Leather", 4 }, { "Rune Thread", 1, v = 1 } }, to = 300, kind = "ah", source = "World-drop pattern (Auction House)" },
        { "Wizardweave Turban", 265, nil, nil, { { "Bolt of Runecloth", 6 }, { "Dream Dust", 4 }, { "Star Ruby", 1 }, { "Rune Thread", 1, v = 1 } }, to = 300, kind = "ah", source = "World-drop pattern (Auction House)" },
    },
})
