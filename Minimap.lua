-- Minimap.lua
local Fishpad = LibStub("AceAddon-3.0"):GetAddon("Fishpad")

function Fishpad:SetupMinimapButton()
    if self.minimapButton then return end   -- already created

    local button = CreateFrame("Button", "FishpadMinimapButton", Minimap)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    local icon = button:CreateTexture(nil, "BACKGROUND")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 1)
    icon:SetTexture("Interface\\Icons\\Trade_Fishing")

    local overlay = button:CreateTexture(nil, "OVERLAY")
    overlay:SetSize(53, 53)
    overlay:SetPoint("TOPLEFT")
    overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetSize(20, 20)
    highlight:SetPoint("CENTER", 0, 1)
    highlight:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    highlight:SetBlendMode("ADD")

    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("Fishpad", 1, 1, 1)
        GameTooltip:AddLine("Left-click: Toggle window")
        GameTooltip:AddLine("Right-click: Settings")
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    button:SetScript("OnClick", function(_, btn)
        if btn == "LeftButton" then
            Fishpad:ToggleMainWindow()
        elseif btn == "RightButton" then
            Fishpad:OpenConfig()
        end
    end)

    button:SetScript("OnDragStart", function(self)
        if not Fishpad.db.profile.minimapButton.lock then
            self:LockHighlight()
            self.isDragging = true
        end
    end)
    button:SetScript("OnDragStop", function(self)
        self:UnlockHighlight()
        self.isDragging = false
    end)
    button:SetScript("OnUpdate", function(self)
        if self.isDragging then
            local mx, my = Minimap:GetCenter()
            local px, py = GetCursorPosition()
            local scale  = Minimap:GetEffectiveScale()
            px, py = px / scale, py / scale
            local angle  = math.atan2(py - my, px - mx)
            local degrees = math.deg(angle)
            if degrees < 0 then degrees = degrees + 360 end
            Fishpad.db.profile.minimapButton.minimapPos = degrees
            Fishpad:UpdateMinimapButtonPosition()
        end
    end)

    self.minimapButton = button
    self:UpdateMinimapButtonPosition()

    --  show/hide according to profile (now guaranteed boolean)
    if not self.db.profile.minimapButton.hide then
        button:Show()
        self:Print("Minimap button created and shown!")
    else
        button:Hide()
    end
end

function Fishpad:UpdateMinimapButtonPosition()
    if not self.minimapButton then return end
    local angle = math.rad(self.db.profile.minimapButton.minimapPos or 220)
    local x, y  = math.cos(angle) * 80, math.sin(angle) * 80
    self.minimapButton:ClearAllPoints()
    self.minimapButton:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

function Fishpad:ToggleMainWindow()
    if self.mainWindow and self.mainWindow:IsShown() then
        self.mainWindow:Hide()
        self.db.profile.showWindow = false
        self:Print("Window hidden")
    else
        self.db.profile.showWindow = true
        self:CreateMainWindow()
        self:Print("Window shown")
    end
end

function Fishpad:ShowMinimapButton()
    if self.minimapButton then
        self.minimapButton:Show()
        self.db.profile.minimapButton.hide = false
        self:Print("Minimap button shown")
    end
end

function Fishpad:HideMinimapButton()
    if self.minimapButton then
        self.minimapButton:Hide()
        self.db.profile.minimapButton.hide = true
        self:Print("Minimap button hidden")
    end
end