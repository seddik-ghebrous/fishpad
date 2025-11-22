-- PriceData.lua
local Fishpad = LibStub("AceAddon-3.0"):GetAddon("Fishpad")

function Fishpad:GetItemPrice(itemID)
    local price = 0
    local source = "vendor"
    
    -- Try TSM
    if TSM_API then
        local itemString = "i:" .. itemID
        price = TSM_API.GetCustomPriceValue("DBMarket", itemString)
        if price and price > 0 then
            return price, "TSM"
        end
    end
    
    -- Try Auctionator
    if Auctionator and Auctionator.API and Auctionator.API.v1 then
        local success, auctionPrice = pcall(Auctionator.API.v1.GetAuctionPriceByItemID, "Fishpad", itemID)
        if success and auctionPrice and auctionPrice > 0 then
            return auctionPrice, "Auctionator"
        end
    end
    
    -- Fallback to vendor price
    local _, _, _, _, _, _, _, _, _, _, vendorPrice = GetItemInfo(itemID)
    if vendorPrice and vendorPrice > 0 then
        return vendorPrice, "vendor"
    end
    
    return 0, "vendor"
end