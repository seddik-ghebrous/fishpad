-- UI.lua  –  The War Within 11.0.5  (retail)
local Fishpad = LibStub("AceAddon-3.0"):GetAddon("Fishpad")

--------------------------------------------------
--  UTILS  (must be first)
--------------------------------------------------
local function NewFont(parent,size,wrap)
    local f = parent:CreateFontString(nil,"OVERLAY","GameFontNormal")
    local font,_,flags = f:GetFont()
    f:SetFont(font,size or 14,flags)
    if wrap then f:SetWordWrap(true) end
    return f
end

--------------------------------------------------
--  WINDOW TITLE
--------------------------------------------------
function Fishpad:SetWindowTitle(text)
    if self.mainWindow and self.mainWindow.title then
        self.mainWindow.title:SetText("Fishpad  –  "..text)
    end
end

--------------------------------------------------
--  TAB CORE
--------------------------------------------------
function Fishpad:SwitchTab(which)
    local w = self.mainWindow
    if not w then return end
    if not w.catchesFrame then
        w.catchesFrame = w.scrollFrame
        w.achieveFrame = CreateFrame("Frame",nil,w)
        w.achieveFrame:SetAllPoints(w.catchesFrame)
        w.repFrame     = CreateFrame("Frame",nil,w)
        w.repFrame:SetAllPoints(w.catchesFrame)
        w.historyFrame = CreateFrame("Frame",nil,w)
        w.historyFrame:SetAllPoints(w.catchesFrame)
    end
    w.catchesFrame:Hide(); w.achieveFrame:Hide(); w.repFrame:Hide(); w.historyFrame:Hide()
    
    -- Show/hide reset button based on tab
    if w.resetHistoryBtn then
        if which == "history" then
            w.resetHistoryBtn:Show()
        else
            w.resetHistoryBtn:Hide()
        end
    end
    
    if which=="achieve" then
        w.achieveFrame:Show(); self:UpdateAchievementsList(); self:SetWindowTitle("Achievements")
    elseif which=="rep" then
        w.repFrame:Show(); self:UpdateReputationList(); self:SetWindowTitle("Reputations")
    elseif which=="history" then
        w.historyFrame:Show(); self:UpdateHistoryList(); self:SetWindowTitle("History")
    else
        w.catchesFrame:Show(); self:SetWindowTitle("Catches")
    end
    if w.catchesTitle then w.catchesTitle:SetShown(which=="catches") end
end

function Fishpad:BuildTabs()
    local w = self.mainWindow
    if w.tabFrame then return end
    w.tabFrame = CreateFrame("Frame",nil,w)
    -- Position tabs INSIDE window, below the title
    w.tabFrame:SetPoint("TOPLEFT",w,"TOPLEFT",6,-35)
    w.tabFrame:SetSize(400,24)
    local function AddTab(i,text,key)
        local b = CreateFrame("Button",nil,w.tabFrame,"UIPanelButtonTemplate")
        b:SetSize(80,22); b:SetPoint("LEFT",(i-1)*85,0)  -- Reduced from 90/95 to 80/85
        b:SetText(text)
        b:SetScript("OnClick",function() self:SwitchTab(key) end)
        return b
    end
    w.tabs = {
        AddTab(1,"Catches","catches"),
        AddTab(2,"Achievements","achieve"),
        AddTab(3,"Reputations","rep"),
        AddTab(4,"History","history"),
    }
end

