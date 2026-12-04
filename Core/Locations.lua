local _, ns = ...
local L = ns.L
---------------------------------------------------------------------------
-- Map pins for trainers and recipe vendors, nearest trainer, and how to
-- learn a recipe (our recipe sources, the game's own text, or the trainer).
---------------------------------------------------------------------------

function ns:PlayerFaction()
    return UnitFactionGroup and UnitFactionGroup("player") or nil
end

-- the game's "how to learn" text without color codes or line breaks
function ns:CleanSourceText(t)
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|n", "; "):gsub("\n", "; ")
    t = t:gsub("%s+", " "):gsub("^%s+", ""):gsub("[;%s]+$", "")
    return t
end

-- NPCs we have locations for, in the order they appear in `text`
function ns:NPCsIn(text)
    if not text or not self.npcs then return {} end
    local found = {}
    for name in pairs(self.npcs) do
        local i = text:find(name, 1, true)
        if i then found[#found + 1] = { name = name, at = i } end
    end
    table.sort(found, function(a, b) return a.at < b.at end)
    local out = {}
    for _, f in ipairs(found) do out[#out + 1] = f.name end
    return out
end

-- can this character use the NPC (faction)?
function ns:NPCForMe(name)
    local n = self.npcs[name]
    if not n then return false end
    local mine = self:PlayerFaction()
    return not n.f or not mine or n.f == mine
end

local function worldPos(map, x, y)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x, y))
    if ok and cont and pos then return cont, pos.x, pos.y end
end

function ns:PlayerWorldPos()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return end
    local map = C_Map.GetBestMapForUnit("player")
    local p = map and C_Map.GetPlayerMapPosition(map, "player")
    if not p then return end
    local x, y = p:GetXY()
    return worldPos(map, x, y)
end

-- Nearest usable NPC of `names` (same continent first, then the others).
-- Returns name, npc, distance in yards (nil when on another continent or unknown).
function ns:NearestNPC(names)
    local pc, px, py = self:PlayerWorldPos()
    local best, bestD, bestNPC
    local fallback
    for _, name in ipairs(names or {}) do
        local n = self.npcs[name]
        if n and self:NPCForMe(name) then
            fallback = fallback or name
            local c, x, y
            if n[1] ~= 0 and (n[2] ~= 0 or n[3] ~= 0) then c, x, y = worldPos(n[1], n[2] / 100, n[3] / 100) end
            if c and pc and c == pc then
                local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
                if not bestD or d < bestD then best, bestD = name, d end
            end
        end
    end
    best = best or fallback
    return best, best and self.npcs[best], bestD
end

-- Set a map pin (and a TomTom arrow, if TomTom is installed) on an NPC
function ns:PinNPC(name)
    local n = name and self.npcs[name]
    if not n then return false end
    local map, x, y = n[1], n[2] / 100, n[3] / 100
    local set = false
    if map == 0 or (x == 0 and y == 0) then
        -- no map coordinates known (a zone new in Forever, or no position): say where
        ns.Print((L["%s is in %s - no map pin available."]):format(ns:LN(name), ns:LN((n.a and (n.a .. ", ") or "") .. n[4])))
        return false
    end
    if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
        local can = not C_Map.CanSetUserWaypointOnMap or C_Map.CanSetUserWaypointOnMap(map)
        if can then
            pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(map, x, y))
            if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true) end
            set = true
        end
    end
    if TomTom and TomTom.AddWaypoint then
        pcall(TomTom.AddWaypoint, TomTom, map, x, y, { title = name, persistent = false })
        set = true
    end
    ns.Print((L["Map pin: %s, %s (%.1f, %.1f)%s%s"]):format(name, n[4], n[2], n[3], n.note and (" - " .. ns:GT(n.note)) or "", set and "" or L[" - open your map to find it."]))
    return set
end

-- "Nearest: Name (Zone, 123 yards)" for a button tooltip
function ns:NPCLine(name, dist)
    local n = self.npcs[name]
    if not n then return name end
    local where = ((n[2] ~= 0 or n[3] ~= 0) and ("%s %.0f, %.0f"):format(n[4], n[2], n[3]) or n[4]) .. (n.note and (", " .. n.note) or "")
    if dist then where = where .. (L[", ~%d yards"]):format(math.floor(dist / 10 + 0.5) * 10) end
    return ("%s (%s)"):format(name, where)
