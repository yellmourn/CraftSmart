local _, ns = ...
-- Source: https://www.wow-professions.com/forever/mining-leveling-guide
-- Only the smelting part of Mining is craftable; node skill ranges are in the notes.
ns:RegisterProfession({
    key = "Mining", skillLine = 186, icon = "Interface\\Icons\\Trade_Mining",
    source = "https://www.wow-professions.com/forever/mining-leveling-guide",
    trainers = {
        { at = 1, title = "Apprentice Mining", text = "Trainers in every capital except Darnassus. Skyborne can learn it from the Mining for Dummies item (Harvesting Windstones quest, Zephras Isle). Copper Veins: 1-65 (Durotar or Elwynn Forest).", skill = 1, level = 1, cap = 75, who = { "Kelsey Fargo", "Sally Swiftwrench", "Fanorran Stilloak", "Geofram Bouldertoe", "Gelman Stonehand", "Yarr Hammerstone", "Dank Drizzlecut", "Brock Stoneseeker", "Kurdram Stonehammer", "Matt Johnson", "Norzsh", "Vartha Rockmane", "Walter Mason", "Makaru", "Brek Stonehoof", "Brom Killian", "Krunn", "Johan Focht", "Messana Crestwind", "Halavuul Cragwind", "Pikkle", "Grungle" } },
        { at = 65, title = "Journeyman", text = "Junior Mining Trainers in starting areas do NOT teach Journeyman. Learn Smelt Tin and Smelt Bronze here. Tin 65, Silver 75 - Wetlands (Alliance), Silverpine cave or Hillsbrad (Horde).", skill = 50, level = 10, cap = 150, cost = 500, who = { "Geofram Bouldertoe", "Gelman Stonehand", "Yarr Hammerstone", "Dank Drizzlecut", "Brock Stoneseeker", "Kurdram Stonehammer", "Matt Johnson", "Makaru", "Brek Stonehoof", "Brom Killian", "Krunn", "Johan Focht", "Messana Crestwind", "Halavuul Cragwind", "Pikkle", "Grungle" } },
        { at = 120, title = "Expert", text = "Iron Deposits from 125 (120 with a +5 Mining bonus), Gold from 155: Thousand Needles, Arathi Highlands or Desolace. Learn Smelt Gold at 155.", skill = 125, level = 20, cap = 225, cost = 5000, who = { "Geofram Bouldertoe", "Gelman Stonehand", "Yarr Hammerstone", "Dank Drizzlecut", "Brock Stoneseeker", "Kurdram Stonehammer", "Matt Johnson", "Makaru", "Brek Stonehoof", "Brom Killian", "Krunn", "Johan Focht", "Messana Crestwind", "Halavuul Cragwind", "Pikkle", "Grungle" } },
        { at = 200, title = "Artisan", text = "Mithril 175 (Hinterlands, Tanaris), Truesilver 230, Small Thorium 245 (Un'Goro, Blasted Lands, Felwood), Rich Thorium 275 (Un'Goro, Eastern Plaguelands, Winterspring, Burning Steppes). Artisan (Mining 200) is required to train past 225.", skill = 200, level = 35, cap = 300, cost = 50000, who = { "Geofram Bouldertoe", "Gelman Stonehand", "Yarr Hammerstone", "Dank Drizzlecut", "Brock Stoneseeker", "Kurdram Stonehammer", "Matt Johnson", "Makaru", "Brek Stonehoof", "Brom Killian", "Krunn", "Johan Focht", "Messana Crestwind", "Halavuul Cragwind", "Pikkle", "Grungle" } },
    },
    changes = {
        "Junior Mining Trainers don't teach Journeyman Mining.",
        "Veins and mobs respawn much faster - shorter routes work, but outlevel the area.",
        "Find Minerals turns off when you die.",
        "Mining bonuses such as the Goblin Mining Helmet (+5) let you mine Iron from 120.",
    },
    steps = {
        { 1, 65, "Smelt Copper", 140, { { "Copper Ore", 1 } }, makes = "Copper Bar", note = "120-140 smelts. Keep 70 Copper Bars for Bronze. Mining Copper Veins also gives skill." },
        { 65, 75, "Smelt Tin", 70, { { "Tin Ore", 1 } }, makes = "Tin Bar", note = "Grey at 75, but all 70 Tin Bars are needed for Bronze." },
        { 75, 105, "Smelt Bronze", 70, { { "Copper Bar", 1 }, { "Tin Bar", 1 } }, makes = "Bronze Bar", yield = 2, note = "You'll land around 100-110." },
        { 105, 120, "Smelt Silver", 43, { { "Silver Ore", 1 } }, makes = "Silver Bar", optional = true, note = "Optional - this can get expensive, so check the Silver Ore price first. From 120 to 125 you have to mine." },
        { 125, 138, "Smelt Iron", 20, { { "Iron Ore", 1 } }, makes = "Iron Bar", optional = true, note = "Optional; you'll reach about 138. No smelting gives points from 140 to 155, so mine Iron Deposits there." },
        { 155, 175, "Smelt Gold", 25, { { "Gold Ore", 1 } }, makes = "Gold Bar", optional = true, note = "Optional; gives a point every time until 170." },
    },
})
