local _, ns = ...
local L = ns.L

local LEFT_W, MID_W, SHOP_W, H = 300, 340, 300, 640
local ROW_H = 20
local MAX_REAGENTS = 8
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

local function colorize(text, r, g, b)
    return (L["|cff%02x%02x%02x%s|r"]):format(r * 255, g * 255, b * 255, text)
end

---------------------------------------------------------------------------
-- Selection helpers (stored per profession as "info", "h<at>", "s<index>")
---------------------------------------------------------------------------
function ns:GetSelection(prof)
    local sel = self.char.sel[prof.key]
    if sel == "info" then return { kind = "info" } end
    if sel and sel:sub(1, 1) == "h" then
        local at = tonumber(sel:sub(2))
        for _, t in ipairs(prof.trainers) do if t.at == at then return { kind = "header", h = t } end end
    end
    if sel and (sel:sub(1, 1) == "a" or sel:sub(1, 1) == "u") then
        local map = self.allCands and self.allCands[prof.key]
        local c = map and map[sel]
        if c then return { kind = "cand", c = c } end
    end
    if sel and sel:sub(1, 1) == "c" then
        local map = self.lastCands and self.lastCands[prof.key]
        local c = map and map[sel]
        if c then return { kind = "cand", c = c } end
    end
    if sel and sel:sub(1, 1) == "s" then
        local s = prof.steps[tonumber(sel:sub(2)) or 0]
        if s then return { kind = "step", s = s } end
    end
    local cur = self:CurrentStep(prof)
    if cur then return { kind = "step", s = cur } end
    return { kind = "info" }
end

function ns:Select(prof, d)
    if d.kind == "cat" then self:ToggleCategory(prof.key, d.id) return end
    if d.kind == "msg" then return end
    if d.kind == "info" then self.char.sel[prof.key] = "info"
    elseif d.kind == "header" then self.char.sel[prof.key] = "h" .. d.h.at
    elseif d.kind == "cand" then self.char.sel[prof.key] = d.c.key
    else self.char.sel[prof.key] = "s" .. d.s.index end
    self:RefreshUI()
end

function ns:SelectedStep(prof)
    local d = self:GetSelection(prof)
    if d.kind == "cand" then return d.c.pseudo end
    return d.kind == "step" and d.s or nil
end

-- Recipe search: keep the rows whose recipe name (your language or English) holds
-- the search text, and the sections above them, with the count of matches
local function rowRecipe(d)
    if d.kind == "cand" then return d.c.name end
    if d.kind == "step" then return d.s.recipe end
end
function ns:SearchMatch(name, needle)
    if not name or not needle then return false end
    return (self:RN(name) or name):lower():find(needle, 1, true) ~= nil or name:lower():find(needle, 1, true) ~= nil
