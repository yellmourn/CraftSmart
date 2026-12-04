local _, ns = ...
local L = ns.L
---------------------------------------------------------------------------
-- Item tracker: items you want a set amount of. Alt-click a shopping list
-- row to track it; the "Tracked items" scope lists them with have / need,
-- item tooltips show the count, and you get a message when you have enough.
---------------------------------------------------------------------------

function ns:Tracked()
    self.char.tracked = self.char.tracked or {}
    return self.char.tracked
end

local function key(id, name) return id and ("i" .. id) or ("n" .. (name or "?")) end

function ns:IsTracked(id, name)
    return self:Tracked()[key(id, name)] ~= nil
end

function ns:TrackItem(id, name, need)
    if not (id or name) then return end
    need = math.max(1, math.floor(need or 1))
    self:Tracked()[key(id, name)] = { id = id, name = name or (id and self:ItemName(id)), need = need }
    ns.Print((L["Tracking %s: %d needed (have %d)."]):format(name or (L["item "] .. id), need, self:CountItem(id, name)))
    self:RefreshUI()
end

function ns:UntrackItem(id, name)
    self:Tracked()[key(id, name)] = nil
    self:RefreshUI()
end

-- Alt-click on a shopping row
function ns:ToggleTracked(row)
    if self:IsTracked(row.id, row.name) then
        self:UntrackItem(row.id, row.name)
        ns.Print((L["Stopped tracking %s."]):format(row.name or "item"))
    else
        self:TrackItem(row.id, row.name, row.need)
    end
end

-- tracked entry for an item id (tooltips)
function ns:TrackedEntry(id)
    return id and self:Tracked()["i" .. id]
end

-- message once when you have enough of a tracked item
function ns:CheckTracked()
    for _, t in pairs(self:Tracked()) do
        local have = self:CountItem(t.id, t.name)
        if have >= t.need then
            if not t.done then
                t.done = true
                ns.Print((L["|cff40ff40Tracked item complete:|r %s %d/%d."]):format(t.name or "item", have, t.need))
                if PlaySound and SOUNDKIT and SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01 then pcall(PlaySound, SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01) end
            end
        else
            t.done = nil
        end
    end
end

---------------------------------------------------------------------------
-- Recipe cooldowns (Transmutes, Mooncloth and the like)
---------------------------------------------------------------------------
local CD_NAMES = { "^Transmute", "^Mooncloth$", "^Refined Deeprock Salt$", "^Salt Shaker" }

function ns:HasCooldown(name, live)
    if live and live.recipeID and C_TradeSkillUI and C_TradeSkillUI.GetRecipeCooldown then
        local ok, cd, daily, charges, maxCharges = pcall(C_TradeSkillUI.GetRecipeCooldown, live.recipeID)
        if ok and ((cd and cd > 0) or daily or (maxCharges and maxCharges > 0)) then return true end
    end
    for _, p in ipairs(CD_NAMES) do if name and name:find(p) then return true end end
    return false
end

-- seconds left on a recipe's cooldown (0 = ready), or nil if unknown
function ns:CooldownLeft(live)
    if not (live and live.recipeID and C_TradeSkillUI and C_TradeSkillUI.GetRecipeCooldown) then return nil end
    local ok, cd = pcall(C_TradeSkillUI.GetRecipeCooldown, live.recipeID)
    if not ok then return nil end
    return cd or 0
end

function ns.FormatDuration(s)
    s = math.floor(s or 0)
    if s >= 3600 then return ("%dh %dm"):format(math.floor(s / 3600), math.floor((s % 3600) / 60)) end
    if s >= 60 then return ("%dm"):format(math.floor(s / 60)) end
    return ("%ds"):format(s)
end
