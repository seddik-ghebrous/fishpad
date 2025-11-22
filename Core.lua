-- Core.lua - Keybind-based Fishing System
local Fishpad = LibStub("AceAddon-3.0"):NewAddon("Fishpad", "AceConsole-3.0", "AceEvent-3.0", "AceTimer-3.0")
_G.Fishpad = Fishpad

-- Internal state
local internal = {
    frame = CreateFrame("Frame"),
    cvarsChanged = false,
    isClassic = WOW_PROJECT_ID ~= WOW_PROJECT_MAINLINE,
    isClassicEra = LE_EXPANSION_LEVEL_CURRENT == LE_EXPANSION_CLASSIC,
}

-- Fishing spell IDs
local FishingIDs = {
    [131474] = true,   -- Retail/MoP
    [131490] = true,   -- Cast ID on MoP+ when pole equipped
    [131476] = true,   -- Cast ID on Retail
    [7620] = true,     -- Classic
    [7731] = true,
    [7732] = true,
    [18248] = true,
    [33095] = true,
    [51294] = true,
    [88868] = true,
    [110410] = true,   -- MoP fishing
    [158743] = true,   -- WoD Fishing
    [377895] = true,   -- Ice Fishing
}

-- CVars for interaction
local InteractCVarTable = {
    "SoftTargetInteract",
    "SoftTargetInteractArc",
    "SoftTargetInteractRange",
    "SoftTargetIconGameObject",
    "SoftTargetIconInteract"
}

local InteractCVars = {}

-- Compatibility
local IsSpellKnown = IsSpellKnown or C_SpellBook.IsSpellKnown

-- Defaults
local defaults = {
    profile = {
        enabled = true,
        autoLure = false,
        promptLure = true,
        autoGiantBobber = false,
        sessionTimeout = 5,
        windowLocked = false,
        windowPosition = { point = "RIGHT", x = -50, y = 0 },
        windowSize = { width = 350, height = 600 },
        showWindow = true,
        enhancedSounds = true,
        splashVolume = 1.5,
        reelVolume = 1.5,
        minimapButton = { hide = false, minimapPos = 220, lock = false },
        disableBobberIcon = false,
        overrideLunker = false,
        recastOnDoubleClick = false,
        historicalCatches = {},  -- Persist historical catches
        cachedFishingSkills = {},  -- Persist fishing skills
    }
}

-- Session data
Fishpad.sessionData = {
    active = false,
    startTime = 0,
    catches = {},
    totalValue = 0,
    lastActivity = 0,
    fishingSkill = 0,
    zone = "",
    paused = false,
    pauseStartTime = 0,
    pausedDuration = 0
}

-- Check if taintable (in combat) - needs to be before Fishpad_Cast
local function IsTaintable()
    return (InCombatLockdown() or (UnitAffectingCombat("player") or UnitAffectingCombat("pet")))
end

-- Binding name
BINDING_NAME_FISHPADCAST = "Cast & Reel"
BINDING_CATEGORY_FISHPAD = "Fishpad"

-- Global function for keybind (called by Bindings.xml)
function Fishpad_Cast()
    if not Fishpad or not Fishpad.db or not Fishpad.db.profile.enabled then return end
    
    local key1, key2 = GetBindingKey("FISHPADCAST")
    if not key1 then return end
    
    -- Check if we should do anything
    if IsTaintable() or Fishpad:IsFlying() or GetNumLootItems() ~= 0 then return end
    
    local localizedName = Fishpad:GetFishingName()
    if key1 then
        SetOverrideBindingSpell(Fishpad:GetSecureButton(), 1, key1, localizedName)
    end
    if key2 then
        SetOverrideBindingSpell(Fishpad:GetSecureButton(), 2, key2, localizedName)
    end
end

