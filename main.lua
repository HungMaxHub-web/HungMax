--[[
    HungDepZai - Piano Auto Player v3.2
    - "Noi Nay Co Anh": 304 nốt thật từ MIDI, phát đúng nhịp
    - Giữ nguyên khung chọn bài hát + auto play
    - Logo vuông nhỏ hình phím đàn, bấm để mở/đóng menu, kéo thả tự do
    - Giao diện kiểu script hub: thanh tiêu đề, sidebar tab, toggle, slider
    - Phát nhạc bằng VirtualInputManager (mô phỏng phím A S D F G H J K L)
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local VIM = game:GetService("VirtualInputManager")
local Workspace = game:GetService("Workspace")

local GUI_NAME = "HungDepZaiPiano"

----------------------------------------------------------------------
-- Parent & dọn bản cũ
----------------------------------------------------------------------
local function GetParent()
    local ok, res = pcall(function()
        return (gethui and gethui()) or game:GetService("CoreGui")
    end)
    if ok and res then
        return res
    end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

pcall(function()
    local old = GetParent():FindFirstChild(GUI_NAME)
    if old then old:Destroy() end
end)

----------------------------------------------------------------------
-- Trạng thái chung
----------------------------------------------------------------------
local State = {
    Playing = false,
    PlayId = 0,
    Speed = 1,
    Loop = false,
    Fold = true,
    Song = nil,
    Game = "Magic Piano",
    LogoLocked = false,
}

local Connections = {}
local function Connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(Connections, c)
    return c
end

----------------------------------------------------------------------
-- Danh sách bài hát. Mỗi bài: {"Tên", {{pitch, bắt đầu(ms), độ dài(ms)}, ...}}
-- pitch = số nốt MIDI (60 = C4). Dữ liệu trích từ file MIDI "NƠI NÀY CÓ ANH EASY"
----------------------------------------------------------------------
local Songs = {
    {"Noi Nay Co Anh", {
        {64,652,308}, {65,978,154}, {67,1141,773}, {64,1957,308}, {65,2283,154}, {67,2446,773},
        {64,3261,308}, {65,3587,154}, {67,3750,463}, {67,4239,308}, {64,4565,308}, {69,4891,154},
        {67,5054,463}, {67,5543,308}, {64,5870,154}, {62,6033,154}, {60,6196,308}, {62,6522,463},
        {57,7011,154}, {64,7174,154}, {62,7337,154}, {60,7500,308}, {62,7826,308}, {60,8152,154},
        {62,8315,308}, {67,8641,463}, {64,9130,463}, {62,9620,463}, {64,10109,463}, {67,10598,463},
        {64,11087,308}, {65,11413,154}, {67,11576,154}, {64,12391,308}, {65,12717,154}, {67,12880,773},
        {64,13696,308}, {65,14022,154}, {67,14185,463}, {67,14674,308}, {64,15000,308}, {69,15326,154},
        {67,15489,463}, {67,15978,308}, {64,16304,154}, {62,16467,154}, {60,16630,308}, {62,16957,463},
        {57,17446,154}, {64,17609,154}, {62,17772,154}, {60,17935,308}, {62,18261,308}, {64,18587,308},
        {62,18913,308}, {60,19239,308}, {65,19565,308}, {60,19891,308}, {65,20217,308}, {67,20543,308},
        {64,20870,618}, {69,21522,463}, {67,22011,154}, {69,22174,308}, {72,22500,308}, {74,22826,308},
        {76,23152,308}, {76,23478,308}, {74,23804,308}, {74,24130,308}, {71,24457,308}, {71,24783,308},
        {72,25109,308}, {72,25435,1238}, {69,26739,463}, {67,27228,154}, {69,27391,308}, {72,27717,308},
        {74,28043,308}, {76,28370,308}, {76,28696,308}, {74,29022,308}, {74,29348,308}, {71,29674,308},
        {71,30000,308}, {72,30326,308}, {72,30652,1238}, {72,31957,308}, {71,32283,308}, {69,32609,1238},
        {74,33913,928}, {71,34891,308}, {71,35217,308}, {72,35543,308}, {74,35870,308}, {67,36196,928},
        {72,37174,308}, {71,37500,308}, {69,37826,308}, {76,38152,154}, {76,38315,773}, {69,39130,308},
        {74,39457,154}, {74,39620,463}, {72,40109,308}, {72,40435,1238}, {64,41739,618}, {69,42391,463},
        {67,42880,154}, {69,43043,308}, {72,43370,308}, {74,43696,308}, {76,44022,308}, {76,44348,308},
        {74,44674,308}, {74,45000,308}, {71,45326,308}, {71,45652,308}, {72,45978,308}, {72,46304,1238},
        {69,47609,463}, {67,48098,154}, {69,48261,308}, {72,48587,308}, {74,48913,308}, {76,49239,308},
        {76,49565,308}, {74,49891,308}, {74,50217,308}, {71,50543,308}, {71,50870,308}, {72,51196,308},
        {72,51522,1238}, {72,52826,308}, {71,53152,308}, {69,53478,1238}, {74,54783,928}, {71,55761,308},
        {71,56087,308}, {72,56413,308}, {74,56739,308}, {67,57065,928}, {72,58043,308}, {71,58370,308},
        {69,58696,308}, {76,59022,154}, {76,59185,773}, {69,60000,308}, {74,60326,154}, {74,60489,463},
        {72,60978,308}, {72,61304,1238}, {76,63261,308}, {77,63587,154}, {79,63750,773}, {76,64565,308},
        {77,64891,154}, {79,65054,773}, {76,65870,308}, {77,66196,154}, {79,66359,463}, {79,66848,154},
        {76,67011,308}, {81,67337,308}, {79,67663,463}, {79,68152,308}, {76,68478,154}, {74,68641,154},
        {72,68804,308}, {74,69130,463}, {69,69620,154}, {76,69783,154}, {74,69946,154}, {72,70109,308},
        {74,70435,308}, {72,70761,308}, {74,71087,154}, {76,71250,162}, {79,71413,308}, {76,71739,1238},
        {76,73696,308}, {77,74022,154}, {79,74185,773}, {76,75000,308}, {77,75326,154}, {79,75489,773},
        {76,76304,308}, {77,76630,154}, {79,76793,463}, {79,77283,154}, {76,77446,308}, {81,77772,308},
        {79,78098,463}, {79,78587,308}, {76,78913,154}, {74,79076,154}, {72,79239,308}, {74,79565,463},
        {69,80054,154}, {76,80217,154}, {74,80380,154}, {72,80543,308}, {74,80870,308}, {74,81196,154},
        {74,81359,154}, {76,81522,154}, {74,81685,154}, {72,81848,308}, {72,82174,1238}, {72,83804,308},
        {74,84130,308}, {76,84457,308}, {69,84783,1238}, {74,86087,928}, {74,87065,308}, {74,87391,308},
        {76,87717,308}, {79,88043,308}, {76,88370,618}, {72,89022,308}, {74,89348,308}, {76,89674,308},
        {69,90000,1238}, {74,91304,928}, {71,92283,308}, {71,92609,308}, {72,92935,308}, {72,93261,618},
        {72,94239,308}, {74,94565,308}, {76,94891,308}, {69,95217,1238}, {74,96522,928}, {74,97500,308},
        {74,97826,308}, {76,98152,308}, {79,98478,308}, {76,98804,618}, {72,99457,308}, {74,99783,308},
        {76,100109,308}, {69,100435,1238}, {74,101739,928}, {71,102717,308}, {71,103043,308}, {72,103370,308},
        {72,103696,618}, {64,105000,308}, {65,105326,154}, {67,105489,773}, {64,106304,308}, {65,106630,154},
        {67,106793,773}, {64,107609,308}, {65,107935,154}, {67,108098,463}, {67,108587,308}, {64,108913,308},
        {69,109239,154}, {67,109402,463}, {67,109891,308}, {64,110217,154}, {62,110380,154}, {60,110543,308},
        {62,110870,463}, {57,111359,154}, {64,111522,154}, {62,111685,154}, {60,111848,308}, {62,112174,308},
        {60,112500,154}, {62,112663,308}, {67,112989,463}, {64,113478,463}, {62,113967,463}, {64,114457,463},
        {67,114946,463}, {64,115435,308}, {65,115761,154}, {67,115924,154}, {64,116739,308}, {65,117065,154},
        {67,117228,773}, {64,118043,308}, {65,118370,154}, {67,118533,463}, {67,119022,308}, {64,119348,308},
        {69,119674,154}, {67,119837,463}, {67,120326,308}, {64,120652,154}, {62,120815,154}, {60,120978,308},
        {62,121304,463}, {57,121793,154}, {64,121957,154}, {62,122120,154}, {60,122283,308}, {62,122609,308},
        {64,122935,308}, {62,123261,308}, {60,123587,308}, {60,123913,1238},
    }},
}

local SongLookup = {}
for _, s in ipairs(Songs) do
    SongLookup[s[1]] = s[2]
end

-- Bàn phím: A-Z và 0-9 (mở rộng để bạn tự ánh xạ nốt sang phím khác)
local KeyMap = {}
for c = string.byte("A"), string.byte("Z") do
    local ch = string.char(c)
    KeyMap[ch] = Enum.KeyCode[ch]
end

-- Ánh xạ nốt MIDI -> phím. Mặc định: thang C major trên 9 phím A S D F G H J K L
-- (C4 D4 E4 F4 G4 A4 B4 C5 D5). Nếu game có thêm phím cho quãng cao/thấp,
-- thêm dòng, ví dụ: [76] = "Q", [77] = "W", [79] = "E", [81] = "R", [57] = "Z"
local PitchToKey = {
    [60] = "A", [62] = "S", [64] = "D", [65] = "F", [67] = "G",
    [69] = "H", [71] = "J", [72] = "K", [74] = "L",
}

local LOW_PITCH, HIGH_PITCH = 60, 74

local function KeyForPitch(pitch)
    local name = PitchToKey[pitch]
    if not name and State.Fold then
        -- Gập quãng tám để nốt nằm trong khoảng 9 phím (làm lệch giai điệu một chút)
        while pitch > HIGH_PITCH do pitch = pitch - 12 end
        while pitch < LOW_PITCH do pitch = pitch + 12 end
        name = PitchToKey[pitch]
    end
    return name and KeyMap[name] or nil
end

----------------------------------------------------------------------
-- Theme & helper tạo UI
----------------------------------------------------------------------
local Theme = {
    Bg      = Color3.fromRGB(13, 15, 26),
    Panel   = Color3.fromRGB(18, 21, 34),
    Row     = Color3.fromRGB(24, 27, 43),
    Off     = Color3.fromRGB(45, 49, 72),
    Accent  = Color3.fromRGB(0, 200, 255),
    Accent2 = Color3.fromRGB(150, 90, 255),
    Text    = Color3.fromRGB(235, 240, 255),
    Sub     = Color3.fromRGB(140, 150, 180),
    Good    = Color3.fromRGB(0, 255, 180),
    Bad     = Color3.fromRGB(255, 90, 110),
    Warn    = Color3.fromRGB(255, 200, 80),
}

local function Create(class, props, children)
    local inst = Instance.new(class)
    local parent = props.Parent
    for k, v in pairs(props) do
        if k ~= "Parent" then
            inst[k] = v
        end
    end
    for _, child in ipairs(children or {}) do
        child.Parent = inst
    end
    inst.Parent = parent
    return inst
end

local function Corner(r)
    return Create("UICorner", {CornerRadius = UDim.new(0, r)})
end

local function Stroke(color, thickness, transparency)
    return Create("UIStroke", {
        Color = color,
        Thickness = thickness,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

local function AccentGradient(rotation)
    return Create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Theme.Accent),
            ColorSequenceKeypoint.new(0.5, Theme.Accent2),
            ColorSequenceKeypoint.new(1, Theme.Accent),
        }),
        Rotation = rotation or 0,
    })
