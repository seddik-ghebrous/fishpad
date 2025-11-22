-- Config.lua
local Fishpad = LibStub("AceAddon-3.0"):GetAddon("Fishpad")
local AceConfig = LibStub("AceConfig-3.0")
local AceConfigDialog = LibStub("AceConfigDialog-3.0")

function Fishpad:OpenConfig()
    AceConfigDialog:Open("Fishpad")
end

local options = {
    name = "Fishpad",
    handler = Fishpad,
    type = "group",
    args = {
        general = {
            name = "General Settings",
            type = "group",
            order = 1,
            args = {
                enabled = {
                    name = "Enable Addon",
                    desc = "Enable or disable Fishpad",
                    type = "toggle",
                    set = function(info, val) Fishpad.db.profile.enabled = val end,
                    get = function(info) return Fishpad.db.profile.enabled end,
                    order = 1,
                },
                keybindInfo = {
                    name = "|cffFFD700How to set up your keybind:|r\n\n1. Press ESC → Keybindings\n2. Scroll to 'FISHPAD' section\n3. Bind 'Cast and Interact' to your key\n4. Press your key to cast, press again to loot!",
                    type = "description",
                    order = 2,
                },
                header1 = {
                    name = "Session Settings",
                    type = "header",
                    order = 3,
                },
                sessionTimeout = {
                    name = "Session Timeout",
                    desc = "Minutes of inactivity before session automatically ends",
                    type = "range",
                    min = 1,
                    max = 30,
                    step = 1,
                    set = function(info, val) Fishpad.db.profile.sessionTimeout = val end,
                    get = function(info) return Fishpad.db.profile.sessionTimeout end,
                    order = 4,
                },
                resetSession = {
                    name = "Reset Session",
                    desc = "Manually reset the current fishing session",
                    type = "execute",
                    func = function()
                        Fishpad:SlashCommand("reset")
                    end,
                    order = 5,
                },
            },
        },
        sounds = {
            name = "Sound Settings",
            type = "group",
            order = 2,
            args = {
                enhancedSounds = {
                    name = "Enable Enhanced Sounds",
                    desc = "Play louder fishing sounds when bobber splashes and when reeling in",
                    type = "toggle",
                    set = function(info, val) Fishpad.db.profile.enhancedSounds = val end,
                    get = function(info) return Fishpad.db.profile.enhancedSounds end,
                    order = 1,
                },
                splashVolume = {
                    name = "Splash Sound Volume",
                    desc = "Volume multiplier for the fishing bobber splash sound (when fish bites)",
                    type = "range",
                    min = 0.5,
                    max = 5.0,
                    step = 0.1,
                    set = function(info, val) Fishpad.db.profile.splashVolume = val end,
                    get = function(info) return Fishpad.db.profile.splashVolume end,
                    disabled = function() return not Fishpad.db.profile.enhancedSounds end,
                    order = 2,
                },
                reelVolume = {
                    name = "Reel Sound Volume",
                    desc = "Volume multiplier for the fishing reel sound (when catching fish)",
                    type = "range",
                    min = 0.5,
                    max = 5.0,
                    step = 0.1,
                    set = function(info, val) Fishpad.db.profile.reelVolume = val end,
                    get = function(info) return Fishpad.db.profile.reelVolume end,
                    disabled = function() return not Fishpad.db.profile.enhancedSounds end,
                    order = 3,
                },
                testSplash = {
                    name = "Test Splash Sound",
                    desc = "Play the enhanced splash sound to test volume",
                    type = "execute",
                    func = function()
                        if Fishpad.db.profile.enhancedSounds then
                            Fishpad:PlayEnhancedSplashSound()
                            Fishpad:Print("Playing splash sound...")
                        else
                            Fishpad:Print("Enable enhanced sounds first!")
                        end
                    end,
                    order = 4,
                },
                testReel = {
                    name = "Test Reel Sound",
                    desc = "Play the enhanced reel sound to test volume",
                    type = "execute",
                    func = function()
                        if Fishpad.db.profile.enhancedSounds then
                            Fishpad:PlayEnhancedReelSound()
                            Fishpad:Print("Playing reel sound...")
                        else
                            Fishpad:Print("Enable enhanced sounds first!")
                        end
                    end,
                    order = 5,
                },
                soundsDescription = {
                    name = "\n|cffFFD700Tip:|r Enhanced sounds help you hear when a fish bites, especially useful when fishing while doing other activities. The sounds will be multiplied by the volume settings above.",
                    type = "description",
                    order = 6,
                },
            },
        },
        lure = {
            name = "Lure Settings",
            type = "group",
            order = 3,
            args = {
                promptLure = {
                    name = "Prompt for Lure",
                    desc = "Show a dialog asking to apply lure when starting to fish",
                    type = "toggle",
                    set = function(info, val) Fishpad.db.profile.promptLure = val end,
                    get = function(info) return Fishpad.db.profile.promptLure end,
                    order = 1,
                },
                autoLure = {
                    name = "Auto-Apply Best Lure",
                    desc = "Automatically apply the best available lure without prompting",
                    type = "toggle",
                    set = function(info, val)
                        Fishpad.db.profile.autoLure = val
                        if val then
                            Fishpad.db.profile.promptLure = false
                        end
                    end,
                    get = function(info) return Fishpad.db.profile.autoLure end,
                    order = 2,
                },
                autoGiantBobber = {
                    name = "Auto-Apply Giant Bobber",
                    desc = "Automatically use a Giant Bobber when casting if available",
                    type = "toggle",
                    set = function(info, val) Fishpad.db.profile.autoGiantBobber = val end,
                    get = function(info) return Fishpad.db.profile.autoGiantBobber end,
                    order = 3,
                },
                description = {
                    name = "\nWhen a lure expires, you will always be prompted to reapply.\n\nGiant Bobbers make your fishing bobber larger and easier to see. They are consumable items that last for 1 hour.",
                    type = "description",
                    order = 4,
                },
            },
        },
        window = {
            name = "Window Settings",
            type = "group",
            order = 4,
            args = {
                showWindow = {
                    name = "Show Window",
                    desc = "Show or hide the main Fishpad window",
                    type = "toggle",
                    set = function(info, val)
                        Fishpad.db.profile.showWindow = val
                        if val then
                            Fishpad:CreateMainWindow()
                        else
                            if Fishpad.mainWindow then
                                Fishpad.mainWindow:Hide()
                            end
                        end
                    end,
                    get = function(info) return Fishpad.db.profile.showWindow end,
                    order = 1,
                },
                windowLocked = {
                    name = "Lock Window",
                    desc = "Lock window position and size",
                    type = "toggle",
                    set = function(info, val)
                        Fishpad.db.profile.windowLocked = val
                        if Fishpad.mainWindow then
                            Fishpad:ToggleWindowLock()
                        end
                    end,
                    get = function(info) return Fishpad.db.profile.windowLocked end,
                    order = 2,
                },
                resetPosition = {
                    name = "Reset Window Position",
                    desc = "Reset window to default position and size",
                    type = "execute",
                    func = function()
                        Fishpad.db.profile.windowPosition = {
                            point = "RIGHT",
                            x = -50,
                            y = 0,
                        }
                        Fishpad.db.profile.windowSize = {
                            width = 350,
                            height = 600,
                        }
                        if Fishpad.mainWindow then
                            Fishpad.mainWindow:ClearAllPoints()
                            Fishpad.mainWindow:SetPoint("RIGHT", -50, 0)
                            Fishpad.mainWindow:SetSize(350, 600)
                        end
                        Fishpad:Print("Window position reset!")
                    end,
                    order = 3,
                },
                header1 = {
                    name = "Minimap Button",
                    type = "header",
                    order = 4,
                },
                showMinimapButton = {
                    name = "Show Minimap Button",
                    desc = "Show or hide the Fishpad minimap button",
                    type = "toggle",
                    set = function(_, val)
                        Fishpad.db.profile.minimapButton.hide = not val   -- invert logic
                        if val then
                            Fishpad:ShowMinimapButton()
                        else
                            Fishpad:HideMinimapButton()
                        end
                    end,
                    get = function()
                        return not Fishpad.db.profile.minimapButton.hide
                    end,
                    order = 5,
                },
                lockMinimapButton = {
                    name = "Lock Minimap Button",
                    desc = "Prevent the minimap button from being dragged",
                    type = "toggle",
                    set = function(info, val)
                        Fishpad.db.profile.minimapButton.lock = val
                    end,
                    get = function(info) return Fishpad.db.profile.minimapButton.lock end,
                    order = 6,
                },
                minimapButtonDesc = {
                    name = "\n|cffFFD700Tip:|r You can drag the minimap button around the minimap when unlocked. Left-click opens the window, right-click opens settings.",
                    type = "description",
                    order = 7,
                },
            },
        },
        about = {
            name = "About",
            type = "group",
            order = 5,
            args = {
                description = {
                    name = "Fishpad - Advanced Fishing Addon\n\nVersion 2.0.0\n\nFeatures:\n- Keybind fishing (cast and loot with one key!)\n- Session tracking with catch history\n- Auction house price integration\n- Automatic lure application\n- Cycle fish alerts\n- Achievement and reputation tracking\n- Enhanced fishing sounds\n\n|cffFFD700Important:|r Set your keybind in ESC → Keybindings → FISHPAD",
                    type = "description",
                    fontSize = "medium",
                    order = 1,
                },
            },
        },
    },
}

function Fishpad:SetupConfig()
    AceConfig:RegisterOptionsTable("Fishpad", options)
    AceConfigDialog:AddToBlizOptions("Fishpad", "Fishpad")
end

-- Initialize config on load
Fishpad:SetupConfig()