function Fishpad:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New("FishpadDB", defaults, true)
    
    -- Load historical catches from profile
    self.historicalCatches = self.db.profile.historicalCatches or {}
    
    -- Load cached fishing skills from profile
    self.cachedAllFishingSkills = self.db.profile.cachedFishingSkills or {}
    
    -- Initialize InteractCVars cache
    for _, cvar in ipairs(InteractCVarTable) do
        InteractCVars[string.lower(cvar)] = GetCVar(cvar)
    end
    
    -- Hook CVar changes
    hooksecurefunc(C_CVar, "SetCVar", function(cvar, value)
        if internal.cvarsChanged then return end
        local cvar_lower = string.lower(cvar)
        if InteractCVars[cvar_lower] then
            InteractCVars[cvar_lower] = value
        end
    end)
    
    self:RegisterChatCommand("fishpad", "SlashCommand")
    self:RegisterChatCommand("fp", "SlashCommand")
    
    self:Print("Fishpad loaded! Type /fp or set your keybind in Keybindings > Fishpad")
end

function Fishpad:OnEnable()
    -- Register events
    self:RegisterEvent("PLAYER_ENTERING_WORLD")
    self:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    self:RegisterEvent("SKILL_LINES_CHANGED")
    self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
    self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
    self:RegisterEvent("LOOT_OPENED")
    self:RegisterEvent("LOOT_CLOSED")
    self:RegisterEvent("ACHIEVEMENT_EARNED")
    self:RegisterEvent("UPDATE_FACTION")
    self:RegisterEvent("PLAYER_REGEN_ENABLED")
    self:RegisterEvent("PLAYER_LOGOUT")
    self:RegisterEvent("CVAR_UPDATE")
    self:RegisterEvent("TRADE_SKILL_SHOW")  -- Listen for profession window opening
    self:RegisterEvent("CHAT_MSG_SKILL")  -- Listen for skill-up messages
    
    -- Session timeout checker
    self:ScheduleRepeatingTimer("CheckSessionTimeout", 1)
    
    -- Initialize achievement tracking
    C_Timer.After(2, function()
        if self.InitializeAchievementTracking then
            pcall(self.InitializeAchievementTracking, self)
        end
    end)
    
    -- Setup minimap button
    C_Timer.After(1, function()
        if self.SetupMinimapButton then
            pcall(self.SetupMinimapButton, self)
        end
    end)
    
    -- Update initial data
    self:UpdateFishingSkill()
    self.sessionData.zone = GetZoneText()
end

-- Get fishing spell ID
function Fishpad:GetFishingID()
    if internal.isClassicEra then
        for fishingID, _ in pairs(FishingIDs) do
            if IsSpellKnown(fishingID) then
                return fishingID
            end
        end
    end
    return 131474
end

-- Get fishing spell name
function Fishpad:GetFishingName()
    local localizedName = C_Spell.GetSpellName(7620)
    return localizedName or C_Spell.GetSpellName(131474)
end

-- Create secure button for keybind
function Fishpad:GetSecureButton()
    if not self.secureButton then
        local button = CreateFrame("Button", "FishpadButton", nil, "SecureActionButtonTemplate")
        button:RegisterForClicks("AnyDown", "AnyUp")
        button:SetAttribute("type", "spell")
        button:SetAttribute("spell", self:GetFishingID())
        
        button:SetScript("PostClick", function(self, mouseButton, down)
            MouselookStart()
            if down then return end
            MouselookStop()
        end)
        
        SecureHandlerWrapScript(button, "PostClick", button, string.format([[
            local isClassic = %s
            if isClassic == true then
                self:ClearBindings()
            else
                if not down then
                    self:ClearBindings()
                end
            end
        ]], tostring(internal.isClassic)))
        
        self.secureButton = button
    end
    return self.secureButton
end

-- Check if flying
function Fishpad:IsFlying()
    if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID(125883) then
        return false
    else
        return IsFlying()
    end
end

-- Check if fishing
function Fishpad:IsFishing()
    local spellID = select(8, UnitChannelInfo("player"))
    if FishingIDs[spellID] then
        return true
    end
    return false
end

-- Check if Lunker active
function Fishpad:IsLunkerActive()
    local spellID = select(8, UnitChannelInfo("player"))
    if spellID == 392270 then
        return true
    end
    return false
end

-- Check if fishing pole equipped
function Fishpad:IsFishingPoleEquipped()
    local itemID = GetInventoryItemID("player", INVSLOT_MAINHAND)
    if itemID then
        local subclassID = select(7, C_Item.GetItemInfoInstant(itemID))
        if subclassID and subclassID == Enum.ItemWeaponSubclass.Fishingpole then
            return true
        end
    end
    return false