end

local Gui = Create("ScreenGui", {
    Name = GUI_NAME,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    Parent = GetParent(),
})

local function Viewport()
    local v = Gui.AbsoluteSize
    if v.X <= 0 or v.Y <= 0 then
        local cam = Workspace.CurrentCamera
        v = cam and cam.ViewportSize or Vector2.new(800, 450)
    end
    return v
end

----------------------------------------------------------------------
-- Kéo thả dùng chung (chuột + cảm ứng)
-- opts.canDrag(): trả về false để khoá kéo
-- opts.onEnd(moved): gọi khi thả tay; moved=false nghĩa là chỉ bấm
----------------------------------------------------------------------
local function MakeDraggable(handle, target, opts)
    opts = opts or {}
    local dragging, moved = false, false
    local startPoint, startPos

    Connect(handle.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            startPoint = input.Position
            startPos = target.Position
            local conn
            conn = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    conn:Disconnect()
                    dragging = false
                    if opts.onEnd then opts.onEnd(moved) end
                end
            end)
        end
    end)

    Connect(UIS.InputChanged, function(input)
        if not dragging then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        local delta = input.Position - startPoint
        if not moved and delta.Magnitude < 8 then return end
        if opts.canDrag and not opts.canDrag() then return end
        moved = true
        local vp = Viewport()
        local size = target.AbsoluteSize
        target.Position = UDim2.fromOffset(
            math.clamp(startPos.X.Offset + delta.X, 0, math.max(0, vp.X - size.X)),
            math.clamp(startPos.Y.Offset + delta.Y, 0, math.max(0, vp.Y - size.Y))
        )
    end)
