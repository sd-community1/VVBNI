local Library = {}
Library.Flags = {}
Library.Items = {}
Library.AccentObjects = {}
Library.NotificationArea = nil
Library.ToggleKey = Enum.KeyCode.RightControl
Library.IsVisible = true
Library.DragFrame = nil
Library.MainFrame = nil
Library.PreviewSound = nil

local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")

local gethui = gethui or function() return CoreGui end
local FolderName = "akuri_modern_v4"
local AutoloadFile = FolderName .. "/autoload.txt"

-- Modern Font (Gotham-like)
local FontAsset = "rbxassetid://12187364147"
local CustomFontRegular = Font.new(FontAsset, Enum.FontWeight.Regular)
local CustomFontMedium = Font.new(FontAsset, Enum.FontWeight.Medium)
local CustomFontBold = Font.new(FontAsset, Enum.FontWeight.Bold)

-- Refined, softer modern dark theme
local Theme = {
    Background = Color3.fromRGB(13, 13, 15),
    Sidebar = Color3.fromRGB(18, 18, 20),
    Groupbox = Color3.fromRGB(22, 22, 25),
    Element = Color3.fromRGB(28, 28, 32),
    ElementHover = Color3.fromRGB(38, 38, 44),
    Outline = Color3.fromRGB(45, 45, 50),
    Accent = Color3.fromRGB(99, 102, 241),
    Text = Color3.fromRGB(245, 245, 245),
    SubText = Color3.fromRGB(160, 160, 170)
}

local PredefinedThemes = {
    ["Indigo"] = Color3.fromRGB(99, 102, 241),
    ["Crimson"] = Color3.fromRGB(244, 63, 94),
    ["Emerald"] = Color3.fromRGB(16, 185, 129),
    ["Amethyst"] = Color3.fromRGB(168, 85, 247),
    ["Sunset"] = Color3.fromRGB(249, 115, 22)
}

-- Utility Functions
local function CreateTween(instance, properties, duration, style, dir)
    duration = duration or 0.25
    style = style or Enum.EasingStyle.Quint
    dir = dir or Enum.EasingDirection.Out
    local tweenInfo = TweenInfo.new(duration, style, dir)
    local tween = TweenService:Create(instance, tweenInfo, properties)
    tween:Play()
    return tween
end

local function AddUICorner(parent, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius or 6)
    corner.Parent = parent
    return corner
end

local function AddUIStroke(parent, color, thickness, transparency)
    local stroke = Instance.new("UIStroke")
    stroke.Color = color or Theme.Outline
    stroke.Thickness = thickness or 1
    stroke.Transparency = transparency or 0
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = parent
    return stroke
end

local function ApplyClickAnimation(element)
    local scale = Instance.new("UIScale")
    scale.Parent = element
    element.MouseEnter:Connect(function() CreateTween(scale, {Scale = 1.02}, 0.2) end)
    element.MouseLeave:Connect(function() CreateTween(scale, {Scale = 1}, 0.2) end)
    element.MouseButton1Down:Connect(function() CreateTween(scale, {Scale = 0.95}, 0.15) end)
    element.MouseButton1Up:Connect(function() CreateTween(scale, {Scale = 1.02}, 0.2) end)
end

-- Configuration System
function Library:GetConfigs()
    local list = {}
    if isfolder(FolderName) then
        for _, file in ipairs(listfiles(FolderName)) do
            if file:match("%.json$") then
                local name = file:match("([^/\\]+)%.json$")
                if name then table.insert(list, name) end
            end
        end
    end
    return list
end

local function SafeWriteFile(name, data)
    if not isfolder(FolderName) then makefolder(FolderName) end
    local SerializedData = {}
    for k, v in pairs(data) do
        if typeof(v) == "Color3" then
            SerializedData[k] = {R = v.R, G = v.G, B = v.B, Type = "Color3"}
        elseif typeof(v) == "EnumItem" then
            SerializedData[k] = {Name = v.Name, EnumType = tostring(v.EnumType), Type = "Enum"}
        elseif type(v) ~= "table" and typeof(v) ~= "Instance" then
            SerializedData[k] = v
        end
    end
    writefile(FolderName .. "/" .. name .. ".json", HttpService:JSONEncode(SerializedData))
end

local function SafeReadFile(name)
    if not isfolder(FolderName) then return nil end
    if not isfile(FolderName .. "/" .. name .. ".json") then return nil end
    local success, result = pcall(function() return HttpService:JSONDecode(readfile(FolderName .. "/" .. name .. ".json")) end)
    if not success then return nil end

    local ParsedData = {}
    for k, v in pairs(result) do
        if type(v) == "table" and v.Type == "Color3" then
            ParsedData[k] = Color3.new(v.R, v.G, v.B)
        elseif type(v) == "table" and v.Type == "Enum" then
            ParsedData[k] = Enum.KeyCode[v.Name] or v.Name
        else
            ParsedData[k] = v
        end
    end
    return ParsedData
end

function Library:SaveConfig(name)
    SafeWriteFile(name, Library.Flags)
    Library:Notify("Configuration", "Saved config: " .. name, 3)
    if Library.Items["ConfigDropdown"] then Library.Items["ConfigDropdown"].Refresh(Library:GetConfigs(), name) end
end

function Library:LoadConfig(name)
    local data = SafeReadFile(name)
    if data then
        for flag, value in pairs(data) do
            if Library.Items[flag] and Library.Items[flag].Set then
                pcall(function() Library.Items[flag].Set(value) end)
            else
                Library.Flags[flag] = value
            end
        end
        Library:Notify("Configuration", "Loaded config: " .. name, 3)
    end
end

function Library:DeleteConfig(name)
    local path = FolderName .. "/" .. name .. ".json"
    if isfile(path) then
        delfile(path)
        Library:Notify("Configuration", "Deleted config: " .. name, 3)
        if Library.Items["ConfigDropdown"] then Library.Items["ConfigDropdown"].Refresh(Library:GetConfigs(), "") end
    end
end

function Library:SetAutoload(name)
    if not isfolder(FolderName) then makefolder(FolderName) end
    writefile(AutoloadFile, name)
    Library:Notify("Configuration", "Set autoload to: " .. name, 3)
end

function Library:RemoveAutoload()
    if isfile(AutoloadFile) then
        delfile(AutoloadFile)
        Library:Notify("Configuration", "Disabled autoload", 3)
    end
end

function Library:GetAutoload()
    if isfile(AutoloadFile) then return readfile(AutoloadFile) end
    return nil
end

function Library:UpdateTheme(newAccent)
    Theme.Accent = newAccent
    for _, obj in pairs(Library.AccentObjects) do
        if obj:IsA("Frame") or obj:IsA("TextButton") or obj:IsA("ScrollingFrame") then
            if obj.Name == "AccentBg" then 
                CreateTween(obj, {BackgroundColor3 = newAccent}, 0.3)
            elseif obj.Name == "TabBtn" and obj:GetAttribute("IsActive") then
                CreateTween(obj, {BackgroundColor3 = newAccent}, 0.3)
            end
        end
        if obj:IsA("TextLabel") or obj:IsA("TextBox") or obj:IsA("TextButton") then
            if obj.Name == "AccentText" then CreateTween(obj, {TextColor3 = newAccent}, 0.3) end
        end
        if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
            if obj.Name == "AccentImage" or obj.Name == "Glow" then CreateTween(obj, {ImageColor3 = newAccent}, 0.3) end
        end
        if obj:IsA("UIStroke") then
            if obj.Name == "AccentStroke" then CreateTween(obj, {Color = newAccent}, 0.3) end
        end
    end
end

local function MakeDraggable(topbar, object)
    local dragging, dragInput, dragStart, startPos
    topbar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = object.Position
            input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
        end
    end)
    topbar.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            local scaleObj = object:FindFirstChildOfClass("UIScale")
            local scaleFactor = scaleObj and scaleObj.Scale or 1
            object.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + (delta.X / scaleFactor), startPos.Y.Scale, startPos.Y.Offset + (delta.Y / scaleFactor))
        end
    end)
end