end

-- Set CVars for fishing
function Fishpad:SetCVars()
    internal.cvarsChanged = true
    
    if self.db.profile.enhanceSounds then
        self:EnhanceSounds(true)
    end
    
    SetCVar("SoftTargetInteract", 3)
    SetCVar("SoftTargetInteractArc", 2)
    SetCVar("SoftTargetInteractRange", 60)
    SetCVar("SoftTargetIconGameObject", self.db.profile.disableBobberIcon and 0 or 1)
    SetCVar("SoftTargetIconInteract", self.db.profile.disableBobberIcon and 0 or 1)
    
    C_Timer.After(0.2, function() 
        internal.cvarsChanged = false 
    end)
end

-- Reset CVars
function Fishpad:ResetCVars(logout)
    if not logout then
        internal.cvarsChanged = true
    end
    
    if self.db.profile.enhanceSounds then
        self:EnhanceSounds(false)
    end
    
    for cvar, value in pairs(InteractCVars) do
        SetCVar(cvar, value)
    end
    
    if not logout then
        C_Timer.After(0.2, function() 
            internal.cvarsChanged = false 
        end)
    end
end

-- Enhance sounds
function Fishpad:EnhanceSounds(enable)
    if not self.db.profile.enhanceSounds then return end
    
    if not enable then
        for i = 1, #CVarCacheSounds do
            if soundCache[CVarCacheSounds[i]] then
                SetCVar(CVarCacheSounds[i], soundCache[CVarCacheSounds[i]])
            end
        end
    else
        for i = 1, #CVarCacheSounds do
            soundCache[CVarCacheSounds[i]] = GetCVar(CVarCacheSounds[i])
            SetCVar(CVarCacheSounds[i], 0)
        end
        
        SetCVar("Sound_EnableAmbience", 0)
        SetCVar("Sound_MusicVolume", 0)
        SetCVar("Sound_EnablePetSounds", 0)
        
        SetCVar("Sound_EnableSFX", 1)
        SetCVar("Sound_EnableSoundWhenGameIsInBG", 1)
        SetCVar("Sound_EnableAllSound", 1)
        
        local scale = self.db.profile.enhanceSoundsScale or 1
        SetCVar("Sound_SFXVolume", scale)
        SetCVar("Sound_MasterVolume", scale)
    end
end

-- Clear bindings
function Fishpad:ClearBindings()
    if not IsTaintable() then
        self:ResetCVars()
        ClearOverrideBindings(self:GetSecureButton())
    else
        internal.clearOverride = true
    end
end

-- Event: Channel start
function Fishpad:UNIT_SPELLCAST_CHANNEL_START(event, unit, _, spellID)
    if unit == "player" and FishingIDs[spellID] then
        -- Start session
        if not self.sessionData.active then
            self:StartSession()
            self:ShowWindowTopLeft()
        end
        
        
        self.sessionData.lastActivity = GetTime()
        
        -- Set CVars
        self:SetCVars()
        
        -- Change keybind to INTERACTTARGET
        if not IsTaintable() then
            local key1, key2 = GetBindingKey("FISHPADCAST")
            if key1 then
                SetOverrideBinding(self:GetSecureButton(), true, key1, "INTERACTTARGET")
            end
            if key2 then
                SetOverrideBinding(self:GetSecureButton(), true, key2, "INTERACTTARGET")
            end
        end
        
        self:UpdateMainWindow()
    end
end

-- Event: Channel stop
function Fishpad:UNIT_SPELLCAST_CHANNEL_STOP(event, unit, _, spellID)
    if unit == "player" and FishingIDs[spellID] then
        if not IsTaintable() then
            self:ResetCVars()
            ClearOverrideBindings(self:GetSecureButton())
        else
            internal.clearOverride = true
        end
    end
end

-- Event: Combat end
function Fishpad:PLAYER_REGEN_ENABLED()
    if internal.clearOverride then
        ClearOverrideBindings(self:GetSecureButton())
        internal.clearOverride = false
        self:ResetCVars()
    end
end

