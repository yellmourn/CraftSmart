local _, ns = ...
local L = ns.L
local norm = ns.norm

---------------------------------------------------------------------------
-- Crafting queue (saved per character)
-- entry = { prof = "Leatherworking", recipe = "Light Leather", qty = 33 }
---------------------------------------------------------------------------
function ns:Queue()
    self.char.queue = self.char.queue or {}
    return self.char.queue
end

function ns:QueueCount()
    local n = 0
    for _, e in ipairs(self:Queue()) do n = n + e.qty end
    return n
end

function ns:AddToQueue(prof, recipe, qty)
    qty = math.floor(tonumber(qty) or 0)
    if qty <= 0 then return end
    local q = self:Queue()
    for _, e in ipairs(q) do
        if e.prof == prof.key and norm(e.recipe) == norm(recipe) then
            e.qty = e.qty + qty
            if e.runTotal then e.runTotal = e.runTotal + qty end
            ns.Print((L["Queue: %s x%d (now x%d)"]):format(recipe, qty, e.qty))
            self:RefreshUI()
            return
        end
    end
    q[#q + 1] = { prof = prof.key, recipe = recipe, qty = qty }
    ns.Print((L["Queued %s x%d."]):format(recipe, qty))
    self:RefreshUI()
end

-- forget any stopped / paused / running state (the queue starts fresh)
function ns:ResetQueueRun()
    if self.run then
        local e = self.run.entry
        if e then e.runTotal, e.runDone = nil, nil end
        self.run.state, self.run.entry, self.run.stopping, self.run.resumed = "idle", nil, nil, nil
    end
end

function ns:RemoveFromQueue(index)
    local e = table.remove(self:Queue(), index)
    if self.run and (e == self.run.entry or #self:Queue() == 0) and not self:IsCrafting() then self:ResetQueueRun() end
    self:RefreshUI()
end

function ns:ClearQueue()
    wipe(self:Queue())
    self:ResetQueueRun()
    self:RefreshUI()
end

function ns:MoveInQueue(index, delta)
    local q = self:Queue()
    local j = index + delta
    if j < 1 or j > #q then return end
    q[index], q[j] = q[j], q[index]
    self:RefreshUI()
end

-- Queue the remaining crafts of the next few active guide steps
function ns:QueueGuide(prof, count)
    count = count or 3
    local skill = self:GetSkill(prof)
    local added = 0
    for _, s in ipairs(prof.steps) do
        if added >= count then break end
        if self:IsActive(prof, s) and skill < s.to then
            local n = self:RemainingCrafts(s, skill)
            if n > 0 then
                self:AddToQueue(prof, s.recipe, n)
                added = added + 1
            end
        end
    end
    if added == 0 then ns.Print(L["Nothing left to queue on the "] .. prof.name .. L[" guide."]) end
end

-- A step-shaped table for a queued recipe (reagents from the guide, or live data)
function ns:QueueStep(e)
    local prof = self.professions[e.prof]
    if not prof then return end
    local k = norm(e.recipe)
    local base
    for _, s in ipairs(prof.steps) do if norm(s.recipe) == k then base = s break end end
    if not base then for _, c in ipairs(prof.candidates or {}) do if norm(c.recipe) == k then base = c break end end end
    return {
        recipe = e.recipe, makes = base and base.makes or e.recipe, reagents = base and base.reagents or {},
        yield = base and base.yield or 1, from = 0, to = 1, crafts = e.qty, fixed = true, queueEntry = e,
    }, prof
end

function ns:QueueSteps(prof)
    local out = {}
    for _, e in ipairs(self:Queue()) do
        if e.prof == prof.key then out[#out + 1] = (self:QueueStep(e)) end
    end
    return out
end

function ns:QueueProfessions()
    local seen, out = {}, {}
    for _, e in ipairs(self:Queue()) do
        local p = self.professions[e.prof]
        if p and not seen[p] then seen[p] = true out[#out + 1] = p end
    end
    return out
end

-- The entry Craft Next should act on: first one you can craft now in the open
-- profession; otherwise the first one whose profession needs opening.
function ns:NextQueueAction()
    local openFirst
    for i, e in ipairs(self:Queue()) do
        local s, prof = self:QueueStep(e)
        if s then
            local st = self:CraftState(prof, s)
            if st.code == "ok" then return "craft", i, e, s, prof, st end
            if st.code == "closed" and not openFirst and self.char.skills[prof.key] then openFirst = { i, e, s, prof } end
        end
    end
    if openFirst then return "open", unpack(openFirst) end
    return nil
end

function ns:CraftNextInQueue()
    local action, i, e, s, prof, st = self:NextQueueAction()
    if action ~= "craft" then
        ns.Print(#self:Queue() == 0 and L["The queue is empty."] or L["Nothing in the queue can be crafted right now - check reagents or open the profession."])
        return
    end
    self:CraftStep(prof, s, math.min(e.qty, st.max))
end

-- Count down queue entries as crafts finish (from CraftSmart, the Professions
-- window or TSM - recipe IDs are the crafting spell IDs).
function ns:OnCraftSucceeded(spellID)
    if type(spellID) ~= "number" or (issecretvalue and issecretvalue(spellID)) then return end
    local q = self:Queue()
    for i, e in ipairs(q) do
        local prof = self.professions[e.prof]
        local id = prof and self.db.recipes[prof.key] and self.db.recipes[prof.key][norm(e.recipe)]
        if id == spellID then
            e.qty = e.qty - 1
            if e.qty <= 0 then
                table.remove(q, i)
                ns.Print((L["Queue: %s done."]):format(e.recipe))
            end
            self:OnRunCraft(e)
            self:RefreshSoon()
            return
        end
    end
end

---------------------------------------------------------------------------
-- Running the queue: Start / Pause / Stop
-- Each queue entry is one crafting batch (the game crafts it on repeat). The
-- game needs a click (or key press) to start each batch, so Start becomes
-- "Continue" when one recipe is done and the next is ready. Queue amounts
-- count down as items are made, so stopping, pausing, jumping or full bags
-- never lose progress: Start picks up with what is left.
---------------------------------------------------------------------------
ns.run = { state = "idle" }   -- idle / running / next / paused / stopped

function ns:FreeBagSlots()
    local free, getFree = 0, (C_Container and C_Container.GetContainerNumFreeSlots) or GetContainerNumFreeSlots
    if not getFree then return nil end
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local ok, n, family = pcall(getFree, bag)
        if ok and type(n) == "number" and (family == nil or family == 0) then free = free + n end
    end
    return free
end

function ns:QueueRunState() return self.run.state end

function ns:StartQueue()
    if self:IsCrafting() then return end
    local free = self:FreeBagSlots()
    if free and free <= 0 then
        self.run.state = "stopped"
        self.Print(L["|cffff6060Your bags are full.|r Free some space, then press Start."])
        self:RefreshUI()
        return
    end
    local action, i, e, s, prof, st = self:NextQueueAction()
    if action ~= "craft" then
        if #self:Queue() == 0 then self.Print(L["The queue is empty."])
        elseif action == "open" then self.Print(L["Open "] .. prof.name .. L[" first (click Start with the mouse, or a profession icon)."])
        else self.Print(L["Nothing in the queue can be crafted right now - check your reagents."]) end
        return
    end
    local n = math.min(e.qty, st.max)
    e.runTotal, e.runDone = n, 0
    self.run.resumed = (self.run.state == "stopped" or self.run.state == "paused") or nil
    self.run.state = "running"
    self.run.entry = e
    self.run.stopping = nil
    self:CraftStep(prof, s, n)
    self:RefreshUI()
end

-- Pause: finish the item being made now, then stop
function ns:PauseQueue()
    if C_TradeSkillUI and C_TradeSkillUI.StopRecipeRepeat then pcall(C_TradeSkillUI.StopRecipeRepeat) end
    self.run.state = "paused"
    self.Print(L["Queue paused after this craft. Press Start to continue."])
    self:RefreshUI()
end

-- Stop: the secure Stop button also cancels the current cast (/stopcasting)
-- Stop: the game doesn't let addons cancel a craft in progress (and can't make
-- your character jump), so this stops the queue and asks you to jump or move.
-- The game's own repeat-stop is tried too, which ends the batch after the
-- current item where it works.
function ns:StopQueue(reason)
    self.run.stopping = true
    if C_TradeSkillUI and C_TradeSkillUI.StopRecipeRepeat then pcall(C_TradeSkillUI.StopRecipeRepeat) end
    self.run.state = "stopped"
    -- no chat message: the Stop button's tooltip explains to jump or move
    if reason then self.Print(reason) end
    self:RefreshUI()
end

local function runEntryFor(self, spellID)
    local e = self.run.entry
    if not e then return end
    local prof = self.professions[e.prof]
    local id = prof and self.db.recipes[prof.key] and self.db.recipes[prof.key][norm(e.recipe)]
    return (id == spellID) and e or nil
end

-- called after OnCraftSucceeded has counted the item
function ns:OnRunCraft(e)
    if self.run.state ~= "running" or e ~= self.run.entry then return end
    e.runDone = (e.runDone or 0) + 1
    local finished = e.qty <= 0 or e.runDone >= (e.runTotal or 0)
    if not finished then return end
    self.run.entry = nil
    local action, _, nextE = self:NextQueueAction()
    if #self:Queue() == 0 then
        self.run.state = "idle"
        self.Print(L["|cff40ff40Queue finished.|r"])
    elseif action == "craft" then
        self.run.state = "next"
        self.Print((L["Queue: next is %s x%d - press Continue (or your CraftSmart keybind)."]):format(nextE.recipe, nextE.qty))
    else
        self.run.state = "paused"
        self.Print(L["Queue: nothing else can be crafted right now - check reagents or open the profession."])
    end
end

function ns:OnCraftInterrupted(spellID)
    if self.run.state ~= "running" then return end
    if not runEntryFor(self, spellID) then return end
    if self.run.stopping then return end
    local e = self.run.entry
    self.run.state = "paused"
    self.Print((L["Crafting interrupted - %s has %d left. Press Start to continue."]):format(e.recipe, e.qty))
    self:RefreshSoon()
end

function ns:UI_ERROR_MESSAGE(_, msg)
    if self.run.state ~= "running" and not self:IsCrafting() then return end
    if msg and (msg == ERR_INV_FULL or msg == ERR_BAG_FULL or (type(msg) == "string" and msg:lower():find("inventory is full"))) then
        self:StopQueue("|cffff6060Your bags are full - crafting stopped.|r Free some space, then press Resume to continue.")
    end
end