end

----------------------------------------------------------------------
-- Cửa sổ chính
----------------------------------------------------------------------
local vp0 = Viewport()
local W = math.min(480, vp0.X - 20)
local H = math.min(310, vp0.Y - 20)

local function DefaultMenuPos()
    local v = Viewport()
    return UDim2.fromOffset(math.max(0, (v.X - W) // 2), math.max(0, (v.Y - H) // 2))
end

local function DefaultLogoPos()
    local v = Viewport()
    return UDim2.fromOffset(14, math.floor(v.Y * 0.4))
end

local MenuPos = DefaultMenuPos()

local Main = Create("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(W, H),
    Position = MenuPos,
    BackgroundColor3 = Theme.Bg,
    ClipsDescendants = true,
    Visible = false,
    Parent = Gui,
}, {Corner(14)})

do
    local s = Stroke(Theme.Accent, 2)
    s.Parent = Main
    AccentGradient(45).Parent = s
end

-- Thanh tiêu đề
local TopBar = Create("Frame", {
    Size = UDim2.new(1, 0, 0, 38),
    BackgroundTransparency = 1,
    Parent = Main,
})

local Title = Create("TextLabel", {
    Size = UDim2.new(1, -100, 1, 0),
    Position = UDim2.fromOffset(14, 0),
    BackgroundTransparency = 1,
    Text = "HUNGDEPZAI  PIANO",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 15,
    Font = Enum.Font.GothamBlack,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = TopBar,
})
AccentGradient(0).Parent = Title

Create("TextLabel", {
    Size = UDim2.fromOffset(40, 14),
    Position = UDim2.new(0, 168, 0.5, -7),
    BackgroundTransparency = 1,
    Text = "v3.2",
    TextColor3 = Theme.Sub,
    TextSize = 10,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = TopBar,
})

Create("Frame", {
    Size = UDim2.new(1, -20, 0, 1),
    Position = UDim2.fromOffset(10, 38),
    BackgroundColor3 = Theme.Accent,
    BackgroundTransparency = 0.6,
    BorderSizePixel = 0,
    Parent = Main,
})

local function WindowButton(text, xOffset, color, callback)
    local b = Create("TextButton", {
        Size = UDim2.fromOffset(28, 22),
        Position = UDim2.new(1, xOffset, 0, 8),
        BackgroundColor3 = color,
        Text = text,
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        Parent = TopBar,
    }, {Corner(6)})
    Connect(b.MouseButton1Click, callback)
    return b
end

-- Sidebar
local Sidebar = Create("Frame", {
    Size = UDim2.new(0, 104, 1, -54),
    Position = UDim2.fromOffset(8, 46),
    BackgroundColor3 = Theme.Panel,
    Parent = Main,
}, {Corner(10)})

local TabHolder = Create("Frame", {
    Size = UDim2.new(1, 0, 1, -24),
    BackgroundTransparency = 1,
    Parent = Sidebar,
}, {
    Create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}),
    Create("UIPadding", {
        PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
    }),
})