-- Event: Logout
function Fishpad:PLAYER_LOGOUT()
    self:ResetCVars(true)
end

-- Event: CVar update
function Fishpad:CVAR_UPDATE(event, cvarName)
    if self:IsFishing() then return end
    
    for i = 1, #CVarCacheSounds do
        if CVarCacheSounds[i] == cvarName then
            soundCache[CVarCacheSounds[i]] = GetCVar(cvarName)
        end
    end
end

-- Event: Entering world
function Fishpad:PLAYER_ENTERING_WORLD()
    self:UpdateFishingSkill()
    self.sessionData.zone = GetZoneText()
    self:UpdateMainWindow()
end

-- Event: Zone changed
function Fishpad:ZONE_CHANGED_NEW_AREA()
    self.sessionData.zone = GetZoneText()
    self:UpdateMainWindow()
    if self.CheckCycleFish then
        pcall(self.CheckCycleFish, self)
    end
end

-- Event: Skill changed
function Fishpad:SKILL_LINES_CHANGED()
    self:UpdateFishingSkill()
    self:UpdateMainWindow()
end

-- Event: Loot opened
function Fishpad:LOOT_OPENED()
    C_Timer.After(0.1, function()
        self:ProcessFishingLoot()
    end)
end

-- Event: Loot closed
function Fishpad:LOOT_CLOSED()
    -- Nothing needed
end

-- Event: Achievement earned
function Fishpad:ACHIEVEMENT_EARNED(event, achievementID)
    if self.ACHIEVEMENT_EARNED_Handler then
        pcall(self.ACHIEVEMENT_EARNED_Handler, self, event, achievementID)
    end
end

-- Event: Faction update
function Fishpad:UPDATE_FACTION()
    if self.UPDATE_FACTION_Handler then
        pcall(self.UPDATE_FACTION_Handler, self)
    end
end

-- Event: Trade skill window opened
function Fishpad:TRADE_SKILL_SHOW()
    if self.TRADE_SKILL_SHOW_Handler then
        pcall(self.TRADE_SKILL_SHOW_Handler, self)
    end
end

-- Event: Skill-up message in chat
function Fishpad:CHAT_MSG_SKILL(event, message)
    -- Parse fishing skill-up messages
    -- Examples:
    -- "Your skill in Fishing has increased to 44."
    -- "Your skill in Outland Fishing has increased to 44."
    -- "Your skill in Dragon Isles Fishing has increased to 10."
    
    local skillName, skillLevel = message:match("Your skill in (.+) has increased to (%d+)")
    
    if skillName and skillLevel and skillName:find("Fishing") then
        skillLevel = tonumber(skillLevel)
        
        -- Determine expansion name
        local expansionName = "Fishing"
        if skillName:find("Khaz Algar") then
            expansionName = "Khaz Algar"
        elseif skillName:find("Dragon Isles") then
            expansionName = "Dragon Isles"
        elseif skillName:find("Shadowlands") then
            expansionName = "Shadowlands"
        elseif skillName:find("Kul Tiran") then
            expansionName = "Kul Tiran"
        elseif skillName:find("Zandalari") then
            expansionName = "Zandalari"
        elseif skillName:find("Legion") then
            expansionName = "Legion"
        elseif skillName:find("Draenor") then
            expansionName = "Draenor"
        elseif skillName:find("Pandaria") then
            expansionName = "Pandaria"
        elseif skillName:find("Cataclysm") then
            expansionName = "Cataclysm"
        elseif skillName:find("Northrend") then
            expansionName = "Northrend"
        elseif skillName:find("Outland") then
            expansionName = "Outland"
        end
        
        -- Update cached skill
        if not self.cachedAllFishingSkills then
            self.cachedAllFishingSkills = {}
        end
        
        if self.cachedAllFishingSkills[expansionName] then
            -- Update current skill level, keep max
            self.cachedAllFishingSkills[expansionName].current = skillLevel
        else
            -- New skill, estimate max based on expansion
            local maxSkill = 100
            if expansionName == "Outland" or expansionName == "Northrend" then
                maxSkill = 75
            elseif expansionName == "Cataclysm" or expansionName == "Pandaria" then
                maxSkill = 75
            end
            
            self.cachedAllFishingSkills[expansionName] = {
                current = skillLevel,
                max = maxSkill
            }
        end
        
        -- Save to profile
        self.db.profile.cachedFishingSkills = self.cachedAllFishingSkills
        
        -- Update display
        self:UpdateFishingSkill()
        if self.UpdateMainWindow then
            self:UpdateMainWindow()
        end
        
        self:Print(string.format("%s increased to %d!", expansionName, skillLevel))
    end