--------------------------------------------------
--  ACHIEVEMENTS TAB  (resize-wrap + mini tracker button)
--------------------------------------------------
function Fishpad:UpdateAchievementsList()
    local w = self.mainWindow
    if not w or not w.achieveFrame then return end
    local f = w.achieveFrame
    local sc = f.scrollChild

    if not sc then
        local sf = CreateFrame("ScrollFrame", nil, f, "BackdropTemplate")
        sf:SetAllPoints(f)
        sf:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 }
        })
        sf:SetBackdropColor(0.1, 0.1, 0.1, 0.8)
        sf:SetBackdropBorderColor(0.6, 0.6, 0.6, 0.8)

        local sb = CreateFrame("Slider", nil, sf, "UIPanelScrollBarTemplate")
        sb:SetPoint("TOPLEFT", sf, "TOPRIGHT", 4, -16)
        sb:SetPoint("BOTTOMLEFT", sf, "BOTTOMRIGHT", 4, 16)
        sb:SetMinMaxValues(0, 1)
        sb:SetValueStep(1)
        sb:SetWidth(16)
        sf.scrollBar = sb

        sc = CreateFrame("Frame", nil, sf)
        sc:SetSize(sf:GetWidth() - 8, 1)
        sf:SetScrollChild(sc)
        sb:SetScript("OnValueChanged", function(_, v) sf:SetVerticalScroll(v) end)
        
        -- Enable mouse wheel scrolling
        sf:EnableMouseWheel(true)
        sf:SetScript("OnMouseWheel", function(self, delta)
            local current = sb:GetValue()
            local minVal, maxVal = sb:GetMinMaxValues()
            local step = 20  -- Scroll speed
            if delta > 0 then
                sb:SetValue(math.max(minVal, current - step))
            else
                sb:SetValue(math.min(maxVal, current + step))
            end
        end)
        
        f.scrollChild, f.scrollFrame, f.scrollBar = sc, sf, sb
    end

    for _, c in ipairs({ sc:GetChildren() }) do c:Hide() end
    self:UpdateAchievementData()
    local list = self.achievementData.achievements or {}
    local y = 0

    for _, ach in ipairs(list) do
        if not ach.completed then
            local hasProgress = ach.progress and ach.progress.total > 1
            local row = CreateFrame("Frame", nil, sc, "BackdropTemplate")
            row:SetPoint("TOPLEFT", 0, -y)
            row:SetWidth(sc:GetWidth())
            row:SetHeight(1) -- will auto-adjust later

            row:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8X8",
                edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                tile = true, tileSize = 16, edgeSize = 10,
                insets = { left = 3, right = 3, top = 3, bottom = 3 }
            })
            row:SetBackdropColor(0.1, 0.1, 0.1, 0.85)
            row:SetBackdropBorderColor(0.4, 0.4, 0.4, 0.6)

            -- Icon
            local icon = row:CreateTexture(nil, "ARTWORK")
            icon:SetSize(40, 40)
            icon:SetPoint("TOPLEFT", 8, -8)
            icon:SetTexture(ach.icon or "Interface\\Icons\\INV_Misc_QuestionMark")

            -- View button
            local add = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
            add:SetSize(50, 22)
            add:SetPoint("TOPRIGHT", -8, -8)
            add:SetText("View")
            add:SetScript("OnClick", function()
                C_AddOns.LoadAddOn("Blizzard_AchievementUI")
                if AchievementFrame then
                    AchievementFrame:Show()
                    AchievementFrame_SelectAchievement(ach.id)
                end
                Fishpad:Print(ach.name .. " shown in Achievement panel.")
            end)

            -- Points
            local points = NewFont(row, 11, true)
            points:SetPoint("TOPRIGHT", add, "BOTTOMRIGHT", 0, -4)
            points:SetText((ach.points or 0) .. " pts")
            points:SetTextColor(1, 0.82, 0)

            -- Title
            local title = NewFont(row, 14, true)
            title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, 0)
            title:SetPoint("RIGHT", add, "LEFT", -8, 0)
            title:SetText(ach.name)
            title:SetTextColor(1, 0.82, 0)
            title:SetJustifyH("LEFT")
            title:SetWordWrap(true)

            -- Description
            local desc = NewFont(row, 11, true)
            desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
            desc:SetPoint("RIGHT", add, "LEFT", -8, 0)
            desc:SetText(ach.description or "")
            desc:SetTextColor(0.8, 0.8, 0.8)
            desc:SetJustifyH("LEFT")
            desc:SetWordWrap(true)
            desc:SetMaxLines(6)

-- Progress bar (optional)
if hasProgress then
    local progressFrame = CreateFrame("Frame", nil, row, "BackdropTemplate")
    progressFrame:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -6)
    progressFrame:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    progressFrame:SetHeight(18)
    progressFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    })
    progressFrame:SetBackdropColor(0.1, 0.1, 0.1, 0.9)
    progressFrame:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)

    -- Match fishing skill bar style
    local bar = CreateFrame("StatusBar", nil, progressFrame)
    bar:SetPoint("TOPLEFT", 2, -2)
    bar:SetPoint("BOTTOMRIGHT", -2, 2)
    bar:SetStatusBarTexture("Interface\\BUTTONS\\WHITE8X8")
    bar:SetMinMaxValues(0, ach.progress.total and ach.progress.total > 0 and ach.progress.total or 1)
    bar:SetValue(ach.progress.completed or 0)

    local barTexture = bar:GetStatusBarTexture()
    barTexture:SetHorizTile(false)
    barTexture:SetVertTile(false)

    local pct = tonumber(ach.progress.percent) or 0
    if pct >= 99.9 then
        -- Purple gradient for (almost) complete / complete
        barTexture:SetGradient("HORIZONTAL",
            CreateColor(0.3, 0, 0.6, 1),
            CreateColor(0.6, 0, 1, 1))
    else
        -- Golden gradient for in-progress
        barTexture:SetGradient("HORIZONTAL",
            CreateColor(0.8, 0.5, 0, 1),
            CreateColor(1, 0.8, 0, 1))
    end

    -- Centered progress text on top of the bar
    local progressText = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    progressText:SetPoint("CENTER", bar, "CENTER", 0, 0)

    local completed = ach.progress.completed or 0
    local total = ach.progress.total or 0

    if total > 0 then
        progressText:SetText(string.format("%d / %d (%.0f%%)", completed, total, pct))
    else
        progressText:SetText(string.format("%d", completed))
    end

    -- Match fishing bar text style (white + outline + shadow)
    progressText:SetTextColor(1, 1, 1, 1)
    local font, size = progressText:GetFont()
    progressText:SetFont(font, size, "OUTLINE")
    progressText:SetShadowOffset(1, -1)
    progressText:SetShadowColor(0, 0, 0, 1)

    progressFrame:Show()
end


                        -- Auto-size row dynamically
            row:Show()
            row:SetHeight( math.max(
                (desc and desc:GetBottom() and (row:GetTop() - desc:GetBottom())) or 0,
                (hasProgress and 80 or 60)
            ) + 10 )

            y = y + row:GetHeight() + 4
        end
    end

    sc:SetHeight(math.max(y, 1))
    if f.scrollBar then
        f.scrollBar:SetMinMaxValues(0, math.max(0, y - (f:GetHeight() - 20)))
    end
end


