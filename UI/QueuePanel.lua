local _, ns = ...
local L = ns.L

local ROW_H = 20
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

local function CreateQueueRow(parent)
    local row = CreateFrame("Button", nil, parent)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    ns.AddRowTextures(row)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("LEFT", 4, 0)
    row.status = ns.Font(row, "GameFontHighlightSmall", "RIGHT")
    row.status:SetPoint("RIGHT", -2, 0)
    row.status:SetWidth(78)
    row.qty = ns.Font(row, "GameFontHighlightSmall", "RIGHT")
    row.qty:SetPoint("RIGHT", row.status, "LEFT", -4, 0)
    row.qty:SetWidth(40)
    row.name = ns.Font(row, "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
    row.name:SetPoint("RIGHT", row.qty, "LEFT", -4, 0)
    row.name:SetWordWrap(false)
    row:SetScript("OnClick", function(self, button)
        local d = self.data
        if not d then return end
        if button == "RightButton" then
            ns:RemoveFromQueue(d.index)
        elseif IsShiftKeyDown() then
            ns:MoveInQueue(d.index, -1)
        elseif IsControlKeyDown() then
            ns:MoveInQueue(d.index, 1)
        else
            -- show it in CraftSmart with the queued amount filled in
            ns.char.selected = d.e.prof
            local key
            for _, s in ipairs(d.prof.steps) do
                if ns.norm(s.recipe) == ns.norm(d.e.recipe) and ns:IsActive(d.prof, s) then
                    ns.char.leftMode = "route"
                    key = "s" .. s.index
                    break
                end
            end
            if not key then
                ns.char.leftMode = "all"
                key = "a" .. ns.norm(d.e.recipe)
            end
            ns.char.sel[d.prof.key] = key
            ns.pendingQty = { key = key, qty = d.e.qty }
            local f = ns.MainFrame
            if f then f.detail.qtyFor = nil if f.mini then f.mini.qtyFor = nil end end
            ns:RefreshUI()
        end
    end)
    row:SetScript("OnEnter", function(self)
        local d = self.data
        if not d then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(ns:RN(d.e.recipe))
        GameTooltip:AddDoubleLine(L["Profession"], ns:PN(d.prof), 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddDoubleLine(L["Queued"], d.e.qty, 1, 0.82, 0, 1, 1, 1)
        if d.st.max then GameTooltip:AddDoubleLine(L["You can make"], d.st.max, 1, 0.82, 0, 1, 1, 1) end
        if d.st.why then GameTooltip:AddLine(d.st.why, 0.8, 0.8, 0.8, true) end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L["Click: show it in CraftSmart"], 0.6, 0.6, 0.6)
        GameTooltip:AddLine(L["Shift-click / Ctrl-click: move up / down"], 0.6, 0.6, 0.6)
        GameTooltip:AddLine(L["Right-click: remove"], 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    return row
end

local function UpdateQueueRow(row, d)
    row.data = d
    row.sel:Hide()
    row.cur:SetShown(d.next == true)
    local live = ns:GetLiveInfo(d.prof, d.s)
    row.icon:SetTexture((live and live.icon) or d.prof.icon or QUESTION)
    row.name:SetText(ns:RN(d.e.recipe))
    if d.e == ns.run.entry and ns.run.state == "running" and d.e.runTotal then
        row.qty:SetText(("|cffffd100%d/%d|r"):format(d.e.runDone or 0, d.e.runTotal))
    else
        row.qty:SetText("x" .. d.e.qty)
    end
    local st = d.st
    if st.code == "ok" then
        local n = math.min(st.max, d.e.qty)
        row.status:SetText(n >= d.e.qty and L["|cff40ff40ready|r"] or (L["|cffffd100can make "] .. n .. "|r"))
    elseif st.code == "nomats" then
        row.status:SetText(L["|cffff6060need mats|r"])
    elseif st.code == "closed" then
        row.status:SetText(L["|cff999999open "] .. ns:PN(d.prof):sub(1, 8) .. "|r")
    elseif st.code == "learn" then
        row.status:SetText(L["|cffff6060Train|r"])
    elseif st.code == "enchant" then
        row.status:SetText(L["|cff999999use window|r"])
    else
        row.status:SetText("|cff999999-|r")
    end
end

function ns:CreateQueuePanel(parent)
    local p = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    ns.SkinPanel(p, 0.75)

    p.list = ns.CreateScrollList(p, ROW_H, CreateQueueRow, UpdateQueueRow)
    p.list.sf:SetPoint("TOPLEFT", 6, -32)
    p.list.sf:SetPoint("BOTTOMRIGHT", -26, 70)

    p.empty = ns.Font(p, "GameFontDisable", "CENTER")
    p.empty:SetPoint("TOPLEFT", p.list.sf, "TOPLEFT", 10, -30)
    p.empty:SetPoint("RIGHT", p, "RIGHT", -20, 0)
    p.empty:SetWordWrap(true)
    p.empty:SetText(L["The queue is empty.\n\nSelect a recipe and press Queue, or use Add Guide to queue your next guide steps."])

    -- Start / Pause / Continue (named so a keybind or /click macro can press it)
    p.craftBtn = CreateFrame("Button", "CraftSmartQueueStart", p, "UIPanelButtonTemplate")
    p.craftBtn:SetSize(78, 22)
    p.stopBtn = ns.Button(p, L["Stop"], 50, 22, function() ns:StopQueue() end)
    p.stopBtn:SetPoint("BOTTOMRIGHT", -8, 40)
    p.craftBtn:SetPoint("RIGHT", p.stopBtn, "LEFT", -4, 0)
    p.stopBtn:SetMotionScriptsWhileDisabled(true)
    p.stopBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Stop"], 1, 1, 1)
        GameTooltip:AddLine(L["Stops the queue. The game doesn't let addons cancel a craft that's in progress, so jump or move to stop the current batch right away. Nothing is lost: Resume continues with what's left."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    p.stopBtn:SetScript("OnLeave", GameTooltip_Hide)

    p.total = ns.Font(p, "GameFontHighlightSmall")
    p.total:SetPoint("BOTTOMLEFT", 12, 46)
    p.total:SetPoint("RIGHT", p.craftBtn, "LEFT", -6, 0)
    p.total:SetWordWrap(false)
    p.craftBtn:SetMotionScriptsWhileDisabled(true)
    p.craftBtn.ShowTooltip = function(self, owner)
        GameTooltip:SetOwner(owner or self, "ANCHOR_TOP")
        GameTooltip:SetText(self.tip or L["Craft Next"], 1, 1, 1, 1, true)
        GameTooltip:Show()
    end
    p.craftBtn:SetScript("OnEnter", function(self)
        if self.openKey and ns:PlaceCastOverlay(self, self.openKey, true) then return end
        self:ShowTooltip()
    end)
    p.craftBtn:SetScript("OnLeave", GameTooltip_Hide)

    p.guideBtn = ns.Button(p, L["Add Guide"], 76, 22, function() ns:QueueGuide(ns:GetSelectedProf(), 3) end)
    p.guideBtn:SetPoint("BOTTOMLEFT", 8, 12)
    p.guideBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Add Guide"], 1, 1, 1)
        GameTooltip:AddLine(L["Queue the remaining crafts of your next 3 guide steps for the selected profession."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    p.guideBtn:SetScript("OnLeave", GameTooltip_Hide)

    p.shopBtn = ns.Button(p, L["Shop"], 54, 22, function()
        ns.char.shopMode = "queue"
        ns.char.rightView = "shop"
        ns:RefreshUI()
    end)
    p.shopBtn:SetPoint("LEFT", p.guideBtn, "RIGHT", 4, 0)
    p.shopBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Shop for the queue"], 1, 1, 1)
        GameTooltip:AddLine(L["Switch the shopping list to everything the queue needs."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    p.shopBtn:SetScript("OnLeave", GameTooltip_Hide)

    p.clearBtn = ns.Button(p, L["Clear"], 54, 22, function() ns:ClearQueue() end)
    p.clearBtn:SetPoint("LEFT", p.shopBtn, "RIGHT", 4, 0)

    function p:Refresh()
        local data = {}
        local action, nextIndex = ns:NextQueueAction()
        for i, e in ipairs(ns:Queue()) do
            local s, prof = ns:QueueStep(e)
            if s then
                data[#data + 1] = { index = i, e = e, s = s, prof = prof, st = ns:CraftState(prof, s), next = (i == nextIndex) }
            end
        end
        self.list:SetData(data)
        self.empty:SetShown(#data == 0)

        local b = self.craftBtn
        b.openKey = nil
        local state = ns.run.state
        local crafting = ns:IsCrafting()
        if state == "running" and not crafting and not ns.run.entry then state = "paused" end
        self.stopBtn:SetEnabled(crafting and state ~= "stopped")
        if crafting then
            -- greyed out while crafting; Stop (then jump or move) ends it
            b:SetText((state == "stopped" or ns.run.resumed) and L["Resume"] or L["Start"])
            b:SetEnabled(false)
            local e = ns.run.entry
            b.tip = (state == "stopped" and "Stopping - jump or move to end the batch now." or "Crafting. Press Stop, then jump or move, to stop.")
                .. (e and (L["\n\n%s: %d of %d made."]):format(ns:RN(e.recipe), e.runDone or 0, e.runTotal or 0) or "")
            b:SetScript("OnClick", nil)
        elseif action == "craft" then
            local e = data[nextIndex] and data[nextIndex].e
            local n = e and math.min(e.qty, data[nextIndex].st.max) or 0
            b:SetText((state == "next" and L["Continue"]) or ((state == "paused" or state == "stopped") and L["Resume"]) or L["Start"])
            b:SetEnabled(true)
            b.tip = e and (L["Craft %s x%d (what's left in the queue, or as many as your reagents allow). Each recipe needs one click or key press to start - set a key under Key Bindings > CraftSmart."]):format(ns:RN(e.recipe), n) or "Start"
            b:SetScript("OnClick", function() ns:StartQueue() end)
        elseif action == "open" and not InCombatLockdown() then
            local prof = data[nextIndex] and data[nextIndex].prof
            b:SetText(L["Start"])
            b:SetEnabled(true)
            b.openKey = prof and prof.key
            b.tip = prof and (L["Opens your %s first (hidden behind CraftSmart with Replace WoW UI), then press Start again."]):format(ns:PN(prof)) or ""
            b:SetScript("OnClick", function() ns:StartQueue() end)
        else
            b:SetText(L["Start"])
            b:SetEnabled(false)
            b.tip = #data == 0 and "The queue is empty." or "Nothing queued can be crafted right now - you're missing reagents."
            b:SetScript("OnClick", nil)
        end
        local stateText = ({ running = "|cff40ff40crafting|r", next = "|cffffd100ready for next|r", paused = "|cffffd100paused|r", stopped = "|cffff6060stopped|r" })[state]
        self.total:SetText((L["%d crafts, %d recipes%s"]):format(ns:QueueCount(), #data, stateText and (" - " .. stateText) or ""))
        self.clearBtn:SetEnabled(#data > 0)
        self.shopBtn:SetEnabled(#data > 0)
    end
    return p
end