end

-- Process fishing loot
function Fishpad:ProcessFishingLoot()
    local numItems = GetNumLootItems()
    
    for i = 1, numItems do
        local itemLink = GetLootSlotLink(i)
        if itemLink then
            local _, _, quantity = GetLootSlotInfo(i)
            self:AddCatchToSession(itemLink, quantity or 1)
        end
    end
    
    C_Timer.After(0.5, function()
        self:UpdateMainWindow()
    end)
end

-- Add catch to session
function Fishpad:AddCatchToSession(itemLink, quantity)
    local itemID = tonumber(itemLink:match("item:(%d+)"))
    if not itemID then return end
    
    -- Debug output
    self:Print("Caught: "..itemLink.." x"..(quantity or 1))
    
    if not self.sessionData.catches[itemID] then
        self.sessionData.catches[itemID] = {
            link = itemLink,
            count = 0,
            value = 0,
            priceSource = "vendor",
        }
    end
    
    self.sessionData.catches[itemID].count = self.sessionData.catches[itemID].count + quantity
    
    -- Get price
    if self.GetItemPrice then
        local success, price, source = pcall(self.GetItemPrice, self, itemID)
        if success and price then
            self.sessionData.catches[itemID].value = price * self.sessionData.catches[itemID].count
            self.sessionData.catches[itemID].priceSource = source or "vendor"
        end
    end
    
    self:CalculateTotalValue()
    self:UpdateMainWindow()
end

-- Calculate total value
function Fishpad:CalculateTotalValue()
    local total = 0
    for _, data in pairs(self.sessionData.catches) do
        total = total + (data.value or 0)
    end
    self.sessionData.totalValue = total
end

-- Start session
function Fishpad:StartSession()
    self.sessionData.active = true
    self.sessionData.startTime = GetTime()
    self.sessionData.catches = {}
    self.sessionData.totalValue = 0
    self.sessionData.lastActivity = GetTime()
    self.sessionData.zone = GetZoneText()
    self.sessionData.paused = false
    self.sessionData.pausedDuration = 0
    self.sessionData.pauseStartTime = 0
    
    self:UpdateFishingSkill()
    self:UpdateMainWindow()
    
    self:Print("Fishing session started in " .. self.sessionData.zone)
end

-- End session
function Fishpad:EndSession()
    if not self.sessionData.active then return end
    
    local duration = GetTime() - self.sessionData.startTime - (self.sessionData.pausedDuration or 0)
    local minutes = math.floor(duration / 60)
    local seconds = math.floor(duration % 60)
    
    -- Save session catches to historical data
    if next(self.sessionData.catches) then  -- Only save if there are catches
        local sessionRecord = {
            timestamp = time(),
            date = date("%Y-%m-%d %H:%M:%S"),
            duration = duration,
            zone = self.sessionData.zone,
            catches = {},
            totalValue = self.sessionData.totalValue,
            totalFish = 0  -- Initialize totalFish counter
        }
        
        -- Copy catches to historical record and count total fish
        for itemID, data in pairs(self.sessionData.catches) do
            sessionRecord.catches[itemID] = {
                link = data.link,
                count = data.count,
                value = data.value or 0
            }
            sessionRecord.totalFish = sessionRecord.totalFish + data.count
        end
        
        -- Add to historical catches in profile (persistent)
        table.insert(self.db.profile.historicalCatches, 1, sessionRecord)  -- Insert at beginning (newest first)
        
        -- Keep only last 100 sessions to avoid bloat
        while #self.db.profile.historicalCatches > 100 do
            table.remove(self.db.profile.historicalCatches)
        end
        
        -- Update the in-memory reference
        self.historicalCatches = self.db.profile.historicalCatches
    end
    
    self:Print(string.format("Session ended. Duration: %dm %ds", minutes, seconds))
    
    self.sessionData.active = false
    self.sessionData.paused = false
    self.sessionData.pausedDuration = 0