function Library:CreateWindow(args)
    args = type(args) == "table" and args or {Title = args}
    local titleText = args.Title or "AKIRU"
    local usingImage = args.UsingImage or false
    local windowIcon = args.WindowIcon or ""
    local themeChoice = args.Theme or "Indigo"
    local useAccentColor = args.UseAccentColor
    if useAccentColor == nil then useAccentColor = true end 

    if PredefinedThemes[themeChoice] then Theme.Accent = PredefinedThemes[themeChoice] end

    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "AkiruModernAnimated"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling 
    ScreenGui.Parent = gethui()
    
    Library.PreviewSound = Instance.new("Sound")
    Library.PreviewSound.Name = "AkiruAudioPreview"
    Library.PreviewSound.Volume = 1
    Library.PreviewSound.Parent = ScreenGui

    local FloatingToggle = Instance.new("TextButton")
    FloatingToggle.Name = "FloatingToggle"
    FloatingToggle.Size = UDim2.new(0, 44, 0, 44)
    FloatingToggle.Position = UDim2.new(0, 30, 0, 30)
    FloatingToggle.BackgroundColor3 = Theme.Groupbox
    FloatingToggle.Text = ""
    FloatingToggle.AutoButtonColor = false
    FloatingToggle.ZIndex = 99999
    FloatingToggle.Parent = ScreenGui
    AddUICorner(FloatingToggle, 22)
    AddUIStroke(FloatingToggle, Theme.Outline, 1)
    MakeDraggable(FloatingToggle, FloatingToggle)
    ApplyClickAnimation(FloatingToggle)
    
    local Checkmark = Instance.new("ImageLabel")
    Checkmark.Parent = FloatingToggle
    Checkmark.BackgroundTransparency = 1
    Checkmark.Size = UDim2.new(0, 24, 0, 24)
    Checkmark.AnchorPoint = Vector2.new(0.5, 0.5)
    Checkmark.Position = UDim2.new(0.5, 0, 0.5, 0)
    Checkmark.Image = "rbxassetid://3926305904" 
    Checkmark.ImageRectOffset = Vector2.new(312, 4)
    Checkmark.ImageRectSize = Vector2.new(24, 24)
    Checkmark.ImageColor3 = Theme.Accent
    Checkmark.Name = "AccentImage"
    table.insert(Library.AccentObjects, Checkmark)

    local DragFrame = Instance.new("Frame")
    DragFrame.Name = "DragFrame"
    DragFrame.Size = UDim2.new(0, 620, 0, 400)
    DragFrame.Position = UDim2.new(0.5, -310, 0.5, -200)
    DragFrame.BackgroundTransparency = 1
    DragFrame.ZIndex = 1
    DragFrame.Parent = ScreenGui
    MakeDraggable(DragFrame, DragFrame)
    Library.DragFrame = DragFrame

    local UIScale = Instance.new("UIScale")
    UIScale.Parent = DragFrame

    local TargetScale = 1
    local function UpdateAutoScale()
        if not workspace.CurrentCamera then return end
        local viewportSize = workspace.CurrentCamera.ViewportSize
        local uiWidth = DragFrame.Size.X.Offset
        local uiHeight = DragFrame.Size.Y.Offset
        local scaleX = (viewportSize.X * 0.90) / uiWidth
        local scaleY = (viewportSize.Y * 0.90) / uiHeight
        TargetScale = math.clamp(math.min(scaleX, scaleY), 0.2, 1)
        if Library.IsVisible then UIScale.Scale = TargetScale end
    end

    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateAutoScale)
    UpdateAutoScale()

    local MainFrame = Instance.new("CanvasGroup") 
    MainFrame.Name = "MainFrame"
    MainFrame.Size = UDim2.new(1, 0, 1, 0)
    MainFrame.BackgroundColor3 = Theme.Background
    MainFrame.BorderSizePixel = 0
    MainFrame.ZIndex = 2
    MainFrame.Parent = DragFrame
    AddUICorner(MainFrame, 10)
    Library.MainFrame = MainFrame

    local Glow = Instance.new("ImageLabel")
    Glow.Name = "Glow"
    Glow.Parent = DragFrame
    Glow.BackgroundTransparency = 1
    Glow.Position = UDim2.new(0, -25, 0, -25)
    Glow.Size = UDim2.new(1, 50, 1, 50)
    Glow.Image = "rbxassetid://5028857084"
    Glow.ImageColor3 = Theme.Accent
    Glow.ImageTransparency = 0.5
    Glow.ScaleType = Enum.ScaleType.Slice
    Glow.SliceCenter = Rect.new(24, 24, 276, 276)
    Glow.ZIndex = 0
    table.insert(Library.AccentObjects, Glow)

    local OutlineFrame = Instance.new("Frame")
    OutlineFrame.Size = UDim2.new(1, 0, 1, 0)
    OutlineFrame.BackgroundTransparency = 1
    OutlineFrame.ZIndex = 99
    OutlineFrame.Parent = DragFrame
    AddUICorner(OutlineFrame, 10)
    AddUIStroke(OutlineFrame, Theme.Outline, 1)

    -- Animated Toggle Visibility
    local function ToggleUIVisibility()
        Library.IsVisible = not Library.IsVisible
        if Library.IsVisible then
            DragFrame.Visible = true
            CreateTween(MainFrame, {GroupTransparency = 0}, 0.35, Enum.EasingStyle.Quint)
            CreateTween(Glow, {ImageTransparency = 0.5}, 0.35)
            CreateTween(OutlineFrame, {BackgroundTransparency = 1}, 0.35)
            CreateTween(UIScale, {Scale = TargetScale}, 0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        else
            CreateTween(MainFrame, {GroupTransparency = 1}, 0.25, Enum.EasingStyle.Quint)
            CreateTween(Glow, {ImageTransparency = 1}, 0.25)
            local scaleTween = CreateTween(UIScale, {Scale = TargetScale * 0.92}, 0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            scaleTween.Completed:Connect(function()
                if not Library.IsVisible then DragFrame.Visible = false end
            end)
        end
    end

    FloatingToggle.MouseButton1Click:Connect(ToggleUIVisibility)

    local Sidebar = Instance.new("Frame")
    Sidebar.Size = UDim2.new(0, 65, 1, 0)
    Sidebar.BackgroundColor3 = Theme.Sidebar
    Sidebar.BorderSizePixel = 0
    Sidebar.ZIndex = 5
    Sidebar.Parent = MainFrame
    
    local SidebarLine = Instance.new("Frame")
    SidebarLine.Size = UDim2.new(0, 1, 1, 0)
    SidebarLine.Position = UDim2.new(1, 0, 0, 0)
    SidebarLine.BackgroundColor3 = Theme.Outline
    SidebarLine.BorderSizePixel = 0
    SidebarLine.ZIndex = 6
    SidebarLine.Parent = Sidebar

    if usingImage then
        local TitleIcon = Instance.new("ImageLabel")
        TitleIcon.Size = UDim2.new(0, 28, 0, 28)
        TitleIcon.Position = UDim2.new(0.5, -14, 0, 15)
        TitleIcon.BackgroundTransparency = 1
        TitleIcon.Image = windowIcon
        TitleIcon.ZIndex = 6
        TitleIcon.Parent = Sidebar
        
        if useAccentColor then
            TitleIcon.ImageColor3 = Theme.Accent
            TitleIcon.Name = "AccentImage"
            table.insert(Library.AccentObjects, TitleIcon)
        else
            TitleIcon.ImageColor3 = Color3.fromRGB(255, 255, 255)
        end
    else
        local Title = Instance.new("TextLabel")
        Title.Size = UDim2.new(1, 0, 0, 60)
        Title.BackgroundTransparency = 1
        Title.FontFace = CustomFontBold
        Title.Text = titleText
        Title.RichText = true 
        Title.TextSize = 14
        Title.ZIndex = 6
        Title.Parent = Sidebar
        
        if useAccentColor then
            Title.TextColor3 = Theme.Accent
            Title.Name = "AccentText"
            table.insert(Library.AccentObjects, Title)
        else
            Title.TextColor3 = Color3.fromRGB(255, 255, 255)
        end
    end

    local TabContainer = Instance.new("ScrollingFrame")
    TabContainer.Size = UDim2.new(1, 0, 1, -130)
    TabContainer.Position = UDim2.new(0, 0, 0, 60)
    TabContainer.BackgroundTransparency = 1
    TabContainer.ScrollBarThickness = 0
    TabContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
    TabContainer.CanvasSize = UDim2.new(0, 0, 0, 0)
    TabContainer.ZIndex = 6
    TabContainer.Parent = Sidebar

    local TabListLayout = Instance.new("UIListLayout")
    TabListLayout.SortOrder = Enum.SortOrder.LayoutOrder
    TabListLayout.Padding = UDim.new(0, 8)
    TabListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    TabListLayout.Parent = TabContainer

    local BottomTabContainer = Instance.new("Frame")
    BottomTabContainer.Size = UDim2.new(1, 0, 0, 60)
    BottomTabContainer.Position = UDim2.new(0, 0, 1, -60)
    BottomTabContainer.BackgroundTransparency = 1
    BottomTabContainer.ZIndex = 6
    BottomTabContainer.Parent = Sidebar

    local BottomListLayout = Instance.new("UIListLayout")
    BottomListLayout.SortOrder = Enum.SortOrder.LayoutOrder
    BottomListLayout.Padding = UDim.new(0, 8)
    BottomListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    BottomListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    BottomListLayout.Parent = BottomTabContainer

    local Pages = Instance.new("Frame")
    Pages.Size = UDim2.new(1, -65, 1, 0)
    Pages.Position = UDim2.new(0, 65, 0, 0)
    Pages.BackgroundTransparency = 1
    Pages.ZIndex = 3
    Pages.Parent = MainFrame

    Library.NotificationArea = Instance.new("Frame")
    Library.NotificationArea.Size = UDim2.new(0, 260, 1, -20)
    Library.NotificationArea.Position = UDim2.new(1, -270, 0, 10)
    Library.NotificationArea.BackgroundTransparency = 1
    Library.NotificationArea.ZIndex = 999
    Library.NotificationArea.Parent = ScreenGui

    local NotifLayout = Instance.new("UIListLayout")
    NotifLayout.SortOrder = Enum.SortOrder.LayoutOrder
    NotifLayout.Padding = UDim.new(0, 8)
    NotifLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    NotifLayout.Parent = Library.NotificationArea

    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if input.KeyCode == Library.ToggleKey then
            if UserInputService:GetFocusedTextBox() == nil then
                ToggleUIVisibility()
            end
        end
    end)

    local Window = { Tabs = {}, CurrentTab = nil }

    function Window:CreateTab(name, iconId, isBottom)
        local TabBtn = Instance.new("TextButton")
        TabBtn.Name = "TabBtn"
        TabBtn.Size = UDim2.new(0, 42, 0, 42)
        TabBtn.BackgroundColor3 = Theme.Groupbox
        TabBtn.BackgroundTransparency = 1
        TabBtn.Text = ""
        TabBtn.AutoButtonColor = false
        TabBtn.ZIndex = 7
        TabBtn.Parent = isBottom and BottomTabContainer or TabContainer
        TabBtn:SetAttribute("IsActive", false)
        AddUICorner(TabBtn, 10)
        table.insert(Library.AccentObjects, TabBtn)
        
        local TabScale = Instance.new("UIScale")
        TabScale.Parent = TabBtn

        local Icon = nil
        if iconId then
            Icon = Instance.new("ImageLabel")
            Icon.Size = UDim2.new(0, 22, 0, 22)
            Icon.Position = UDim2.new(0.5, -11, 0.5, -11)
            Icon.BackgroundTransparency = 1
            Icon.Image = iconId
            Icon.ImageColor3 = Theme.SubText
            Icon.ZIndex = 7
            Icon.Parent = TabBtn
        else
            TabBtn.Text = string.sub(name, 1, 1)
            TabBtn.FontFace = CustomFontBold
            TabBtn.TextColor3 = Theme.SubText
            TabBtn.TextSize = 16
        end

        local Page = Instance.new("ScrollingFrame")
        Page.Size = UDim2.new(1, -24, 1, -24)
        Page.Position = UDim2.new(0, 12, 0, 12)
        Page.BackgroundTransparency = 1
        Page.ScrollBarThickness = 3
        Page.ScrollBarImageColor3 = Theme.Outline
        Page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        Page.CanvasSize = UDim2.new(0, 0, 0, 0)
        Page.ZIndex = 5
        Page.Visible = false
        Page.Parent = Pages

        local PageGroup = Instance.new("CanvasGroup")
        PageGroup.Size = UDim2.new(1, 0, 1, 0)
        PageGroup.BackgroundTransparency = 1
        PageGroup.AutomaticSize = Enum.AutomaticSize.Y
        PageGroup.Parent = Page

        local LeftCol = Instance.new("Frame")
        LeftCol.Size = UDim2.new(0.5, -6, 0, 0)
        LeftCol.Position = UDim2.new(0, 0, 0, 0)
        LeftCol.BackgroundTransparency = 1
        LeftCol.AutomaticSize = Enum.AutomaticSize.Y
        LeftCol.ZIndex = 6
        LeftCol.Parent = PageGroup

        local RightCol = Instance.new("Frame")
        RightCol.Size = UDim2.new(0.5, -6, 0, 0)
        RightCol.Position = UDim2.new(0.5, 6, 0, 0)
        RightCol.BackgroundTransparency = 1
        RightCol.AutomaticSize = Enum.AutomaticSize.Y
        RightCol.ZIndex = 6
        RightCol.Parent = PageGroup

        local LeftLayout = Instance.new("UIListLayout")
        LeftLayout.SortOrder = Enum.SortOrder.LayoutOrder
        LeftLayout.Padding = UDim.new(0, 12)
        LeftLayout.Parent = LeftCol

        local RightLayout = Instance.new("UIListLayout")
        RightLayout.SortOrder = Enum.SortOrder.LayoutOrder
        RightLayout.Padding = UDim.new(0, 12)
        RightLayout.Parent = RightCol

        local function SetTabActive(isActive)
            TabBtn:SetAttribute("IsActive", isActive)
            if isActive then
                CreateTween(TabScale, {Scale = 0.9}, 0.1).Completed:Connect(function()
                    CreateTween(TabScale, {Scale = 1}, 0.2)
                end)
                CreateTween(TabBtn, {BackgroundTransparency = 0, BackgroundColor3 = Theme.Accent}, 0.3)
                if Icon then CreateTween(Icon, {ImageColor3 = Theme.Text}, 0.3) else CreateTween(TabBtn, {TextColor3 = Theme.Text}, 0.3) end
                
                Page.Visible = true
                PageGroup.GroupTransparency = 1
                CreateTween(PageGroup, {GroupTransparency = 0}, 0.4, Enum.EasingStyle.Sine)
            else
                CreateTween(TabBtn, {BackgroundTransparency = 1, BackgroundColor3 = Theme.Groupbox}, 0.3)
                if Icon then CreateTween(Icon, {ImageColor3 = Theme.SubText}, 0.3) else CreateTween(TabBtn, {TextColor3 = Theme.SubText}, 0.3) end
                Page.Visible = false
            end
        end

        TabBtn.MouseEnter:Connect(function()
            if not TabBtn:GetAttribute("IsActive") then
                CreateTween(TabBtn, {BackgroundTransparency = 0.5}, 0.2)
                if Icon then CreateTween(Icon, {ImageColor3 = Theme.Text}, 0.2) end
            end
        end)
        TabBtn.MouseLeave:Connect(function()
            if not TabBtn:GetAttribute("IsActive") then
                CreateTween(TabBtn, {BackgroundTransparency = 1}, 0.2)
                if Icon then CreateTween(Icon, {ImageColor3 = Theme.SubText}, 0.2) end
            end
        end)

        TabBtn.MouseButton1Click:Connect(function()
            if Window.CurrentTab == Page then return end
            if Window.CurrentTab then Window.CurrentTab.SetTabActive(false) end
            Window.CurrentTab = {Btn = TabBtn, Page = Page, SetTabActive = SetTabActive}
            SetTabActive(true)
        end)

        if not Window.CurrentTab then
            Window.CurrentTab = {Btn = TabBtn, Page = Page, SetTabActive = SetTabActive}
            SetTabActive(true)
        end

        local TabElements = {}

        function TabElements:CreateGroupbox(name, side)
            side = side or "Left"
            local ParentCol = side:lower() == "right" and RightCol or LeftCol

            local Groupbox = Instance.new("Frame")
            Groupbox.Size = UDim2.new(1, 0, 0, 0)
            Groupbox.BackgroundColor3 = Theme.Groupbox
            Groupbox.AutomaticSize = Enum.AutomaticSize.Y
            Groupbox.ZIndex = 7
            Groupbox.Parent = ParentCol
            AddUICorner(Groupbox, 8)
            AddUIStroke(Groupbox, Theme.Outline, 1)

            local GroupboxPadding = Instance.new("UIPadding")
            GroupboxPadding.PaddingBottom = UDim.new(0, 12)
            GroupboxPadding.Parent = Groupbox

            local TitleLabel = Instance.new("TextLabel")
            TitleLabel.Size = UDim2.new(1, -24, 0, 30)
            TitleLabel.Position = UDim2.new(0, 12, 0, 2)
            TitleLabel.BackgroundTransparency = 1
            TitleLabel.Text = name
            TitleLabel.FontFace = CustomFontBold
            TitleLabel.TextColor3 = Theme.Text
            TitleLabel.TextSize = 13
            TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
            TitleLabel.ZIndex = 8
            TitleLabel.Parent = Groupbox

            local ElementContainer = Instance.new("Frame")
            ElementContainer.Size = UDim2.new(1, -24, 0, 0)
            ElementContainer.Position = UDim2.new(0, 12, 0, 36)
            ElementContainer.BackgroundTransparency = 1
            ElementContainer.AutomaticSize = Enum.AutomaticSize.Y
            ElementContainer.ZIndex = 8
            ElementContainer.Parent = Groupbox

            local ElementLayout = Instance.new("UIListLayout")
            ElementLayout.SortOrder = Enum.SortOrder.LayoutOrder
            ElementLayout.Padding = UDim.new(0, 8)
            ElementLayout.Parent = ElementContainer

            local Elements = {}

            function Elements:CreateSection(args)
                args = type(args) == "table" and args or {Name = args}
                local name = args.Name or "Section"

                local SectionFrame = Instance.new("Frame")
                SectionFrame.Size = UDim2.new(1, 0, 0, 26)
                SectionFrame.BackgroundTransparency = 1
                SectionFrame.ZIndex = 8
                SectionFrame.Parent = ElementContainer

                local SectionTitle = Instance.new("TextLabel")
                SectionTitle.Size = UDim2.new(1, 0, 0, 16)
                SectionTitle.Position = UDim2.new(0, 0, 0, 6)
                SectionTitle.BackgroundTransparency = 1
                SectionTitle.Text = name
                SectionTitle.FontFace = CustomFontBold
                SectionTitle.TextColor3 = Theme.Accent
                SectionTitle.TextSize = 12
                SectionTitle.Name = "AccentText"
                SectionTitle.ZIndex = 9
                SectionTitle.Parent = SectionFrame
                table.insert(Library.AccentObjects, SectionTitle)
            end

            function Elements:CreateLabel(args)
                args = type(args) == "table" and args or {Name = args}
                local name = args.Name or "Label"

                local LabelFrame = Instance.new("Frame")
                LabelFrame.Size = UDim2.new(1, 0, 0, 18)
                LabelFrame.BackgroundTransparency = 1
                LabelFrame.ZIndex = 8
                LabelFrame.Parent = ElementContainer

                local LabelText = Instance.new("TextLabel")
                LabelText.Size = UDim2.new(1, 0, 1, 0)
                LabelText.BackgroundTransparency = 1
                LabelText.Text = name
                LabelText.FontFace = CustomFontRegular
                LabelText.TextColor3 = Theme.SubText
                LabelText.TextSize = 12
                LabelText.TextXAlignment = Enum.TextXAlignment.Left
                LabelText.ZIndex = 9
                LabelText.Parent = LabelFrame
                
                return { SetText = function(self, newText) LabelText.Text = newText end }
            end

            function Elements:CreateButton(args)
                args = type(args) == "table" and args or {Name = args}
                local name = args.Name or "Button"
                local callback = type(args.Callback) == "function" and args.Callback or function() end

                local BtnFrame = Instance.new("TextButton")
                BtnFrame.Size = UDim2.new(1, 0, 0, 32)
                BtnFrame.BackgroundColor3 = Theme.Element
                BtnFrame.Text = ""
                BtnFrame.AutoButtonColor = false
                BtnFrame.ZIndex = 8
                BtnFrame.Parent = ElementContainer
                AddUICorner(BtnFrame, 6)
                local Stroke = AddUIStroke(BtnFrame, Theme.Outline, 1)

                local BtnTitle = Instance.new("TextLabel")
                BtnTitle.Size = UDim2.new(1, 0, 1, 0)
                BtnTitle.BackgroundTransparency = 1
                BtnTitle.Text = name
                BtnTitle.FontFace = CustomFontMedium
                BtnTitle.TextColor3 = Theme.Text
                BtnTitle.TextSize = 12
                BtnTitle.ZIndex = 9
                BtnTitle.Parent = BtnFrame

                ApplyClickAnimation(BtnFrame)

                BtnFrame.MouseEnter:Connect(function() 
                    CreateTween(BtnFrame, {BackgroundColor3 = Theme.ElementHover}, 0.2)
                    CreateTween(Stroke, {Color = Theme.SubText}, 0.2)
                end)
                BtnFrame.MouseLeave:Connect(function() 
                    CreateTween(BtnFrame, {BackgroundColor3 = Theme.Element}, 0.2)
                    CreateTween(Stroke, {Color = Theme.Outline}, 0.2)
                end)
                BtnFrame.MouseButton1Click:Connect(callback)
            end

            function Elements:CreateKeybind(args)
                args = type(args) == "table" and args or {Name = args}
                local name = args.Name or "Keybind"
                local default = args.Default or Enum.KeyCode.Unknown
                local flag = args.Flag or string.gsub(name, "%s+", "") 
                local callback = type(args.Callback) == "function" and args.Callback or function() end
                
                Library.Flags[flag] = default

                local KeybindFrame = Instance.new("Frame")
                KeybindFrame.Size = UDim2.new(1, 0, 0, 32)
                KeybindFrame.BackgroundColor3 = Theme.Element
                KeybindFrame.ZIndex = 8
                KeybindFrame.Parent = ElementContainer
                AddUICorner(KeybindFrame, 6)
                AddUIStroke(KeybindFrame, Theme.Outline, 1)

                local TitleLabel = Instance.new("TextLabel")
                TitleLabel.Size = UDim2.new(1, -70, 1, 0)
                TitleLabel.Position = UDim2.new(0, 10, 0, 0)
                TitleLabel.BackgroundTransparency = 1
                TitleLabel.Text = name
                TitleLabel.FontFace = CustomFontMedium
                TitleLabel.TextColor3 = Theme.Text
                TitleLabel.TextSize = 12
                TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
                TitleLabel.ZIndex = 9
                TitleLabel.Parent = KeybindFrame

                local BindBtn = Instance.new("TextButton")
                BindBtn.Size = UDim2.new(0, 60, 0, 20)
                BindBtn.Position = UDim2.new(1, -70, 0.5, -10)
                BindBtn.BackgroundColor3 = Theme.Background
                BindBtn.Text = typeof(default) == "EnumItem" and default.Name or "None"
                BindBtn.FontFace = CustomFontMedium
                BindBtn.TextSize = 11
                BindBtn.TextColor3 = Theme.SubText
                BindBtn.ZIndex = 9
                BindBtn.Parent = KeybindFrame
                AddUICorner(BindBtn, 4)
                AddUIStroke(BindBtn, Theme.Outline, 1)
                
                ApplyClickAnimation(BindBtn)

                local currentKey = typeof(default) == "EnumItem" and default or nil
                local listening = false

                BindBtn.MouseButton1Click:Connect(function()
                    listening = true
                    BindBtn.Text = "..."
                    CreateTween(BindBtn, {TextColor3 = Theme.Accent}, 0.2)
                end)

                UserInputService.InputBegan:Connect(function(input, gameProcessed)
                    if listening and input.UserInputType == Enum.UserInputType.Keyboard then
                        if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
                            currentKey = nil
                            BindBtn.Text = "None"
                        else
                            currentKey = input.KeyCode
                            BindBtn.Text = currentKey.Name
                            Library.Flags[flag] = currentKey
                        end
                        CreateTween(BindBtn, {TextColor3 = Theme.SubText}, 0.2)
                        listening = false
                        callback(currentKey)
                    elseif not listening and currentKey and input.KeyCode == currentKey then
                        if UserInputService:GetFocusedTextBox() == nil then
                            callback(currentKey)
                        end
                    end
                end)

                Library.Items[flag] = {Type = "Keybind", Set = function(val)
                    currentKey = typeof(val) == "EnumItem" and val or nil
                    Library.Flags[flag] = currentKey
                    BindBtn.Text = currentKey and currentKey.Name or "None"
                    callback(currentKey)
                end}
            end

            function Elements:CreateToggle(args)
                args = type(args) == "table" and args or {Name = args}
                local name = args.Name or "Toggle"
                local default = args.Default or false
                local flag = args.Flag or string.gsub(name, "%s+", "")
                local defaultBind = args.Keybind
                local callback = type(args.Callback) == "function" and args.Callback or function() end
                
                if Library.Flags[flag] ~= nil then default = Library.Flags[flag] end
                Library.Flags[flag] = default

                local ToggleFrame = Instance.new("TextButton")
                ToggleFrame.Size = UDim2.new(1, 0, 0, 32)
                ToggleFrame.BackgroundColor3 = Theme.Element
                ToggleFrame.Text = ""
                ToggleFrame.AutoButtonColor = false
                ToggleFrame.ZIndex = 8
                ToggleFrame.Parent = ElementContainer
                AddUICorner(ToggleFrame, 6)
                AddUIStroke(ToggleFrame, Theme.Outline, 1)

                local TitleLabel = Instance.new("TextLabel")
                TitleLabel.Size = UDim2.new(1, -90, 1, 0)
                TitleLabel.Position = UDim2.new(0, 10, 0, 0)
                TitleLabel.BackgroundTransparency = 1
                TitleLabel.Text = name
                TitleLabel.FontFace = CustomFontMedium
                TitleLabel.TextColor3 = Theme.Text
                TitleLabel.TextSize = 12
                TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
                TitleLabel.ZIndex = 9
                TitleLabel.Parent = ToggleFrame

                local TogglePill = Instance.new("Frame")
                TogglePill.Size = UDim2.new(0, 34, 0, 18)
                TogglePill.Position = UDim2.new(1, -44, 0.5, -9)
                TogglePill.BackgroundColor3 = default and Theme.Accent or Theme.Background
                TogglePill.ZIndex = 9
                TogglePill.Parent = ToggleFrame
                if default then TogglePill.Name = "AccentBg"; table.insert(Library.AccentObjects, TogglePill) end
                AddUICorner(TogglePill, 9)
                local PillStroke = AddUIStroke(TogglePill, Theme.Outline, 1)
                if default then PillStroke.Transparency = 1 end

                local ToggleCircle = Instance.new("Frame")
                ToggleCircle.Size = UDim2.new(0, 12, 0, 12)
                ToggleCircle.Position = default and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
                ToggleCircle.BackgroundColor3 = default and Color3.new(1,1,1) or Theme.SubText
                ToggleCircle.ZIndex = 10
                ToggleCircle.Parent = TogglePill
                AddUICorner(ToggleCircle, 6)

                local function SetState(state)
                    Library.Flags[flag] = state
                    if state then
                        TogglePill.Name = "AccentBg"
                        table.insert(Library.AccentObjects, TogglePill)
                        CreateTween(TogglePill, {BackgroundColor3 = Theme.Accent}, 0.3)
                        CreateTween(PillStroke, {Transparency = 1}, 0.3)
                        CreateTween(ToggleCircle, {Position = UDim2.new(1, -15, 0.5, -6), BackgroundColor3 = Color3.new(1,1,1)}, 0.3, Enum.EasingStyle.Back)
                    else
                        TogglePill.Name = "TogglePill"
                        for i, obj in ipairs(Library.AccentObjects) do if obj == TogglePill then table.remove(Library.AccentObjects, i) break end end
                        CreateTween(TogglePill, {BackgroundColor3 = Theme.Background}, 0.3)
                        CreateTween(PillStroke, {Transparency = 0}, 0.3)
                        CreateTween(ToggleCircle, {Position = UDim2.new(0, 3, 0.5, -6), BackgroundColor3 = Theme.SubText}, 0.3, Enum.EasingStyle.Back)
                    end
                    callback(state)
                end

                ToggleFrame.MouseButton1Click:Connect(function() SetState(not Library.Flags[flag]) end)

                if defaultBind ~= nil then
                    local BindBtn = Instance.new("TextButton")
                    BindBtn.Size = UDim2.new(0, 40, 0, 18)
                    BindBtn.Position = UDim2.new(1, -94, 0.5, -9)
                    BindBtn.BackgroundColor3 = Theme.Background
                    BindBtn.Text = typeof(defaultBind) == "EnumItem" and defaultBind.Name or "None"
                    BindBtn.FontFace = CustomFontMedium
                    BindBtn.TextSize = 10
                    BindBtn.TextColor3 = Theme.SubText
                    BindBtn.ZIndex = 9
                    BindBtn.Parent = ToggleFrame
                    AddUICorner(BindBtn, 4)
                    AddUIStroke(BindBtn, Theme.Outline, 1)

                    local currentKey = typeof(defaultBind) == "EnumItem" and defaultBind or nil
                    local listening = false

                    BindBtn.MouseButton1Click:Connect(function()
                        listening = true
                        BindBtn.Text = "..."
                        CreateTween(BindBtn, {TextColor3 = Theme.Accent}, 0.2)
                    end)

                    UserInputService.InputBegan:Connect(function(input, gameProcessed)
                        if listening and input.UserInputType == Enum.UserInputType.Keyboard then
                            if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
                                currentKey = nil
                                BindBtn.Text = "None"
                            else
                                currentKey = input.KeyCode
                                BindBtn.Text = currentKey.Name
                                Library.Flags[flag.."_Bind"] = currentKey
                            end
                            CreateTween(BindBtn, {TextColor3 = Theme.SubText}, 0.2)
                            listening = false
                        elseif not listening and currentKey and input.KeyCode == currentKey then
                            if UserInputService:GetFocusedTextBox() == nil then SetState(not Library.Flags[flag]) end
                        end
                    end)
                end

                Library.Items[flag] = {Type = "Toggle", Set = SetState}
                if default then callback(default) end
            end

            function Elements:CreateSlider(args)
                args = type(args) == "table" and args or {Name = args}
                local name = args.Name or "Slider"
                local min = args.Min or 0
                local max = args.Max or 100
                local default = args.Default or min
                local increment = args.Increment or 1
                local clampMode = args.Clamp or 1
                local flag = args.Flag or string.gsub(name, "%s+", "")
                local callback = type(args.Callback) == "function" and args.Callback or function() end
                
                local isRange = (clampMode == 2)
                if Library.Flags[flag] ~= nil then default = Library.Flags[flag] end
                
                local valMin, valMax
                if isRange then
                    if type(default) == "table" then valMin = math.clamp(default[1] or min, min, max); valMax = math.clamp(default[2] or max, min, max) else valMin = min; valMax = math.clamp(default or max, min, max) end
                    Library.Flags[flag] = {valMin, valMax}
                else
                    valMin = math.clamp(default or min, min, max)
                    Library.Flags[flag] = valMin
                end

                local SliderFrame = Instance.new("Frame")
                SliderFrame.Size = UDim2.new(1, 0, 0, 48)
                SliderFrame.BackgroundColor3 = Theme.Element
                SliderFrame.ZIndex = 8
                SliderFrame.Parent = ElementContainer
                AddUICorner(SliderFrame, 6)
                AddUIStroke(SliderFrame, Theme.Outline, 1)

                local TitleLabel = Instance.new("TextLabel")
                TitleLabel.Size = UDim2.new(1, -20, 0, 20)
                TitleLabel.Position = UDim2.new(0, 10, 0, 6)
                TitleLabel.BackgroundTransparency = 1
                TitleLabel.Text = name
                TitleLabel.FontFace = CustomFontMedium
                TitleLabel.TextColor3 = Theme.Text
                TitleLabel.TextSize = 12
                TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
                TitleLabel.ZIndex = 9
                TitleLabel.Parent = SliderFrame

                local ValueLabel = Instance.new("TextLabel")
                ValueLabel.Size = UDim2.new(1, -20, 0, 20)
                ValueLabel.Position = UDim2.new(0, 10, 0, 6)
                ValueLabel.BackgroundTransparency = 1
                ValueLabel.FontFace = CustomFontBold
                ValueLabel.TextColor3 = Theme.SubText
                ValueLabel.TextSize = 11
                ValueLabel.TextXAlignment = Enum.TextXAlignment.Right
                ValueLabel.ZIndex = 9
                ValueLabel.Parent = SliderFrame

                local Track = Instance.new("TextButton")
                Track.Size = UDim2.new(1, -20, 0, 4)
                Track.Position = UDim2.new(0, 10, 0, 34)
                Track.BackgroundColor3 = Theme.Background
                Track.Text = ""
                Track.AutoButtonColor = false
                Track.ZIndex = 9
                Track.Parent = SliderFrame
                AddUICorner(Track, 2)
                AddUIStroke(Track, Theme.Outline, 1)

                local Fill = Instance.new("Frame")
                Fill.Name = "AccentBg"
                Fill.BackgroundColor3 = Theme.Accent
                Fill.ZIndex = 10
                Fill.Parent = Track
                table.insert(Library.AccentObjects, Fill)
                AddUICorner(Fill, 2)

                local function CreateKnob()
                    local knob = Instance.new("Frame")
                    knob.Size = UDim2.new(0, 12, 0, 12)
                    knob.AnchorPoint = Vector2.new(0.5, 0.5)
                    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                    knob.ZIndex = 11
                    knob.Parent = Fill
                    AddUICorner(knob, 6)
                    
                    local shadow = Instance.new("ImageLabel")
                    shadow.Size = UDim2.new(0, 24, 0, 24)
                    shadow.Position = UDim2.new(0.5, -12, 0.5, -12)
                    shadow.BackgroundTransparency = 1
                    shadow.Image = "rbxassetid://5028857084"
                    shadow.ImageColor3 = Color3.new(0,0,0)
                    shadow.ImageTransparency = 0.6
                    shadow.ZIndex = 10
                    shadow.Parent = knob
                    return knob
                end

                local SliderKnob1 = CreateKnob()
                local SliderKnob2 = isRange and CreateKnob() or nil

                local function FormatValue(val)
                    local decimals = math.max(0, -math.floor(math.log10(increment)))
                    if decimals == math.huge or decimals < 0 then decimals = 0 end
                    return string.format("%."..decimals.."f", val)
                end

                local function UpdateVisuals()
                    if isRange then
                        local p1 = (valMin - min) / (max - min)
                        local p2 = (valMax - min) / (max - min)
                        CreateTween(Fill, {Position = UDim2.new(p1, 0, 0, 0), Size = UDim2.new(p2 - p1, 0, 1, 0)}, 0.1)
                        CreateTween(SliderKnob1, {Position = UDim2.new(0, 0, 0.5, 0)}, 0.1)
                        CreateTween(SliderKnob2, {Position = UDim2.new(1, 0, 0.5, 0)}, 0.1)
                        ValueLabel.Text = FormatValue(valMin) .. " - " .. FormatValue(valMax)
                        Library.Flags[flag] = {valMin, valMax}
                        callback({valMin, valMax})
                    else
                        local p1 = (valMin - min) / (max - min)
                        CreateTween(Fill, {Size = UDim2.new(p1, 0, 1, 0)}, 0.1)
                        CreateTween(SliderKnob1, {Position = UDim2.new(1, 0, 0.5, 0)}, 0.1)
                        ValueLabel.Text = FormatValue(valMin)
                        Library.Flags[flag] = valMin
                        callback(valMin)
                    end
                end
                UpdateVisuals()

                local isDragging = false
                local activeKnob = 1
                
                local function ProcessInput(input)
                    local relative = math.clamp((input.Position.X - Track.AbsolutePosition.X) / Track.AbsoluteSize.X, 0, 1)
                    local rawValue = min + ((max - min) * relative)
                    local snapped = math.floor(rawValue / increment + 0.5) * increment
                    snapped = math.clamp(snapped, min, max)

                    if isRange then
                        if activeKnob == 1 then valMin = math.min(snapped, valMax) else valMax = math.max(snapped, valMin) end
                    else
                        valMin = snapped
                    end
                    UpdateVisuals()
                end

                Track.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        isDragging = true
                        local relative = math.clamp((input.Position.X - Track.AbsolutePosition.X) / Track.AbsoluteSize.X, 0, 1)
                        if isRange then
                            local p1 = (valMin - min) / (max - min)
                            local p2 = (valMax - min) / (max - min)
                            activeKnob = math.abs(relative - p1) < math.abs(relative - p2) and 1 or 2
                            CreateTween(activeKnob == 1 and SliderKnob1 or SliderKnob2, {Size = UDim2.new(0, 16, 0, 16)}, 0.2)
                        else
                            CreateTween(SliderKnob1, {Size = UDim2.new(0, 16, 0, 16)}, 0.2)
                        end
                        ProcessInput(input)
                    end
                end)
                UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then 
                        isDragging = false 
                        CreateTween(SliderKnob1, {Size = UDim2.new(0, 12, 0, 12)}, 0.2)
                        if SliderKnob2 then CreateTween(SliderKnob2, {Size = UDim2.new(0, 12, 0, 12)}, 0.2) end
                    end
                end)
                UserInputService.InputChanged:Connect(function(input)
                    if isDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        ProcessInput(input)
                    end
                end)

                Library.Items[flag] = {
                    Type = "Slider",
                    Set = function(val)
                        if isRange and type(val) == "table" then
                            valMin = math.clamp(math.floor((val[1] or min) / increment + 0.5) * increment, min, max)
                            valMax = math.clamp(math.floor((val[2] or max) / increment + 0.5) * increment, min, max)
                        else
                            valMin = math.clamp(math.floor(val / increment + 0.5) * increment, min, max)
                        end
                        UpdateVisuals()
                    end
                }
            end

            function Elements:CreateDropdown(args)
                args = type(args) == "table" and args or {Name = args}
                local name = args.Name or "Dropdown"
                local options = args.Options or {}
                local multiSelect = args.MultiSelect or false
                local default = args.Default or (multiSelect and {} or (options[1] or nil))
                local flag = args.Flag or string.gsub(name, "%s+", "")
                local playerList = args.PlayerList or false
                local isASound = args.IsASound or false
                local callback = type(args.Callback) == "function" and args.Callback or function() end
                
                if Library.Flags[flag] ~= nil then default = Library.Flags[flag] end
                
                local DropdownFrame = Instance.new("Frame")
                DropdownFrame.Size = UDim2.new(1, 0, 0, 48)
                DropdownFrame.BackgroundColor3 = Theme.Element
                DropdownFrame.ClipsDescendants = true
                DropdownFrame.ZIndex = 8
                DropdownFrame.Parent = ElementContainer
                AddUICorner(DropdownFrame, 6)
                AddUIStroke(DropdownFrame, Theme.Outline, 1)

                local TitleLabel = Instance.new("TextLabel")
                TitleLabel.Size = UDim2.new(1, -20, 0, 20)
                TitleLabel.Position = UDim2.new(0, 10, 0, 4)
                TitleLabel.BackgroundTransparency = 1
                TitleLabel.Text = name
                TitleLabel.FontFace = CustomFontMedium
                TitleLabel.TextColor3 = Theme.Text
                TitleLabel.TextSize = 12
                TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
                TitleLabel.ZIndex = 9
                TitleLabel.Parent = DropdownFrame

                local MainBtn = Instance.new("TextButton")
                MainBtn.Size = UDim2.new(1, -20, 0, 20)
                MainBtn.Position = UDim2.new(0, 10, 0, 24)
                MainBtn.BackgroundColor3 = Theme.Background
                MainBtn.Text = ""
                MainBtn.AutoButtonColor = false
                MainBtn.ZIndex = 9
                MainBtn.Parent = DropdownFrame
                AddUICorner(MainBtn, 4)
                local MainStroke = AddUIStroke(MainBtn, Theme.Outline, 1)

                local MainBtnText = Instance.new("TextLabel")
                MainBtnText.Size = UDim2.new(1, -24, 1, 0)
                MainBtnText.Position = UDim2.new(0, 8, 0, 0)
                MainBtnText.BackgroundTransparency = 1
                MainBtnText.FontFace = CustomFontMedium
                MainBtnText.TextColor3 = Theme.SubText
                MainBtnText.TextSize = 11
                MainBtnText.TextXAlignment = Enum.TextXAlignment.Left
                MainBtnText.ZIndex = 10
                MainBtnText.Parent = MainBtn

                local Icon = Instance.new("ImageLabel")
                Icon.Size = UDim2.new(0, 14, 0, 14)
                Icon.Position = UDim2.new(1, -18, 0.5, -7)
                Icon.BackgroundTransparency = 1
                Icon.Image = "rbxassetid://3926305904"
                Icon.ImageRectOffset = Vector2.new(524, 764)
                Icon.ImageRectSize = Vector2.new(36, 36)
                Icon.ImageColor3 = Theme.SubText
                Icon.ZIndex = 10
                Icon.Parent = MainBtn

                local ListContainer = Instance.new("ScrollingFrame")
                ListContainer.Size = UDim2.new(1, -20, 0, 0)
                ListContainer.Position = UDim2.new(0, 10, 0, 50)
                ListContainer.BackgroundTransparency = 1
                ListContainer.ScrollBarThickness = 2
                ListContainer.ScrollBarImageColor3 = Theme.Outline
                ListContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
                ListContainer.CanvasSize = UDim2.new(0, 0, 0, 0)
                ListContainer.ZIndex = 9
                ListContainer.Parent = DropdownFrame

                local ListLayout = Instance.new("UIListLayout")
                ListLayout.Padding = UDim.new(0, 4)
                ListLayout.Parent = ListContainer
                
                local isOpen = false
                
                ListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                    if isOpen then
                        local listHeight = math.clamp(ListLayout.AbsoluteContentSize.Y, 0, 140)
                        ListContainer.Size = UDim2.new(1, -20, 0, listHeight)
                        CreateTween(DropdownFrame, {Size = UDim2.new(1, 0, 0, 48 + listHeight + 10)}, 0.35, Enum.EasingStyle.Quint)
                    end
                end)

                local selected = default
                if multiSelect and type(selected) ~= "table" then selected = {selected} end

                local function getDisplayText(val)
                    if val == nil then return "None" end
                    if playerList and typeof(val) == "Instance" then return val.Name end
                    if type(val) == "table" and val.Name then return val.Name end
                    if typeof(val) == "Instance" then return val.Name end
                    return tostring(val)
                end

                local function updateMainText()
                    if multiSelect then
                        if #selected == 0 then MainBtnText.Text = "None"
                        else 
                            local texts = {}
                            for _, s in ipairs(selected) do table.insert(texts, getDisplayText(s)) end
                            MainBtnText.Text = table.concat(texts, ", ") 
                        end
                    else MainBtnText.Text = getDisplayText(selected) end
                    Library.Flags[flag] = selected
                end

                local function populateList()
                    for _, child in pairs(ListContainer:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
                    local items = playerList and Players:GetPlayers() or options

                    for _, v in ipairs(items) do
                        local optStr = ""
                        local soundId = nil

                        if playerList then optStr = typeof(v) == "Instance" and v.Name or tostring(v)
                        elseif type(v) == "table" then optStr = v.Name or "Unknown"; if isASound then soundId = v.SoundId end
                        elseif typeof(v) == "Instance" then optStr = v.Name; if isASound and v:IsA("Sound") then soundId = v.SoundId end
                        else optStr = tostring(v); if isASound then soundId = tonumber(v) and "rbxassetid://"..tostring(v) or v end end

                        local isSelected = false
                        if multiSelect then isSelected = table.find(selected, v) ~= nil else isSelected = (selected == v) end

                        local OptBtn = Instance.new("TextButton")
                        OptBtn.Size = UDim2.new(1, -4, 0, 24)
                        OptBtn.BackgroundColor3 = isSelected and Theme.Accent or Theme.Background
                        OptBtn.BackgroundTransparency = isSelected and 0.8 or 1
                        OptBtn.Text = ""
                        OptBtn.AutoButtonColor = false
                        OptBtn.ZIndex = 10
                        OptBtn.Parent = ListContainer
                        if isSelected then OptBtn.Name = "AccentBg"; table.insert(Library.AccentObjects, OptBtn) end
                        AddUICorner(OptBtn, 4)

                        local OptTextWidthOffset = (playerList and 30 or 10) + (isASound and soundId and 24 or 0)
                        
                        local OptText = Instance.new("TextLabel")
                        OptText.Size = UDim2.new(1, -OptTextWidthOffset, 1, 0)
                        OptText.Position = UDim2.new(0, playerList and 28 or 8, 0, 0)
                        OptText.BackgroundTransparency = 1
                        OptText.Text = optStr
                        OptText.FontFace = CustomFontMedium
                        OptText.TextColor3 = isSelected and Theme.Text or Theme.SubText
                        OptText.TextSize = 11
                        OptText.TextXAlignment = Enum.TextXAlignment.Left
                        OptText.ZIndex = 11
                        OptText.Parent = OptBtn

                        if isASound and soundId then
                            local PlayBtn = Instance.new("TextButton")
                            PlayBtn.Size = UDim2.new(0, 18, 0, 18)
                            PlayBtn.Position = UDim2.new(1, -22, 0.5, -9)
                            PlayBtn.BackgroundTransparency = 1
                            PlayBtn.Text = "▶"
                            PlayBtn.FontFace = CustomFontRegular
                            PlayBtn.TextColor3 = Theme.SubText
                            PlayBtn.TextSize = 14
                            PlayBtn.ZIndex = 12
                            PlayBtn.Parent = OptBtn

                            PlayBtn.MouseEnter:Connect(function() CreateTween(PlayBtn, {TextColor3 = Theme.Text}, 0.2) end)
                            PlayBtn.MouseLeave:Connect(function() CreateTween(PlayBtn, {TextColor3 = Theme.SubText}, 0.2) end)
                            PlayBtn.MouseButton1Click:Connect(function() Library.PreviewSound.SoundId = soundId; Library.PreviewSound:Play() end)
                        end

                        if playerList then
                            local Pfp = Instance.new("ImageLabel")
                            Pfp.Size = UDim2.new(0, 18, 0, 18)
                            Pfp.Position = UDim2.new(0, 6, 0.5, -9)
                            Pfp.BackgroundTransparency = 1
                            Pfp.ZIndex = 11
                            Pfp.Parent = OptBtn
                            AddUICorner(Pfp, 9)

                            task.spawn(function()
                                local thumb, isReady = Players:GetUserThumbnailAsync(typeof(v) == "Instance" and v.UserId or tonumber(v) or 1, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
                                if isReady and Pfp.Parent then Pfp.Image = thumb end
                            end)
                        end

                        OptBtn.MouseEnter:Connect(function() 
                            if not isSelected then CreateTween(OptBtn, {BackgroundTransparency = 0.5, BackgroundColor3 = Theme.Outline}, 0.2) end
                        end)
                        OptBtn.MouseLeave:Connect(function() 
                            if not isSelected then CreateTween(OptBtn, {BackgroundTransparency = 1, BackgroundColor3 = Theme.Background}, 0.2) end
                        end)

                        OptBtn.MouseButton1Click:Connect(function()
                            if multiSelect then
                                local idx = table.find(selected, v)
                                if idx then table.remove(selected, idx) else table.insert(selected, v) end
                                populateList()
                            else
                                selected = v
                                isOpen = false
                                CreateTween(DropdownFrame, {Size = UDim2.new(1, 0, 0, 48)}, 0.35, Enum.EasingStyle.Quint)
                                CreateTween(Icon, {Rotation = 0}, 0.3)
                                populateList()
                            end
                            updateMainText()
                            callback(selected)
                        end)
                    end
                end

                MainBtn.MouseButton1Click:Connect(function()
                    isOpen = not isOpen
                    if isOpen and (playerList or isASound) then populateList() end
                    
                    if isOpen then
                        local listHeight = math.clamp(ListLayout.AbsoluteContentSize.Y, 0, 140)
                        ListContainer.Size = UDim2.new(1, -20, 0, listHeight)
                        CreateTween(DropdownFrame, {Size = UDim2.new(1, 0, 0, 48 + listHeight + 10)}, 0.35, Enum.EasingStyle.Quint)
                        CreateTween(Icon, {Rotation = 180}, 0.3)
                    else
                        CreateTween(DropdownFrame, {Size = UDim2.new(1, 0, 0, 48)}, 0.35, Enum.EasingStyle.Quint)
                        CreateTween(Icon, {Rotation = 0}, 0.3)
                    end
                end)

                populateList()
                updateMainText()
                if default then callback(selected) end
                
                Library.Items[flag] = {
                    Type = "Dropdown",
                    Set = function(val)
                        selected = val
                        updateMainText()
                        populateList()
                        callback(val)
                    end,
                    Refresh = function(newOptions, newDefault)
                        options = newOptions or {}
                        selected = newDefault or (multiSelect and {} or (options[1] or nil))
                        populateList()
                        updateMainText()
                    end
                }
            end

            function Elements:CreateTextbox(args)
                args = type(args) == "table" and args or {Name = args}
                local name = args.Name or "Textbox"
                local default = args.Default or ""
                local flag = args.Flag or string.gsub(name, "%s+", "")
                local callback = type(args.Callback) == "function" and args.Callback or function() end
                
                if Library.Flags[flag] ~= nil then default = Library.Flags[flag] end
                Library.Flags[flag] = default

                local TextboxFrame = Instance.new("Frame")
                TextboxFrame.Size = UDim2.new(1, 0, 0, 48)
                TextboxFrame.BackgroundColor3 = Theme.Element
                TextboxFrame.ZIndex = 8
                TextboxFrame.Parent = ElementContainer
                AddUICorner(TextboxFrame, 6)
                AddUIStroke(TextboxFrame, Theme.Outline, 1)

                local TitleLabel = Instance.new("TextLabel")
                TitleLabel.Size = UDim2.new(1, -20, 0, 20)
                TitleLabel.Position = UDim2.new(0, 10, 0, 4)
                TitleLabel.BackgroundTransparency = 1
                TitleLabel.Text = name
                TitleLabel.FontFace = CustomFontMedium
                TitleLabel.TextColor3 = Theme.Text
                TitleLabel.TextSize = 12
                TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
                TitleLabel.ZIndex = 9
                TitleLabel.Parent = TextboxFrame

                local InputBox = Instance.new("TextBox")
                InputBox.Size = UDim2.new(1, -20, 0, 20)
                InputBox.Position = UDim2.new(0, 10, 0, 24)
                InputBox.BackgroundColor3 = Theme.Background
                InputBox.Text = tostring(default)
                InputBox.FontFace = CustomFontMedium
                InputBox.TextColor3 = Theme.SubText
                InputBox.TextSize = 11
                InputBox.ClearTextOnFocus = false
                InputBox.ZIndex = 9
                InputBox.Parent = TextboxFrame
                AddUICorner(InputBox, 4)
                local BoxStroke = AddUIStroke(InputBox, Theme.Outline, 1)

                InputBox.Focused:Connect(function() CreateTween(BoxStroke, {Color = Theme.Accent}, 0.3) end)
                InputBox.FocusLost:Connect(function()
                    CreateTween(BoxStroke, {Color = Theme.Outline}, 0.3)
                    Library.Flags[flag] = InputBox.Text
                    callback(InputBox.Text)
                end)

                Library.Items[flag] = {Type = "Textbox", Set = function(val)
                    Library.Flags[flag] = val
                    InputBox.Text = tostring(val)
                    callback(val)
                end}
            end

            function Elements:CreateColorpicker(args)
                args = type(args) == "table" and args or {Name = args}
                local name = args.Name or "Colorpicker"
                local default = args.Default or Color3.fromRGB(255, 255, 255)
                local flag = args.Flag or string.gsub(name, "%s+", "")
                local callback = type(args.Callback) == "function" and args.Callback or function() end
                
                if Library.Flags[flag] ~= nil then default = Library.Flags[flag] end
                Library.Flags[flag] = default

                local ColorFrame = Instance.new("Frame")
                ColorFrame.Size = UDim2.new(1, 0, 0, 32)
                ColorFrame.BackgroundColor3 = Theme.Element
                ColorFrame.ClipsDescendants = true
                ColorFrame.ZIndex = 8
                ColorFrame.Parent = ElementContainer
                AddUICorner(ColorFrame, 6)
                AddUIStroke(ColorFrame, Theme.Outline, 1)

                local TopButton = Instance.new("TextButton")
                TopButton.Size = UDim2.new(1, 0, 0, 32)
                TopButton.BackgroundTransparency = 1
                TopButton.Text = ""
                TopButton.ZIndex = 9
                TopButton.Parent = ColorFrame

                local TitleLabel = Instance.new("TextLabel")
                TitleLabel.Size = UDim2.new(1, -50, 1, 0)
                TitleLabel.Position = UDim2.new(0, 10, 0, 0)
                TitleLabel.BackgroundTransparency = 1
                TitleLabel.Text = name
                TitleLabel.FontFace = CustomFontMedium
                TitleLabel.TextColor3 = Theme.Text
                TitleLabel.TextSize = 12
                TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
                TitleLabel.ZIndex = 10
                TitleLabel.Parent = TopButton

                local ColorDisplay = Instance.new("Frame")
                ColorDisplay.Size = UDim2.new(0, 30, 0, 16)
                ColorDisplay.Position = UDim2.new(1, -40, 0.5, -8)
                ColorDisplay.BackgroundColor3 = default
                ColorDisplay.ZIndex = 10
                ColorDisplay.Parent = TopButton
                AddUICorner(ColorDisplay, 4)
                AddUIStroke(ColorDisplay, Theme.Outline, 1)

                local PickerArea = Instance.new("Frame")
                PickerArea.Size = UDim2.new(1, -20, 0, 130)
                PickerArea.Position = UDim2.new(0, 10, 0, 38)
                PickerArea.BackgroundTransparency = 1
                PickerArea.ZIndex = 9
                PickerArea.Parent = ColorFrame

                local SatValMap = Instance.new("ImageLabel")
                SatValMap.Size = UDim2.new(1, -24, 1, -10)
                SatValMap.Position = UDim2.new(0, 0, 0, 0)
                SatValMap.BackgroundColor3 = default
                SatValMap.Image = "rbxassetid://4155801252"
                SatValMap.ZIndex = 10
                SatValMap.Parent = PickerArea
                AddUICorner(SatValMap, 4)
                AddUIStroke(SatValMap, Theme.Outline, 1)

                local SVPointer = Instance.new("Frame")
                SVPointer.Size = UDim2.new(0, 6, 0, 6)
                SVPointer.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                SVPointer.AnchorPoint = Vector2.new(0.5, 0.5)
                SVPointer.ZIndex = 11
                SVPointer.Parent = SatValMap
                AddUICorner(SVPointer, 6)
                AddUIStroke(SVPointer, Color3.fromRGB(0,0,0), 1)

                local HueSlider = Instance.new("Frame")
                HueSlider.Size = UDim2.new(0, 16, 1, -10)
                HueSlider.Position = UDim2.new(1, -16, 0, 0)
                HueSlider.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                HueSlider.ZIndex = 10
                HueSlider.Parent = PickerArea
                AddUICorner(HueSlider, 4)
                AddUIStroke(HueSlider, Theme.Outline, 1)

                local UIGradient = Instance.new("UIGradient")
                UIGradient.Rotation = 90
                UIGradient.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
                    ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
                    ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
                    ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
                    ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
                    ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
                    ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0))
                })
                UIGradient.Parent = HueSlider

                local HuePointer = Instance.new("Frame")
                HuePointer.Size = UDim2.new(1, 4, 0, 6)
                HuePointer.Position = UDim2.new(0.5, 0, 0, 0)
                HuePointer.AnchorPoint = Vector2.new(0.5, 0.5)
                HuePointer.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                HuePointer.ZIndex = 11
                HuePointer.Parent = HueSlider
                AddUICorner(HuePointer, 3)
                AddUIStroke(HuePointer, Color3.fromRGB(0,0,0), 1)

                local isOpen = false
                TopButton.MouseButton1Click:Connect(function()
                    isOpen = not isOpen
                    CreateTween(ColorFrame, {Size = UDim2.new(1, 0, 0, isOpen and 175 or 32)}, 0.35, Enum.EasingStyle.Quint)
                end)

                local h, s, v = Color3.toHSV(default)
                local function UpdateColor()
                    local col = Color3.fromHSV(h, s, v)
                    Library.Flags[flag] = col
                    ColorDisplay.BackgroundColor3 = col
                    SatValMap.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
                    callback(col)
                end

                SVPointer.Position = UDim2.new(s, 0, 1 - v, 0)
                HuePointer.Position = UDim2.new(0.5, 0, h, 0)

                local draggingSV, draggingHue = false, false

                SatValMap.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        draggingSV = true
                        s = math.clamp((input.Position.X - SatValMap.AbsolutePosition.X) / SatValMap.AbsoluteSize.X, 0, 1)
                        v = 1 - math.clamp((input.Position.Y - SatValMap.AbsolutePosition.Y) / SatValMap.AbsoluteSize.Y, 0, 1)
                        CreateTween(SVPointer, {Position = UDim2.new(s, 0, 1 - v, 0)}, 0.1)
                        UpdateColor()
                    end
                end)

                HueSlider.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        draggingHue = true
                        h = math.clamp((input.Position.Y - HueSlider.AbsolutePosition.Y) / HueSlider.AbsoluteSize.Y, 0, 1)
                        CreateTween(HuePointer, {Position = UDim2.new(0.5, 0, h, 0)}, 0.1)
                        UpdateColor()
                    end
                end)

                UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingSV, draggingHue = false, false end
                end)

                UserInputService.InputChanged:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                        if draggingSV then
                            s = math.clamp((input.Position.X - SatValMap.AbsolutePosition.X) / SatValMap.AbsoluteSize.X, 0, 1)
                            v = 1 - math.clamp((input.Position.Y - SatValMap.AbsolutePosition.Y) / SatValMap.AbsoluteSize.Y, 0, 1)
                            CreateTween(SVPointer, {Position = UDim2.new(s, 0, 1 - v, 0)}, 0.1)
                            UpdateColor()
                        elseif draggingHue then
                            h = math.clamp((input.Position.Y - HueSlider.AbsolutePosition.Y) / HueSlider.AbsoluteSize.Y, 0, 1)
                            CreateTween(HuePointer, {Position = UDim2.new(0.5, 0, h, 0)}, 0.1)
                            UpdateColor()
                        end
                    end
                end)

                Library.Items[flag] = {Type = "Colorpicker", Set = function(col)
                    h, s, v = Color3.toHSV(col)
                    CreateTween(SVPointer, {Position = UDim2.new(s, 0, 1 - v, 0)}, 0.2)
                    CreateTween(HuePointer, {Position = UDim2.new(0.5, 0, h, 0)}, 0.2)
                    UpdateColor()
                end}
            end

            return Elements
        end
        return TabElements
    end
    
    function Library:Notify(title, text, duration)
        if not Library.NotificationArea then return end
        duration = duration or 3

        local NotifFrame = Instance.new("Frame")
        NotifFrame.Size = UDim2.new(1, 0, 0, 56)
        NotifFrame.BackgroundColor3 = Theme.Groupbox
        NotifFrame.BackgroundTransparency = 1
        NotifFrame.Position = UDim2.new(1, 50, 0, 0)
        NotifFrame.ClipsDescendants = true
        NotifFrame.ZIndex = 999
        NotifFrame.Parent = Library.NotificationArea
        AddUICorner(NotifFrame, 8)
        local stroke = AddUIStroke(NotifFrame, Theme.Outline, 1)
        stroke.Transparency = 1

        local TitleLabel = Instance.new("TextLabel")
        TitleLabel.Size = UDim2.new(1, -20, 0, 20)
        TitleLabel.Position = UDim2.new(0, 10, 0, 8)
        TitleLabel.BackgroundTransparency = 1
        TitleLabel.Text = title
        TitleLabel.FontFace = CustomFontBold
        TitleLabel.TextColor3 = Theme.Accent
        TitleLabel.TextTransparency = 1
        TitleLabel.TextSize = 13
        TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
        TitleLabel.ZIndex = 1000
        TitleLabel.Name = "AccentText"
        TitleLabel.Parent = NotifFrame
        table.insert(Library.AccentObjects, TitleLabel)

        local TextLabel = Instance.new("TextLabel")
        TextLabel.Size = UDim2.new(1, -20, 0, 20)
        TextLabel.Position = UDim2.new(0, 10, 0, 28)
        TextLabel.BackgroundTransparency = 1
        TextLabel.Text = text
        TextLabel.FontFace = CustomFontRegular
        TextLabel.TextColor3 = Theme.Text
        TextLabel.TextTransparency = 1
        TextLabel.TextSize = 12
        TextLabel.TextXAlignment = Enum.TextXAlignment.Left
        TextLabel.ZIndex = 1000
        TextLabel.Parent = NotifFrame
        
        local DurationBg = Instance.new("Frame")
        DurationBg.Size = UDim2.new(1, 0, 0, 3)
        DurationBg.Position = UDim2.new(0, 0, 1, -3)
        DurationBg.BackgroundColor3 = Theme.Outline
        DurationBg.BackgroundTransparency = 1
        DurationBg.BorderSizePixel = 0
        DurationBg.ZIndex = 1000
        DurationBg.Parent = NotifFrame

        local DurationFill = Instance.new("Frame")
        DurationFill.Size = UDim2.new(1, 0, 1, 0)
        DurationFill.BackgroundColor3 = Theme.Accent
        DurationFill.BackgroundTransparency = 1
        DurationFill.BorderSizePixel = 0
        DurationFill.ZIndex = 1001
        DurationFill.Name = "AccentBg"
        DurationFill.Parent = DurationBg
        table.insert(Library.AccentObjects, DurationFill)

        CreateTween(NotifFrame, {BackgroundTransparency = 0.1, Position = UDim2.new(0, 0, 0, 0)}, 0.4, Enum.EasingStyle.Quint)
        CreateTween(stroke, {Transparency = 0}, 0.4)
        CreateTween(TitleLabel, {TextTransparency = 0}, 0.4)
        CreateTween(TextLabel, {TextTransparency = 0}, 0.4)
        CreateTween(DurationBg, {BackgroundTransparency = 0}, 0.4)
        CreateTween(DurationFill, {BackgroundTransparency = 0}, 0.4)

        task.spawn(function()
            task.wait(0.4) 
            local lineTween = TweenService:Create(DurationFill, TweenInfo.new(duration, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 1, 0)})
            lineTween:Play()
            
            task.wait(duration) 
            
            CreateTween(NotifFrame, {BackgroundTransparency = 1, Position = UDim2.new(1, 50, 0, 0)}, 0.4, Enum.EasingStyle.Quint)
            CreateTween(stroke, {Transparency = 1}, 0.4)
            CreateTween(TitleLabel, {TextTransparency = 1}, 0.4)
            CreateTween(TextLabel, {TextTransparency = 1}, 0.4)
            CreateTween(DurationBg, {BackgroundTransparency = 1}, 0.4)
            CreateTween(DurationFill, {BackgroundTransparency = 1}, 0.4)
            
            task.wait(0.4)
            NotifFrame:Destroy()
        end)
    end

    return Window