--------------------------------------------------
--  MAIN WINDOW   (unchanged except mutex)
--------------------------------------------------
function Fishpad:CreateMainWindow()
    if self.mainWindow and self.mainWindow:IsShown() then return end
    if self.mainWindow then
        self.mainWindow:Show()
        self:UpdateMainWindow()
        self:BuildTabs()
        return
    end

    local f = CreateFrame("Frame","FishpadMainWindow",UIParent,"BackdropTemplate")
    f:SetSize(350,600)
    f:SetResizeBounds(350,400,350,1200)  -- Min/Max height only, width locked at 350
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:SetResizable(true)
    f:EnableMouse(true)
    
    local wp,ws = self.db.profile.windowPosition,self.db.profile.windowSize
    f:ClearAllPoints()
    f:SetPoint(wp.point,UIParent,wp.point,wp.x,wp.y)
    f:SetSize(350, ws.height)  -- Always use 350 width, only height from saved
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",tile=true,tileSize=16,edgeSize=16,insets={left=4,right=4,top=4,bottom=4}})
    f:SetBackdropColor(0.05,0.05,0.05,0.90); f:SetBackdropBorderColor(0.4,0.4,0.4,1)

    local titleBar = CreateFrame("Frame",nil,f); titleBar:SetHeight(40); titleBar:SetPoint("TOPLEFT"); titleBar:SetPoint("TOPRIGHT")
    titleBar:EnableMouse(true); titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart",function() f:StartMoving() end)
    titleBar:SetScript("OnDragStop",function() 
        f:StopMovingOrSizing()
        self:SaveWindowPosition()
    end)
    f.title = f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge"); f.title:SetPoint("TOP",titleBar,"TOP",0,-10); f.title:SetText("Fishpad"); f.title:SetTextColor(1,0.82,0)
    local close = CreateFrame("Button",nil,f,"UIPanelCloseButton"); close:SetPoint("TOPRIGHT",-5,-5); close:SetScript("OnClick",function() f:Hide() end)

    local content = CreateFrame("Frame",nil,f); content:SetPoint("TOPLEFT",20,-65); content:SetPoint("BOTTOMRIGHT",-20,40)
    local info = CreateFrame("Frame",nil,content,"BackdropTemplate"); info:SetPoint("TOPLEFT",0,0); info:SetPoint("RIGHT",-5,0); info:SetHeight(130)
    info:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",tile=true,tileSize=16,edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
    info:SetBackdropColor(0.1,0.1,0.1,0.8); info:SetBackdropBorderColor(0.6,0.6,0.6,0.8)

    local skillLab = NewFont(info,14); skillLab:SetPoint("TOPLEFT",10,-8); skillLab:SetText("Fishing Skill:")
    f.skillNameText = NewFont(info,14); f.skillNameText:SetPoint("LEFT",skillLab,"RIGHT",10,0); f.skillNameText:SetText("Unknown"); f.skillNameText:SetTextColor(1,0.82,0)
    
    -- Fishing skill progress bar container
    local skillContainer = CreateFrame("Frame", nil, info, "BackdropTemplate")
    skillContainer:SetPoint("TOPLEFT", skillLab, "BOTTOMLEFT", 0, -6)
    skillContainer:SetPoint("RIGHT", info, "RIGHT", -10, 0)
    skillContainer:SetHeight(24)
    skillContainer:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 8, edgeSize = 10,
        insets = { left = 3, right = 3, top = 3, bottom = 3 }
    })
    skillContainer:SetBackdropColor(0.05, 0.05, 0.05, 0.9)
    skillContainer:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
    
    -- Progress bar using smooth gradient texture
    local skillBar = CreateFrame("StatusBar", nil, skillContainer)
    skillBar:SetPoint("TOPLEFT", 3, -3)
    skillBar:SetPoint("BOTTOMRIGHT", -3, 3)
    -- Use a solid, reliable texture
    skillBar:SetStatusBarTexture("Interface\\BUTTONS\\WHITE8X8")
    local barTexture = skillBar:GetStatusBarTexture()
    barTexture:SetHorizTile(false)
    barTexture:SetVertTile(false)
    -- Add gradient effect
    barTexture:SetGradient("HORIZONTAL", 
        CreateColor(0.8, 0.5, 0, 1),  -- Darker orange on left
        CreateColor(1, 0.8, 0, 1))     -- Brighter yellow on right
    skillBar:SetMinMaxValues(0, 100)
    skillBar:SetValue(0)
    
    -- Skill text overlay (on top of the bar)
local skillText = skillBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
skillText:SetPoint("CENTER", skillBar, "CENTER", 0, 0)
skillText:SetText("0 / 0")
skillText:SetTextColor(1, 1, 1, 1)

-- Add black border/outline for visibility
local font, size, flags = skillText:GetFont()
skillText:SetFont(font, size, "OUTLINE")  -- or "THICKOUTLINE" if you want it stronger

-- Keep a soft black shadow as well
skillText:SetShadowOffset(1, -1)
skillText:SetShadowColor(0, 0, 0, 1)

