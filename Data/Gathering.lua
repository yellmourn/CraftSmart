local _, ns = ...
-- Gathering professions. In WoW: Forever each has its own small crafting window
-- (camp items and the like: Skinning's Tanning, Fishing's Bait and Tackle...).
-- There is no leveling guide for them: their Guide list shows the training ranks
-- (who teaches each one and where), and Have Mats, All and Profit work like for
-- any other profession.
-- Training ranks (from wowhead.com/forever): who teaches each one
local RANKS = {
    Herbalism = {
            { at = 1, title = "Apprentice Herbalism", skill = 1, level = 1, cap = 75, who = { "Alma Jainrose", "Angrun", "Aranae Venomblood", "Brant Jasperbloom", "Cylania Rootstalker", "Edward Egan", "Eleyna Duskbreeze", "Emrys Flintbeard", "Faruza", "Firodren Mooncaller", "Flora Silverwind", "Florence Nightshade", "Garan Sunstrider", "Halassa Fernbreeze", "Herbalist Pomeroy", "Jandi", "Kali Healtouch", "Komin Winterhoof", "Malorne Bladeleaf", "Malvor", "Martha Alliestar", "Mishiki", "Nancy Songflower", "Reyna Stonebranch", "Ruw", "Shylamiir", "Syriel Nightrain", "Tannysa", "Tel'Athir", "Telurinon Moonshadow", "Zor'la" } },
            { at = 50, title = "Journeyman", skill = 50, level = 10, cap = 150, cost = 500, who = { "Alma Jainrose", "Angrun", "Aranae Venomblood", "Brant Jasperbloom", "Cylania Rootstalker", "Edward Egan", "Faruza", "Firodren Mooncaller", "Flora Silverwind", "Halassa Fernbreeze", "Herbalist Pomeroy", "Jandi", "Kali Healtouch", "Komin Winterhoof", "Malorne Bladeleaf", "Malvor", "Martha Alliestar", "Mishiki", "Reyna Stonebranch", "Ruw", "Shylamiir", "Syriel Nightrain", "Tannysa", "Tel'Athir", "Telurinon Moonshadow" } },
            { at = 125, title = "Expert", skill = 125, level = 20, cap = 225, cost = 5000, who = { "Alma Jainrose", "Angrun", "Aranae Venomblood", "Brant Jasperbloom", "Cylania Rootstalker", "Edward Egan", "Faruza", "Firodren Mooncaller", "Flora Silverwind", "Halassa Fernbreeze", "Herbalist Pomeroy", "Jandi", "Kali Healtouch", "Komin Winterhoof", "Malorne Bladeleaf", "Malvor", "Martha Alliestar", "Mishiki", "Reyna Stonebranch", "Ruw", "Shylamiir", "Syriel Nightrain", "Tannysa", "Tel'Athir", "Telurinon Moonshadow" } },
            { at = 200, title = "Artisan", skill = 200, level = 35, cap = 300, cost = 50000, who = { "Alma Jainrose", "Angrun", "Aranae Venomblood", "Brant Jasperbloom", "Cylania Rootstalker", "Edward Egan", "Faruza", "Firodren Mooncaller", "Flora Silverwind", "Halassa Fernbreeze", "Herbalist Pomeroy", "Jandi", "Kali Healtouch", "Komin Winterhoof", "Malorne Bladeleaf", "Malvor", "Martha Alliestar", "Mishiki", "Reyna Stonebranch", "Ruw", "Shylamiir", "Syriel Nightrain", "Tannysa", "Tel'Athir", "Telurinon Moonshadow" } },
    },
    Skinning = {
            { at = 1, title = "Apprentice Skinning", skill = 1, level = 1, cap = 75, who = { "Balthus Stoneflayer", "Brighid Stormflayer", "Dranh", "Eladriel", "Helene Peltskinner", "Ishlee Breezewhisper", "Jayla", "Kagil", "Killian Hagey", "Kulleg Stonehorn", "Malux", "Margaret Weaver", "Maris Granger", "Mendalass Tattermend", "Mooranta", "Nawka Wildsong", "Radnaal Maneweaver", "Rand Rhobart", "Riley Peltskinner", "Terunne Bearshaper", "Thuwd", "Wilma Ranthal", "Yonn Deepcut" } },
            { at = 50, title = "Journeyman", skill = 50, level = 10, cap = 150, cost = 500, who = { "Balthus Stoneflayer", "Dranh", "Eladriel", "Helene Peltskinner", "Ishlee Breezewhisper", "Jayla", "Killian Hagey", "Kulleg Stonehorn", "Malux", "Maris Granger", "Mendalass Tattermend", "Mooranta", "Radnaal Maneweaver", "Rand Rhobart", "Thuwd", "Wilma Ranthal", "Yonn Deepcut" } },
            { at = 125, title = "Expert", skill = 125, level = 20, cap = 225, cost = 5000, who = { "Balthus Stoneflayer", "Dranh", "Eladriel", "Helene Peltskinner", "Ishlee Breezewhisper", "Jayla", "Killian Hagey", "Kulleg Stonehorn", "Malux", "Maris Granger", "Mendalass Tattermend", "Mooranta", "Radnaal Maneweaver", "Rand Rhobart", "Thuwd", "Wilma Ranthal", "Yonn Deepcut" } },
            { at = 200, title = "Artisan", skill = 200, level = 35, cap = 300, cost = 50000, who = { "Balthus Stoneflayer", "Dranh", "Eladriel", "Helene Peltskinner", "Ishlee Breezewhisper", "Jayla", "Killian Hagey", "Kulleg Stonehorn", "Malux", "Maris Granger", "Mendalass Tattermend", "Mooranta", "Radnaal Maneweaver", "Rand Rhobart", "Thuwd", "Wilma Ranthal", "Yonn Deepcut" } },
    },
    Fishing = {
            { at = 1, title = "Apprentice Fishing", skill = 1, level = 1, cap = 75, who = { "Androl Oakhand", "Armand Cromwell", "Arnold Leland", "Astaia", "Baelann Swiftcurrent", "Brannock", "Clyde Kellen", "Donald Rabonne", "Fenn Fairweather", "Grimnur Stonebrand", "Harold Riggs", "Hunter Moore", "Kah Mistrunner", "Katoom the Angler", "Kil'Hiwana", "Krix", "Lau'Tiki", "Lee Brown", "Lui'Mala", "Lumak", "Matthew Hooper", "Myizz Luckycatch", "Paxton Ganter", "Uthan Stillwater", "Warg Deepwater" } },
            { at = 50, title = "Journeyman", skill = 50, level = 10, cap = 150, cost = 500, who = { "Androl Oakhand", "Armand Cromwell", "Arnold Leland", "Astaia", "Baelann Swiftcurrent", "Brannock", "Clyde Kellen", "Donald Rabonne", "Fenn Fairweather", "Grimnur Stonebrand", "Harold Riggs", "Hunter Moore", "Kah Mistrunner", "Katoom the Angler", "Kil'Hiwana", "Krix", "Lau'Tiki", "Lee Brown", "Lui'Mala", "Lumak", "Matthew Hooper", "Myizz Luckycatch", "Paxton Ganter", "Uthan Stillwater", "Warg Deepwater" } },
            { at = 125, title = "Expert", text = "Fishing trainers don't teach Expert. Buy the book Expert Fishing - The Bass and You from Old Man Heming in Booty Bay (Stranglethorn Vale) and read it.", skill = 125, level = 20, cap = 225, whoLabel = "Vendor", who = { "Old Man Heming" } },
            { at = 225, title = "Artisan", text = "Quest Nat Pagle, Angler Extreme from Nat Pagle on an island off the coast of Dustwallow Marsh: catch four rare fish in Swamp of Sorrows, Desolace, Feralas and Stranglethorn Vale, then he teaches Artisan Fishing.", skill = 225, level = 35, cap = 300, whoLabel = "Quest", who = { "Nat Pagle" } },
    },
}
local NOTE = "No crafting guide for this profession. Its recipes (such as camp items) show under Have Mats, All and Profit."
for _, p in ipairs({
    -- craftSpell: the ability that opens its crafting window (never the gathering
    -- spell itself - casting Skinning or Fishing would start gathering instead)
    { key = "Herbalism", skillLine = 182, icon = "Interface\\Icons\\Trade_Herbalism" },
    { key = "Skinning",  skillLine = 393, icon = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01", craftSpell = "Tanning" },
    { key = "Fishing",   skillLine = 356, icon = "Interface\\Icons\\Trade_Fishing", craftSpell = "Bait and Tackle" },
}) do
    ns:RegisterProfession({
        key = p.key, skillLine = p.skillLine, icon = p.icon, noGuide = true, craftSpell = p.craftSpell,
        source = "https://www.wow-professions.com/forever",
        trainers = RANKS[p.key], changes = { NOTE }, steps = {},
    })
end