end

-- Check session timeout
function Fishpad:CheckSessionTimeout()
    if not self.sessionData.active then return end
    
    local timeout = self.db.profile.sessionTimeout * 60
    if GetTime() - self.sessionData.lastActivity > timeout then
        self:EndSession()
    end
end

-- Update fishing skill
function Fishpad:UpdateFishingSkill()
    local skillName = "Fishing"
    local currentZone = self.sessionData.zone or GetZoneText()
    
    -- Zone to skill name mapping for display purposes
    local zoneSkillNameMap = {
        -- The War Within
        ["Isle of Dorn"] = "Khaz Algar",
        ["The Ringing Deeps"] = "Khaz Algar",
        ["Hallowfall"] = "Khaz Algar",
        ["Azj-Kahet"] = "Khaz Algar",
        
        -- Dragonflight
        ["The Waking Shores"] = "Dragon Isles",
        ["Ohn'ahran Plains"] = "Dragon Isles",
        ["The Azure Span"] = "Dragon Isles",
        ["Thaldraszus"] = "Dragon Isles",
        ["The Forbidden Reach"] = "Dragon Isles",
        ["Zaralek Cavern"] = "Dragon Isles",
        
        -- Shadowlands
        ["Bastion"] = "Shadowlands",
        ["Maldraxxus"] = "Shadowlands",
        ["Ardenweald"] = "Shadowlands",
        ["Revendreth"] = "Shadowlands",
        ["The Maw"] = "Shadowlands",
        ["Korthia"] = "Shadowlands",
        
        -- Battle for Azeroth
        ["Tiragarde Sound"] = "Kul Tiran",
        ["Drustvar"] = "Kul Tiran",
        ["Stormsong Valley"] = "Kul Tiran",
        ["Zuldazar"] = "Zandalari",
        ["Nazmir"] = "Zandalari",
        ["Vol'dun"] = "Zandalari",
        
        -- Legion
        ["Azsuna"] = "Legion",
        ["Val'sharah"] = "Legion",
        ["Highmountain"] = "Legion",
        ["Stormheim"] = "Legion",
        ["Suramar"] = "Legion",
        ["Broken Shore"] = "Legion",
        
        -- Warlords of Draenor
        ["Frostfire Ridge"] = "Draenor",
        ["Gorgrond"] = "Draenor",
        ["Talador"] = "Draenor",
        ["Spires of Arak"] = "Draenor",
        ["Nagrand"] = "Draenor",
        ["Tanaan Jungle"] = "Draenor",
        
        -- Burning Crusade (Outland)
        ["Shadowmoon Valley"] = "Outland",
        ["Hellfire Peninsula"] = "Outland",
        ["Zangarmarsh"] = "Outland",
        ["Terokkar Forest"] = "Outland",
        ["Blade's Edge Mountains"] = "Outland",
        ["Netherstorm"] = "Outland",
        ["Isle of Quel'Danas"] = "Outland",
        
        -- Wrath of the Lich King
        ["Borean Tundra"] = "Northrend",
        ["Howling Fjord"] = "Northrend",
        ["Dragonblight"] = "Northrend",
        ["Grizzly Hills"] = "Northrend",
        ["Zul'Drak"] = "Northrend",
        ["Sholazar Basin"] = "Northrend",
        ["The Storm Peaks"] = "Northrend",
        ["Icecrown"] = "Northrend",
        ["Wintergrasp"] = "Northrend",
        ["Crystalsong Forest"] = "Northrend",
        
        -- Mists of Pandaria
        ["The Jade Forest"] = "Pandaria",
        ["Valley of the Four Winds"] = "Pandaria",
        ["Krasarang Wilds"] = "Pandaria",
        ["Kun-Lai Summit"] = "Pandaria",
        ["Townlong Steppes"] = "Pandaria",
        ["Dread Wastes"] = "Pandaria",
        ["Vale of Eternal Blossoms"] = "Pandaria",
        ["Isle of Thunder"] = "Pandaria",
        ["Timeless Isle"] = "Pandaria",
    }
    
    -- Get zone-specific skill name
    skillName = zoneSkillNameMap[currentZone] or "Fishing"
    
    -- Look up cached skill data for this zone
    local skillLevel = 0
    local maxSkill = 0
    
    if self.cachedAllFishingSkills and self.cachedAllFishingSkills[skillName] then
        skillLevel = self.cachedAllFishingSkills[skillName].current
        maxSkill = self.cachedAllFishingSkills[skillName].max
    end
    
    self.sessionData.fishingSkill = skillLevel
    self.sessionData.fishingSkillMax = maxSkill
    self.sessionData.fishingSkillName = skillName