end


-- ==========================================
-- بداية كود التجربة العملي (Test Script Demo)
-- ==========================================

-- إنشاء النافذة الرئيسية
local Window = Library:CreateWindow({
    Title = "<b>AKIRU</b> | واجهة تجريبية",  
    UsingImage = false, 
    UseAccentColor = true,  
    Theme = "Indigo" 
})

-- إنشاء الأقسام (Tabs)
local PlayerTab = Window:CreateTab("Player", "rbxassetid://7059346373")
local VisualsTab = Window:CreateTab("Visuals", "rbxassetid://7059346373")
local SettingsTab = Window:CreateTab("Settings", "rbxassetid://7059346373", true) -- true تجعله في الأسفل

-- ================== قسم اللاعب (Player) ==================
local MovementBox = PlayerTab:CreateGroupbox("إعدادات الحركة", "Left")
local CharacterBox = PlayerTab:CreateGroupbox("إعدادات الشخصية", "Right")

-- شريط سحب السرعة الفعلي
MovementBox:CreateSlider({
    Name = "سرعة المشي (Walk Speed)",
    Min = 16, Max = 150, Default = 16,
    Increment = 1, Clamp = 1,
    Callback = function(value)
        local player = game.Players.LocalPlayer
        if player.Character and player.Character:FindFirstChild("Humanoid") then
            player.Character.Humanoid.WalkSpeed = value
        end
    end
})

