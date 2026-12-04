local _, ns = ...
local L = ns.L

---------------------------------------------------------------------------
-- Stars in the Blizzard Professions recipe list
--   gold star  = recommended recipe for your current skill
--   faded star = later recipe on your chosen route
---------------------------------------------------------------------------
local STAR = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"

function ns:DecorateRecipeRow(frame, elementData)
    if type(frame) ~= "table" or not frame.CreateTexture then return end
    local mark
    local ok, data = pcall(function() return elementData and elementData.GetData and elementData:GetData() end)
    local ri = ok and type(data) == "table" and data.recipeInfo
    if ri and self.CaptureSkillIcon and self.db then pcall(self.CaptureSkillIcon, self, frame, ri) end
    if self.char and self.char.marks ~= false and self.recipeMarks then
        mark = ri and self.recipeMarks[ri.recipeID]
    end
    local t = frame.CraftSmartMark
    if not mark then
        if t then t:Hide() end
        return
    end
    if not t then
        t = frame:CreateTexture(nil, "OVERLAY", nil, 7)
        t:SetSize(14, 14)
        t:SetPoint("RIGHT", frame, "RIGHT", -2, 0)
        t:SetTexture(STAR)
        frame.CraftSmartMark = t
    end
    if mark == "current" then
        t:SetDesaturated(false)
        t:SetAlpha(1)
    else
        t:SetDesaturated(true)
        t:SetAlpha(0.55)
    end
    t:Show()
end

function ns:HookRecipeList()
    if self.recipeListHooked then return end
    local list = ProfessionsFrame and ProfessionsFrame.CraftingPage and ProfessionsFrame.CraftingPage.RecipeList
    local sb = list and list.ScrollBox
    if not sb or not (ScrollUtil and ScrollUtil.AddInitializedFrameCallback) then return end
    self.recipeListHooked = true
    self.recipeScrollBox = sb
    local function cb(...)
        for i = 1, select("#", ...) do
            local v = select(i, ...)
            if type(v) == "table" and v ~= ns and v.GetObjectType then
                return ns:DecorateRecipeRow(v, (select(i + 1, ...)))
            end
        end
    end
    pcall(ScrollUtil.AddInitializedFrameCallback, sb, cb, ns, true)
end

function ns:UpdateRecipeMarks()
    local prof = self.openProf
    local marks = {}
    if prof and self.tradeOpen then
        local skill = self:GetSkill(prof)
        local cur = self:CurrentStep(prof)
        for _, s in ipairs(prof.steps) do
            if self:IsActive(prof, s) and skill < s.to then
                local id = self:GetRecipeID(prof, s)
                if id and marks[id] ~= "current" then marks[id] = (s == cur) and "current" or "route" end
            end
        end
    end
    self.recipeMarks = marks
    local sb = self.recipeScrollBox
    if sb and sb.ForEachFrame then
        pcall(sb.ForEachFrame, sb, function(frame, elementData)
            ns:DecorateRecipeRow(frame, elementData or (frame.GetElementData and frame:GetElementData()))
        end)
    end
end

---------------------------------------------------------------------------
-- Item tooltip: "CraftSmart: need X (have Y) for <profession>"
---------------------------------------------------------------------------
function ns:InstallTooltipHook()
    if self.tooltipHooked or not (TooltipDataProcessor and Enum.TooltipDataType) then return end
    self.tooltipHooked = true
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
        if tt ~= GameTooltip and tt ~= ItemRefTooltip then return end
        if not ns.char or ns.char.tooltip == false then return end
        local id = data and data.id
        if not id or (issecretvalue and issecretvalue(id)) or type(id) ~= "number" then return end
        local ok, map = pcall(ns.GetNeedMap, ns)
        local e = ok and map and map[id]
        if e then
            tt:AddLine((L["|cffd4a017CraftSmart:|r need %d (have %d) for %s"]):format(e.need, e.have, e.profs), 1, 1, 1)
        end
        local tr = ns:TrackedEntry(id)
        if tr then
            local have = ns:CountItem(tr.id, tr.name)
            tt:AddLine((L["|cffd4a017CraftSmart:|r tracking %d/%d"]):format(have, tr.need), have >= tr.need and 0.25 or 1, 1, have >= tr.need and 0.25 or 1)
        end
    end)
end
