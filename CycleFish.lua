-- CycleFish.lua
local Fishpad = LibStub("AceAddon-3.0"):GetAddon("Fishpad")

-- Cycle fish database
-- Format: [itemID] = {name, condition_type, start_hour, end_hour, zones}
local CYCLE_FISH_DATA = {
    -- Classic cycle fish
    [13759] = {
        name = "Nightfin Snapper",
        condition = "time",
        startHour = 18, -- 6 PM
        endHour = 6,    -- 6 AM
        zones = {
            "Moonglade",
            "Feralas",
            "Azshara",
            "Stranglethorn Vale",
        }
    },
    [13756] = {
        name = "Raw Sunscale Salmon",
        condition = "time",
        startHour = 6,  -- 6 AM
        endHour = 18,   -- 6 PM
        zones = {
            "Feralas",
            "The Hinterlands",
            "Azshara",
        }
    },
    -- Dragonflight cycle fish examples
    [194730] = {
        name = "Aileron Seamoth",
        condition = "time",
        startHour = 12,
        endHour = 16,
        zones = {
            "The Azure Span",
            "Thaldraszus",
        }
    },
    -- The War Within cycle fish (these are examples, adjust based on actual game data)
    [220148] = {
        name = "Dornish Pike",
        condition = "time",
        startHour = 8,
        endHour = 20,
        zones = {
            "Isle of Dorn",
            "The Ringing Deeps",
        }
    },
    [220149] = {
        name = "Bismuth Bitterling",
        condition = "time",
        startHour = 20,
        endHour = 8,
        zones = {
            "The Ringing Deeps",
            "Hallowfall",
        }
    },
}

function Fishpad:CheckCycleFish()
    if not self.sessionData.zone then return end
    
    local currentZone = self.sessionData.zone
    local currentHour = tonumber(date("%H"))
    
    local alerts = {}
    
    for itemID, fishData in pairs(CYCLE_FISH_DATA) do
        -- Check if fish is available in current zone
        local inZone = false
        for _, zone in ipairs(fishData.zones) do
            if currentZone:find(zone) then
                inZone = true
                break
            end
        end
        
        if inZone then
            local available, timeUntil = self:IsCycleFishAvailable(fishData, currentHour)
            
            table.insert(alerts, {
                name = fishData.name,
                available = available,
                timeUntil = timeUntil,
                status = self:FormatCycleFishStatus(available, timeUntil)
            })
        end
    end
    
    self.cycleFishAlerts = alerts
    self:UpdateMainWindow()
end

function Fishpad:IsCycleFishAvailable(fishData, currentHour)
    if fishData.condition ~= "time" then
        return false, 0
    end
    
    local startHour = fishData.startHour
    local endHour = fishData.endHour
    local available = false
    local hoursUntil = 0
    
    -- Handle time ranges that cross midnight
    if startHour < endHour then
        -- Normal range (e.g., 6 AM to 6 PM)
        available = currentHour >= startHour and currentHour < endHour
        if not available then
            if currentHour < startHour then
                hoursUntil = startHour - currentHour
            else
                hoursUntil = (24 - currentHour) + startHour
            end
        else
            hoursUntil = endHour - currentHour
        end
    else
        -- Range crosses midnight (e.g., 6 PM to 6 AM)
        available = currentHour >= startHour or currentHour < endHour
        if not available then
            hoursUntil = startHour - currentHour
        else
            if currentHour >= startHour then
                hoursUntil = (24 - currentHour) + endHour
            else
                hoursUntil = endHour - currentHour
            end
        end
    end
    
    return available, hoursUntil
end

function Fishpad:FormatCycleFishStatus(available, hoursUntil)
    if available then
        if hoursUntil == 1 then
            return "Available (ends in 1 hour)"
        else
            return string.format("Available (ends in %d hours)", hoursUntil)
        end
    else
        if hoursUntil == 1 then
            return "Available in 1 hour"
        else
            return string.format("Available in %d hours", hoursUntil)
        end
    end
end

-- Schedule periodic cycle fish checks
function Fishpad:StartCycleFishMonitoring()
    -- Check every minute for cycle fish availability
    self:ScheduleRepeatingTimer("CheckCycleFish", 60)
    
    -- Initial check
    self:CheckCycleFish()
end

-- Initialize monitoring when addon loads
Fishpad:RegisterEvent("PLAYER_ENTERING_WORLD", "StartCycleFishMonitoring")

-- Show notification when cycle fish becomes available
function Fishpad:ShowCycleFishNotification(fishName)
    -- Use WoW's raid warning style notification
    RaidNotice_AddMessage(RaidWarningFrame, fishName .. " is now available!", ChatTypeInfo["RAID_WARNING"])
    
    -- Also print to chat
    self:Print("|cff00ff00" .. fishName .. " is now available for fishing!|r")
    
    -- Play a sound
    PlaySound(SOUNDKIT.RAID_WARNING)
end

-- Track last notification times to avoid spam
Fishpad.lastNotificationTimes = {}

function Fishpad:CheckAndNotifyCycleFish()
    if not self.cycleFishAlerts then return end
    
    for _, alert in ipairs(self.cycleFishAlerts) do
        if alert.available then
            local lastNotify = self.lastNotificationTimes[alert.name] or 0
            local currentTime = GetTime()
            
            -- Only notify once per hour for each fish
            if currentTime - lastNotify > 3600 then
                self:ShowCycleFishNotification(alert.name)
                self.lastNotificationTimes[alert.name] = currentTime
            end
        end
    end
end

-- Add cycle fish notification check to the periodic update
local originalCheckCycleFish = Fishpad.CheckCycleFish
function Fishpad:CheckCycleFish()
    originalCheckCycleFish(self)
    self:CheckAndNotifyCycleFish()
end

-- Add ability to manually add custom cycle fish
function Fishpad:AddCustomCycleFish(itemID, name, startHour, endHour, zones)
    if not CYCLE_FISH_DATA[itemID] then
        CYCLE_FISH_DATA[itemID] = {
            name = name,
            condition = "time",
            startHour = startHour,
            endHour = endHour,
            zones = zones or {},
            custom = true,
        }
        self:Print("Added custom cycle fish: " .. name)
        self:CheckCycleFish()
    else
        self:Print("Fish already exists in database!")
    end
end

-- Slash command to add custom cycle fish
function Fishpad:AddCycleFishCommand(itemID, name, startHour, endHour, ...)
    local zones = {...}
    self:AddCustomCycleFish(tonumber(itemID), name, tonumber(startHour), tonumber(endHour), zones)
end