end

-- Capture fishing skill when profession window opens
function Fishpad:TRADE_SKILL_SHOW_Handler()
    -- Small delay to ensure tooltip data is loaded
    C_Timer.After(0.5, function()
        self:CaptureFishingSkillFromProfessionWindow()
    end)
end

function Fishpad:CaptureFishingSkillFromProfessionWindow()
    -- Store all found fishing skills
    local allFishingSkills = {}
    
    -- Method 1: Try C_TradeSkillUI for modern professions (TWW)
    if C_TradeSkillUI and C_TradeSkillUI.GetChildProfessionInfos then
        -- Get child professions (expansion-specific skills)
        local childProfessions = C_TradeSkillUI.GetChildProfessionInfos()
        for _, profInfo in ipairs(childProfessions or {}) do
            if profInfo.professionName and profInfo.professionName:find("Fishing") and not profInfo.professionName:find("Gear") then
                local expansionName = profInfo.professionName:gsub(" Fishing", "")
                local skillLevel = profInfo.skillLevel or 0
                local maxSkill = profInfo.maxSkillLevel or 0
                
                if skillLevel > 0 or maxSkill > 0 then
                    allFishingSkills[expansionName] = {
                        current = skillLevel,
                        max = maxSkill
                    }
                    self:Print(string.format("Detected %s Fishing: %d/%d", expansionName, skillLevel, maxSkill))
                end
            end
        end
    end
    
    -- Method 2: Try scanning profession tooltip (works for older expansions)
    if not FishpadScanTooltip then
        CreateFrame("GameTooltip", "FishpadScanTooltip", UIParent, "GameTooltipTemplate")
    end
    
    local prof1, prof2 = GetProfessions()
    for _, profIndex in ipairs({prof1, prof2}) do
        if profIndex then
            local profName = GetProfessionInfo(profIndex)
            if profName and profName:find("Fishing") then
                FishpadScanTooltip:SetOwner(UIParent, "ANCHOR_NONE")
                FishpadScanTooltip:SetProfession(profIndex)
                
                -- Track current expansion we're reading
                local currentExpansion = nil
                
                -- Scan all tooltip lines
                for i = 1, FishpadScanTooltip:NumLines() do
                    local line = _G["FishpadScanTooltipTextLeft" .. i]
                    if line then
                        local text = line:GetText()
                        if text then
                            -- Check if this line contains an expansion name
                            if text:find("Khaz Algar") then
                                currentExpansion = "Khaz Algar"
                            elseif text:find("Dragon Isles") then
                                currentExpansion = "Dragon Isles"
                            elseif text:find("Shadowlands") then
                                currentExpansion = "Shadowlands"
                            elseif text:find("Kul Tiran") then
                                currentExpansion = "Kul Tiran"
                            elseif text:find("Zandalari") then
                                currentExpansion = "Zandalari"
                            elseif text:find("Legion") then
                                currentExpansion = "Legion"
                            elseif text:find("Draenor") then
                                currentExpansion = "Draenor"
                            elseif text:find("Pandaria") then
                                currentExpansion = "Pandaria"
                            elseif text:find("Cataclysm") then
                                currentExpansion = "Cataclysm"
                            elseif text:find("Northrend") then
                                currentExpansion = "Northrend"
                            elseif text:find("Outland") then
                                currentExpansion = "Outland"
                            end
                            
                            -- Check if this line has skill numbers
                            local current, max = text:match("(%d+)%s*/%s*(%d+)")
                            if current and max and currentExpansion then
                                -- Store this skill
                                if not allFishingSkills[currentExpansion] then
                                    allFishingSkills[currentExpansion] = {
                                        current = tonumber(current),
                                        max = tonumber(max)
                                    }
                                    self:Print(string.format("Detected %s Fishing: %d/%d", currentExpansion, tonumber(current), tonumber(max)))
                                end
                            end
                        end
                    end
                end
                FishpadScanTooltip:Hide()
            end
        end
    end
    
    -- Method 3: Try GetProfessionInfo with secondary professions
    local prof1, prof2, archaeology, fishing, cooking, firstAid = GetProfessions()
    if fishing then
        local name, _, rank, maxRank = GetProfessionInfo(fishing)
        if name and rank and maxRank and rank > 0 then
            -- This is base fishing skill
            if not allFishingSkills["Fishing"] then
                allFishingSkills["Fishing"] = {
                    current = rank,
                    max = maxRank
                }
                self:Print(string.format("Detected Base Fishing: %d/%d", rank, maxRank))
            end
        end
    end
    
    -- Store all fishing skills in cache
    if not self.cachedAllFishingSkills then
        self.cachedAllFishingSkills = {}
    end
    
    -- Merge new data with existing cache
    for expansion, skill in pairs(allFishingSkills) do
        self.cachedAllFishingSkills[expansion] = skill
    end
    
    -- Save to profile for persistence
    self.db.profile.cachedFishingSkills = self.cachedAllFishingSkills
    
    -- Update the display with current zone's skill
    self:UpdateFishingSkill()
    if self.UpdateMainWindow then
        self:UpdateMainWindow()
    end