Create("TextLabel", {
    AnchorPoint = Vector2.new(0, 1),
    Size = UDim2.new(1, 0, 0, 14),
    Position = UDim2.new(0, 0, 1, -6),
    BackgroundTransparency = 1,
    Text = "by HungDepZai",
    TextColor3 = Theme.Sub,
    TextSize = 9,
    Font = Enum.Font.GothamBold,
    Parent = Sidebar,
})

local Content = Create("Frame", {
    Size = UDim2.new(1, -126, 1, -54),
    Position = UDim2.fromOffset(118, 46),
    BackgroundTransparency = 1,
    Parent = Main,
})

----------------------------------------------------------------------
-- Tab & page
----------------------------------------------------------------------
local Pages, Tabs = {}, {}
local order = 0
local function NextOrder()
    order = order + 1
    return order
end

local function SwitchTab(name)
    for n, page in pairs(Pages) do
        page.Visible = (n == name)
    end
    for n, tab in pairs(Tabs) do
        local active = (n == name)
        tab.Button.BackgroundTransparency = active and 0.75 or 1
        tab.Button.TextColor3 = active and Theme.Text or Theme.Sub
        tab.Bar.Visible = active
    end
end

local function AddTab(name)
    local btn = Create("TextButton", {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = Theme.Sub,
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
        LayoutOrder = NextOrder(),
        Parent = TabHolder,
    }, {
        Corner(8),
        Create("UIPadding", {PaddingLeft = UDim.new(0, 14)}),
    })
    local bar = Create("Frame", {
        Size = UDim2.new(0, 3, 0.6, 0),
        Position = UDim2.new(0, -10, 0.2, 0),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Visible = false,
        Parent = btn,
    }, {Corner(2)})

    local page = Create("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Accent,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Visible = false,
        Parent = Content,
    }, {
        Create("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}),
        Create("UIPadding", {PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 2)}),
    })

    Pages[name] = page
    Tabs[name] = {Button = btn, Bar = bar}
    Connect(btn.MouseButton1Click, function() SwitchTab(name) end)
    return page
