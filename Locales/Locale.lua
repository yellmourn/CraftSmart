local _, ns = ...
-- Translations. ns.L["English text"] gives the text in the game's language, or
-- the English text itself when there is no translation (so nothing ever breaks).
-- Each language file calls ns:AddLocale with its codes and a table of
-- English -> translated strings; only the one matching the game's language is kept.
ns.locale = (GetLocale and GetLocale()) or "enUS"
local strings = {}
ns.L = setmetatable({}, {
    __index = function(_, k) return strings[k] or k end,
    __newindex = function(_, k, v) strings[k] = v end,
})

-- codes: one locale code or a list ({ "esES", "esMX" })
function ns:AddLocale(codes, t)
    if type(codes) == "string" then codes = { codes } end
    for _, c in ipairs(codes) do
        if c == self.locale then
            for k, v in pairs(t) do if type(v) == "string" and v ~= "" then strings[k] = v end end
            return true
        end
    end
end
