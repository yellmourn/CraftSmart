local _, ns = ...
-- Source: https://www.wow-professions.com/forever/first-aid-leveling-guide
ns:RegisterProfession({
    key = "FirstAid", name = "First Aid", skillLine = 129, icon = "Interface\\Icons\\Spell_Holy_SealOfSacrifice",
    source = "https://www.wow-professions.com/forever/first-aid-leveling-guide",
    trainers = {
        { at = 1, title = "Apprentice First Aid", text = "Any First Aid trainer, no level requirement. First Aid doesn't use a profession slot. Mild Spices: Cooking Supply vendors. Empty Vial: Alchemy Supply vendors.", skill = 1, level = 1, cap = 75, who = { "Dannelor", "Shaina Fuller", "Nissa Firestone", "Byancie", "Michelle Belle", "Thamner Pol", "Fremal Doohickey", "Angelique Butler", "Arnok", "Mary Edras", "Pand Stonebinder", "Rawrk", "Nurse Neela", "Vira Younghoof", "Naleeia Tattermend", "Melasa Fairmend" } },
        { at = 75, title = "Journeyman", text = "Learn from a trainer at 75. Wool Bandage is learned at 80, Heavy Wool Bandage at 115.", skill = 50, level = 1, cap = 150, cost = 500, who = { "Dannelor", "Shaina Fuller", "Nissa Firestone", "Byancie", "Michelle Belle", "Thamner Pol", "Fremal Doohickey", "Angelique Butler", "Arnok", "Mary Edras", "Pand Stonebinder", "Rawrk", "Nurse Neela", "Vira Younghoof", "Naleeia Tattermend", "Melasa Fairmend" } },
        { at = 150, title = "Expert", text = "Learn Silk Bandage from your trainer first. Then buy 'Expert First Aid - Under Wraps', 'Manual: Heavy Silk Bandage' and 'Manual: Mageweave Bandage' from the vendor below (or the Auction House).", skill = 125, level = 1, cap = 225, whoLabel = "Book vendors", who = { "Balai Lok'Wein", "Deneb Walker" } },
        { at = 225, title = "Artisan", text = "Save 15 patients, critical ones first, and turn in right away - waiting can fail the quest. The same doctor teaches Heavy Mageweave (240) and Runecloth (260) Bandages, so bring about 90 Mageweave Cloth and 20 Runecloth. Untested on Forever.", skill = 225, level = 35, cap = 300, whoLabel = "Triage quest", who = { "Doctor Gregory Victor", "Doctor Gustaf VanHowzen" } },
    },
    changes = {
        "Healing potions moved from Alchemy to First Aid (Minor, Superior and Major Healing Potion are in this route).",
        "First Aid doesn't use a profession slot.",
        "The Triage quest is likely unchanged but hasn't been tested on Forever yet.",
    },
    steps = {
        { 1, 40, "Linen Bandage", 50, { { "Linen Cloth", 1 } }, group = "f1", option = "Bandages" },
        { 40, 75, "Heavy Linen Bandage", 49, { { "Linen Cloth", 2 } }, group = "f1", option = "Bandages", yellow = 50, note = "Yellow at 50 - add a few extra." },
        { 1, 75, "Minor Healing Potion", 86, { { "Peacebloom", 1 }, { "Mild Spices", 1, v = 1 }, { "Empty Vial", 1, v = 1 } }, group = "f1", yellow = 55, note = "New in Forever. Yellow at 55." },
        { 75, 80, "Heavy Linen Bandage", 16, { { "Linen Cloth", 2 } }, note = "Green - roughly every second craft gives a point." },
        { 80, 90, "Wool Bandage", 12, { { "Wool Cloth", 1 } }, note = "No Wool Cloth? The potion route from 90 is cheaper." },
        { 90, 115, "Wool Bandage", 43, { { "Wool Cloth", 1 } }, group = "f90", option = "Bandages" },
        { 115, 150, "Heavy Wool Bandage", 54, { { "Wool Cloth", 2 } }, group = "f90", option = "Bandages" },
        { 90, 125, "Simple Poultice", 54, { { "Spider Ichor", 1 }, { "Mild Spices", 1, v = 1 }, { "Bottle of Dalaran Noir", 1, v = 1 } }, yield = 3, group = "f90", option = "Healing potions", note = "Trainer recipe. Hot Spices and Leaded Vials for the next step aren't sold in starting zones - buy them in a capital. Bottle of Dalaran Noir: Barkeep Morag (Orgrimmar), Roberto Pupellyverbos or Elly Langston (Stormwind City), Bruuk Barleybeard (Ironforge) or Nixxrax Fillamug (Booty Bay)." },
        { 125, 150, "Healing Potion", 31, { { "Bruiseweed", 1 }, { "Hot Spices", 1, v = 1 }, { "Leaded Vial", 1, v = 1 } }, group = "f90", option = "Healing potions" },
        { 150, 180, "Silk Bandage", 47, { { "Silk Cloth", 1 } }, note = "Yellow throughout." },
        { 180, 210, "Heavy Silk Bandage", 47, { { "Silk Cloth", 2 } }, note = "Learn it from the manual first." },
        { 210, 225, "Mageweave Bandage", 19, { { "Mageweave Cloth", 1 } }, group = "f210", note = "Learn it from the manual first. Mageweave only drops from level 40 mobs." },
        { 210, 225, "Heavy Silk Bandage", 42, { { "Silk Cloth", 2 } }, group = "f210", note = "Use if you can't get Mageweave." },
        { 225, 240, "Mageweave Bandage", 29, { { "Mageweave Cloth", 1 } } },
        { 240, 260, "Heavy Mageweave Bandage", 30, { { "Mageweave Cloth", 2 } }, untested = true },
        { 260, 290, "Runecloth Bandage", 47, { { "Runecloth", 1 } }, group = "f260", option = "Bandages", untested = true, note = "Mageweave Cloth left over? You can keep making Heavy Mageweave Bandages until 270." },
        { 290, 300, "Heavy Runecloth Bandage", 12, { { "Runecloth", 2 } }, group = "f260", option = "Bandages", untested = true },
        { 260, 275, "Runecloth Bandage", 22, { { "Runecloth", 1 } }, group = "f260", option = "Healing potions", untested = true },
        { 275, 300, "Major Healing Potion", 30, { { "Golden Sansam", 1 }, { "Soothing Spices", 3, v = 1 }, { "Crystal Vial", 1, v = 1 } }, group = "f260", option = "Healing potions", untested = true, note = "Manual: Major Healing Potion - buy it on the Auction House if it's under 8g, otherwise from Pexmit (Mount Hyjal) for 8g. Horde can also get it from Ortak Lomgok (Elderwild, Mount Hyjal) for the quests Herbs for the Bruised and Weary and A Rest Without Pain." },
    },
})
