local _, ns = ...
local L = ns.L

---------------------------------------------------------------------------
-- Auction House prices
--
-- Order of preference:
--   1. Your own live Auction House scan from the last 24 hours. It beats TSM,
--      whose AuctionDB data is only as current as its last download.
--   2. Auctionator's last scan, if Auctionator is installed
--   3. TradeSkillMaster (TSM 4.15+ supports WoW: Forever) - uses TSM's
--      AuctionDB data that the TSM desktop app downloads for your realm
--   4. Your older CraftSmart scans
-- /cs price auto|tsm|auctionator|scan picks the source,
-- /cs tsm <source> picks which TSM value (default DBMarket).
---------------------------------------------------------------------------
ns.TSM_SOURCES = {
    DBMarket = "Market value (realm)",
    DBMinBuyout = "Minimum buyout (realm)",
    DBRecent = "Recent value (realm)",
    DBHistorical = "Historical price (realm)",
    DBRegionMarketAvg = "Region market average",
    DBRegionSaleAvg = "Region sale average",
}
local FRESH_SCAN = 24 * 3600

function ns:HasTSM()
    return type(TSM_API) == "table" and type(TSM_API.GetCustomPriceValue) == "function"
end

function ns:HasAuctionator()
    local api = type(Auctionator) == "table" and Auctionator.API and Auctionator.API.v1
    return api and type(api.GetAuctionPriceByItemID) == "function" and true or false
end

local function tsmValue(source, id)
    if type(TSM_API) ~= "table" or not TSM_API.GetCustomPriceValue then return end
    local ok, v = pcall(TSM_API.GetCustomPriceValue, source, "i:" .. id)
    if ok and type(v) == "number" and v > 0 then return v end
end

-- returns unit price (copper), label of where it came from, time (if known)
function ns:AuctionPrice(id)
    if not id then return end
    local mode = self.char.priceSource or "auto"
    local own = self.db.prices[id]
    if own and mode ~= "tsm" and mode ~= "auctionator" and own.t and (time() - own.t) < FRESH_SCAN then
        return own.unit, "Your AH scan", own.t
    end
    if (mode == "auto" or mode == "auctionator") and self:HasAuctionator() then
        local ok, v = pcall(Auctionator.API.v1.GetAuctionPriceByItemID, "CraftSmart", id)
        if ok and type(v) == "number" and v > 0 then return v, "Auctionator" end
    end
    if (mode == "auto" or mode == "tsm") and self:HasTSM() then
        local src = self.char.tsmSource or "DBMarket"
        local v = tsmValue(src, id)
        if v then return v, "TSM " .. src end
        if src ~= "DBRegionMarketAvg" then
            v = tsmValue("DBRegionMarketAvg", id)
            if v then return v, "TSM DBRegionMarketAvg" end
        end
    end
    if own and own.unit then return own.unit, "Your AH scan", own.t end
end

function ns:PriceSourceSummary()
    local mode = self.char.priceSource or "auto"
    local parts = {}
    local scanFirst = mode == "auto" or mode == "scan"
    if scanFirst then parts[#parts + 1] = "CraftSmart scans" end
    if mode == "auto" or mode == "auctionator" then
        parts[#parts + 1] = self:HasAuctionator() and "Auctionator" or "Auctionator " .. L["(not loaded)"]
    end
    if mode == "auto" or mode == "tsm" then
        parts[#parts + 1] = self:HasTSM() and ("TSM " .. (self.char.tsmSource or "DBMarket")) or ("TSM " .. L["(not loaded)"])
    end
    if not scanFirst then parts[#parts + 1] = "CraftSmart scans" end
    return table.concat(parts, " > ")
end

-- short form for the shopping list: only the sources that are in use
function ns:PriceSourceShort()
    local mode = self.char.priceSource or "auto"
    local parts = {}
    local scanFirst = mode == "auto" or mode == "scan"
    if scanFirst then parts[#parts + 1] = "CraftSmart scans" end
    if (mode == "auto" or mode == "auctionator") and self:HasAuctionator() then parts[#parts + 1] = "Auctionator" end
    if (mode == "auto" or mode == "tsm") and self:HasTSM() then parts[#parts + 1] = "TSM" end
    if not scanFirst then parts[#parts + 1] = "CraftSmart scans" end
    return table.concat(parts, " > ")
end

function ns:PriceCommand(arg)
    arg = (arg or ""):lower()
    local valid = { auto = true, tsm = true, auctionator = true, scan = true }
    if valid[arg] then
        self.char.priceSource = arg
        ns.Print(L["Price source: "] .. arg .. " (" .. self:PriceSourceSummary() .. ")")
        self:RefreshUI()
    else
        ns.Print(L["Prices come from: "] .. self:PriceSourceSummary())
        print("  /cs price auto - " .. L["CraftSmart scans from the last 24h, then Auctionator, then TSM, then older scans (default)"])
        print("  /cs price tsm | auctionator | scan - " .. L["use only that source (plus CraftSmart scans)"])
        print("  /cs tsm <source> - " .. L["TSM value to use: "] .. table.concat((function()
            local t = {} for k in pairs(ns.TSM_SOURCES) do t[#t + 1] = k end table.sort(t) return t end)(), ", "))
    end
end

function ns:TSMSourceCommand(arg)
    for k, desc in pairs(self.TSM_SOURCES) do
        if k:lower() == (arg or ""):lower() then
            self.char.tsmSource = k
            ns.Print((L["TSM price: %s (%s)"]):format(k, desc))
            self:RefreshUI()
            return
        end
    end
    ns.Print(L["TSM price is "] .. (self.char.tsmSource or L["DBMarket"]) .. L[". Options:"])
    for k, desc in pairs(self.TSM_SOURCES) do print("  " .. k .. " - " .. desc) end
end
