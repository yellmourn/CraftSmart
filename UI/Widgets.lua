local _, ns = ...

local BACKDROP = {
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

function ns.SkinPanel(f, alpha)
    f:SetBackdrop(BACKDROP)
    f:SetBackdropColor(0.05, 0.045, 0.04, alpha or 0.9)
    f:SetBackdropBorderColor(0.62, 0.50, 0.28, 1)
end

function ns.Button(parent, text, w, h, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w or 100, h or 22)
    b:SetText(text or "")
    -- translated labels can be longer than the English one: widen to fit
    local fs = b.GetFontString and b:GetFontString()
    if fs and fs.GetStringWidth and text and text ~= "" and ns.locale ~= "enUS" and ns.locale ~= "enGB" then
        local need = math.ceil(fs:GetStringWidth() or 0) + 18
        if need > (w or 100) then b:SetWidth(need) end
    end
    if onClick then b:SetScript("OnClick", onClick) end
    return b
end

function ns.Font(parent, template, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlight")
    fs:SetJustifyH(justify or "LEFT")
    return fs
end

-- Simple pooled list inside a UIPanelScrollFrameTemplate.
function ns.CreateScrollList(parent, rowHeight, createRow, updateRow)
    local sf = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(1, 1)
    sf:SetScrollChild(content)
    sf:SetScript("OnSizeChanged", function(_, w) content:SetWidth(w) end)

    local list = { sf = sf, content = content, rows = {}, rowHeight = rowHeight }
    function list:SetData(data)
        content:SetWidth(math.max(1, sf:GetWidth()))
        for i, d in ipairs(data) do
            local row = self.rows[i]
            if not row then
                row = createRow(content)
                row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(i - 1) * rowHeight)
                row:SetPoint("RIGHT", content, "RIGHT", 0, 0)
                row:SetHeight(rowHeight)
                self.rows[i] = row
            end
            updateRow(row, d, i)
            row:Show()
        end
        for i = #data + 1, #self.rows do self.rows[i]:Hide() end
        content:SetHeight(math.max(1, #data * rowHeight))
        self.count = #data
    end
    function list:ScrollToIndex(i)
        local max = sf:GetVerticalScrollRange() or 0
        local y = math.max(0, math.min(max, (i - 4) * rowHeight))
        sf:SetVerticalScroll(y)
    end
    return list
end

-- Hover/selection textures for list rows
function ns.AddRowTextures(row)
    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 0.82, 0.3, 0.10)
    local sel = row:CreateTexture(nil, "BACKGROUND")
    sel:SetAllPoints()
    sel:SetColorTexture(1, 0.82, 0.3, 0.22)
    sel:Hide()
    row.sel = sel
    local cur = row:CreateTexture(nil, "BACKGROUND", nil, 1)
    cur:SetPoint("TOPLEFT")
    cur:SetPoint("BOTTOMLEFT")
    cur:SetWidth(3)
    cur:SetColorTexture(1, 0.55, 0.1, 1)
    cur:Hide()
    row.cur = cur
end