end

----------------------------------------------------------------------
-- Thành phần UI: Section, Row, Toggle, Slider, Button
----------------------------------------------------------------------
local function Section(page, text)
    return Create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        Text = string.upper(text),
        TextColor3 = Theme.Sub,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = NextOrder(),
        Parent = page,
    })
end

local function Row(page, height)
    return Create("Frame", {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundColor3 = Theme.Row,
        LayoutOrder = NextOrder(),
        Parent = page,
    }, {Corner(8)})
end

local function Info(page, text)
    return Create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Theme.Sub,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        LayoutOrder = NextOrder(),
        Parent = page,
    })
end

local function ActionButton(page, text, callback, color)
    local b = Create("TextButton", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = color or Theme.Row,
        Text = text,
        TextColor3 = Theme.Text,
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = true,
        LayoutOrder = NextOrder(),
        Parent = page,
    }, {Corner(8), Stroke(Theme.Accent, 1, 0.6)})
    Connect(b.MouseButton1Click, callback)
    return b
end

local function Toggle(page, text, default, callback)
    local row = Row(page, 36)
    Create("TextLabel", {
        Size = UDim2.new(1, -66, 1, 0),
        Position = UDim2.fromOffset(12, 0),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Theme.Text,
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = row,
    })
    local sw = Create("TextButton", {
        Size = UDim2.fromOffset(38, 20),
        Position = UDim2.new(1, -50, 0.5, -10),
        BackgroundColor3 = Theme.Off,
        Text = "",
        AutoButtonColor = false,
        Parent = row,
    }, {Corner(10)})
    local knob = Create("Frame", {
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.new(0, 2, 0.5, -8),
        BackgroundColor3 = Color3.new(1, 1, 1),
        Parent = sw,
    }, {Corner(8)})

    local value = default and true or false
    local function apply(v, silent)
        value = v
        TweenService:Create(sw, TweenInfo.new(0.15), {
            BackgroundColor3 = v and Theme.Accent or Theme.Off,
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.15), {
            Position = v and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8),
        }):Play()
        if not silent then callback(v) end
    end
    apply(value, true)
    Connect(sw.MouseButton1Click, function() apply(not value) end)
end

local function Slider(page, text, min, max, step, default, fmt, onChange)
    local row = Row(page, 50)
    Create("TextLabel", {
        Size = UDim2.new(0.6, 0, 0, 20),
        Position = UDim2.fromOffset(12, 6),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Theme.Text,
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = row,
    })
    local valueLabel = Create("TextLabel", {
        Size = UDim2.new(0.4, -12, 0, 20),
        Position = UDim2.new(0.6, 0, 0, 6),
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = Theme.Accent,
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = row,
    })
    local track = Create("Frame", {
        Size = UDim2.new(1, -24, 0, 6),
        Position = UDim2.fromOffset(12, 34),
        BackgroundColor3 = Theme.Off,
        Parent = row,
    }, {Corner(3)})
    local fill = Create("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Parent = track,
    }, {Corner(3)})
    local knob = Create("Frame", {
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = Color3.new(1, 1, 1),
        Parent = track,
    }, {Corner(7)})
    local hit = Create("TextButton", {
        Size = UDim2.new(1, -12, 0, 26),
        Position = UDim2.fromOffset(6, 24),
        BackgroundTransparency = 1,
        Text = "",
        Parent = row,
    })

    local function apply(v)
        v = math.clamp(v, min, max)
        local pct = (v - min) / (max - min)
        fill.Size = UDim2.new(pct, 0, 1, 0)
        knob.Position = UDim2.new(pct, -7, 0.5, -7)
        valueLabel.Text = string.format(fmt, v)
        onChange(v)
    end
    local function fromX(x)
        local width = math.max(1, track.AbsoluteSize.X)
        local pct = math.clamp((x - track.AbsolutePosition.X) / width, 0, 1)
        apply(min + math.floor(pct * (max - min) / step + 0.5) * step)
    end

    local sliding = false
    Connect(hit.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            page.ScrollingEnabled = false
            fromX(input.Position.X)
            local conn
            conn = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    conn:Disconnect()
                    sliding = false
                    page.ScrollingEnabled = true
                end
            end)
        end
    end)
    Connect(UIS.InputChanged, function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            fromX(input.Position.X)
        end
    end)
    apply(default)