f.skillBar = skillBar
f.skillText = skillText
f.skillContainer = skillContainer


    
    -- Reset History button (only shown on History tab)
    local resetHistoryBtn = CreateFrame("Button",nil,info,"UIPanelButtonTemplate")
    resetHistoryBtn:SetSize(60,20)
    resetHistoryBtn:SetPoint("TOPRIGHT", info, "TOPRIGHT", -10, -8)
    resetHistoryBtn:SetText("Reset")
    resetHistoryBtn:Hide()  -- Hidden by default
    resetHistoryBtn:SetScript("OnClick",function()
        StaticPopupDialogs["FISHPAD_RESET_HISTORY"] = {
            text = "Are you sure you want to delete ALL fishing session history?\n\nThis cannot be undone!",
            button1 = "Delete All",
            button2 = "Cancel",
            OnAccept = function()
                Fishpad.db.profile.historicalCatches = {}
                Fishpad.historicalCatches = {}
                Fishpad:UpdateHistoryList()
                Fishpad:Print("All session history has been cleared.")
            end,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
            preferredIndex = 3,
        }
        StaticPopup_Show("FISHPAD_RESET_HISTORY")
    end)
    f.resetHistoryBtn = resetHistoryBtn

    local zoneLab = NewFont(info,14); zoneLab:SetPoint("TOPLEFT",skillContainer,"BOTTOMLEFT",0,-8); zoneLab:SetText("Zone:")
    f.zoneValue = NewFont(info,14); f.zoneValue:SetPoint("LEFT",zoneLab,"RIGHT",10,0)

    local timeLab = NewFont(info,14); timeLab:SetPoint("TOPLEFT",zoneLab,"BOTTOMLEFT",0,-8); timeLab:SetText("Session Time:")
    f.timeValue = NewFont(info,14); f.timeValue:SetPoint("LEFT",timeLab,"RIGHT",10,0)

    -- Pause/Resume button
    local pauseBtn = CreateFrame("Button",nil,info,"UIPanelButtonTemplate")
    pauseBtn:SetSize(60,20)
    pauseBtn:SetPoint("LEFT",f.timeValue,"RIGHT",10,0)
    pauseBtn:SetText("Pause")
    pauseBtn:SetScript("OnClick",function()
        if Fishpad.sessionData.paused then
            -- Resume
            Fishpad.sessionData.pausedDuration = (Fishpad.sessionData.pausedDuration or 0) + (GetTime() - Fishpad.sessionData.pauseStartTime)
            Fishpad.sessionData.paused = false
            pauseBtn:SetText("Pause")
            Fishpad:Print("Session resumed")
        else
            -- Pause
            Fishpad.sessionData.paused = true
            Fishpad.sessionData.pauseStartTime = GetTime()
            pauseBtn:SetText("Resume")
            Fishpad:Print("Session paused")
        end
    end)
    f.pauseBtn = pauseBtn

    -- Stop button
    local stopBtn = CreateFrame("Button",nil,info,"UIPanelButtonTemplate")
    stopBtn:SetSize(50,20)
    stopBtn:SetPoint("LEFT",pauseBtn,"RIGHT",5,0)
    stopBtn:SetText("Stop")
    stopBtn:SetScript("OnClick",function()
        Fishpad:EndSession()
        pauseBtn:SetText("Pause")
        Fishpad.sessionData.paused = false
        Fishpad.sessionData.pausedDuration = 0
    end)
    f.stopBtn = stopBtn

    local valLab = NewFont(info,14); valLab:SetPoint("TOPLEFT",timeLab,"BOTTOMLEFT",0,-8); valLab:SetText("Total Value:")
    f.valueText = NewFont(info,14); f.valueText:SetPoint("LEFT",valLab,"RIGHT",10,0)

    f.catchesTitle = NewFont(f,16); f.catchesTitle:SetPoint("TOPLEFT",info,"BOTTOMLEFT",0,-15); f.catchesTitle:SetText("Catches:"); f.catchesTitle:SetTextColor(1,0.82,0)

    local scrollFrame = CreateFrame("ScrollFrame",nil,content,"BackdropTemplate"); scrollFrame:SetPoint("TOPLEFT",f.catchesTitle,"BOTTOMLEFT",0,-10); scrollFrame:SetPoint("BOTTOMRIGHT",content,"BOTTOMRIGHT",-5,0)
    scrollFrame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",tile=true,tileSize=16,edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
    scrollFrame:SetBackdropColor(0.1,0.1,0.1,0.8); scrollFrame:SetBackdropBorderColor(0.6,0.6,0.6,0.8)
    local scrollBar = CreateFrame("Slider",nil,scrollFrame,"UIPanelScrollBarTemplate"); scrollBar:SetPoint("TOPLEFT",scrollFrame,"TOPRIGHT",4,-16); scrollBar:SetPoint("BOTTOMLEFT",scrollFrame,"BOTTOMRIGHT",4,16); scrollBar:SetMinMaxValues(0,100); scrollBar:SetValueStep(1); scrollBar:SetWidth(16)
    local scrollChild = CreateFrame("Frame",nil,scrollFrame); scrollChild:SetSize(scrollFrame:GetWidth()-8,1); scrollFrame:SetScrollChild(scrollChild); scrollBar:SetScript("OnValueChanged",function(_,v) scrollFrame:SetVerticalScroll(v) end)
    
    -- Enable mouse wheel scrolling for catches
    scrollFrame:EnableMouseWheel(true)
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local current = scrollBar:GetValue()
        local minVal, maxVal = scrollBar:GetMinMaxValues()
        local step = 20
        if delta > 0 then
            scrollBar:SetValue(math.max(minVal, current - step))
        else
            scrollBar:SetValue(math.min(maxVal, current + step))
        end
    end)
    
    local grip = CreateFrame("Button",nil,f)
    grip:SetPoint("BOTTOMRIGHT",-5,5)  -- Moved to bottom-right
    grip:SetSize(32,16)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:EnableMouse(true)
    grip:SetScript("OnMouseDown",function() f:StartSizing("BOTTOM") end)  -- Only vertical resize
    grip:SetScript("OnMouseUp",function() 
        f:StopMovingOrSizing()
        self:SaveWindowSize()
    end)
    f.scrollFrame = scrollFrame
    f.scrollChild = scrollChild
    f.scrollBar = scrollBar
    f.resizeButton = grip
    self.mainWindow = f

    --  RESIZE  –  WRAP TEXT  ----------------------------------------------
    f:SetScript("OnSizeChanged", function(_,w,h)
        if Fishpad.resizeLock then return end
        Fishpad.resizeLock = true
        C_Timer.After(0.15,function()
            -- Force children to recalculate their positions
            if Fishpad.mainWindow.achieveFrame and Fishpad.mainWindow.achieveFrame.scrollChild then
                for _, child in ipairs({Fishpad.mainWindow.achieveFrame.scrollChild:GetChildren()}) do
                    if child:IsShown() then
                        child:SetWidth(child:GetWidth())  -- Force layout update
                    end
                end
            end
            Fishpad:UpdateAchievementsList()
            Fishpad:UpdateReputationList()
            Fishpad:UpdateCatchesList()
            Fishpad:UpdateHistoryList()
            Fishpad.resizeLock = nil
        end)
    end)

    -- ticker
    if not self.updateTimer then self.updateTimer = C_Timer.NewTicker(1,function() self:UpdateMainWindow() end) end
    
    -- Apply lock state
    C_Timer.After(0.1, function()
        if self.db.profile.windowLocked then
            self:ToggleWindowLock()
        end
    end)
    
    -- finish
    self:BuildTabs()
    for _,btn in ipairs(self.mainWindow.tabs) do local key=btn:GetText():lower(); if key:find("achieve") then key="achieve" elseif key:find("rep") then key="rep" elseif key:find("history") then key="history" else key="catches" end; btn:SetScript("OnClick",function() self:SwitchTab(key) end) end
    self:Print("Window created!")