-- شريط سحب القفز الفعلي
MovementBox:CreateSlider({
    Name = "قوة القفز (Jump Power)",
    Min = 50, Max = 250, Default = 50,
    Increment = 1, Clamp = 1,
    Callback = function(value)
        local player = game.Players.LocalPlayer
        if player.Character and player.Character:FindFirstChild("Humanoid") then
            player.Character.Humanoid.JumpPower = value
        end
    end
})

-- زر استعادة الصحة (تجريبي)
CharacterBox:CreateButton({
    Name = "إرسال إشعار استعادة الصحة",
    Callback = function() 
        Library:Notify("Health", "تم النقر على زر استعادة الصحة بنجاح!", 3) 
    end
})

-- تفعيل (Toggle) الطيران (وهمي للتجربة)
CharacterBox:CreateToggle({
    Name = "تفعيل الطيران (وهمي)",
    Default = false,
    Keybind = Enum.KeyCode.F,
    Callback = function(state) 
        if state then
            Library:Notify("Fly Mode", "تم تفعيل الطيران (اضغط F للإلغاء)", 2)
        else
            Library:Notify("Fly Mode", "تم إلغاء تفعيل الطيران", 2)
        end
    end
})

-- ================== قسم البصريات (Visuals) ==================
local EspBox = VisualsTab:CreateGroupbox("ESP (رؤية خلف الجدران)", "Left")