end

----------------------------------------------------------------------
-- Trang: PLAYER
----------------------------------------------------------------------
local PlayerPage = AddTab("Player")
local SongsPage = AddTab("Songs")
local SettingsPage = AddTab("Settings")

Section(PlayerPage, "Now playing")

local Card = Row(PlayerPage, 76)
local SongLabel = Create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 20),
    Position = UDim2.fromOffset(12, 8),
    BackgroundTransparency = 1,
    Text = "Song: (none)",
    TextColor3 = Theme.Text,
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    Parent = Card,
})
local StatusLabel = Create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 18),
    Position = UDim2.fromOffset(12, 30),
    BackgroundTransparency = 1,
    Text = "Status: Ready",
    TextColor3 = Theme.Good,
    TextSize = 12,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = Card,
})
local ProgressTrack = Create("Frame", {
    Size = UDim2.new(1, -24, 0, 6),
    Position = UDim2.fromOffset(12, 58),
    BackgroundColor3 = Theme.Off,
    Parent = Card,
}, {Corner(3)})
local ProgressFill = Create("Frame", {
    Size = UDim2.new(0, 0, 1, 0),
    BackgroundColor3 = Theme.Accent,
    BorderSizePixel = 0,
    Parent = ProgressTrack,
}, {Corner(3), AccentGradient(0)})

local function SetStatus(text, color)
    StatusLabel.Text = "Status: " .. text
    StatusLabel.TextColor3 = color or Theme.Good
end

local function SetProgress(p)
    ProgressFill.Size = UDim2.new(math.clamp(p, 0, 1), 0, 1, 0)
end

-- Logic phát nhạc (đúng nhịp theo thời gian trong MIDI)
local Held = {} -- [KeyCode] = token, để nhả phím đúng lúc và nhả hết khi dừng
local HeldToken = 0

local function SendKey(down, key)
    return pcall(function()
        VIM:SendKeyEvent(down, key, false, game)
    end)
end

local function ReleaseAll()
    for key in pairs(Held) do
        SendKey(false, key)
    end
    Held = {}
end

local function StopPlayback(reason)
    State.Playing = false
    State.PlayId = State.PlayId + 1 -- huỷ luồng đang chạy
    ReleaseAll()
    SetProgress(0)
    SetStatus(reason or "Stopped", Theme.Warn)
end

local function StartPlayback()
    if State.Playing then return end
    if not State.Song then
        SetStatus("Choose a song first!", Theme.Warn)
        return
    end
    local events = SongLookup[State.Song]
    if not events or #events == 0 then return end

    State.Playing = true
    State.PlayId = State.PlayId + 1
    local myId = State.PlayId
    SetStatus("Playing...", Theme.Good)

    local last = events[#events]
    local endMs = last[2] + last[3]

    task.spawn(function()
        local failed = false
        repeat
            local speed = State.Speed
            local t0 = os.clock()
            for i, ev in ipairs(events) do
                if State.PlayId ~= myId then return end

                local pitch, startMs, durMs = ev[1], ev[2], ev[3]
                local wait = startMs / 1000 / speed - (os.clock() - t0)
                if wait > 0 then task.wait(wait) end
                if State.PlayId ~= myId then return end

                local key = KeyForPitch(pitch)
                if key then
                    -- Nếu phím này còn đang giữ thì nhả trước khi nhấn lại
                    if Held[key] then
                        SendKey(false, key)
                        Held[key] = nil
                    end
                    if not SendKey(true, key) then
                        failed = true
                        break
                    end
                    HeldToken = HeldToken + 1
                    local token = HeldToken
                    Held[key] = token

                    local nextStart = events[i + 1] and events[i + 1][2] or (startMs + durMs)
                    local holdMs = math.max(30, math.min(durMs, nextStart - startMs - 20))
                    task.delay(holdMs / 1000 / speed, function()
                        if Held[key] == token then
                            Held[key] = nil
                            SendKey(false, key)
                        end
                    end)
                end

                SetProgress(startMs / endMs)
            end

            if not failed and State.PlayId == myId then
                local rest = endMs / 1000 / speed - (os.clock() - t0)
                if rest > 0 then task.wait(rest) end
            end
        until failed or State.PlayId ~= myId or not State.Loop

        if State.PlayId == myId then
            State.Playing = false
            ReleaseAll()
            SetProgress(0)
            if failed then
                SetStatus("Input not supported by executor", Theme.Bad)
            else
                SetStatus("Finished / Ready", Theme.Good)
            end
        end
    end)
end

-- Hàng nút PLAY / STOP
do
    local row = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        LayoutOrder = NextOrder(),
        Parent = PlayerPage,
    })
    local playBtn = Create("TextButton", {
        Size = UDim2.new(0.5, -3, 1, 0),
        BackgroundColor3 = Color3.fromRGB(0, 140, 190),
        Text = "PLAY",
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 13,
        Font = Enum.Font.GothamBlack,
        Parent = row,
    }, {Corner(8)})
    local stopBtn = Create("TextButton", {
        Size = UDim2.new(0.5, -3, 1, 0),
        Position = UDim2.new(0.5, 3, 0, 0),
        BackgroundColor3 = Color3.fromRGB(190, 55, 75),
        Text = "STOP",
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 13,
        Font = Enum.Font.GothamBlack,
        Parent = row,
    }, {Corner(8)})
    Connect(playBtn.MouseButton1Click, StartPlayback)
    Connect(stopBtn.MouseButton1Click, function() StopPlayback("Stopped") end)