end

-- Sound functions
function Fishpad:PlayEnhancedSplashSound()
    if not self.db.profile.enhancedSounds then return end
    
    local volume = self.db.profile.splashVolume or 1.5
    for i = 1, math.min(math.floor(volume * 2), 5) do
        C_Timer.After((i-1) * 0.05, function()
            if SOUNDKIT and SOUNDKIT.FISHING_BOBBER_SPLASH then
                pcall(PlaySound, SOUNDKIT.FISHING_BOBBER_SPLASH, "Master")
            end
        end)
    end
end

function Fishpad:PlayEnhancedReelSound()
    if not self.db.profile.enhancedSounds then return end
    
    local volume = self.db.profile.reelVolume or 1.5
    for i = 1, math.min(math.floor(volume * 2), 5) do
        C_Timer.After((i-1) * 0.05, function()
            if SOUNDKIT and SOUNDKIT.FISHING_REEL_IN then
                pcall(PlaySound, SOUNDKIT.FISHING_REEL_IN, "Master")
            end
        end)
    end
end

-- Slash commands
function Fishpad:SlashCommand(input)
    if input == "reset" then
        self:EndSession()
        self.sessionData.catches = {}
        self.sessionData.totalValue = 0
        self:UpdateMainWindow()
        self:Print("Session reset!")
        
    elseif input == "show" then
        self.db.profile.showWindow = true
        if self.CreateMainWindow then
            pcall(self.CreateMainWindow, self)
        end
        
    elseif input == "hide" then
        self.db.profile.showWindow = false
        if self.mainWindow then
            self.mainWindow:Hide()
        end
        
    elseif input == "config" or input == "" then
        if self.OpenConfig then
            pcall(self.OpenConfig, self)
        else
            self:Print("Usage: /fp show | hide | reset | config")
        end
        
    else
        self:Print("Commands:")
        self:Print("/fp show - Show window")
        self:Print("/fp hide - Hide window")
        self:Print("/fp reset - Reset session")
        self:Print("/fp config - Open settings")
    end
end

-- Stub for UpdateMainWindow
function Fishpad:UpdateMainWindow()
    -- Will be replaced by UI.lua
end
-- force the window to show in the top-left corner once per session
function Fishpad:ShowWindowTopLeft()
    if not self.db.profile.showWindow then return end        -- user has window disabled
    if self.mainWindow and self.mainWindow:IsShown() then return end  -- already visible

    self:CreateMainWindow()                                -- builds it if needed

    local f = self.mainWindow
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 15, -15)    -- upper-left with small gap
    f:Show()
end