end

--------------------------------------------------
--  LIST UPDATERS
--------------------------------------------------
function Fishpad:UpdateCatchesList()
    local w = self.mainWindow
    if not w or not w.scrollChild then return end
    
    -- Clear all children (including text elements)
    for _,c in ipairs({w.scrollChild:GetChildren()}) do c:Hide() end
    local texts = {w.scrollChild:GetRegions()}
    for _, region in ipairs(texts) do
        if region.GetObjectType and region:GetObjectType() == "FontString" then
            region:Hide()
        end
    end
    
    local y = 0
    local count = 0
    for itemID,data in pairs(self.sessionData.catches or {}) do
        local row = CreateFrame("Frame",nil,w.scrollChild)
        row:SetSize(w.scrollChild:GetWidth(),40)  -- Increased from 30 to 40
        row:SetPoint("TOPLEFT",0,-y)
        
        -- Icon button with tooltip (instead of just texture)
        local iconButton = CreateFrame("Button", nil, row)
        iconButton:SetSize(32, 32)
        iconButton:SetPoint("LEFT", 8, 0)
        
        -- Icon texture
        local icon = iconButton:CreateTexture(nil, "ARTWORK")
        icon:SetAllPoints()
        icon:SetTexture(GetItemIcon(itemID) or "Interface\\Icons\\INV_Misc_QuestionMark")
        
        -- Tooltip
        iconButton:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(itemID)
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(string.format("This session: %d", data.count), 1, 1, 1)
            GameTooltip:Show()
        end)
        iconButton:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
        
        -- Larger text (15 instead of 13)
        local name = NewFont(row,15,true)
        name:SetPoint("LEFT",iconButton,"RIGHT",10,0)
        name:SetText(data.link)
        name:SetPoint("RIGHT",row,"RIGHT",-70,0)  -- Use anchoring instead of SetWidth
        name:SetJustifyH("LEFT")
        name:SetTextColor(1,1,1)
        
        -- Larger count text (15 instead of 13)
        local countText = NewFont(row,15)
        countText:SetPoint("RIGHT",row,"RIGHT",-10,0)
        countText:SetText("x"..data.count)
        countText:SetTextColor(0.8,0.8,0.8)
        
        y = y + 42  -- Increased from 30 to 42 (40 + 2px spacing)
        count = count + 1
    end
    
    -- Only show "no catches" message if actually no catches AND session is active
    if count == 0 and self.sessionData.active then
        if not w.emptyText then
            w.emptyText = w.scrollChild:CreateFontString(nil,"OVERLAY","GameFontNormal")
            w.emptyText:SetPoint("TOP",0,-20)
            w.emptyText:SetTextColor(0.6,0.6,0.6)
        end
        w.emptyText:SetText("No catches yet...\n\nStart fishing to track your catches!")
        w.emptyText:Show()
    else
        if w.emptyText then
            w.emptyText:Hide()
        end
    end
    
    w.scrollChild:SetHeight(math.max(y,1))
    if w.scrollBar then 
        w.scrollBar:SetMinMaxValues(0,math.max(0,y-(w.scrollFrame:GetHeight()-20)))
    end
end