end

Section(PlayerPage, "Controls")
Slider(PlayerPage, "Playback speed", 0.25, 3, 0.25, 1, "%.2fx", function(v)
    State.Speed = v
end)
Toggle(PlayerPage, "Loop song", false, function(v)
    State.Loop = v
end)
Toggle(PlayerPage, "Fold out-of-range notes", true, function(v)
    State.Fold = v
end)

----------------------------------------------------------------------
-- Trang: SONGS
----------------------------------------------------------------------
Section(SongsPage, "Song list")

local SearchRow = Row(SongsPage, 34)
local SearchBox = Create("TextBox", {
    Size = UDim2.new(1, -20, 1, 0),
    Position = UDim2.fromOffset(10, 0),
    BackgroundTransparency = 1,
    Text = "",
    PlaceholderText = "Search song...",
    PlaceholderColor3 = Theme.Sub,
    TextColor3 = Theme.Text,
    TextSize = 13,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
    ClearTextOnFocus = false,
    Parent = SearchRow,
})

local SongButtons = {}

local function SelectSong(name)
    if State.Playing then StopPlayback("Stopped") end
    State.Song = name
    SongLabel.Text = "Song: " .. name
    SetProgress(0)
    SetStatus("Selected - press PLAY", Theme.Good)
    for n, btn in pairs(SongButtons) do
        local selected = (n == name)
        btn.BackgroundColor3 = selected and Color3.fromRGB(0, 110, 150) or Theme.Row
        btn.TextColor3 = selected and Color3.new(1, 1, 1) or Theme.Text
    end
end

for _, s in ipairs(Songs) do
    local name = s[1]
    local btn = Create("TextButton", {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = Theme.Row,
        Text = name,
        TextColor3 = Theme.Text,
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = NextOrder(),
        Parent = SongsPage,
    }, {
        Corner(8),
        Create("UIPadding", {PaddingLeft = UDim.new(0, 12)}),
    })
    SongButtons[name] = btn
    Connect(btn.MouseButton1Click, function() SelectSong(name) end)
end

Connect(SearchBox:GetPropertyChangedSignal("Text"), function()
    local query = string.lower(SearchBox.Text)
    for name, btn in pairs(SongButtons) do
        btn.Visible = (query == "") or (string.find(string.lower(name), query, 1, true) ~= nil)
    end
end)

----------------------------------------------------------------------
-- Logo vuông nhỏ (tạo sau Main để luôn nằm trên cùng)
----------------------------------------------------------------------
local Logo = Create("TextButton", {
    Name = "Logo",
    Size = UDim2.fromOffset(46, 46),
    Position = DefaultLogoPos(),
    BackgroundColor3 = Color3.fromRGB(12, 14, 24),
    Text = "",
    AutoButtonColor = false,
    Parent = Gui,
}, {Corner(12)})

local LogoStroke = Stroke(Theme.Accent, 2)
LogoStroke.Parent = Logo
local LogoGradient = AccentGradient(0)
LogoGradient.Parent = LogoStroke

