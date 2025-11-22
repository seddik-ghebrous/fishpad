-- Achievements.lua (Fishing Reputation Fix)
local Fishpad = LibStub("AceAddon-3.0"):GetAddon("Fishpad")

Fishpad.achievementData = Fishpad.achievementData or {
    achievements = {},
    reputations  = {},
    repFilter    = "fishing",  -- Default filter now set to 'fishing'
    lastUpdate   = 0,
}

-- [Fishing achievement IDs list unchanged]
local FISHING_ACHIEVEMENTS = {
    40498,40489,40500,40490,40503,40491,10595,2094,9456,1516,19415,12757,128,12758,12759,10596,
    9457,9458,4917,12990,3217,17367,17207,9462,9503,16632,9547,127,9459,
    9455,1243,12756,5848,5847,5477,5476,5849,5850,11725,10598,5851,1958,
    9460,126,12753,7274,10597,10594,7614,306,726,1517,130,1836,1837,905,
    878,1225,129,7611,12755,9461,13502,13489,14333,2095,2096,40539,150,
    5478,144,5479,153,1257,10722,1957,3218,12754,6839,40494,40476,40501,40492,1558,1561,40495,40480,1556,1559,40497,40484,
    40499,40485,40502,40487,1557,1560,40496,40488,
}

local FISHING_REPUTATIONS = {
    {id = 2594, name = "The Severed Threads", zones = {"Azj-Kahet"}},
    {id = 2570, name = "Council of Dornogal", zones = {"Isle of Dorn"}},
    {id = 2590, name = "Hallowfall Arathi", zones = {"Hallowfall"}},
    {id = 2600, name = "The Assembly of the Deeps", zones = {"The Ringing Deeps"}},
    {id = 2510, name = "Iskaara Tuskarr", zones = {"The Azure Span", "Iskaara Tuskarr"}, fishingRelated = true},
    {id = 2161, name = "Tortollan Seekers", zones = {"Zuldazar", "Vol'dun", "Nazmir"}, fishingRelated = true},
    {id = 1710, name = "Nat Pagle", zones = {}, fishingRelated = true},
    {id = 1302, name = "The Anglers", zones = {"Krasarang Wilds"}, fishingRelated = true},
}

--------------------------------------------------
--  FISHING ACHIEVEMENTS
--------------------------------------------------
function Fishpad:GetFishingAchievements()
    local achievements = {}
    
    for _, achievementID in ipairs(FISHING_ACHIEVEMENTS) do
        local id, name, points, completed, month, day, year, description, flags, icon = GetAchievementInfo(achievementID)
        if id then
            table.insert(achievements, {
                id = id,
                name = name,
                points = points,
                completed = completed,
                description = description,
                icon = icon,
                progress = self:GetAchievementProgress(id)
            })
        end
    end
    
    table.sort(achievements, function(a, b)
        if a.completed ~= b.completed then
            return not a.completed
        end
        local aStartsNum = string.match(a.name, "^[%d]")
        local bStartsNum = string.match(b.name, "^[%d]")
        if aStartsNum and not bStartsNum then return false
        elseif bStartsNum and not aStartsNum then return true end
        return string.lower(a.name) < string.lower(b.name)
    end)

    return achievements
end

--------------------------------------------------
--  PROGRESS CALCULATION
--------------------------------------------------
function Fishpad:GetAchievementProgress(achievementID)
    local numCriteria = GetAchievementNumCriteria(achievementID)
    if numCriteria == 0 then return nil end
    
    local completed, total = 0, 0
    local criteriaText = {}
    
    for i = 1, numCriteria do
        local criteriaString, criteriaType, criteriaCompleted, quantity, reqQuantity = GetAchievementCriteriaInfo(achievementID, i)
        if criteriaString then
            total = total + 1
            if criteriaCompleted then completed = completed + 1 end
            if not criteriaCompleted and quantity and reqQuantity and reqQuantity > 0 then
                table.insert(criteriaText, {
                    text = criteriaString,
                    current = quantity,
                    required = reqQuantity,
                    completed = criteriaCompleted
                })
            end
        end
    end
    
    return {
        completed = completed,
        total = total,
        percent = total > 0 and (completed / total * 100) or 0,
        criteria = criteriaText
    }
end