function Fishpad:UpdateMainWindow()
    local w = self.mainWindow
    if not w or not w:IsShown() then return end
    local s = self.sessionData
    
    -- Update fishing skill name and progress bar
    if w.skillBar and w.skillText and w.skillNameText and w.skillContainer then
        local currentSkill = s.fishingSkill or 0
        local maxSkill = s.fishingSkillMax or 0
        local skillName = s.fishingSkillName or "Fishing"
        
        -- Update skill name in label
        w.skillNameText:SetText(skillName)
        
        -- If we have skill data, show progress bar
        if currentSkill > 0 and maxSkill > 0 then
            w.skillContainer:Show()
            w.skillBar:SetMinMaxValues(0, maxSkill)
            w.skillBar:SetValue(currentSkill)
            w.skillText:SetText(string.format("%d / %d", currentSkill, maxSkill))
            
            -- Color the bar based on progress with gradient
            local percent = maxSkill > 0 and (currentSkill / maxSkill) or 0
            local barTexture = w.skillBar:GetStatusBarTexture()
            if percent >= 1 then
                -- Purple gradient for maxed
                barTexture:SetGradient("HORIZONTAL", 
                    CreateColor(0.3, 0, 0.6, 1),  -- Darker purple on left
                    CreateColor(0.6, 0, 1, 1))     -- Brighter purple on right
            else
                -- Golden gradient for in-progress
                barTexture:SetGradient("HORIZONTAL", 
                    CreateColor(0.8, 0.5, 0, 1),  -- Darker orange on left
                    CreateColor(1, 0.8, 0, 1))     -- Brighter yellow on right
            end
        else
            -- Hide progress bar when skill data unavailable
            w.skillContainer:Hide()
        end
    end
    
    w.zoneValue:SetText(s.zone or "Unknown")
    if s.active then
        local elapsed = GetTime() - (s.startTime or 0)
        -- Subtract paused time
        local pausedTime = s.pausedDuration or 0
        if s.paused then
            -- Currently paused, add current pause duration
            pausedTime = pausedTime + (GetTime() - s.pauseStartTime)
        end
        local actualTime = elapsed - pausedTime
        local h,m,sec = math.floor(actualTime/3600),math.floor(actualTime%3600/60),math.floor(actualTime%60)
        w.timeValue:SetText(string.format("%02d:%02d:%02d",h,m,sec))
        
        -- Update button text based on pause state
        if w.pauseBtn then
            w.pauseBtn:SetText(s.paused and "Resume" or "Pause")
        end
    else
        w.timeValue:SetText("00:00:00")
        if w.pauseBtn then
            w.pauseBtn:SetText("Pause")
        end
    end
    local copper = s.totalValue or 0
    local g,si,c = math.floor(copper/10000),math.floor(copper%10000/100),copper%100
    w.valueText:SetText(string.format("%dg %ds %dc",g,si,c))
    self:UpdateCatchesList()
end

--------------------------------------------------
--  HISTORY TAB (GRAND TOTAL ABOVE SCROLL)
--------------------------------------------------
function Fishpad:UpdateHistoryList()
    local w = self.mainWindow
    if not w or not w.historyFrame then return end
    local f = w.historyFrame

    -- Create total frame (between session header & list)
    if not f.totalFrame then
        local tf = CreateFrame("Frame", nil, f, "BackdropTemplate")
        tf:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 30) -- Adjust vertical offset as needed
        tf:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 30)
        tf:SetHeight(26)
        tf:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 10,
            insets = { left = 3, right = 3, top = 3, bottom = 3 }
        })
        tf:SetBackdropColor(0.12, 0.12, 0.12, 1)
        tf:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)

        local totalText = tf:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        totalText:SetPoint("CENTER", tf, "CENTER", 0, 0)
        totalText:SetText("Total: 0 fish (0 hours)")
        tf.totalText = totalText

        f.totalFrame = tf
    end

    local tf = f.totalFrame

    -- Create scroll frame for session list if not yet created
    if not f.scrollFrame then
        local sf = CreateFrame("ScrollFrame", nil, f, "BackdropTemplate")
        sf:SetPoint("TOPLEFT", tf, "BOTTOMLEFT", 0, -6) -- below totals box
        sf:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -20, 8)
        sf:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 }
        })
        sf:SetBackdropColor(0.08, 0.08, 0.08, 1)
        sf:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)

        local sb = CreateFrame("Slider", nil, sf, "UIPanelScrollBarTemplate")
        sb:SetPoint("TOPLEFT", sf, "TOPRIGHT", 4, -16)
        sb:SetPoint("BOTTOMLEFT", sf, "BOTTOMRIGHT", 4, 16)
        sb:SetMinMaxValues(0, 1)
        sb:SetValueStep(1)
        sb:SetWidth(16)
        sf.scrollBar = sb

        local sc = CreateFrame("Frame", nil, sf)
        sc:SetSize(sf:GetWidth() - 8, 1)
        sc:SetAlpha(1)
        sf:SetScrollChild(sc)
        sb:SetScript("OnValueChanged", function(_, v) sf:SetVerticalScroll(v) end)
        
        -- Enable mouse wheel scrolling for history
        sf:EnableMouseWheel(true)
        sf:SetScript("OnMouseWheel", function(self, delta)
            local current = sb:GetValue()
            local minVal, maxVal = sb:GetMinMaxValues()
            local step = 20
            if delta > 0 then
                sb:SetValue(math.max(minVal, current - step))
            else
                sb:SetValue(math.min(maxVal, current + step))
            end
        end)

        f.scrollChild, f.scrollFrame, f.scrollBar = sc, sf, sb
    end

    -- clear current list
    local sc = f.scrollChild
    for _, c in ipairs({ sc:GetChildren() }) do c:Hide() end

    -- refresh session list
    local sessions = self.historicalCatches or {}
    local y = 0
    local totalFish, totalTime = 0, 0

    for sessionIndex, session in ipairs(sessions) do
        -- Calculate row height based on number of catches
        local catches = session.catches or {}
        local numCatches = 0
        for _ in pairs(catches) do numCatches = numCatches + 1 end
        local iconsPerRow = 6
        local iconRows = math.ceil(numCatches / iconsPerRow)
        local rowHeight = 50 + (iconRows * 48) -- Base height + icon rows (larger icons)
        
        local row = CreateFrame("Frame", nil, sc, "BackdropTemplate")
        row:SetPoint("TOPLEFT", 0, -y)
        row:SetWidth(sc:GetWidth())
        row:SetHeight(rowHeight)
        row:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 12,
            insets = { left = 4, right = 4, top = 4, bottom = 4 }
        })
        row:SetBackdropColor(0.12, 0.12, 0.12, 1)
        row:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)

        -- Session title (larger)
        local sessionTitle = row:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        sessionTitle:SetPoint("TOPLEFT", 12, -12)
        sessionTitle:SetText(string.format("Session #%d", sessionIndex))
        sessionTitle:SetTextColor(1, 0.82, 0)

        -- Icon container (starts right below title)
        local iconStartY = -40
        local iconX, iconY = 12, iconStartY
        local iconIndex = 0

        -- Sort catches by count (highest first)
        local sortedCatches = {}
        for itemID, catchInfo in pairs(catches) do
            -- Handle both old format (number) and new format (table)
            local catchCount = type(catchInfo) == "table" and catchInfo.count or catchInfo
            table.insert(sortedCatches, {itemID = itemID, count = catchCount})
        end
        table.sort(sortedCatches, function(a, b) return a.count > b.count end)

        -- Create icon buttons for each catch (larger icons)
        for _, catchData in ipairs(sortedCatches) do
            local itemID = catchData.itemID
            local count = catchData.count
            
            local iconButton = CreateFrame("Button", nil, row)
            iconButton:SetSize(40, 40)  -- Larger icons (was 32)
            iconButton:SetPoint("TOPLEFT", iconX, iconY)
            
            -- Icon texture
            local itemTexture = GetItemIcon(itemID)
            local icon = iconButton:CreateTexture(nil, "ARTWORK")
            icon:SetAllPoints()
            icon:SetTexture(itemTexture or "Interface\\Icons\\INV_Misc_QuestionMark")
            
            -- Border (properly sized for 40x40 icon)
            local border = iconButton:CreateTexture(nil, "OVERLAY")
            border:SetSize(40, 40)
            border:SetPoint("CENTER")
            border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
            border:SetBlendMode("ADD")
            border:SetAlpha(0.5)
            
            -- Count text
            if count > 1 then
                local countText = iconButton:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
                countText:SetPoint("BOTTOMRIGHT", -2, 2)
                countText:SetText(count)
            end
            
            -- Tooltip
            iconButton:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(itemID)
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(string.format("Caught: %d", count), 1, 1, 1)
                GameTooltip:Show()
            end)
            iconButton:SetScript("OnLeave", function()
                GameTooltip:Hide()
            end)
            
            -- Position next icon (larger spacing)
            iconX = iconX + 48
            iconIndex = iconIndex + 1
            if iconIndex % iconsPerRow == 0 then
                iconX = 12
                iconY = iconY - 48
            end
        end

        y = y + rowHeight + 8
        totalFish = totalFish + (session.totalFish or 0)
        totalTime = totalTime + (session.duration or 0)
    end

    sc:SetHeight(math.max(y, 1))
    f.scrollBar:SetMinMaxValues(0, math.max(0, y - (f:GetHeight() - 80)))

    -- update grand total line
    local hours = totalTime / 3600
    tf.totalText:SetText(string.format("Grand Total: %d fish caught (%.1f hours)", totalFish, hours))