end
function ns:FilterRows(rows, needle)
    local keep, hit = {}, {}
    for i = #rows, 1, -1 do
        local d = rows[i]
        if d.kind == "cat" then
            local dep, total = d.depth or 0, 0
            for e, n in pairs(hit) do if e > dep then total = total + n hit[e] = nil end end
            if total > 0 then
                local copy = {}
                for k, v in pairs(d) do copy[k] = v end
                copy.count, copy.collapsed = total, nil
                keep[#keep + 1] = copy
                hit[dep] = (hit[dep] or 0) + total
            end
        elseif self:SearchMatch(rowRecipe(d), needle) then
            local dep = d.depth or 99
            keep[#keep + 1] = d
            hit[dep] = (hit[dep] or 0) + 1
        end
    end
    local out = {}
    for i = #keep, 1, -1 do out[#out + 1] = keep[i] end
    return out
end

local function sameSel(a, b)
    if a.kind ~= b.kind then return false end
    if a.kind == "info" then return true end
    if a.kind == "cat" or a.kind == "msg" then return false end
    if a.kind == "header" then return a.h == b.h end
    if a.kind == "cand" then return a.c.key == b.c.key end
    return a.s == b.s
end

---------------------------------------------------------------------------
-- Route list row
---------------------------------------------------------------------------
local function CreateRouteRow(parent)
    local row = CreateFrame("Button", nil, parent)
    ns.AddRowTextures(row)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("LEFT", 6, 0)
    row.range = ns.Font(row, "GameFontHighlightSmall", "RIGHT")
    row.range:SetPoint("LEFT", row.icon, "RIGHT", 2, 0)
    row.range:SetWidth(52)
    row.name = ns.Font(row, "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", row.range, "RIGHT", 6, 0)
    row.name:SetPoint("RIGHT", -44, 0)
    row.name:SetWordWrap(false)
    -- skill-up symbol (orange / yellow / green) for learned recipes
    row.diff = row:CreateTexture(nil, "OVERLAY")
    row.diff:SetSize(14, 14)
    row.tag = ns.Font(row, "GameFontDisableSmall", "RIGHT")
    row.tag:SetPoint("RIGHT", -4, 0)
    row.check = row:CreateTexture(nil, "OVERLAY")
    row.check:SetSize(14, 14)
    row.check:SetPoint("RIGHT", -4, 0)
    row.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    row:SetScript("OnClick", function(self)
        if self.data then ns:Select(self.prof, self.data) end
    end)
    row:SetScript("OnEnter", function(self)
        local d = self.data
        if d and d.kind == "cand" then
            local c = d.c
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(ns:RN(c.name))
            -- what one craft needs, with how many you have
            if c.all and c.reagents and #c.reagents > 0 then
                GameTooltip:AddLine(L["Reagents per craft"], 1, 0.82, 0)
                for _, r in ipairs(c.reagents) do
                    local have = ns:CountItem(r.id, r.name)
                    GameTooltip:AddDoubleLine(("%dx %s"):format(r.qty, ns:IN(r.name, r.id) or "?"), have,
                        1, 1, 1, have >= r.qty and 0.25 or 1, have >= r.qty and 1 or 0.4, have >= r.qty and 0.25 or 0.4)
                end
                GameTooltip:AddLine(" ")
            end
            if c.unlearned then
                GameTooltip:AddLine(L["Not learned yet"], 0.6, 0.6, 0.6)
                if c.learnAt then
                    local have = ns:GetSkill(ns:GetSelectedProf())
                    GameTooltip:AddDoubleLine(L["Learnable at skill"], c.learnAt, 1, 0.82, 0, 1, 1, 1)
                    GameTooltip:AddLine(have >= c.learnAt and L["You can learn it now."] or (L["You have %d - %d more to go."]):format(have, c.learnAt - have), have >= c.learnAt and 0.25 or 1, have >= c.learnAt and 1 or 0.5, 0.25)
                end
                GameTooltip:AddLine(ns:LS(c.howToLearn) or L["Trainer"], 0.6, 0.8, 1, true)
                local qitem = ns:RecipeQuestItem(ns:GetSelectedProf(), c.name)
                if qitem then GameTooltip:AddLine(L["Quest item: "] .. ns:IN(qitem.name, qitem.id) .. " - " .. ns:GT(qitem.from), 1, 0.82, 0, true) end
                if c.rep then GameTooltip:AddLine(L["Requires reputation: "] .. ns:RepText(c.rep), 0.25, 0.8, 1, true) end
                if c.spec then GameTooltip:AddLine(L["Requires specialization: "] .. ns:SpecText(c.spec), 1, 0.5, 0.25, true) end
                GameTooltip:Show()
                return
            end
            GameTooltip:AddLine(ns:LS(L[c.source]), 0.6, 0.8, 1, true)
            GameTooltip:AddDoubleLine(L["Skill-up chance"], ("%d%%"):format(math.floor(c.chance * 100 + 0.5)), 1, 0.82, 0, 1, 1, 1)
            GameTooltip:AddDoubleLine(L["Cost per craft"], c.unpriced > 0 and L["needs prices"] or ns.FormatMoney(c.cost), 1, 0.82, 0, 1, 1, 1)
            GameTooltip:AddDoubleLine(L["Cost per skill point"], c.unpriced > 0 and "-" or ns.FormatMoney(c.perPoint), 1, 0.82, 0, 1, 1, 1)
            if c.craftable then GameTooltip:AddDoubleLine(L["You can make"], c.craftable, 1, 0.82, 0, 1, 1, 1) end
            if c.resaleEach then
                GameTooltip:AddDoubleLine(L["Sells for (after 5% AH cut)"], ns.FormatMoney(c.resaleEach) .. L[" each"], 1, 0.82, 0, 1, 1, 1)
                if c.profit then GameTooltip:AddDoubleLine(L["Money back per craft"], (c.profit < 0 and "-" or "") .. ns.FormatMoney(math.abs(c.profit)), 1, 0.82, 0, c.profit >= 0 and 0.25 or 1, c.profit >= 0 and 1 or 0.35, c.profit >= 0 and 0.25 or 0.35) end
            elseif ns.MainFrame and ns.MainFrame.mode == "profit" then
                GameTooltip:AddLine(L["No Auction House price for the crafted item yet."], 0.6, 0.6, 0.6)
            end
            GameTooltip:Show()
            return
        end
        if not d or d.kind ~= "step" then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(ns:RN(d.s.recipe))
        GameTooltip:AddLine((L["Skill %d-%d, about %d crafts"]):format(d.s.from, d.s.to, d.s.crafts), 1, 1, 1)
        if d.s.group then GameTooltip:AddLine(L["Option: "] .. ns:GT(d.s.option), 0.6, 0.8, 1) end
        if d.s.note then GameTooltip:AddLine(ns:GT(d.s.note), 0.8, 0.8, 0.8, true) end
        if self.cheapest then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(L["$ Cheapest option for this skill range at your prices."], 0.25, 1, 0.25, true)
            if self.inactive then
                GameTooltip:AddLine(L["You're following another option. Select this step and click Use Option to switch, or use Pick cheapest $ to switch every range."], 0.8, 0.8, 0.8, true)
            end
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    return row
end

local function UpdateRouteRow(row, d)
    local f = ns.MainFrame
    local prof, skill, cur = f.prof, f.skill, f.cur
    row.data, row.prof = d, prof
    row.sel:SetShown(sameSel(d, f.selection))
    row.cur:Hide()
    row.check:Hide()
    row.tag:SetText("")
    row.tag:ClearAllPoints()
    row.tag:SetPoint("RIGHT", -4, 0)
    row.icon:SetDesaturated(false)
    row.diff:Hide()
    row.diff:ClearAllPoints()
    row.name:ClearAllPoints()
    row.name:SetPoint("LEFT", row.range, "RIGHT", 6, 0)
    row.name:SetPoint("RIGHT", -44, 0)
    row.range:SetWidth(52)
    if d.kind == "cat" then
        -- sections: left-aligned, yellow like the game's recipe list headers
        row.icon:SetTexture(nil)
        row.range:SetText("")
        row.name:ClearAllPoints()
        row.name:SetPoint("LEFT", 6 + (d.depth or 0) * 12, 0)
        row.name:SetPoint("RIGHT", -44, 0)
        row.name:SetText(colorize(("%s %s"):format(d.collapsed and "+" or "-", d.name), 1, 0.82, 0))
        row.tag:SetText("|cff888888" .. d.count .. "|r")
        return
    end
    if d.kind == "msg" then
        row.icon:SetTexture(nil)
        row.range:SetText("")
        row.name:SetText(colorize(d.text, 0.6, 0.6, 0.6))
        return
    end
    if d.kind == "cand" then
        row.name:SetPoint("RIGHT", -64, 0)
        row.diff:SetPoint("RIGHT", -46, 0)
        local c = d.c
        row.icon:SetTexture((c.live and c.live.icon) or prof.icon)
        row.range:SetText(("%d%%"):format(math.floor(c.chance * 100 + 0.5)))
        local learned = ns:IsLearned(prof, c.name)
        local label = ns:RN(c.name)
        if c.unlearned then
            -- a recipe you haven't learned (All list, or Learned with "include unlearned")
            if c.learnAt then
                local can = ns:GetSkill(prof) >= c.learnAt
                row.range:SetText((can and "|cff40ff40" or "|cffff8060") .. c.learnAt .. "|r")
            else
                row.range:SetText("|cff666666?|r")
            end
            if c.rep then label = label .. " |cff40c0ff(" .. (ns:RepText(c.rep):match("%- (.+)$") or "Rep") .. ")|r" end
            row.name:SetText(colorize(ns:RN(c.name), 0.5, 0.5, 0.5) .. label:sub(#ns:RN(c.name) + 1))
            row.icon:SetDesaturated(true)
            local kindColor = { Vendor = "|cff80c0ff", Quest = "|cffffd100", Drop = "|cffff9060", ["World Drop"] = "|cffff9060", Trainer = "|cff9d9d9d" }
            row.tag:SetText((kindColor[c.source] or "|cff9d9d9d") .. (c.source == "World Drop" and L["Drop"] or L[c.source]) .. "|r")
            return
        end
        if ns:HasCooldown(c.name, c.live) then
            local left = ns:CooldownLeft(c.live)
            label = label .. ((left and left > 0) and " |cff80c0ff(CD " .. ns.FormatDuration(left) .. ")|r" or " |cff80c0ff(CD)|r")
        end
        if c.all and f.mode ~= "profit" then
            row.range:SetText((c.diff and c.diff < 3) and ("%d%%"):format(math.floor(c.chance * 100 + 0.5)) or "")
            local can = (c.craftable or 0) > 0
            row.name:SetText(can and colorize(label, 1, 1, 1) or colorize(label, 0.62, 0.62, 0.62))
            if ns:Opt("diffIcons") and c.diff and c.diff < 3 then ns:SetSkillUpIcon(row.diff, c.diff) end
            row.tag:SetText(can and ("|cffffffffx" .. c.craftable .. "|r") or "|cff666666x0|r")
            return
        end
        if learned == false or (learned == nil and c.cat ~= "known" and c.cat ~= "route") then
            row.name:SetText(colorize(label .. " *", 0.5, 0.5, 0.5))
            row.icon:SetDesaturated(true)
        else
            -- Profit lists recipes you have no mats for too: those are dimmed
            local dim = f.mode == "profit" and (c.craftable or 0) == 0
            row.name:SetText(dim and colorize(label, 0.75, 0.75, 0.75) or colorize(label, 1, 1, 1))
            if ns:Opt("diffIcons") then ns:SetSkillUpIcon(row.diff, c.diff) end
        end
        if f.mode == "profit" then
            -- left: money back per craft after mats, right: resale per item after the AH cut
            -- (exact amounts, so the columns are wider in this view)
            row.range:SetWidth(66)
            row.name:SetPoint("RIGHT", -84, 0)
            row.diff:ClearAllPoints()
            row.diff:SetPoint("RIGHT", -66, 0)
            if c.profit then
                row.range:SetText(c.profit >= 0 and colorize(ns.SignedMoney(c.profit), 0.25, 1, 0.25) or colorize(ns.SignedMoney(c.profit), 1, 0.35, 0.35))
            else
                row.range:SetText(colorize("?", 0.6, 0.6, 0.6))
            end
            row.tag:SetText(c.resaleEach and ("|cffffd100" .. ns.CompactMoney(c.resaleEach) .. "|r") or L["|cff888888no $|r"])
        else
            row.tag:SetText("|cffffffffx" .. (c.craftable or 0) .. "|r")
        end
        return
    end
    if d.kind == "info" then
        row.icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
        row.range:SetText("")
        row.name:SetText(colorize(L["Guide notes & changes"], 1, 0.82, 0))
    elseif d.kind == "header" and d.ready then
        -- the rank to train right now (or where to learn a profession you don't have)
        row.icon:SetTexture("Interface\\Icons\\INV_Misc_Note_01")
        row.range:SetText("|cffff8020!|r")
        local first = ns:RankTrainerList(d.h)[1]
        local who = first and (" - " .. ns:LN(first.name) .. (first.where and (" (" .. ns:LN(first.where) .. ")") or "")) or ""
        row.name:SetText("|cffff8020" .. (d.learn and L["Learn it:"] or L["Train now:"]) .. "|r " .. colorize(ns:GT(d.h.title), 1, 1, 1) .. "|cffaaaaaa" .. who .. "|r")
    elseif d.kind == "header" then
        row.icon:SetTexture("Interface\\Icons\\INV_Misc_Book_11")
        row.range:SetText(colorize(tostring(d.h.at), 0.4, 0.73, 1))
        row.name:SetText(colorize(ns:GT(d.h.title), 0.4, 0.73, 1))
    else
        local s = d.s
        local active = ns:IsActive(prof, s)
        local done = active and skill >= s.to
        local live = ns:GetLiveInfo(prof, s)
        row.icon:SetTexture((live and live.icon) or prof.icon)
        row.range:SetText(("%d-%d"):format(s.from, s.to))
        local label = ("%s x%d"):format(ns:RN(s.recipe), s.crafts)
        -- learned recipes in white with their skill-up symbol, unlearned in grey
        local learned = ns:IsLearned(prof, s.recipe)
        local cheapest = s.group and f.cheapOpt and f.cheapOpt[s.group] == s.option and ns:Opt("cheapMarks")
        row.cheapest, row.inactive = cheapest, not active
        local r, g, b = 1, 1, 1
        if learned == false then
            r, g, b = 0.5, 0.5, 0.5
            row.icon:SetDesaturated(true)
        end
        if done then
            row.check:Show()
        elseif learned then
            -- known recipes: the skill-up symbol takes the tag column (no "alt")
            row.diff:SetPoint("RIGHT", -4, 0)
            if live and ns:Opt("diffIcons") then ns:SetSkillUpIcon(row.diff, live.relativeDifficulty) end
            if cheapest then
                row.tag:ClearAllPoints()
                row.tag:SetPoint("RIGHT", -22, 0)
                row.tag:SetText("|cff40ff40$|r")
            end
        elseif not active then
            row.tag:SetText((cheapest and "|cff40ff40$|r " or "") .. (s.optional and "opt" or "alt"))
        elseif learned == false then
            row.tag:SetText(L["|cffff6060Train|r"])
        elseif cheapest then
            row.tag:SetText("|cff40ff40$|r")
        elseif s.untested then
            row.tag:SetText("untested")
        end
        if s == cur then
            row.cur:Show()
            label = "> " .. label
        end
        row.name:SetText(colorize(label, r, g, b))
    end
end

---------------------------------------------------------------------------
-- Detail panel
---------------------------------------------------------------------------
local function CreateReagentRow(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(18)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(16, 16)
    b.icon:SetPoint("LEFT", 2, 0)
    b.name = ns.Font(b, "GameFontHighlightSmall")
    b.name:SetPoint("LEFT", b.icon, "RIGHT", 6, 0)
    b.name:SetPoint("RIGHT", -84, 0)
    b.name:SetWordWrap(false)
    b.count = ns.Font(b, "GameFontHighlightSmall", "RIGHT")
    b.count:SetPoint("RIGHT", -2, 0)
    b.count:SetWidth(80)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.id then GameTooltip:SetItemByID(self.id) else GameTooltip:SetText(self.label or "?") end
        if self.vendor then GameTooltip:AddLine(L["Sold by vendors"], 0.7, 0.9, 1) end
        GameTooltip:AddLine(L["Shift-click to link, click to search the Auction House."], 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:SetScript("OnClick", function(self)
        if IsModifiedClick("CHATLINK") and self.id then
            local link = select(2, C_Item.GetItemInfo(self.id))
            if link then ChatEdit_InsertLink(link) end
        elseif self.label then
            ns:SearchAH({ id = self.id, name = self.label, need = self.need or 1, missing = self.missing or 0 })
        end
    end)
    return b
end

-- Craft button tooltip/overlay + amount row ([-] [n] [+] [Max] ... [Queue]) on a panel with d.btnCraft
local function AddCraftControls(d, x, y)
    -- tooltip (also used by the secure "open profession" overlay)
    d.btnCraft.ShowTooltip = function(self, owner)
        if not self.why then return end
        GameTooltip:SetOwner(owner or self, "ANCHOR_TOP")
        if self.whyColor then GameTooltip:SetText(self.why, 1, 1, 1, 1, true)
        else GameTooltip:SetText(self.why, 1, 0.4, 0.4, 1, true) end
        GameTooltip:Show()
    end
    d.btnCraft:SetScript("OnEnter", function(self)
        -- profession closed: a secure overlay casts it (opens the window) on click
        if self.openKey and ns:PlaceCastOverlay(self, self.openKey, true) then return end
        self:ShowTooltip()
    end)
    d.btnCraft:SetScript("OnLeave", GameTooltip_Hide)
    d.btnCraft:SetMotionScriptsWhileDisabled(true)

    -- amount row: [-] [ n ] [+] [Max]
    local row = CreateFrame("Frame", nil, d)
    row:SetHeight(24)
    row:SetPoint("BOTTOMLEFT", x, y)
    row:SetPoint("BOTTOMRIGHT", -x, y)
    d.qtyRow = row
    row.label = ns.Font(row, "GameFontNormalSmall")
    row.label:SetPoint("LEFT", 2, 0)
    row.label:SetText(L["Qty"])
    row.minus = ns.Button(row, "-", 22, 22)
    row.minus:SetPoint("LEFT", row.label, "RIGHT", 6, 0)
    row.box = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
    row.box:SetSize(38, 20)
    row.box:SetPoint("LEFT", row.minus, "RIGHT", 6, 0)
    row.box:SetAutoFocus(false)
    row.box:SetNumeric(true)
    row.box:SetJustifyH("CENTER")
    row.plus = ns.Button(row, "+", 22, 22)
    row.plus:SetPoint("LEFT", row.box, "RIGHT", 4, 0)
    row.max = ns.Button(row, L["Max"], 42, 22)
    row.max:SetPoint("LEFT", row.plus, "RIGHT", 4, 0)
    row.info = ns.Font(row, "GameFontDisableSmall", "RIGHT")
    row.info:SetPoint("LEFT", row.max, "RIGHT", 4, 0)
    row.info:SetJustifyH("LEFT")
    row.info:SetWordWrap(false)
    row.queue = ns.Button(row, L["Queue"], 54, 22)
    row.queue:SetPoint("RIGHT", -2, 0)
    row.queue:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Add to queue"], 1, 1, 1)
        GameTooltip:AddLine(L["Queue this recipe at the amount shown. Craft it later with Craft Next in the Queue view, and shop for it with the Craft queue scope."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    row.queue:SetScript("OnLeave", GameTooltip_Hide)
    row.shop = ns.Button(row, L["Shop"], 46, 22)
    row.shop:SetPoint("RIGHT", row.queue, "LEFT", -3, 0)
    -- the "of N" text sits between Max and Shop and never runs under the buttons
    row.info:SetPoint("RIGHT", row.shop, "LEFT", -3, 0)
    row.shop:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Shop for this"], 1, 1, 1)
        GameTooltip:AddLine(L["Shows what you need to buy to craft this recipe the amount shown, in the shopping list on the right. Change the amount and the list follows."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    row.shop:SetScript("OnLeave", GameTooltip_Hide)
    local function setQty(v)
        local maxv = d.qtyMax or 1
        v = math.max(1, math.min(math.floor(tonumber(v) or 1), math.max(1, maxv)))
        d.qty = v
        row.box:SetText(tostring(v))
        if d.qtyChanged then d.qtyChanged() end
    end
    d.SetQty = setQty
    row.minus:SetScript("OnClick", function() setQty((d.qty or 1) - 1) end)
    row.plus:SetScript("OnClick", function() setQty((d.qty or 1) + 1) end)
    row.max:SetScript("OnClick", function() setQty((d.maxValue and d.maxValue > 0) and d.maxValue or (d.qtyMax or 1)) end)
    row.box:SetScript("OnEnterPressed", function(self) setQty(self:GetText()) self:ClearFocus() end)
    row.box:SetScript("OnEditFocusLost", function(self) setQty(self:GetText()) end)
    row.box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
end

-- Put GameTooltip at the game's default tooltip spot, so tooltip addons
-- (TipTac and others) place it, e.g. following the mouse. It's shown before
-- the item is set: TipTac forgets the default anchor if the tooltip is
-- cleared while still hidden, which setting an item does.
function ns:DefaultAnchorTooltip(owner, placeholder)
    GameTooltip_SetDefaultAnchor(GameTooltip, owner)
    GameTooltip:SetText(placeholder or " ")
    GameTooltip:Show()
end

local function CreateDetail(f)
    local d = CreateFrame("Frame", nil, f, "BackdropTemplate")
    ns.SkinPanel(d, 0.75)
    d.icon = d:CreateTexture(nil, "ARTWORK")
    d.icon:SetSize(40, 40)
    d.icon:SetPoint("TOPLEFT", 12, -12)
    -- hover the icon for the crafted item's tooltip; shift-click links it
    d.iconBtn = CreateFrame("Button", nil, d)
    d.iconBtn:SetAllPoints(d.icon)
    d.iconBtn:SetScript("OnEnter", function(self)
        if not d.tipName then return end
        ns:DefaultAnchorTooltip(self, d.tipName)
        d.tipItem = ns:RecipeTooltip(GameTooltip, d.tipProf, d.tipName, d.tipLive)
        GameTooltip:Show()
    end)
    d.iconBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    d.iconBtn:SetScript("OnClick", function()
        if d.tipItem and IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
            local link = C_Item and C_Item.GetItemInfo and select(2, C_Item.GetItemInfo(d.tipItem))
            if link then ChatEdit_InsertLink(link) end
        end
    end)
    d.name = ns.Font(d, "GameFontNormalLarge")
    d.name:SetPoint("TOPLEFT", d.icon, "TOPRIGHT", 8, -1)
    d.name:SetPoint("RIGHT", -10, 0)
    -- map pin for the nearest vendor / quest giver / trainer of what's shown
    d.btnPin = ns.Button(d, L["Map Pin"], 62, 18)
    d.btnPin:SetPoint("TOPRIGHT", -8, -8)
    d.btnPin:Hide()
    d.btnPin:SetScript("OnClick", function(self)
        local name = ns:NearestNPC(self.names)
        if name then ns:PinNPC(name) end
    end)
    d.btnPin:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(L["Map Pin"], 1, 1, 1)
        local name, _, dist = ns:NearestNPC(self.names)
        if name then
            GameTooltip:AddLine(L["Pins the nearest one for your faction on your map"] .. ((TomTom and TomTom.AddWaypoint) and L[" and TomTom"] or "") .. ":", nil, nil, nil, true)
            GameTooltip:AddLine(ns:NPCLine(name, dist), 0.4, 1, 0.4, true)
            local others = {}
            for _, n in ipairs(self.names) do if n ~= name and ns:NPCForMe(n) then others[#others + 1] = ns:NPCLine(n) end end
            if #others > 0 then GameTooltip:AddLine(L["Also: "] .. table.concat(others, "; "), 0.7, 0.7, 0.7, true) end
        else
            GameTooltip:AddLine(L["None of these are for your faction."], 1, 0.4, 0.4, true)
        end
        GameTooltip:Show()
    end)
    d.btnPin:SetScript("OnLeave", GameTooltip_Hide)
    -- the item that starts the recipe's quest (hover for its tooltip and where to get it)
    d.btnItem = CreateFrame("Button", nil, d)
    d.btnItem:SetSize(20, 20)
    d.btnItem:SetPoint("TOPRIGHT", -8, -7)
    d.btnItem.tex = d.btnItem:CreateTexture(nil, "ARTWORK")
    d.btnItem.tex:SetAllPoints()
    d.btnItem:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    d.btnItem:Hide()
    d.btnItem:SetScript("OnEnter", function(self)
        local item = self.item
        if not item then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetHyperlink("item:" .. item.id)
        if GameTooltip:NumLines() == 0 then GameTooltip:SetText(item.name, 1, 1, 1) end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L["Starts the quest "] .. ns:LN(item.quest) .. (item.count and (L[" (needs "] .. item.count .. ")") or ""), 1, 0.82, 0, true)
        GameTooltip:AddLine(L["Where to get it: "] .. ns:GT(item.from), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    d.btnItem:SetScript("OnLeave", GameTooltip_Hide)
    d.btnItem:SetScript("OnClick", function(self)
        if IsModifiedClick("CHATLINK") and self.item then
            local _, link = GetItemInfo(self.item.id)
            if link then ChatEdit_InsertLink(link) end
        end
    end)
    d.name:SetWordWrap(true)
    d.sub = ns.Font(d, "GameFontHighlightSmall")
    d.sub:SetPoint("TOPLEFT", d.name, "BOTTOMLEFT", 0, -3)
    d.sub:SetPoint("RIGHT", -10, 0)

    d.lines = {}
    local prev = d.icon
    for i = 1, 4 do
        local fs = ns.Font(d, "GameFontHighlight")
        fs:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", i == 1 and 0 or 0, i == 1 and -10 or -4)
        fs:SetPoint("RIGHT", d, "RIGHT", -10, 0)
        fs:SetWordWrap(true)
        d.lines[i] = fs
        prev = fs
    end

    d.reagHeader = ns.Font(d, "GameFontNormal")
    d.reagHeader:SetPoint("TOPLEFT", d.lines[4], "BOTTOMLEFT", 0, -10)
    d.reagHeader:SetText(L["Reagents"])
    d.reagHint = ns.Font(d, "GameFontDisableSmall", "RIGHT")
    d.reagHint:SetPoint("RIGHT", d, "RIGHT", -12, 0)
    d.reagHint:SetPoint("TOP", d.reagHeader, "TOP")
    d.reagHint:SetText(L["have / need"])

    d.reag = {}
    for i = 1, MAX_REAGENTS do
        local r = CreateReagentRow(d)
        r:SetPoint("TOPLEFT", d.reagHeader, "BOTTOMLEFT", -2, -4 - (i - 1) * 18)
        r:SetPoint("RIGHT", d, "RIGHT", -10, 0)
        d.reag[i] = r
    end

    -- notes (scrollable)
    d.noteScroll = CreateFrame("ScrollFrame", nil, d, "UIPanelScrollFrameTemplate")
    d.noteScroll:SetPoint("BOTTOMRIGHT", -30, 72)
    d.noteChild = CreateFrame("Frame", nil, d.noteScroll)
    d.noteChild:SetSize(MID_W - 50, 10)
    d.noteScroll:SetScrollChild(d.noteChild)
    d.note = ns.Font(d.noteChild, "GameFontHighlightSmall")
    d.note:SetPoint("TOPLEFT", 0, 0)
    d.note:SetWidth(MID_W - 50)
    d.note:SetJustifyV("TOP")
    d.note:SetSpacing(2)

    d.url = CreateFrame("EditBox", nil, d, "InputBoxTemplate")
    d.url:SetAutoFocus(false)
    d.url:SetHeight(20)
    d.url:SetPoint("BOTTOMLEFT", 18, 44)
    d.url:SetPoint("BOTTOMRIGHT", -12, 44)
    d.url:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    d.url:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    d.url:SetScript("OnTextChanged", function(self, user) if user then self:SetText(self.value or "") self:HighlightText() end end)

    d.btnShow = ns.Button(d, L["Show Recipe"], 102, 24)
    d.btnShow:SetPoint("BOTTOMLEFT", 10, 12)
    d.btnCraft = ns.Button(d, L["Craft"], 102, 24)
    d.btnCraft:SetPoint("LEFT", d.btnShow, "RIGHT", 4, 0)
    d.btnOpt = ns.Button(d, L["Use Option"], 102, 24)
    d.btnOpt:SetPoint("LEFT", d.btnCraft, "RIGHT", 4, 0)
    AddCraftControls(d, 10, 40)
    return d
end

-- Craft button + amount row for a recipe (route step or list entry)
local QTY_LIMIT = 999

local function SetupCraftControls(d, prof, s, selKey)
    local b, row = d.btnCraft, d.qtyRow
    local st = ns:CraftState(prof, s)
    b:Show()
    row:Show()
    b.openKey, b.why, b.whyColor = nil, st.why, nil
    local crafting = ns:IsCrafting()
    -- the amount is yours to set (like the game's window); it starts at what the
    -- step still needs, or at the queued amount when you pick a queue entry
    if d.qtyFor ~= selKey then
        d.qtyFor = selKey
        local pending = ns.pendingQty
        if pending and pending.key == selKey then
            d.qty = pending.qty
            ns.pendingQty = nil
        elseif s.candidate then
            -- Have Mats / All / Profit: start at 1 (Max is there if you want it)
            d.qty = 1
        else
            local remaining = (s.fixed and s.crafts) or ns:RemainingCrafts(s, ns:GetSkill(prof))
            d.qty = st.suggested or (remaining > 0 and remaining) or 1
        end
    end
    d.qty = math.max(1, math.min(d.qty or 1, QTY_LIMIT))
    d.qtyMax = QTY_LIMIT
    local canMake = (st.code == "ok") and st.max or 0

    local function craftLabel()
        local n = d.qty
        if canMake > 0 then n = math.min(n, canMake) end
        return "Craft x" .. n
    end
    local function setCraft()
        if crafting then return end
        if st.code == "ok" then
            b:SetText(craftLabel())
            b:SetEnabled(true)
            b.why, b.whyColor = (d.qty > canMake) and (L["You have reagents for %d - that's how many this crafts."]):format(canMake) or L["Crafts using the same crafting as the Professions window (works alongside TSM)."], true
            b:SetScript("OnClick", function() ns:CraftStep(prof, s, math.min(d.qty, canMake)) end)
        elseif st.code == "closed" and ns.char.skills[prof.key] and not InCombatLockdown() then
            -- profession not open yet: the click opens it (the game needs that first)
            b:SetText(craftLabel())
            b:SetEnabled(true)
            b.openKey = prof.key
            b.why, b.whyColor = (L["Opens your %s first (hidden behind CraftSmart with Replace WoW UI), then click Craft again to start."]):format(ns:PN(prof)), true
            b:SetScript("OnClick", nil)
        else
            b:SetText(craftLabel())
            b:SetEnabled(false)
            b:SetScript("OnClick", nil)
        end
    end
    if crafting then
        local left = ns:CraftsRemaining()
        b:SetText(left > 0 and (L["Stop ("] .. left .. ")") or L["Stop"])
        b:SetEnabled(true)
        b.why, b.whyColor = "The game doesn't let addons cancel a craft: jump or move to stop crafting.", true
        b:SetScript("OnClick", function() ns:StopCrafting() end)
    else
        setCraft()
    end
    row.queue:SetEnabled(st.code ~= "enchant")
    row.queue:SetScript("OnClick", function() ns:AddToQueue(prof, s.recipe, d.qty) end)
    row.shop:SetScript("OnClick", function() ns:ShopFor(s, d.qty) end)
    row.box:SetText(tostring(d.qty))
    row.box:SetEnabled(not crafting)
    row.minus:SetEnabled(not crafting and d.qty > 1)
    row.plus:SetEnabled(not crafting and d.qty < QTY_LIMIT)
    row.max:SetEnabled(not crafting and canMake > 0 and d.qty ~= canMake)
    row.info:SetText(crafting and L["crafting..."] or (st.code == "ok" and (L["of %d"]):format(canMake)) or "")
    d.maxValue = canMake
    d.qtyChanged = function()
        setCraft()
        -- the shopping list follows the amount while it's showing this recipe
        if ns.char.shopMode == "step" and ns.shopQtyFor == s and ns.shopQtyN ~= d.qty then
            ns.shopQtyN = d.qty
            ns:RefreshSoon()
        end
        row.minus:SetEnabled(d.qty > 1)
        row.plus:SetEnabled(d.qty < QTY_LIMIT)
        row.max:SetEnabled(canMake > 0 and d.qty ~= canMake)
    end
end

-- show the Map Pin button when `text` names NPCs we know the location of
local function SetPin(d, text, item)
    local names = type(text) == "table" and text or ns:NPCsIn(text)
    local usable = false
    for _, n in ipairs(names) do if ns:NPCForMe(n) then usable = true end end
    d.btnPin.names = names
    d.btnPin:SetShown(usable)
    d.btnItem.item = item
    d.btnItem:SetShown(item ~= nil)
    local right = usable and -76 or -10
    if item then
        local icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item.id)) or (GetItemIcon and GetItemIcon(item.id)) or 134939
        d.btnItem.tex:SetTexture(icon)
        d.btnItem:ClearAllPoints()
        d.btnItem:SetPoint("TOPRIGHT", usable and -74 or -8, -7)
        right = right - 26
    end
    d.name:SetPoint("RIGHT", right, 0)
end
ns.SetDetailPin = SetPin

local function SetNotes(d, text, anchor)
    d.noteScroll:ClearAllPoints()
    -- a title that wraps onto two lines pushes the subtitle below the icon: start under it
    local nameH, subH = tonumber(d.name:GetStringHeight()) or 0, tonumber(d.sub:GetStringHeight()) or 0
    if anchor == d.icon and 1 + nameH + 3 + subH > 40 then
        d.noteScroll:SetPoint("TOP", d.sub, "BOTTOM", 0, -10)
        d.noteScroll:SetPoint("LEFT", d.icon, "LEFT", 2, 0)
    else
        d.noteScroll:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 2, -10)
    end
    d.noteScroll:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -30, (d.url:IsShown() or d.qtyRow:IsShown()) and 70 or 44)
    d.note:SetText(text or "")
    d.noteChild:SetHeight(math.max(10, d.note:GetStringHeight() + 8))
    d.noteScroll:SetVerticalScroll(0)
end

local function ShowStepDetail(f, d, prof, s)
    local skill, _, known = ns:GetSkill(prof)
    local active = ns:IsActive(prof, s)
    local live = ns:GetLiveInfo(prof, s)
    local remaining = ns:RemainingCrafts(s, skill)

    d.icon:SetTexture((live and live.icon) or prof.icon)
    d.tipProf, d.tipName, d.tipLive, d.tipItem = prof, s.recipe, live, nil
    d.name:SetText(ns:RN(s.recipe))
    d.sub:SetText((L["Skill %d - %d   |   Guide: %d crafts%s"]):format(s.from, s.to, s.crafts, s.untested and ("   |   |cffffa040" .. L["untested on Forever"] .. "|r") or ""))

    local status
    if not active then
        status = s.optional and ("|cff999999" .. L["Optional step (not included)"] .. "|r") or ("|cff999999" .. (L["Alternative option: %s"]):format(ns:GT(s.option)) .. "|r")
    elseif skill >= s.to then status = "|cff40ff40Complete|r"
    elseif s == f.cur then status = "|cffffa020Recommended now|r"
    else status = "Upcoming" end
    if not known then status = status .. "  |cffff6060" .. L["(profession not learned)"] .. "|r" end
    d.lines[1]:SetText(L["Status: "] .. status)

    if active and remaining > 0 then
        d.lines[2]:SetText((L["Crafts remaining: |cffffffff~%d|r  (your skill %d)"]):format(remaining, skill))
    else
        d.lines[2]:SetText((L["Crafts for this range: %d"]):format(s.crafts))
    end

    if live then
        local diff = live.relativeDifficulty
        local txt = diff and ns.DIFF_NAMES[diff] or "Unknown"
        if diff and ns.DIFF_COLORS[diff] then txt = colorize(txt, unpack(ns.DIFF_COLORS[diff])) end
        if live.learned == false then txt = "|cffff6060" .. L["Not learned"] .. "|r - " .. txt end
        d.lines[3]:SetText(L["Difficulty: "] .. txt)
        if diff == 3 and active and skill < s.to then
            d.lines[4]:SetText(L["|cffff8040This recipe is grey for you - skip ahead to the next step.|r"])
        elseif live.learned ~= false then
            d.lines[4]:SetText((L["You can craft %d now with the reagents in your bags."]):format(ns:CraftableCount(prof, s, live)))
        else
            d.lines[4]:SetText("")
        end
    else
        d.lines[3]:SetText(L["|cff999999Open your "] .. ns:PN(prof) .. L[" window to sync recipe colors.|r"])
        d.lines[4]:SetText("")
    end

    -- reagents
    local reagents, yield, isLive = ns:GetStepReagents(prof, s)
    local crafts = (active and remaining > 0) and remaining or s.crafts
    d.reagHeader:Show()
    d.reagHint:Show()
    d.reagHeader:SetText((L["Reagents for %d crafts%s"]):format(crafts, isLive and "" or (" |cff888888" .. L["(guide data)"] .. "|r")))
    local last = d.reagHeader
    for i = 1, MAX_REAGENTS do
        local row, r = d.reag[i], reagents[i]
        if r then
            local total = r.qty * crafts
            local have = ns:CountItem(r.id, r.name)
            row.id, row.label, row.vendor, row.need, row.missing = r.id, r.name, r.vendor, total, math.max(0, total - have)
            row.icon:SetTexture((r.id and C_Item.GetItemIconByID(r.id)) or QUESTION)
            row.name:SetText(("%s |cff888888x%d|r%s"):format(ns:IN(r.name, r.id) or "Loading...", r.qty, r.vendor and " |cff80c0ffvendor|r" or ""))
            local c = have >= total and "|cff40ff40" or "|cffff6060"
            row.count:SetText(("%s%d|r / %d"):format(c, have, total))
            row:Show()
            last = row
        else
            row:Hide()
        end
    end

    local notes = {}
    local src = ns:RecipeSource(prof, s.recipe)
    if src then notes[#notes + 1] = L["|cffffd100Recipe source:|r "] .. ns:LS(src) end
    local qitem = ns:RecipeQuestItem(prof, s.recipe)
    if qitem then notes[#notes + 1] = "|cffffd100" .. L["Quest item:"] .. "|r " .. ns:IN(qitem.name, qitem.id) .. L[" (hover the icon at the top right) - "] .. ns:GT(qitem.from) end
    local req = ns:RecipeRequirements(prof, s.recipe, true)
    if req then notes[#notes + 1] = req end
    SetPin(d, src, qitem)
    local cpc, unp = ns:StepCraftCost(prof, s)
    if cpc and unp == 0 then
        local chance = ns:SkillChance(skill, s, live)
        notes[#notes + 1] = (L["|cffffd100Cost:|r %s per craft%s"]):format(ns.FormatMoney(cpc),
            (chance > 0 and skill >= s.from and skill < s.to) and (L[", ~%s per skill point"]):format(ns.FormatMoney(cpc / chance)) or "")
    elseif cpc then
        notes[#notes + 1] = (L["|cff888888Cost: %d reagent(s) have no price yet - scan at the Auction House.|r"]):format(unp)
    end
    if s.group then
        local opts = ns:OptionCosts(prof, s.group)
        local lines = { "|cffffd100" .. L["Options for this range"] .. "|r " .. L["(cost of the remaining crafts):"] }
        for _, o in ipairs(opts) do
            local price = o.unpriced > 0 and ("|cff888888" .. L["needs prices"] .. "|r") or ns.FormatMoney(o.cost)
            local mark = o.cheapest and (" |cff40ff40" .. L["<- cheapest"] .. "|r") or ""
            local cur = (ns:GetChoice(prof, s.group) == o.option) and "|cffffa020>|r " or "  "
            local hard = (o.ease == 2 and (" |cffff9060" .. L["(drop recipe)"] .. "|r")) or (o.ease == 1 and (" |cff80c0ff" .. (o.easeKind == "Quest" and L["(quest recipe)"] or L["(vendor recipe)"]) .. "|r")) or ""
            lines[#lines + 1] = ("%s%s: %s%s%s"):format(cur, ns:GT(o.option), price, hard, mark)
        end
        lines[#lines + 1] = "|cff888888" .. L["> is the option you're following. The cheapest one gets a green $ in the Guide; Use Option switches to this one, Pick cheapest $ switches every range."] .. "|r"
        notes[#notes + 1] = table.concat(lines, "\n")
    end
    if yield and yield > 1 then notes[#notes + 1] = (L["Makes %d per craft."]):format(yield) end
    if s.note then notes[#notes + 1] = ns:GT(s.note) end
    d.qtyRow:Show()
    if s.untested then notes[#notes + 1] = "|cffffa040" .. L["The guide marks this range as untested on Forever (based on Classic or game data)."] .. "|r" end
    d.url:Hide()
    SetNotes(d, table.concat(notes, "\n\n"), last)

    -- buttons
    d.btnShow:Show()
    d.btnShow:SetEnabled(ns:GetRecipeID(prof, s) ~= nil)
    d.btnShow:SetScript("OnClick", function() ns:OpenRecipe(prof, s) end)

    SetupCraftControls(d, prof, s, "s" .. s.index)

    d.btnOpt:Show()
    if s.optional then
        local on = ns:IsOptionalOn(prof, s)
        d.btnOpt:SetText(on and L["Skip Step"] or L["Include Step"])
        d.btnOpt:SetEnabled(true)
        d.btnOpt:SetScript("OnClick", function() ns:SetOptional(prof, s, not on) ns:RefreshUI() end)
    elseif s.group then
        d.btnOpt:SetText(active and L["Selected"] or L["Use Option"])
        d.btnOpt:SetEnabled(not active)
        d.btnOpt:SetScript("OnClick", function() ns:SetChoice(prof, s.group, s.option) ns:RefreshUI() end)
    else
        d.btnOpt:SetText(L["Shop Step"])
        d.btnOpt:SetEnabled(true)
        d.btnOpt:SetScript("OnClick", function() ns:ShopFor(s, d.qty) end)
    end
end

local function ShowCandidateDetail(f, d, prof, c)
    local skill = ns:GetSkill(prof)
    local s = c.pseudo
    local live = c.live
    d.icon:SetTexture((live and live.icon) or prof.icon)
    d.tipProf, d.tipName, d.tipLive, d.tipItem = prof, c.name, live, nil
    d.name:SetText(ns:RN(c.name))
    d.sub:SetText(c.unlearned and (L["Learn from: "] .. (ns:LS(c.source) or L["Trainer"])) or (ns:LS(L[c.source or ""]) or ""))
    local learned = live and live.learned
    local status = learned and "|cff40ff40Known|r" or (live and "|cffff6060Not learned yet|r" or "|cff999999Not seen in your recipe list|r")
    local listName = (f.mode == "profit" and "most profitable") or "cheapest you can make"
    if c.unlearned then
        d.lines[1]:SetText(status .. (c.learnAt and (L["  -  learnable at %s%d|r (you have %d)"]):format(skill >= c.learnAt and "|cff40ff40" or "|cffff8060", c.learnAt, skill) or ""))
    elseif c.all then
        d.lines[1]:SetText((L["%s  -  you can make %d"]):format(status, c.craftable or 0))
    else
        d.lines[1]:SetText((L["#%d %s at skill %d  -  %s"]):format(f.candRank or 0, listName, skill, status))
    end
    local ctext = ("%d%%"):format(math.floor(c.chance * 100 + 0.5))
    if c.diff and ns.DIFF_COLORS[c.diff] then ctext = colorize(ctext .. " (" .. (ns.DIFF_NAMES[c.diff]:match("^(%a+)") or "") .. ")", unpack(ns.DIFF_COLORS[c.diff])) end
    d.lines[2]:SetText(L["Skill-up chance: "] .. ctext)
    if c.unpriced > 0 then
        d.lines[3]:SetText((L["|cff888888%d reagent(s) have no price yet - scan at the Auction House.|r"]):format(c.unpriced))
    else
        d.lines[3]:SetText((L["Cost: %s per craft, |cffffffff%s|r per skill point"]):format(ns.FormatMoney(c.cost), ns.FormatMoney(c.perPoint)))
    end
    local t = c.t
    if c.resaleEach then
        local profit = c.profit and ((L["  |  %s per craft after mats"]):format(c.profit >= 0 and ("|cff40ff40+" .. ns.FormatMoney(c.profit) .. "|r") or ("|cffff6060-" .. ns.FormatMoney(-c.profit) .. "|r"))) or ""
        d.lines[4]:SetText((L["Sells for %s each after the 5%% AH cut%s"]):format(ns.FormatMoney(c.resaleEach), profit))
    elseif f.mode == "profit" then
        d.lines[4]:SetText(L["|cff888888No Auction House price for the crafted item yet.|r"])
    elseif t and (t.yellow or t.grey) then
        d.lines[4]:SetText((L["Guide thresholds: %s%s%s"]):format(t.learn and (L["learn "] .. t.learn .. ", ") or "",
            t.yellow and (L["yellow "] .. t.yellow) or "", t.grey and (L[", grey "] .. t.grey) or ""))
    else
        d.lines[4]:SetText("")
    end

    local reagents = c.reagents
    d.reagHeader:Show()
    d.reagHint:Show()
    -- Profit and All aren't about leveling: show what one craft needs
    local perCraft = (f.mode == "profit" or f.mode == "all")
    local mult = perCraft and 1 or s.crafts
    d.reagHeader:SetText(perCraft and L["Reagents per craft"] or (L["Reagents for the next ~5 points (%d crafts)"]):format(s.crafts))
    local last = d.reagHeader
    for i = 1, MAX_REAGENTS do
        local row, r = d.reag[i], reagents[i]
        if r then
            local total = r.qty * mult
            local have = ns:CountItem(r.id, r.name)
            row.id, row.label, row.vendor, row.need, row.missing = r.id, r.name, r.vendor, total, math.max(0, total - have)
            row.icon:SetTexture((r.id and C_Item.GetItemIconByID(r.id)) or QUESTION)
            local unit = ns:UnitCost(r.id, r.name, r.vendor)
            row.name:SetText(("%s |cff888888x%d|r %s"):format(ns:IN(r.name, r.id) or "Loading...", r.qty, unit and ("|cffaaaaaa" .. ns.ShortMoney(unit) .. "|r") or ""))
            row.count:SetText(("%s%d|r / %d"):format(have >= total and "|cff40ff40" or "|cffff6060", have, total))
            row:Show()
            last = row
        else
            row:Hide()
        end
    end
    d.qtyRow:Show()
    local notes = {}
    local src = ns:HowToLearn(prof, c.name, c.howToLearn)
    if src then notes[#notes + 1] = L["|cffffd100Recipe source:|r "] .. ns:LS(src) end
    local qitem = ns:RecipeQuestItem(prof, c.name)
    if qitem then notes[#notes + 1] = "|cffffd100" .. L["Quest item:"] .. "|r " .. ns:IN(qitem.name, qitem.id) .. L[" (hover the icon at the top right) - "] .. ns:GT(qitem.from) end
    local req = ns:RecipeRequirements(prof, c.name, true)
    if req then notes[#notes + 1] = req end
    SetPin(d, src, qitem)
    if ns:HasCooldown(c.name, live) then
        local left = ns:CooldownLeft(live)
        notes[#notes + 1] = "|cff80c0ff" .. L["Cooldown recipe"] .. "|r" .. (left and (left > 0 and (L[" - ready in %s"]):format(ns.FormatDuration(left)) or L[" - ready now"]) or "")
    end
    if c.step and c.step.note then notes[#notes + 1] = ns:GT(c.step.note) end
    if not learned then notes[#notes + 1] = src and L["You need to learn this recipe first."] or L["You need to learn this recipe first (trainer, vendor or Auction House)."] end
    notes[#notes + 1] = "|cff888888" .. L["Chance uses the game's skill-up color when your profession window has been opened, otherwise the guide's yellow/grey skill numbers. Costs use your saved Auction House and vendor prices."] .. "|r"
    d.url:Hide()
    SetNotes(d, table.concat(notes, "\n\n"), last)

    d.btnShow:Show()
    d.btnShow:SetEnabled(ns:GetRecipeID(prof, s) ~= nil)
    d.btnShow:SetScript("OnClick", function() ns:OpenRecipe(prof, s) end)
    SetupCraftControls(d, prof, s, c.key)
    d.btnOpt:Show()
    d.btnOpt:SetText(L["Shop These"])
    d.btnOpt:SetEnabled(true)
    d.btnOpt:SetScript("OnClick", function() ns:ShopFor(s, d.qty) end)
end

local function ShowTextDetail(d, icon, title, sub, body, url)
    d.icon:SetTexture(icon)
    d.tipProf, d.tipName, d.tipLive, d.tipItem = nil, nil, nil, nil
    d.btnPin:Hide()
    d.name:SetPoint("RIGHT", -10, 0)
    d.name:SetText(title)
    d.sub:SetText(sub or "")
    for i = 1, 4 do d.lines[i]:SetText("") end
    d.reagHeader:Hide()
    d.reagHint:Hide()
    for i = 1, MAX_REAGENTS do d.reag[i]:Hide() end
    d.btnShow:Hide()
    d.btnCraft:Hide()
    d.btnOpt:Hide()
    d.qtyRow:Hide()
    if url then
        d.url.value = url
        d.url:SetText(url)
        d.url:SetCursorPosition(0)
        d.url:Show()
    else
        d.url:Hide()
    end
    SetNotes(d, body, d.icon)
end

---------------------------------------------------------------------------
-- Main frame
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Minimalist view: one narrow column, with a small craft bar under the list
---------------------------------------------------------------------------
local MINI_H = 104

local function CreateMini(f)
    local m = CreateFrame("Frame", nil, f.left)
    m:SetHeight(MINI_H)
    m:SetPoint("BOTTOMLEFT", 6, 6)
    m:SetPoint("BOTTOMRIGHT", -6, 6)
    local line = m:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", 2, 0)
    line:SetPoint("TOPRIGHT", -2, 0)
    line:SetColorTexture(0.62, 0.50, 0.28, 0.6)
    m.icon = m:CreateTexture(nil, "ARTWORK")
    m.icon:SetSize(18, 18)
    m.icon:SetPoint("TOPLEFT", 4, -6)
    m.iconBtn = CreateFrame("Button", nil, m)
    m.iconBtn:SetAllPoints(m.icon)
    m.iconBtn:SetScript("OnEnter", function(self)
        if not m.tipName then return end
        ns:DefaultAnchorTooltip(self, m.tipName)
        ns:RecipeTooltip(GameTooltip, m.tipProf, m.tipName, m.tipLive)
        GameTooltip:Show()
    end)
    m.iconBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    m.name = ns.Font(m, "GameFontNormal")
    m.name:SetPoint("LEFT", m.icon, "RIGHT", 5, 0)
    m.name:SetPoint("RIGHT", -4, 0)
    m.name:SetWordWrap(false)
    m.reag = ns.Font(m, "GameFontHighlightSmall")
    m.reag:SetPoint("TOPLEFT", m.icon, "BOTTOMLEFT", 0, -4)
    m.reag:SetPoint("RIGHT", -4, 0)
    m.reag:SetWordWrap(false)
    m.btnCraft = ns.Button(m, L["Craft"], 120, 22)
    m.btnCraft:SetPoint("BOTTOMLEFT", 2, 2)
    m.btnShop = ns.Button(m, L["Shop"], 70, 22)
    m.btnShop:SetPoint("BOTTOMRIGHT", -2, 2)
    m.btnShop:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Shop for this"], 1, 1, 1)
        GameTooltip:AddLine(L["Search the Auction House for the first reagent you're missing. Turn off the minimalist view in Options for the full shopping list."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    m.btnShop:SetScript("OnLeave", GameTooltip_Hide)
    AddCraftControls(m, 0, 26)
    m.qtyRow.label:SetText("")
    m.qtyRow.label:SetWidth(1)
    m.qtyRow.minus:ClearAllPoints()
    m.qtyRow.minus:SetPoint("LEFT", 2, 0)
    m.qtyRow.queue:SetWidth(54)
    m.text = ns.Font(m, "GameFontHighlightSmall")
    m.text:SetPoint("TOPLEFT", m.reag, "BOTTOMLEFT", 0, -6)
    m.text:SetPoint("RIGHT", -4, 0)
    m.text:SetJustifyV("TOP")
    m:Hide()
    return m
end

local function ShowMini(f, m, prof, sel)
    local s = (sel.kind == "step" and sel.s) or (sel.kind == "cand" and sel.c.pseudo) or nil
    if not s then
        m.icon:SetTexture(sel.kind == "header" and "Interface\\Icons\\INV_Misc_Book_11" or prof.icon)
        m.tipName = nil
        m.name:SetText(sel.kind == "header" and ns:GT(sel.h.title) or (ns:PN(prof) .. L[" leveling guide"]))
        m.reag:SetText(sel.kind == "header" and (L["Trainer / milestone at skill "] .. sel.h.at) or L["Select a recipe to craft it."])
        m.text:SetText("")
        m.btnCraft:Hide() m.qtyRow:Hide() m.btnShop:Hide()
        return
    end
    m.text:SetText("")
    m.btnShop:Show()
    local live = (sel.kind == "cand" and sel.c.live) or ns:GetLiveInfo(prof, s)
    m.icon:SetTexture((live and live.icon) or prof.icon)
    m.tipProf, m.tipName, m.tipLive = prof, sel.kind == "cand" and sel.c.name or s.recipe, live
    m.name:SetText(ns:RN(sel.kind == "cand" and sel.c.name or s.recipe))
    local parts, missing = {}, nil
    for _, r in ipairs((ns:GetStepReagents(prof, s))) do
        local have = ns:BagCount(r.id, r.name)
        local col = have >= r.qty and "|cff40ff40" or "|cffff6060"
        if have < r.qty and not missing then missing = r end
        parts[#parts + 1] = ("%s%d/%d|r %s"):format(col, have, r.qty, r.name or "?")
    end
    m.reag:SetText(#parts > 0 and table.concat(parts, "  ") or L["|cff999999No reagents|r"])
    m.btnShop:SetEnabled(missing ~= nil)
    m.btnShop:SetScript("OnClick", function()
        if missing then ns:SearchAH({ id = missing.id, name = missing.name, need = missing.qty, missing = missing.qty - ns:BagCount(missing.id, missing.name) }) end
    end)
    SetupCraftControls(m, prof, s, (sel.kind == "cand" and sel.c.key) or ("s" .. s.index))
end

function ns:CreateMainFrame()
    if self.MainFrame then return self.MainFrame end
    local f = CreateFrame("Frame", "CraftSmartFrame", UIParent, "BackdropTemplate")
    self.MainFrame = f
    ns.SkinPanel(f, 0.96)
    f:SetSize(LEFT_W + MID_W + SHOP_W + 32, H)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    -- Drag anywhere on the window, including its top edge / banner row. Docked
    -- beside the game's or TSM's window, or inside the Professions page, it
    -- follows that window instead. In Replace WoW UI mode it can be moved too.
    f:SetScript("OnDragStart", function(self)
        if self.embedded or self.dockedTo then return end
        self:StartMoving()
        self.moving = true
    end)
    f:SetScript("OnDragStop", function(self)
        if not self.moving then return end
        self.moving = nil
        self:StopMovingOrSizing()
        local pos = ns:WindowPos()
        -- kept while the window stays open; saved for next time only with the
        -- "Remember window position" option (each mode remembers its own spot)
        -- moved while pushed aside by an NPC window: that spot is only for now
        local pushed = self.npcPushed
        if pushed then self.npcPushed = nil
        elseif self.panelSlot then self.slotSession = pos else self.freeSession = pos end
        -- always note the last spot, so turning the option on later still works
        if not pushed then ns:SaveWindowPos() end
        if ns.PlaceOptions then ns:PlaceOptions() end
    end)
    f:SetScript("OnShow", function(self)
        if ns.db and ns.db.trace then print("|cffd4a017CraftSmart trace|r: window shown", debugstack and debugstack(2, 5, 0) or "") end
        -- recipe lists: bring the recipe you were on back into view
        if ns.char.leftMode and ns.char.leftMode ~= "route" then self.scrollToCurrent = true end
        self:Refresh()
    end)
    f:SetScript("OnHide", function(self)
        self.browsing = nil
        if self.npcBeside then
            self.npcBeside = nil
            if UpdateUIPanelPositions and not InCombatLockdown() then pcall(UpdateUIPanelPositions) end
        end
        if self.creating then return end            -- the frame starts shown and is hidden once at creation
        self.standalone = nil
        local stack = debugstack and debugstack(2, 30, 0) or ""
        if ns.db and ns.db.trace then print("|cffd4a017CraftSmart trace|r: window hidden", debugstack and debugstack(2, 6, 0) or "") end
        -- The game's window manager sometimes hides CraftSmart while it swaps the
        -- Professions window around. Only you close it: the close button, Esc, /cs, the
        -- minimap button or closing the profession. So if it wasn't you, check a moment
        -- later whether the profession is still open, and if so bring CraftSmart back.
        local userClose = self.userClose or stack:find("CloseSpecialWindows") or stack:find("CloseAllWindows") or stack:find("CloseWindows") or stack:find("ToggleGameMenu")
        local wanted = ns.UIMode and (ns:UIMode() == "cs" or (ns.char.sideOpen ~= false and ns.char.layout == "side"))
        if not userClose and not self.hidingWithHost and not self.embedded and wanted
            and ns.ProfessionHost and ns:ProfessionHost() then
            local now = GetTime()
            if not self.reshowAt or now - self.reshowAt > 3 then self.reshowAt, self.reshows = now, 0 end
            self.reshows = (self.reshows or 0) + 1
            if self.reshows <= 5 then
                C_Timer.After(0.15, function()
                    if self:IsShown() then return end
                    if ns:ProfessionHost() then
                        self:Show()
                        ns:PositionMain()
                    elseif ns.bgHost then
                        ns:CloseBackgroundHost()   -- it was a real close after all
                    end
                end)
                return
            end
        end
        -- really closed: next time it opens at its default (or remembered) spot
        self.slotSession, self.freeSession = nil, nil
        if ns.OptionsFrame then ns.OptionsFrame:Hide() end
        if ns:IsSwitching() then return end           -- WoW UI / TSM switch in progress
        if ns.bgHost and not self.hidingWithHost then ns:CloseBackgroundHost() end
        -- closed by the user while the Professions window is still open: remember it
        if not self.embedded and not self.hidingWithHost and ns.char.layout == "side" and ns.ProfessionHost and ns:ProfessionHost() then
            ns.char.sideOpen = false
        end
        if ns.SetSideTabChecked then ns:SetSideTabChecked(false) end
    end)
    f.creating = true
    f:Hide()
    f.creating = nil
    tinsert(UISpecialFrames, "CraftSmartFrame")

    local logo = f:CreateTexture(nil, "ARTWORK")
    logo:SetSize(24, 24)
    logo:SetPoint("TOPLEFT", 12, -10)
    f.logo = logo
    f.title = ns.Font(f, "GameFontNormalLarge")
    f.title:SetPoint("LEFT", logo, "RIGHT", 6, 0)
    f.title:SetWordWrap(false)
    f.title:SetText(L["CraftSmart"])

    -- CraftSmart banner, centered in the header
    f.banner = f:CreateTexture(nil, "ARTWORK")
    f.banner:SetTexture("Interface\\AddOns\\CraftSmart\\Media\\CraftSmartBanner")
    f.banner:SetTexCoord(0, 310 / 512, 0, 78 / 128)
    f.banner:SetSize(155, 39)
    f.banner:SetPoint("TOP", f, "TOP", 0, -3)

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function() f.userClose = true f:Hide() f.userClose = nil end)
    f.close = close

    -- profession tabs
    f.tabs = {}
    for _, key in ipairs(ns.order) do
        local prof = ns.professions[key]
        local b = CreateFrame("Button", nil, f)
        b:SetSize(28, 28)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
        b.icon:SetTexture(prof.icon)
        b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        b.selTex = b:CreateTexture(nil, "OVERLAY")
        b.selTex:SetPoint("TOPLEFT", -3, 3)
        b.selTex:SetPoint("BOTTOMRIGHT", 3, -3)
        b.selTex:SetTexture("Interface\\Buttons\\CheckButtonHilight")
        b.selTex:SetBlendMode("ADD")
        b:SetScript("OnClick", function()
            ns.char.selected = key
            -- no profession window to open (not learned, or in combat): show the guide from saved data
            f.browsing = key
            f.scrollToCurrent = true
            ns:RefreshUI()
        end)
        b.ShowTooltip = function(self, owner)
            GameTooltip:SetOwner(owner or self, "ANCHOR_BOTTOM")
            GameTooltip:SetText(ns:PN(prof))
            local lvl, max, known = ns:GetSkill(prof)
            if known then GameTooltip:AddLine((L["Skill %d / %d"]):format(lvl, max), 1, 1, 1)
            else GameTooltip:AddLine(L["Not learned on this character"], 0.6, 0.6, 0.6) end
            GameTooltip:Show()
        end
        b:SetScript("OnEnter", function(self)
            -- a secure overlay lets the click cast the profession (opening its page)
            if not ns:PlaceCastOverlay(self, key) then self:ShowTooltip() end
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        f.tabs[key] = b
    end
    f.tabOrder = ns.order

    -- skill bar
    local bar = CreateFrame("StatusBar", nil, f, "BackdropTemplate")
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(0.2, 0.55, 0.2)
    bar:SetHeight(16)
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.6)
    bar.text = ns.Font(bar, "GameFontHighlightSmall", "CENTER")
    bar.text:SetPoint("CENTER")
    f.bar = bar

    -- panels
    local left = CreateFrame("Frame", nil, f, "BackdropTemplate")
    ns.SkinPanel(left, 0.75)
    left:SetWidth(LEFT_W)
    f.left = left
    f.route = ns.CreateScrollList(left, ROW_H, CreateRouteRow, UpdateRouteRow)
    f.route.sf:SetPoint("TOPLEFT", 6, -56)
    local search = CreateFrame("EditBox", nil, left, "SearchBoxTemplate")
    search:SetHeight(20)
    search:SetPoint("TOPLEFT", 14, -31)
    search:SetPoint("TOPRIGHT", -8, -31)
    search:SetAutoFocus(false)
    if type(search.Instructions) == "table" then search.Instructions:SetText(L["Search recipes"]) end
    function f:SetSearch(text)
        local t = (text or ""):match("^%s*(.-)%s*$"):lower()
        t = t ~= "" and t or nil
        if t == ns.searchText then return end
        ns.searchText = t
        self.searchChanged = true
        ns:RefreshUI()
    end
    search:HookScript("OnTextChanged", function(self) f:SetSearch(self:GetText()) end)
    search:HookScript("OnEnterPressed", function(self) self:ClearFocus() end)
    search:HookScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
    f.search = search
    local function setMode(m)
        -- each list remembers its own selection, so switching back returns to it
        local key, old = ns:GetSelectedProf().key, ns.char.leftMode or "route"
        local saved = ns.char.modeSel or {}
        ns.char.modeSel = saved
        saved[old] = saved[old] or {}
        saved[old][key] = ns.char.sel[key]
        ns.char.leftMode = m
        f.scrollToCurrent = true
        ns.char.sel[key] = saved[m] and saved[m][key] or nil
        ns:RefreshUI()
    end
    f.modeRoute = ns.Button(left, L["Guide"], 50, 20, function() setMode("route") end)
    f.modeRoute:SetPoint("TOPLEFT", 8, -7)
    f.modeCheap = ns.Button(left, L["Have Mats"], 78, 20, function() setMode("mats") end)
    f.modeCheap:SetPoint("LEFT", f.modeRoute, "RIGHT", 2, 0)
    f.modeAll = ns.Button(left, L["Learned"], 60, 20, function() setMode("all") end)
    f.modeAll:SetPoint("LEFT", f.modeCheap, "RIGHT", 2, 0)
    f.modeProfit = ns.Button(left, L["Profit"], 50, 20, function() setMode("profit") end)
    f.modeProfit:SetPoint("LEFT", f.modeAll, "RIGHT", 2, 0)
    f.modeLearn = ns.Button(left, L["All"], 36, 20, function() setMode("learn") end)
    f.modeLearn:SetPoint("LEFT", f.modeProfit, "RIGHT", 2, 0)
    local function modeTip(btn, title, text)
        btn:SetMotionScriptsWhileDisabled(true)
        btn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(title, 1, 1, 1)
            GameTooltip:AddLine(text, nil, nil, nil, true)
            GameTooltip:Show()
        end)
        btn:SetScript("OnLeave", GameTooltip_Hide)
    end
    modeTip(f.modeRoute, L["Guide"], L["The guide's 1-300 leveling path for this profession, with trainers, the recipe to craft now (>) and alternative recipes for each skill range."])
    modeTip(f.modeCheap, L["Have Mats"], L["Recipes you know that still give skill-ups and that you have every reagent for in your bags. Cheapest per skill point first; the number on the right is how many you can make.\n\nOptions can list every recipe you have the mats for instead (always on for professions without a guide)."])
    modeTip(f.modeAll, L["Learned"], L["Every recipe you know, grouped like the game's recipe list. Click a section to collapse it. The number on the right is how many you can make from your bags."])
    modeTip(f.modeLearn, L["All"], L["Every recipe you don't know yet, the skill level you can learn it at (green: you can learn it now) and where to get it: trainer, vendor, quest or drop. Click one to see the source and set a map pin on the vendor or quest giver. Recipes only the other faction can get are left out.\n\nOpen your profession window once so CraftSmart knows which recipes you have."])
    modeTip(f.modeProfit, L["Profit"], L["Every recipe you know, whether or not you have the mats, with what the result sells for on the Auction House after the 5% cut (right) and the money you'd make per craft after buying the mats (left). Most money back first; recipes you have no mats for are dimmed."])
    f.leftAction = ns.Button(left, L["Cheapest $"], 74, 20)
    f.leftAction:SetPoint("LEFT", f.modeLearn, "RIGHT", 4, 0)
    f.leftAction:SetScript("OnClick", function() ns:PickCheapestOptions(ns:GetSelectedProf()) end)
    f.leftAction:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Pick cheapest options"], 1, 1, 1)
        GameTooltip:AddLine(L["For every range where the guide offers alternatives, switch to the one that costs least at your prices. Green $ marks the cheapest option."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    f.leftAction:SetScript("OnLeave", GameTooltip_Hide)
    f.route.sf:SetPoint("BOTTOMRIGHT", -26, 6)

    f.detail = CreateDetail(f)
    f.detail:SetPoint("TOPLEFT", left, "TOPRIGHT", 6, 0)
    f.detail:SetPoint("BOTTOMLEFT", left, "BOTTOMRIGHT", 6, 0)
    f.detail:SetWidth(MID_W)
    f.mini = CreateMini(f)
    f.overview = ns:CreateOverview(f)
    f.overview:SetPoint("TOPLEFT", f.left, "TOPLEFT", 0, 0)
    f.overview:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 10)

    f.shop = ns:CreateShopPanel(f, false)
    f.shop:SetPoint("TOPLEFT", f.detail, "TOPRIGHT", 6, 0)
    f.shop:SetPoint("BOTTOMLEFT", f.detail, "BOTTOMRIGHT", 6, 0)
    f.shop:SetWidth(SHOP_W)

    f.queue = ns:CreateQueuePanel(f)
    f.queue:SetPoint("TOPLEFT", f.detail, "TOPRIGHT", 6, 0)
    f.queue:SetPoint("BOTTOMLEFT", f.detail, "BOTTOMRIGHT", 6, 0)
    f.queue:SetWidth(SHOP_W)

    -- Shopping / Queue switch (shown on whichever panel is visible)
    local function viewButtons(panel)
        local shopB = ns.Button(panel, L["Shopping"], 78, 20, function() ns.char.rightView = "shop" f:UpdateLayout() ns:RefreshUI() end)
        shopB:SetPoint("TOPLEFT", 8, -6)
        local queueB = ns.Button(panel, L["Queue"], 54, 20, function() ns.char.rightView = "queue" f:UpdateLayout() ns:RefreshUI() end)
        queueB:SetPoint("LEFT", shopB, "RIGHT", 2, 0)
        queueB:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(L["Craft queue"], 1, 1, 1)
            local n = ns:QueueCount()
            GameTooltip:AddLine(n > 0 and (L["%d recipe(s) queued."]):format(n) or L["Nothing queued yet - use Queue next to a recipe's amount."], nil, nil, nil, true)
            GameTooltip:Show()
        end)
        queueB:SetScript("OnLeave", GameTooltip_Hide)
        panel.viewShop, panel.viewQueue = shopB, queueB
    end
    viewButtons(f.shop)
    viewButtons(f.queue)
    f.shop.title:Hide()
    f.shop.modeMaxW = SHOP_W - 152   -- room left of it for the Shopping/Queue switch

    f.shopToggle = ns.Button(f, "", 118, 20, function()
        ns.char.showShop = not ns.char.showShop
        f:UpdateLayout()
        f:Refresh()
    end)
    f.shopToggle:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(L["Shopping list & craft queue"], 1, 1, 1)
        GameTooltip:AddLine(ns.char.showShop ~= false and L["Hide the right-hand column to make the window narrower."] or L["Show the right-hand column. Switch between the shopping list and the craft queue with the buttons at its top."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    f.shopToggle:SetScript("OnLeave", GameTooltip_Hide)
    f.optionsBtn = ns.Button(f, L["Options"], 64, 20, function() ns:ToggleOptions() end)
    f.optionsBtn:SetPoint("RIGHT", f.shopToggle, "LEFT", -4, 0)
    f.optionsBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Options"], 1, 1, 1)
        GameTooltip:AddLine(L["Minimap and broker buttons, and what CraftSmart shows."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    f.optionsBtn:SetScript("OnLeave", GameTooltip_Hide)
    f.wowBtn = ns.Button(f, L["WoW UI"], 86, 20, function() ns:ShowWowUI() end)
    f.wowBtn:SetPoint("RIGHT", f.optionsBtn, "LEFT", -4, 0)
    f.wowBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if ns:UIMode() ~= "wow" then
            GameTooltip:SetText(L["WoW UI"], 1, 1, 1)
            GameTooltip:AddLine(L["Show the game's Professions window, with CraftSmart beside it."], nil, nil, nil, true)
        else
            GameTooltip:SetText(L["Hide WoW UI"], 1, 1, 1)
            GameTooltip:AddLine(L["Hide the game's Professions window and craft from CraftSmart only."], nil, nil, nil, true)
        end
        GameTooltip:Show()
    end)
    f.wowBtn:SetScript("OnLeave", GameTooltip_Hide)
    f.wowBtn:Hide()
    f.tsmBtn = ns.Button(f, "TSM", 76, 20, function() ns:Trace("TSM button pressed") ns:ToggleTSMUI() end)
    f.tsmBtn:SetPoint("RIGHT", f.wowBtn, "LEFT", -4, 0)
    f.tsmBtn.ShowTooltip = function(self, owner)
        GameTooltip:SetOwner(owner or self, "ANCHOR_TOP")
        if ns:UIMode() ~= "tsm" then
            GameTooltip:SetText("TSM", 1, 1, 1)
            GameTooltip:AddLine(L["Use TradeSkillMaster's crafting window, with CraftSmart beside it."], nil, nil, nil, true)
            if self.openKey then
                GameTooltip:AddLine(L["No profession is open yet: this opens "] .. (ns.professions[self.openKey] and ns.professions[self.openKey].name or "it") .. L[" in TSM's window."], 0.6, 0.8, 1, true)
            end
        else
            GameTooltip:SetText(L["Hide TSM"], 1, 1, 1)
            GameTooltip:AddLine(L["Close TSM's crafting window and craft from CraftSmart only."], nil, nil, nil, true)
        end
        GameTooltip:Show()
    end
    -- no profession open yet (e.g. the overview page): the click opens the selected
    -- profession (secure cast), then switches to TSM once it's open
    f.tsmBtn.onOverlayClick = function()
        ns:Trace("TSM pressed: opening the profession first")
        ns.pendingTSM = GetTime()
        ns.char.uiMode = "tsm"
        ns:WatchPendingTSM()
    end
    f.tsmBtn:SetScript("OnEnter", function(self)
        if self.openKey and ns:PlaceCastOverlay(self, self.openKey, true) then return end
        self:ShowTooltip()
    end)
    f.tsmBtn:SetScript("OnLeave", GameTooltip_Hide)
    f.tsmBtn:Hide()

    -- Window mode has its own title bar; embedded mode (inside the Professions
    -- window's CraftSmart tab) drops it and uses the Blizzard frame's chrome.
    function f:ApplyLayout()
        local emb = self.embedded
        -- minimalist view: banner row, then a row of profession icons and buttons
        local mini = ns:IsMinimal() and not emb
        -- normal view: banner row; then the profession name with the buttons on the
        -- right; then the profession icons. Nothing moves when the list is hidden.
        local top = emb and -6 or (mini and -80 or -112)
        self.banner:ClearAllPoints()
        self.banner:SetPoint("TOP", self, "TOP", 0, mini and -3 or -6)
        self.logo:ClearAllPoints()
        self.logo:SetPoint("TOPLEFT", 12, -50)
        self.logo:SetShown(not emb and not mini)
        self.title:SetShown(not emb and not mini)
        self.close:SetShown(not emb)
        self.bar:ClearAllPoints()
        self.bar:SetPoint("TOPLEFT", 12, top - 2)
        self.bar:SetPoint("TOPRIGHT", emb and (ns:IsMinimal() and -80 or -196) or -12, top - 2)
        self.shopToggle:ClearAllPoints()
        if emb then self.shopToggle:SetPoint("TOPRIGHT", -10, top) else self.shopToggle:SetPoint("TOPRIGHT", -12, -52) end
        self.left:ClearAllPoints()
        self.left:SetPoint("TOPLEFT", 10, top - 22)
        self.left:SetPoint("BOTTOMLEFT", 10, 10)
    end

    function f:SetEmbedded(page)
        self.embedded = page
        self:SetParent(page or UIParent)
        self:ClearAllPoints()
        for i = #UISpecialFrames, 1, -1 do
            if UISpecialFrames[i] == "CraftSmartFrame" then table.remove(UISpecialFrames, i) end
        end
        if page then
            self:SetFrameStrata(page:GetFrameStrata())
            self:SetFrameLevel((page:GetFrameLevel() or 1) + 2)
            self:SetToplevel(false)
            self:SetMovable(false)
            self:SetPoint("TOPLEFT", page, "TOPLEFT", 6, -58)
            self:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 6, 6)
        else
            self:SetFrameStrata("HIGH")
            self:SetToplevel(true)
            self:SetMovable(true)
            self:SetHeight(H)
            tinsert(UISpecialFrames, "CraftSmartFrame")
        end
        self:ApplyLayout()
        self:UpdateLayout()
    end

    function f:UpdateLayout()
        local minimal = ns:IsMinimal()
        self.minimal = minimal
        -- the banner needs the full-width header (no room in the narrow minimalist window)
        -- (or with the shopping list hidden, where the header is too short)
        self.banner:SetShown(not self.embedded)
        self.detail:SetShown(not minimal)
        self.mini:SetShown(minimal)
        self.shopToggle:SetShown(not minimal)
        self.optionsBtn:ClearAllPoints()
        self.wowBtn:ClearAllPoints()
        self.tsmBtn:ClearAllPoints()
        if minimal and not self.embedded then
            -- second header row, right side; narrower buttons
            self.optionsBtn:SetWidth(60) self.wowBtn:SetWidth(80) self.tsmBtn:SetWidth(64)
            self.optionsBtn:SetPoint("TOPRIGHT", -12, -52)
        else
            self.optionsBtn:SetWidth(64) self.wowBtn:SetWidth(86) self.tsmBtn:SetWidth(76)
            if minimal then self.optionsBtn:SetPoint("TOPRIGHT", -10, -6)
            else self.optionsBtn:SetPoint("RIGHT", self.shopToggle, "LEFT", -4, 0) end
        end
        self.wowBtn:SetPoint("RIGHT", self.optionsBtn, "LEFT", -4, 0)
        self.tsmBtn:SetPoint("RIGHT", self.wowBtn, "LEFT", -4, 0)
        self.route.sf:SetPoint("BOTTOMRIGHT", -26, minimal and (MINI_H + 10) or 6)
        local show = ns.char.showShop ~= false and not minimal
        local queueView = ns.char.rightView == "queue"
        self.shop:SetShown(show and not queueView)
        self.queue:SetShown(show and queueView)
        local extra = (ns.HasTSM and ns:HasTSM()) and 80 or 0
        self.left:SetWidth(minimal and (LEFT_W + 58 + extra) or LEFT_W)
        self:SetWidth(minimal and (LEFT_W + 80 + extra) or (LEFT_W + MID_W + 22 + (show and (SHOP_W + 6) or 0)))
        self.shopToggle:SetText(show and L["Shop/Queue <<"] or L["Shop/Queue >>"])
        self:ApplyLayout()
        -- professions overview (no profession open): it covers the lists and panels
        if self.overviewOn then
            for _, p in ipairs({ self.left, self.detail, self.mini, self.shop, self.queue }) do p:Hide() end
            self.shopToggle:Hide()
            self.overview:Show()
        else
            self.overview:Hide()
            self.left:Show()
        end
        if self.embedded and ns.ResizeProfessionsForPage then ns:ResizeProfessionsForPage() end
    end

    -- the overview shows while CraftSmart is open without an open profession
    function f:CheckOverview()
        local on = not self.embedded and not ns:ProfessionOpen() and not ns:IsSwitching()
            and not (self.browsing and self.browsing == ns.char.selected)
        if on ~= (self.overviewOn or false) then
            self.overviewOn = on or nil
            self:UpdateLayout()
        end
        if on then self.overview:Refresh() end
        return on
    end

    function f:Refresh()
        local prof = ns:GetSelectedProf()
        if not prof then return end
        self.prof = prof
        self.skill = ns:GetSkill(prof)
        self.cur = ns:CurrentStep(prof)
        local mode = ns.char.leftMode
        if mode ~= "mats" and mode ~= "profit" and mode ~= "all" and mode ~= "learn" then mode = "route" end
        -- no leveling guide (Herbalism, Skinning, Fishing): Guide is greyed out
        if prof.noGuide and #(prof.trainers or {}) == 0 and mode == "route" then mode = "all" end
        self.mode = mode
        local cheapMode = mode ~= "route"
        self.allRows = (mode == "all" and ns:GetAllList(prof)) or (mode == "learn" and ns:GetLearnList(prof)) or nil
        if self.allRows then
            self.cands = {}
            for _, r in ipairs(self.allRows) do if r.kind == "cand" then self.cands[#self.cands + 1] = r.c end end
        else
            self.cands = (mode == "mats" and ns:GetHaveMatsList(prof)) or (mode == "profit" and ns:GetProfitList(prof)) or nil
        end
        self.cheapOpt = (not cheapMode) and ns:CheapestOptionMap(prof) or nil
        if cheapMode and not ns.char.sel[prof.key] and self.cands[1] then ns.char.sel[prof.key] = self.cands[1].key end
        self.selection = ns:GetSelection(prof)
        if cheapMode and self.selection.kind ~= "cand" and self.cands[1] then
            ns.char.sel[prof.key] = self.cands[1].key
            self.selection = ns:GetSelection(prof)
        end
        self.modeRoute:SetEnabled(mode ~= "route" and not (prof.noGuide and #(prof.trainers or {}) == 0))
        self.modeCheap:SetEnabled(mode ~= "mats")
        self.modeProfit:SetEnabled(mode ~= "profit")
        self.modeAll:SetEnabled(mode ~= "all")
        self.modeLearn:SetEnabled(mode ~= "learn")
        self.leftAction:Hide()
        -- no professions on this character: the overview says so, under CraftSmart's own name
        local none = not next(ns.char.skills) and not ns:OptOn("allProfs") and not self.browsing
        self.logo:SetTexture(none and "Interface\\AddOns\\CraftSmart\\Media\\CraftSmartIcon" or prof.icon)
        self.title:SetText(self.minimal and "" or (none and L["CraftSmart"] or ns:PN(prof)))

        local prev = self.title
        -- shrink the profession icons when they wouldn't fit in one row (all professions shown)
        local count = 0
        for _, key in ipairs(self.tabOrder) do
            if not self.embedded and (ns.char.skills[key] ~= nil or (key == prof.key and not none) or ns:OptOn("allProfs")) then count = count + 1 end
        end
        local avail = (self:GetWidth() or 0) - 24
        local size = 28
        if count > 0 and avail > 0 then size = math.max(18, math.min(28, math.floor((avail + 4) / count) - 4)) end
        for _, key in ipairs(self.tabOrder) do
            local b = self.tabs[key]
            local learned = ns.char.skills[key] ~= nil
            local show = not self.embedded and (learned or (key == prof.key and not none) or ns:OptOn("allProfs"))
            b:SetShown(show)
            if show then
                b:SetSize(size, size)
                b.icon:SetDesaturated(not learned and next(ns.char.skills) ~= nil)
                b.icon:SetAlpha((learned or not next(ns.char.skills)) and 1 or 0.7)
                b:ClearAllPoints()
                if prev == self.title and self.minimal then
                    b:SetPoint("TOPLEFT", self, "TOPLEFT", 12, -48)   -- minimalist: icons on the second row
                elseif prev == self.title and not self.embedded then
                    b:SetPoint("TOPLEFT", self, "TOPLEFT", 12, -80)   -- normal: icons under the profession name
                else
                    b:SetPoint("LEFT", prev, "RIGHT", prev == self.title and 14 or 4, 0)
                end
                b.selTex:SetShown(key == prof.key)
                prev = b
            end
        end

        local lvl, max, known = ns:GetSkill(prof)
        self.bar:SetMinMaxValues(0, (max and max > 0) and max or 300)
        self.bar:SetValue(lvl)
        local next = ""
        if known then
            self.bar.text:SetText(("%s %d / %d%s"):format(ns:PN(prof), lvl, max, next))
        else
            self.bar.text:SetText(none and L["No professions learned yet"] or (ns:PN(prof) .. L[" - not learned on this character"] .. next))
        end

        if self:CheckOverview() then return end

        local data = {}
        -- the next rank, when you can train it now (or where to learn a profession you don't have)
        local trainRow, learnIt = ns:RankToTrain(prof)
        if trainRow then data[#data + 1] = { kind = "header", h = trainRow, ready = true, learn = learnIt } end
        if ns:Opt("notesRow") then data[#data + 1] = { kind = "info" } end
        local showAlts, showDone, showTrainers = ns:Opt("alts"), ns:Opt("finished"), ns:Opt("trainers")
        local skill = self.skill or 0
        local hi, curIndex = 1, nil
        for _, s in ipairs(prof.steps) do
            while prof.trainers[hi] and s.from >= prof.trainers[hi].at do
                if showTrainers and (showDone or prof.trainers[hi].at > skill) then
                    data[#data + 1] = { kind = "header", h = prof.trainers[hi] }
                end
                hi = hi + 1
            end
            local active = ns:IsActive(prof, s)
            local hide = (not showAlts and not active) or (not showDone and active and skill >= s.to)
            if s == self.cur or ns.searchText then hide = false end
            if not hide then
                data[#data + 1] = { kind = "step", s = s }
                if s == self.cur then curIndex = #data end
            end
        end
        while prof.trainers[hi] do
            if showTrainers then data[#data + 1] = { kind = "header", h = prof.trainers[hi] } end
            hi = hi + 1
        end
        if cheapMode then
            data, curIndex = {}, nil
            for i, c in ipairs(self.cands) do
                data[#data + 1] = { kind = "cand", c = c }
                if self.selection.kind == "cand" and self.selection.c == c then self.candRank = i end
            end
            if self.allRows then data = self.allRows end
            -- scroll back to the selected recipe (e.g. when the window is reopened)
            if self.selection.kind == "cand" then
                for i, r in ipairs(data) do
                    if r.kind == "cand" and r.c == self.selection.c then curIndex = i break end
                end
            end
            if #data == 0 then
                data[1] = { kind = "msg", text = L[mode == "learn"
                    and "No recipes left to learn that CraftSmart knows of. Open your profession window once so CraftSmart can see which recipes you have."
                    or mode == "all"
                    and "Open your profession window once so CraftSmart can see the recipes you know."
                    or mode == "mats"
                    and "Nothing to craft from your bags right now. Open your profession window so CraftSmart can see your recipes, or check the Guide for what to buy."
                    or mode == "profit"
                    and "Open your profession window once so CraftSmart can see the recipes you know."
                    or "No known recipes that give skill-ups. Open your profession window so CraftSmart can see your recipes."] }
            end
        end
        if ns.searchText then
            local sel = self.selection
            data = ns:FilterRows(data, ns.searchText)
            curIndex = nil
            for i, r in ipairs(data) do
                if (r.kind == "cand" and sel.kind == "cand" and r.c == sel.c) or (r.kind == "step" and r.s == self.cur) then curIndex = i break end
            end
            if #data == 0 then data[1] = { kind = "msg", text = (L["No recipes match \"%s\"."]):format(ns.searchText) } end
        end
        self.route:SetData(data)
        if self.searchChanged then
            self.searchChanged = nil
            self.route.sf:SetVerticalScroll(0)
        end
        if self.scrollToCurrent then
            self.scrollToCurrent = nil
            local idx = curIndex
            C_Timer.After(0, function() if idx then self.route:ScrollToIndex(idx) end end)
        end

        local d, sel = self.detail, self.selection
        if sel.kind == "cand" then
            ShowCandidateDetail(self, d, prof, sel.c)
        elseif sel.kind == "step" then
            ShowStepDetail(self, d, prof, sel.s)
        elseif sel.kind == "header" then
            ShowTextDetail(d, "Interface\\Icons\\INV_Misc_Book_11", ns:GT(sel.h.title), L["Trainer / milestone at skill "] .. sel.h.at, ns:RankDetailText(prof, sel.h))
            SetPin(d, ns:TrainerNames(prof, sel.h))
        else
            local body = {}
            body[#body + 1] = "|cffffd100" .. L["What changed compared to Classic"] .. "|r"
            for _, c in ipairs(prof.changes or {}) do body[#body + 1] = "- " .. ns:GT(c) end
            body[#body + 1] = ""
            body[#body + 1] = "|cffffd100" .. L["How to use"] .. "|r"
            body[#body + 1] = "- " .. L["The |cffffa020>|r arrow marks the recommended recipe for your current skill. Colors match your in-game skill-up chance once the profession window has been opened."]
            body[#body + 1] = "- " .. L["Grey 'alt' rows are alternatives - select one and press Use Option."]
            body[#body + 1] = "- " .. L["Reagent counts switch from guide data to live game data after you open your profession window."]
            body[#body + 1] = "- " .. L["The Shopping list totals every reagent you still need. At the Auction House, click an item to search and pre-fill the quantity."]
            body[#body + 1] = "- " .. L["|cff40ff40$|r marks the cheapest of the guide's alternatives at your saved prices; 'Pick cheapest $' switches them all. The Cheapest tab ranks every recipe that still gives you skill by cost per skill point."]
            body[#body + 1] = ""
            body[#body + 1] = "|cff888888" .. L["Route data adapted from wow-professions.com's Forever guides (first written on the beta; higher ranges are still being tested on live). Copy the link below to read the full guide."] .. "|r"
            ShowTextDetail(d, prof.icon, ns:PN(prof) .. L[" leveling guide"], L["1-300 route for WoW: Forever"], table.concat(body, "\n"), prof.source)
        end

        if self.minimal then ShowMini(self, self.mini, prof, sel) end
        if self.shop:IsShown() then self.shop:Refresh() end
        if self.queue:IsShown() then self.queue:Refresh() end
        local qn = ns:QueueCount()
        for _, panel in ipairs({ self.shop, self.queue }) do
            panel.viewQueue:SetText(L["Queue"])
            panel.viewShop:SetEnabled(ns.char.rightView == "queue")
            panel.viewQueue:SetEnabled(ns.char.rightView ~= "queue")
        end
    end

    f:ApplyLayout()
    f:UpdateLayout()
    return f
end

-- The window's top-left corner as a UIParent anchor. Worked out from where it
-- actually is on screen, so it doesn't matter what the game anchored it to
-- after dragging.
function ns:WindowPos()
    local f = self.MainFrame
    local l, t = f and f:GetLeft(), f and f:GetTop()
    if not (l and t) then return nil end
    local ratio = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
    return { "TOPLEFT", "BOTTOMLEFT", l * ratio, t * ratio }
end

-- Remember where the window is now (used when "Remember window position" is on).
-- The Replace-WoW-UI spot and the free window each keep their own position.
function ns:SaveWindowPos()
    local f = self.MainFrame
    if not f or f.embedded or f.dockedTo or not f:IsShown() then return end
    local pos = self:WindowPos()
    if not pos then return end
    if f.panelSlot then self.char.slotPos = pos else self.char.pos = pos end
end

function ns:PositionMain()
    local f = self.MainFrame
    if not f or f.embedded then return end
    f:ClearAllPoints()
    local host = (ProfessionsFrame and ProfessionsFrame:IsShown() and ProfessionsFrame)
        or (TradeSkillFrame and TradeSkillFrame:IsShown() and TradeSkillFrame)
    -- docked: Esc closes the Professions window, which closes the panel with it
    for i = #UISpecialFrames, 1, -1 do
        if UISpecialFrames[i] == "CraftSmartFrame" then table.remove(UISpecialFrames, i) end
    end
    local target, kind
    if self.char.layout == "side" and host then target, kind = self:DockTarget() end
    f.dockedTo = target
    -- Replace WoW UI: sit where the game's Professions window would
    f.panelSlot = nil
    if self.UIMode and self:UIMode() == "cs" and (self.bgHost or (not host and self.char.layout == "side")) then
        target = nil
        f.dockedTo = nil
        f.panelSlot = true
        local left = UIParent.GetAttribute and tonumber(UIParent:GetAttribute("LEFT_OFFSET")) or 16
        local top = UIParent.GetAttribute and tonumber(UIParent:GetAttribute("TOP_OFFSET")) or -116
        local p = f.slotSession or (self.char.rememberPos and self.char.slotPos)
        if self.PushForNPCPanels and self:PushForNPCPanels(f, left or 16, top or -116) then
            -- an NPC window is open on the left and CraftSmart moved to its right
        else
            if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
            else f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left or 16, top or -116) end
        end
        tinsert(UISpecialFrames, "CraftSmartFrame")   -- Esc closes CraftSmart and the profession
        return
    end
    if not (self.char.layout == "side" and host) or self.bgHost then tinsert(UISpecialFrames, "CraftSmartFrame") end
    if target and kind == "blizzard" then
        f:SetPoint("TOPLEFT", target, "TOPRIGHT", self:SidePanelOffset(target), 0)
    elseif target then
        -- TSM (or another addon) replaced the Professions window: dock to its window
        f:SetPoint("TOPLEFT", target, "TOPRIGHT", 4, 0)
    elseif f.freeSession or (self.char.rememberPos and self.char.pos) then
        local p = f.freeSession or self.char.pos
        f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        f:SetPoint("CENTER")
    end
end

function ns:OnTradeSkillShown()
    if self.MaybeBackground then self:MaybeBackground(ProfessionsFrame) end
    if self.HookRecipeList then self:HookRecipeList() end
    if self.openProf then self.char.selected = self.openProf.key end
    if self.char.layout == "tab" and self:EnsureProfessionsTab() then
        self:HookProfessionsTabs()
        if self.profPage and self.profPage:IsShown() then self:AttachToPage() end
        return
    end
    if self.char.layout == "side" then
        self:EnsureSideTab()
        if self.char.sideOpen == false then self:UpdateSideTab() return end
    end
    if self.char.autoShow == false or self.char.layout == "window" then return end
    local f = self:CreateMainFrame()
    if f.embedded then f:SetEmbedded(nil) end
    -- the Guide jumps to the recommended step; the recipe lists stay on the recipe you had selected
    local mode = self.char.leftMode
    if self.openProf and (mode == nil or mode == "route") then self.char.sel[self.openProf.key] = nil end
    f.scrollToCurrent = true
    if not f:IsShown() then
        f.autoShown = true
        f:Show()
    else
        f:Refresh()
    end
    self:PositionMain()
    if self.UpdateSideTab then self:UpdateSideTab() end
end