EspBox:CreateToggle({
    Name = "تفعيل ESP",
    Default = false,
    Callback = function(state) 
        print("ESP State:", state) 
    end
})

EspBox:CreateColorpicker({
    Name = "لون ESP للأعداء",
    Default = Color3.fromRGB(255, 50, 50),
    Callback = function(color) 
        print("Enemy Color Changed:", color) 
    end
})

EspBox:CreateDropdown({
    Name = "اختر لاعب من السيرفر",
    PlayerList = true, -- خاصية سحب قائمة اللاعبين المدمجة في المكتبة
    Callback = function(player)
        Library:Notify("Player Selected", "اخترت اللاعب: " .. tostring(player), 3)
    end
})

-- ================== قسم الإعدادات (Settings) ==================
local ThemeBox = SettingsTab:CreateGroupbox("تخصيص الواجهة", "Left")

ThemeBox:CreateSection({Name = "الألوان والتيمات"})

-- اختيار ثيم جاهز
ThemeBox:CreateDropdown({
    Name = "اختر ثيم (Theme)",
    Options = {"Indigo", "Crimson", "Emerald", "Amethyst", "Sunset"},
    Default = "Indigo",
    Callback = function(themeName)
        if PredefinedThemes[themeName] then
            Library:UpdateTheme(PredefinedThemes[themeName])
            Library:Notify("Theme", "تم تغيير الثيم إلى: " .. themeName, 2)
        end
    end
})

-- لون مخصص
ThemeBox:CreateColorpicker({
    Name = "لون مخصص للواجهة",
    Default = PredefinedThemes.Indigo,
    Callback = function(color) 
        Library:UpdateTheme(color) 
    end
})

ThemeBox:CreateSection({Name = "الاختصارات"})

-- تغيير زر إخفاء وإظهار المنيو
ThemeBox:CreateKeybind({
    Name = "زر فتح/إغلاق المنيو",
    Default = Enum.KeyCode.RightControl,
    Callback = function(key) 
        Library.ToggleKey = key 
        Library:Notify("Keybind", "تم تعيين زر إخفاء المنيو إلى: " .. key.Name, 2)
    end
})

-- إشعار بدء التشغيل
Library:Notify("Akiru UI", "تم تحميل الواجهة بنجاح! اضغط Right Control للإخفاء.", 5)

return Library