end

--------------------------------------------------
--  REPUTATION TAB (SOLID FIXED VERSION)
--------------------------------------------------
function Fishpad:UpdateReputationList()
    local w = self.mainWindow
    if not w or not w.repFrame then return end
    local f = w.repFrame
    local sc = f.scrollChild

    -- Create scroll frame if not already set up
    if not sc then
        local sf = CreateFrame("ScrollFrame", nil, f, "BackdropTemplate")
        sf:SetAllPoints(f)
        sf:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 }
        })
        sf:SetBackdropColor(0.08, 0.08, 0.08, 1)          -- Fully opaque
        sf:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
        sf:SetAlpha(1)

        local sb = CreateFrame("Slider", nil, sf, "UIPanelScrollBarTemplate")
        sb:SetPoint("TOPLEFT", sf, "TOPRIGHT", 4, -16)
        sb:SetPoint("BOTTOMLEFT", sf, "BOTTOMRIGHT", 4, 16)
        sb:SetMinMaxValues(0, 1)
        sb:SetValueStep(1)
        sb:SetWidth(16)
        sf.scrollBar = sb

        sc = CreateFrame("Frame", nil, sf)
        sc:SetSize(sf:GetWidth() - 8, 1)
        sc:SetAlpha(1)
        sf:SetScrollChild(sc)
        sb:SetScript("OnValueChanged", function(_, v) sf:SetVerticalScroll(v) end)
        
        -- Enable mouse wheel scrolling for reputations
        sf:EnableMouseWheel(true)
        sf:SetScript("OnMouseWheel", function(self, delta)
            local current = sb:GetValue()
            local minVal, maxVal = sb:GetMinMaxValues()
            local step = 20
            if delta > 0 then
                sb:SetValue(math.max(minVal, current - step))
            else
                sb:SetValue(math.min(maxVal, current + step))
            end
        end)
        
        f.scrollChild, f.scrollFrame, f.scrollBar = sc, sf, sb
    end

    -- Clear any previous rows
    for _, c in ipairs({ sc:GetChildren() }) do c:Hide() end

    -- Refresh data
    self:UpdateAchievementData()
    local list = self.achievementData.reputations or {}
    local y = 0

    if #list == 0 then
        local empty = sc:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        empty:SetPoint("TOP", 0, -20)
        empty:SetTextColor(0.8, 0.8, 0.8)
        empty:SetText("No fishing-related reputations found.")
        return
    end

    for _, rep in ipairs(list) do
        local row = CreateFrame("Frame", nil, sc, "BackdropTemplate")
        row:SetPoint("TOPLEFT", 0, -y)
        row:SetWidth(sc:GetWidth())
        row:SetHeight(85)  -- Increased from 42 to 85 for larger display
        row:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 12,
            insets = { left = 4, right = 4, top = 4, bottom = 4 }
        })
        row:SetBackdropColor(0.12, 0.12, 0.12, 1)
        row:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)
        row:SetAlpha(1)

        local standingColor = Fishpad:GetStandingColor(rep.standing)

        -- Faction name (larger font)
        local title = row:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 12, -10)
        title:SetText(rep.name)
        title:SetTextColor(1, 0.82, 0)

        -- Standing text with larger font
        local standing = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        standing:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
        standing:SetText(rep.standingText)
        standing:SetTextColor(unpack(standingColor))

        -- Progress bar container with border
        local barContainer = CreateFrame("Frame", nil, row, "BackdropTemplate")
        barContainer:SetPoint("TOPLEFT", standing, "BOTTOMLEFT", 0, -8)
        barContainer:SetPoint("RIGHT", row, "RIGHT", -12, 0)
        barContainer:SetHeight(22)
        barContainer:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 8, edgeSize = 10,
            insets = { left = 3, right = 3, top = 3, bottom = 3 }
        })
        barContainer:SetBackdropColor(0.05, 0.05, 0.05, 1)
        barContainer:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)

        -- Progress bar (match fishing skill style)
