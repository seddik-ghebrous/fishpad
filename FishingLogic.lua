-- FishingLogic.lua
local Fishpad = LibStub("AceAddon-3.0"):GetAddon("Fishpad")

-- Lure item IDs and their durations (in seconds)
local LURE_DATA = {
    -- The War Within lures
    [220147] = {name = "Algari Seekers' Lure", duration = 600, skillBonus = 30},
    -- Dragonflight lures
    [194730] = {name = "Aileron Seamoth Lure", duration = 600, skillBonus = 25},
    [194784] = {name = "Thousandbite Piranha Lure", duration = 600, skillBonus = 25},
    -- Classic lures
    [34861] = {name = "Sharpened Fish Hook", duration = 600, skillBonus = 100},
    [6533] = {name = "Aquadynamic Fish Attractor", duration = 600, skillBonus = 100},
    [6532] = {name = "Bright Baubles", duration = 600, skillBonus = 75},
    [6530] = {name = "Nightcrawlers", duration = 600, skillBonus = 50},
    [6811] = {name = "Aquadynamic Fish Lens", duration = 600, skillBonus = 50},
}

-- Giant Bobber item IDs
local GIANT_BOBBER_IDS = {
    [219979] = true, -- Oversized Bobber (TWW)
    [45991] = true,  -- Titanium Seal of Dalaran
    [45992] = true,  -- Titanium Seal of Dalaran
}

function Fishpad:FindGiantBobberInBags()
    for bag = 0, 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local itemID = C_Container.GetContainerItemID(bag, slot)
            if itemID and GIANT_BOBBER_IDS[itemID] then
                return {
                    bag = bag,
                    slot = slot,
                    itemID = itemID
                }
            end
        end
    end
    return nil
end

function Fishpad:ApplyGiantBobber()
    local bobber = self:FindGiantBobberInBags()
    if not bobber then return false end
    
    C_Container.UseContainerItem(bobber.bag, bobber.slot)
    self:Print("Applied Giant Bobber")
    return true
end

function Fishpad:FindBestLureInBags()
    local bestLure = nil
    local bestSkillBonus = 0
    
    for bag = 0, 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local itemID = C_Container.GetContainerItemID(bag, slot)
            if itemID and LURE_DATA[itemID] then
                local lureInfo = LURE_DATA[itemID]
                if lureInfo.skillBonus > bestSkillBonus then
                    bestLure = {
                        bag = bag,
                        slot = slot,
                        itemID = itemID,
                        info = lureInfo
                    }
                    bestSkillBonus = lureInfo.skillBonus
                end
            end
        end
    end
    
    return bestLure
end

function Fishpad:ApplyBestLure()
    local lure = self:FindBestLureInBags()
    if not lure then
        self:Print("No fishing lures found in bags!")
        return false
    end
    
    C_Container.UseContainerItem(lure.bag, lure.slot)
    
    self.lureActive = true
    self.lureExpireTime = GetTime() + lure.info.duration
    
    self:Print("Applied " .. lure.info.name .. " (+" .. lure.info.skillBonus .. " fishing skill)")
    self:ScheduleTimer("CheckLureExpiration", lure.info.duration)
    
    return true
end

function Fishpad:CheckLureExpiration()
    if not self.lureActive then return end
    
    if GetTime() >= self.lureExpireTime then
        self.lureActive = false
        self:PromptLureReapplication()
    end
end

function Fishpad:PromptLureReapplication()
    StaticPopupDialogs["FISHPAD_REAPPLY_LURE"] = {
        text = "Your fishing lure has expired. Apply a new one?",
        button1 = "Yes",
        button2 = "No",
        OnAccept = function() Fishpad:ApplyBestLure() end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    StaticPopup_Show("FISHPAD_REAPPLY_LURE")
end

function Fishpad:IsLureActive()
    local hasMainHandEnchant, mainHandExpiration = GetWeaponEnchantInfo()
    
    if hasMainHandEnchant and mainHandExpiration and mainHandExpiration > 0 then
        self.lureActive = true
        self.lureExpireTime = GetTime() + (mainHandExpiration / 1000)
        return true
    end
    
    self.lureActive = false
    return false
end

function Fishpad:PromptLureApplication()
    StaticPopupDialogs["FISHPAD_APPLY_LURE"] = {
        text = "Apply a fishing lure before casting?",
        button1 = "Apply & Cast",
        button2 = "Don't Apply",
        OnAccept = function()
            local applied = Fishpad:ApplyBestLure()
            if applied and Fishpad.CastFishing then
                Fishpad:ScheduleTimer(function()
                    Fishpad:CastFishing()
                end, 0.5)
            end
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    StaticPopup_Show("FISHPAD_APPLY_LURE")
end

-- REMOVED: All duplicate CycleFish code (lines 250-450)
-- CycleFish.lua handles that functionality