-- Icon phím đàn: 4 phím trắng + 3 phím đen
local Keys = Create("Frame", {
    Size = UDim2.fromOffset(32, 22),
    Position = UDim2.fromOffset(7, 6),
    BackgroundTransparency = 1,
    Parent = Logo,
})
for i = 0, 3 do
    Create("Frame", {
        Size = UDim2.new(0.25, -2, 1, 0),
        Position = UDim2.new(0.25 * i, 1, 0, 0),
        BackgroundColor3 = Color3.fromRGB(240, 245, 255),
        BorderSizePixel = 0,
        Parent = Keys,
    }, {Corner(2)})
end
for i = 1, 3 do
    Create("Frame", {
        Size = UDim2.new(0.16, 0, 0.6, 0),
        Position = UDim2.new(0.25 * i - 0.08, 0, 0, 0),
        BackgroundColor3 = Color3.fromRGB(15, 17, 30),
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = Keys,
    }, {Corner(2)})
end
Create("TextLabel", {
    Size = UDim2.new(1, 0, 0, 12),
    Position = UDim2.fromOffset(0, 31),
    BackgroundTransparency = 1,
    Text = "HDZ",
    TextColor3 = Theme.Accent,
    TextSize = 9,
    Font = Enum.Font.GothamBlack,
    Parent = Logo,
})

-- Viền logo xoay màu (xoay nhanh hơn khi đang phát nhạc)
Connect(RunService.RenderStepped, function(dt)
    LogoGradient.Rotation = (LogoGradient.Rotation + dt * (State.Playing and 260 or 90)) % 360
end)

----------------------------------------------------------------------
-- Mở / đóng menu (hiệu ứng bung ra từ logo)
----------------------------------------------------------------------
local MenuOpen = false

local function OpenMenu()
    if MenuOpen then return end
    MenuOpen = true
    Main.Position = Logo.Position
    Main.Size = UDim2.fromOffset(0, 0)
    Main.Visible = true
    TweenService:Create(Main, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.fromOffset(W, H),
        Position = MenuPos,
    }):Play()
end

local function CloseMenu()
    if not MenuOpen then return end
    MenuOpen = false
    local tween = TweenService:Create(Main, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        Size = UDim2.fromOffset(0, 0),
        Position = Logo.Position,
    })
    tween.Completed:Connect(function()
        if not MenuOpen then Main.Visible = false end
    end)
    tween:Play()
end

local function ToggleMenu()
    if MenuOpen then CloseMenu() else OpenMenu() end
end

local function DestroyAll()
    State.Playing = false
    State.PlayId = State.PlayId + 1
    ReleaseAll()
    for _, c in ipairs(Connections) do
        pcall(function() c:Disconnect() end)
    end
    Gui:Destroy()
end

WindowButton("-", -68, Theme.Off, CloseMenu)
WindowButton("X", -36, Color3.fromRGB(190, 55, 75), DestroyAll)

-- Kéo menu bằng thanh tiêu đề (nhớ vị trí mới)
MakeDraggable(TopBar, Main, {
    onEnd = function(moved)
        if moved then MenuPos = Main.Position end
    end,
})

-- Kéo logo tuỳ ý; chỉ bấm (không kéo) thì mở/đóng menu
MakeDraggable(Logo, Logo, {
    canDrag = function() return not State.LogoLocked end,
    onEnd = function(moved)
        if not moved then ToggleMenu() end
    end,
})

----------------------------------------------------------------------
-- Trang: SETTINGS
----------------------------------------------------------------------
Section(SettingsPage, "Game")
do
    local games = {"Magic Piano", "Jujutsu Shenanigans"}
    local btn
    btn = ActionButton(SettingsPage, "Game mode: " .. State.Game, function()
        local idx = table.find(games, State.Game) or 1
        State.Game = games[idx % #games + 1]
        btn.Text = "Game mode: " .. State.Game
    end)
end

Section(SettingsPage, "Logo & menu")
Info(SettingsPage, "Kéo logo vuông để đặt ở bất kỳ đâu. Kéo thanh tiêu đề để di chuyển menu.")
Toggle(SettingsPage, "Lock logo position", false, function(v)
    State.LogoLocked = v
end)
ActionButton(SettingsPage, "Reset logo & menu position", function()
    Logo.Position = DefaultLogoPos()
    MenuPos = DefaultMenuPos()
    if MenuOpen then
        TweenService:Create(Main, TweenInfo.new(0.2), {Position = MenuPos}):Play()
    end
end)

Section(SettingsPage, "Menu")
ActionButton(SettingsPage, "Destroy GUI", DestroyAll, Color3.fromRGB(120, 40, 55))

----------------------------------------------------------------------
-- Khởi động
----------------------------------------------------------------------
SwitchTab("Player")
OpenMenu()
print("HungDepZai Piano v3.2 loaded!")