end

-- How to learn a recipe: our recipe sources, else the game's text, else nil
function ns:HowToLearn(prof, name, gameText)
    return self:RecipeSource(prof, name) or gameText
end

-- Trainer NPCs listed in the profession's trainer row for `at` (or the next rank)
function ns:TrainersFor(prof, at)
    local row
    for _, t in ipairs(prof.trainers or {}) do
        if (at and t.at == at) or (not at and not row) then row = t end
    end
    return row and (row.who or self:NPCsIn(row.text)) or {}, row
end

-- The trainer row you need next: the first rank above your current skill cap
function ns:NextTrainerRow(prof)
    local skill, max, known = self:GetSkill(prof)
    local rows = prof.trainers or {}
    if not known then
        for _, t in ipairs(rows) do if t.cap then return t end end
    end
    for _, t in ipairs(rows) do
        if t.cap and (max or 0) < t.cap then return t end
    end
    for _, t in ipairs(rows) do
        if (max or 0) <= t.at and t.at >= (skill or 0) then return t end
    end
    return rows[#rows]
end

-- The rank you can (and need to) train right now, or nil: your skill and level are high
-- enough and your skill cap is below that rank's. For a profession you don't have, the
-- Apprentice row (where to learn it).
function ns:RankToTrain(prof)
    local skill, max, known = self:GetSkill(prof)
    local row = self:NextTrainerRow(prof)
    if not row or not row.cap then return nil end
    if not known then return row, true end
    local lvl = UnitLevel and UnitLevel("player") or 60
    if (skill or 0) >= (row.skill or 0) and lvl >= (row.level or 1) and (max or 0) < row.cap then return row end
end

-- yards to an NPC on your continent, or nil
function ns:NPCDistance(name)
    local n = self.npcs and self.npcs[name]
    if not n or n[1] == 0 or (n[2] == 0 and n[3] == 0) then return nil end
    local pc, px, py = self:PlayerWorldPos()
    local c, x, y = worldPos(n[1], n[2] / 100, n[3] / 100)
    if c and pc and c == pc then return math.sqrt((x - px) ^ 2 + (y - py) ^ 2) end
end

-- The trainers of a rank row that your faction can use, nearest first:
-- { { name = , where = "The Drag, Orgrimmar", x = , y = , dist = }, ... }
function ns:RankTrainerList(row)
    local out = {}
    for _, name in ipairs(row and row.who or {}) do
        local n = self.npcs and self.npcs[name]
        if not n or self:NPCForMe(name) then
            local e = { name = name, dist = self:NPCDistance(name) }
            if n then
                e.where = (n.a and (n.a .. ", ") or "") .. n[4]
                if n[2] ~= 0 or n[3] ~= 0 then e.x, e.y = n[2], n[3] end
            end
            out[#out + 1] = e
        end
    end
    table.sort(out, function(a, b)
        if a.dist and b.dist then return a.dist < b.dist end
        if a.dist or b.dist then return a.dist ~= nil end
        return false
    end)
    return out
end

-- /cs pin: pin the nearest trainer for the next rank of the selected profession
-- Trainer names for a trainer row; the Apprentice row names no one (any trainer
-- teaches it), so it borrows the Journeyman row's trainers
-- The rank details: what it needs, whether you can train it, who teaches it (your
-- faction, nearest first, with where they stand) and the guide's tips for that rank
function ns:RankDetailText(prof, row)
    if not row then return "" end
    if not row.who then return self:GT(row.text) end
    local gold, w = "|cffffd100", "|r"
    local out = {}
    local _, max, known = self:GetSkill(prof)
    local req
    if (row.skill or 1) <= 1 and (row.level or 1) <= 1 then
        req = L["No requirements - any character can learn it."]
    elseif (row.level or 1) <= 1 then
        req = (L["Needs %s %d."]):format(self:PN(prof), row.skill)
    else
        req = (L["Needs %s %d and character level %d."]):format(self:PN(prof), row.skill, row.level)
    end
    if row.cost then
        local money = GetCoinTextureString and GetCoinTextureString(row.cost) or ((row.cost / 100) .. "s")
        req = req .. " " .. (L["Training costs %s."]):format(money)
    end
    local status = ""
    if known and (max or 0) >= (row.cap or 0) then
        status = "  |cff888888" .. L["(you have this rank)"] .. "|r"
    elseif self:RankToTrain(prof) == row then
        status = "  |cff40ff40" .. L["You can train it now."] .. "|r"
    end
    out[#out + 1] = gold .. L["Requirements:"] .. w .. " " .. req .. status
    out[#out + 1] = ""
    local fac = self:PlayerFaction()
    local label = L[row.whoLabel or "Trainers"]
    out[#out + 1] = gold .. label .. (fac and (" (" .. (fac == "Horde" and (FACTION_HORDE or fac) or fac == "Alliance" and (FACTION_ALLIANCE or fac) or fac) .. ")") or "") .. ":" .. w
    local list = self:RankTrainerList(row)
    for i, e in ipairs(list) do
        local line = "- |cffffffff" .. self:LN(e.name) .. "|r"
        if e.where then line = line .. " - " .. self:LN(e.where) end
        if e.x then line = line .. (" |cffaaaaaa(%.1f, %.1f)|r"):format(e.x, e.y) end
        if i == 1 and e.dist then line = line .. " |cff40ff40" .. L["nearest"] .. "|r" end
        out[#out + 1] = line
    end
    if #list == 0 then out[#out + 1] = L["None listed for your faction - ask a city guard for the nearest trainer."] end
    if row.text then
        out[#out + 1] = ""
        out[#out + 1] = self:GT(row.text)
    end
    if not row.whoLabel then
        out[#out + 1] = ""
        out[#out + 1] = "|cff888888" .. L["Trainers of a higher rank usually teach the lower ranks too, and city guards can point you to the nearest trainer. Map Pin marks the nearest one."] .. "|r"
    end
    return table.concat(out, "\n")
end

function ns:TrainerNames(prof, row)
    if row and row.who then return row.who end
    local names = row and self:NPCsIn(row.text) or {}
    if #names == 0 and row then
        for _, t in ipairs(prof.trainers or {}) do
            if t.at > row.at then
                names = self:NPCsIn(t.text)
                if #names > 0 then break end
            end
        end
    end
    return names
end

function ns:PinNextTrainer()
    local prof = self:GetSelectedProf()
    if not prof then ns.Print(L["Pick a profession first."]) return end
    local row = self:NextTrainerRow(prof)
    local names = self:TrainerNames(prof, row)
    local name, _, d = self:NearestNPC(names)
    if not name then
        ns.Print((L["%s: no trainer location known for your faction%s."]):format(prof.name, row and (" (" .. self:GT(row.title) .. ")") or ""))
        return
    end
    ns.Print((L["%s - %s: nearest is %s."]):format(ns:PN(prof), self:GT(row.title), self:NPCLine(name, d)))
    self:PinNPC(name)
end

-- Short label for a source text: Vendor / Quest / Drop / World Drop / Trainer
function ns:SourceKind(text)
    if not text then return "Trainer" end
    local t = text:lower()
    if t:find("^world drop") then return "World Drop" end
    if t:find("^zone drop") or t:find("^drop") or t:find("^dungeon drop") or t:find("drop") and not t:find("vendor") then return "Drop" end
    if t:find("^quest") or t:find("quest") and not t:find("vendor") then return "Quest" end
    if t:find("vendor") or t:find("sold") then return "Vendor" end
    if t:find("trainer") then return "Trainer" end
    return "Other"
end

-- false when a recipe is only for the other faction (its NPCs, or a guide note
-- such as "Horde only")
function ns:SourceForMe(text, note)
    local mine = self:PlayerFaction()
    if not mine then return true end
    local other = mine == "Horde" and "Alliance" or "Horde"
    if note and note:find(other .. " only") then return false end
    local names = self:NPCsIn(text)
    if #names == 0 then return true end
    for _, n in ipairs(names) do if self:NPCForMe(n) then return true end end
    -- a source can mix an NPC with a quest or drop for the other side
    return not text:find("Vendor:") or text:find("Quest") ~= nil or text:find("Drop") ~= nil
end