local bar = CreateFrame("StatusBar", nil, barContainer)
bar:SetPoint("TOPLEFT", 3, -3)
bar:SetPoint("BOTTOMRIGHT", -3, 3)

-- Same solid texture as fishing bar
bar:SetStatusBarTexture("Interface\\BUTTONS\\WHITE8X8")
bar:SetMinMaxValues(0, rep.progressMax > 0 and rep.progressMax or 1)
bar:SetValue(rep.progress)

-- Apply gradient like fishing bar
local barTexture = bar:GetStatusBarTexture()
barTexture:SetHorizTile(false)
barTexture:SetVertTile(false)

local isMaxed = (rep.standing == 8) or (rep.percent and rep.percent >= 99.9)
if isMaxed then
    -- Purple gradient for maxed
    barTexture:SetGradient("HORIZONTAL",
        CreateColor(0.3, 0, 0.6, 1),  -- Darker purple left
        CreateColor(0.6, 0, 1, 1))   -- Brighter purple right
else
    -- Golden gradient for in-progress
    barTexture:SetGradient("HORIZONTAL",
        CreateColor(0.8, 0.5, 0, 1), -- Darker orange left
        CreateColor(1, 0.8, 0, 1))   -- Brighter yellow right
end

-- Progress text overlay on top of the bar
local progressText = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
progressText:SetPoint("CENTER", bar, "CENTER", 0, 0)

if isMaxed then
    progressText:SetText("Exalted")
else
    local currentRep = rep.current - rep.min
    local maxRep = rep.max - rep.min
    progressText:SetText(string.format("%d / %d  (%.1f%%)", currentRep, maxRep, rep.percent or 0))
end

-- Match fishing bar text style: white, outlined, shadowed
progressText:SetTextColor(1, 1, 1, 1)
local font, size = progressText:GetFont()
progressText:SetFont(font, size, "OUTLINE")
progressText:SetShadowOffset(1, -1)
progressText:SetShadowColor(0, 0, 0, 1)


        y = y + 90  -- Increased spacing
    end

    sc:SetHeight(math.max(y, 1))
    if f.scrollBar then
        f.scrollBar:SetMinMaxValues(0, math.max(0, y - (f:GetHeight() - 20)))
    end
end

--------------------------------------------------
--  WINDOW LOCK & POSITION MANAGEMENT
--------------------------------------------------
function Fishpad:ToggleWindowLock()
    if not self.mainWindow then return end
    
    local locked = self.db.profile.windowLocked
    
    if locked then
        -- Lock the window
        self.mainWindow:SetMovable(false)
        self.mainWindow:EnableMouse(false)
        self.mainWindow:SetResizable(false)
        
        -- Disable resize handles if they exist
        if self.mainWindow.resizeButton then
            self.mainWindow.resizeButton:Hide()
        end
        
        self:Print("Window locked")
    else
        -- Unlock the window
        self.mainWindow:SetMovable(true)
        self.mainWindow:EnableMouse(true)
        self.mainWindow:SetResizable(true)
        
        -- Enable resize handles if they exist
        if self.mainWindow.resizeButton then
            self.mainWindow.resizeButton:Show()
        end
        
        self:Print("Window unlocked - you can now move and resize it")
    end
end

function Fishpad:SaveWindowPosition()
    if not self.mainWindow then return end
    
    local point, _, relativePoint, x, y = self.mainWindow:GetPoint()
    
    self.db.profile.windowPosition = {
        point = point or "RIGHT",
        relativePoint = relativePoint or "RIGHT",
        x = x or -50,
        y = y or 0,
    }
end

function Fishpad:SaveWindowSize()
    if not self.mainWindow then return end
    
    local width, height = self.mainWindow:GetSize()
    
    self.db.profile.windowSize = {
        width = width or 350,
        height = height or 600,
    }
end