--------------------------------------------------
--  REPUTATION FETCH
--------------------------------------------------
function Fishpad:GetFishingReputations(filterType)
    local reputations = {}
    local currentZone = GetZoneText()
    
    for _, repData in ipairs(FISHING_REPUTATIONS) do
        local factionInfo = C_Reputation.GetFactionDataByID(repData.id)
        if factionInfo then
            local name = factionInfo.name
            local standing = factionInfo.reaction
            local minRep = factionInfo.currentReactionThreshold
            local maxRep = factionInfo.nextReactionThreshold
            local value = factionInfo.currentStanding
            
            if name then
                local shouldInclude = false
                if filterType == "all" then
                    shouldInclude = true
                elseif filterType == "fishing" then
                    shouldInclude = repData.fishingRelated == true
                elseif filterType == "zone" then
                    for _, zone in ipairs(repData.zones) do
                        if currentZone:find(zone) then
                            shouldInclude = true
                            break
                        end
                    end
                end
                
                if shouldInclude then
                    local standingText = self:GetStandingText(standing)
                    local progress = value - minRep
                    local progressMax = maxRep - minRep
                    local percent = progressMax > 0 and (progress / progressMax * 100) or 0
                    
                    table.insert(reputations, {
                        id = repData.id,
                        name = name,
                        standing = standing,
                        standingText = standingText,
                        current = value,
                        min = minRep,
                        max = maxRep,
                        progress = progress,
                        progressMax = progressMax,
                        percent = percent,
                        isFishingRelated = repData.fishingRelated or false,
                        zones = repData.zones
                    })
                end
            end
        end
    end
    
    table.sort(reputations, function(a, b)
        if a.standing ~= b.standing then
            return a.standing < b.standing
        end
        return a.name < b.name
    end)
    
    return reputations
end

--------------------------------------------------
--  UTILITIES
--------------------------------------------------
function Fishpad:GetStandingText(standing)
    local standings = {
        [1] = "Hated", [2] = "Hostile", [3] = "Unfriendly", [4] = "Neutral",
        [5] = "Friendly", [6] = "Honored", [7] = "Revered", [8] = "Exalted"
    }
    return standings[standing] or "Unknown"
end

function Fishpad:GetStandingColor(standing)
    local colors = {
        [1] = {1, 0, 0}, [2] = {1, 0, 0}, [3] = {1, 0.5, 0}, [4] = {1, 1, 0},
        [5] = {0, 1, 0}, [6] = {0, 1, 0}, [7] = {0, 0.75, 1}, [8] = {0.5, 0, 1}
    }
    return colors[standing] or {1, 1, 1}
end

--------------------------------------------------
--  INITIALIZATION
--------------------------------------------------
function Fishpad:InitializeAchievementTracking()
    self.achievementData = self.achievementData or {
        achievements = {},
        reputations = {},
        repFilter = "fishing", -- ensure it always starts with fishing
        lastUpdate = 0
    }
    self:UpdateAchievementData()
end

--------------------------------------------------
--  UPDATE CYCLE
--------------------------------------------------
function Fishpad:UpdateAchievementData()
    local currentTime = GetTime()
    if currentTime - self.achievementData.lastUpdate < 5 then return end
    
    self.achievementData.achievements = self:GetFishingAchievements()
    -- Always fetch fishing-related reputations
    self.achievementData.reputations = self:GetFishingReputations("fishing")
    self.achievementData.lastUpdate = currentTime
end

function Fishpad:SetReputationFilter(filterType)
    self.achievementData.repFilter = filterType
    self:UpdateAchievementData()
    if self.UpdateMainWindow then
        self:UpdateMainWindow()
    end
end

--------------------------------------------------
--  EVENT HANDLERS
--------------------------------------------------
function Fishpad:ACHIEVEMENT_EARNED_Handler(_, achievementID)
    for _, fishAchievID in ipairs(FISHING_ACHIEVEMENTS) do
        if fishAchievID == achievementID then
            self:Print("|cff00ff00Achievement earned!|r Check your fishing achievements!")
            self:UpdateAchievementData()
            if self.UpdateMainWindow then
                self:UpdateMainWindow()
            end
            break
        end
    end
end

function Fishpad:UPDATE_FACTION_Handler()
    self:UpdateAchievementData()
    if self.UpdateMainWindow then
        self:UpdateMainWindow()
    end
end
