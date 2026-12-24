--[[
	TheRichHUB  |  UI v1.6 (tab Info + Features + Misc + FPS HUD)
	Jenis     : LocalScript / executor
	Toggle    : tombol RightShift
]]

local __ok, __err = xpcall(function()
-- ============================================================
-- 1. SERVICES
-- ============================================================
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local env = (type(getgenv) == "function" and getgenv()) or _G
if type(env.__TheRichStop) == "function" then pcall(env.__TheRichStop) end

-- ============================================================
-- 2. CONFIG (ubah di sini)
-- ============================================================
local CONFIG = {
	Name = "TheRichHUB",
	Subtitle = "Premium Interface  •  v1.6",
	ProfileName = nil, -- nil = pakai DisplayName pemain
	ProfileSubtitle = "DARLING",
	ProfileBio = "No bio yet. Set it in CONFIG.ProfileBio", -- bio akun (Roblox tidak mengizinkan script membaca bio asli)
	ProfileFollowers = nil, -- opsional: isi angka manual (API followers tidak bisa dibaca dari client)
	ProfileFollowing = nil, -- opsional: isi angka manual
	ProfileImageId = "", -- isi "rbxassetid://ID" gambar karakter anime (milik/izin Anda)
	BackgroundImageId = "", -- opsional: gambar langit 2D di belakang UI
	ApplyEnvironment = true, -- buat Sky/Atmosphere/Clouds fallback bila belum ada
	GlassFactor = 0.4, -- kepekatan kaca: makin KECIL makin pekat (0.4 = cukup pekat, 1 = transparan seperti dulu)
	BackdropTransparency = 0.6, -- gelap latar belakang saat UI terbuka (makin kecil makin gelap)
	BlurSize = 6, -- ukuran BlurEffect saat UI terbuka
	ToggleKey = Enum.KeyCode.RightShift,
	Design = Vector2.new(960, 540), -- rasio 16:9
	Stats = {
		{ Icon = "", Label = "Bounty", Value = "30M" },
		{ Icon = "", Label = "Level", Value = "2800" },
		{ Icon = "", Label = "Time", Value = "2:54" },
		{ Icon = "", Label = "Health", Value = "67%" },
	},
	Nav = {
		{ Name = "INFO", Label = "Info", Sub = "Profile & server", Icon = "i" },
		{ Name = "FEATURES", Label = "Features", Sub = "Farm, combat & more", Icon = "F" },
		{ Name = "Misc", Label = "Misc", Sub = "Utilities", Icon = "M" },
	},
}

-- ============================================================
-- 3. THEME & STATE
-- ============================================================
local function safeFont(weightName, fallback)
	local ok, f = pcall(function()
		return Font.new("rbxasset://fonts/families/Inter.json", Enum.FontWeight[weightName], Enum.FontStyle.Normal)
	end)
	if ok and f then return f end
	return fallback
end

local THEME = {
	Font = safeFont("Medium", Enum.Font.Gotham),
	FontBold = safeFont("Bold", Enum.Font.GothamBold),
	Text = Color3.fromRGB(242, 246, 255),
	SubText = Color3.fromRGB(162, 176, 203),
	Dark = Color3.fromRGB(7, 12, 26),
	Mid = Color3.fromRGB(20, 34, 68),
	NavIdle = Color3.fromRGB(34, 50, 92),
	Off = Color3.fromRGB(78, 90, 116),
	Accents = {
		Biru = Color3.fromRGB(58, 150, 255),
		Cyan = Color3.fromRGB(40, 210, 235),
		Ungu = Color3.fromRGB(140, 110, 255),
		Mawar = Color3.fromRGB(255, 95, 150),
	},
}

local state = {
	Accent = THEME.Accents.Biru,
	Open = true,
	UserScale = 1,
	BlurEnabled = true,
	CurrentPage = "INFO",
}

local connections = {}
local function connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(connections, c)
	return c
end

-- ============================================================
-- 4. HELPER
-- ============================================================
local function create(class, props, children)
	local inst = Instance.new(class)
	local parent = props.Parent
	props.Parent = nil
	if type(props.TextSize) == "number" then
		props.TextSize = math.floor(props.TextSize * 1.1 + 0.5) -- semua tulisan sedikit lebih besar
	end
	for k, v in props do
		if k == "Font" and typeof(v) == "Font" then
			pcall(function() inst.FontFace = v end)
		else
			pcall(function() inst[k] = v end)
		end
	end
	for _, c in children or {} do
		c.Parent = inst
	end
	inst.Parent = parent
	return inst
end

local function tween(inst, time, props, style, dir)
	local tw = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local accentListeners = {}
local function onAccent(fn)
	table.insert(accentListeners, fn)
	fn(state.Accent)
end
local function setAccent(color)
	state.Accent = color
	for _, fn in accentListeners do
		fn(color)
	end
end

local function label(parent, text, size, props)
	local p = {
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size,
		Font = THEME.Font,
		TextColor3 = THEME.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = parent,
	}
	for k, v in props or {} do
		p[k] = v
	end
	return create("TextLabel", p)
end

-- Efek kaca: permukaan gelap, sudut bulat, border tipis, gradient halus
local function glass(frame, transparency, radius, strokeTransparency)
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.BackgroundTransparency = math.clamp((transparency or 0.5) * CONFIG.GlassFactor, 0, 1)
	create("UICorner", { CornerRadius = UDim.new(0, radius or 14), Parent = frame })
	create("UIStroke", {
		Color = Color3.new(1, 1, 1),
		Transparency = math.clamp((strokeTransparency or 0.82) + 0.06, 0.55, 0.95),
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = frame,
	})
	create("UIGradient", { Color = ColorSequence.new(THEME.Mid, THEME.Dark), Rotation = 90, Parent = frame })
	return frame
end

local function addPress(btn)
	local s = create("UIScale", { Scale = 1, Parent = btn })
	connect(btn.MouseButton1Down, function() tween(s, 0.1, { Scale = 0.96 }) end)
	connect(btn.MouseButton1Up, function() tween(s, 0.2, { Scale = 1 }, Enum.EasingStyle.Back) end)
	connect(btn.MouseLeave, function() tween(s, 0.2, { Scale = 1 }) end)
end


-- ============================================================
-- 5. ENVIRONMENT (langit, awan, blur)
-- ============================================================
local blur = create("BlurEffect", { Name = "TheRichHUB_Blur", Size = 0, Parent = Lighting })

local function setupEnvironment()
	if not CONFIG.ApplyEnvironment then return end
	task.wait(3) -- beri waktu BackgroundLoader (server) memasang asset
	if not Lighting:FindFirstChildOfClass("Sky") then
		create("Sky", { Name = "TheRichHUB_Sky", Parent = Lighting })
	end
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		create("Atmosphere", {
			Density = 0.3, Offset = 0.25,
			Color = Color3.fromRGB(190, 215, 255), Decay = Color3.fromRGB(120, 160, 230),
			Glare = 0.2, Haze = 1.2, Parent = Lighting,
		})
	end
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.4
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain and not terrain:FindFirstChildOfClass("Clouds") then
		create("Clouds", { Cover = 0.55, Density = 0.6, Color = Color3.new(1, 1, 1), Parent = terrain })
	end
end
task.spawn(setupEnvironment)

-- ============================================================
-- 6. ROOT GUI
-- ============================================================
local old = playerGui:FindFirstChild(CONFIG.Name)
if old then old:Destroy() end

local function pickParent()
	if type(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and typeof(h) == "Instance" then return h end
	end
	return playerGui
end

local gui = create("ScreenGui", {
	Name = CONFIG.Name, ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100,
})
if type(syn) == "table" and type(syn.protect_gui) == "function" then pcall(syn.protect_gui, gui) end
pcall(function() gui.Parent = pickParent() end)
if gui.Parent == nil then gui.Parent = playerGui end

-- Backdrop lembut (vignette biru) + gambar langit opsional
local backdrop = create("Frame", {
	Name = "Backdrop", Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = CONFIG.BackdropTransparency, BorderSizePixel = 0, Parent = gui,
}, {
	create("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(90, 160, 255), Color3.fromRGB(10, 25, 60)),
		Rotation = 90, Parent = nil,
	}),
})
backdrop:FindFirstChildOfClass("UIGradient").Parent = backdrop
if CONFIG.BackgroundImageId ~= "" then
	create("ImageLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = CONFIG.BackgroundImageId,
		ScaleType = Enum.ScaleType.Crop, ImageTransparency = 0.2, ZIndex = 0, Parent = backdrop,
	})
end

local IS_TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local restPos = UDim2.new(0.5, 0, 0.5, IS_TOUCH and 24 or 0)
local main = create("Frame", {
	Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = restPos,
	Size = UDim2.fromOffset(CONFIG.Design.X, CONFIG.Design.Y), BackgroundTransparency = 1, Parent = gui,
})
create("UICorner", { CornerRadius = UDim.new(0, 22), Parent = main })
-- Latar kaca dipisah dari CanvasGroup: UIGradient pada CanvasGroup akan ikut menggelapkan teks & isinya
local glassBG = create("Frame", { Name = "GlassBG", Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = main })
glass(glassBG, 0.45, 22, 0.75)
glassBG.ClipsDescendants = true
do -- lingkaran cahaya dekoratif
	local decA = create("Frame", {
		Size = UDim2.fromOffset(460, 460), Position = UDim2.new(1, -290, 0, -250), BackgroundColor3 = state.Accent,
		BackgroundTransparency = 0.84, BorderSizePixel = 0, Parent = glassBG,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	create("Frame", {
		Size = UDim2.fromOffset(400, 400), Position = UDim2.new(0, -200, 1, -180), BackgroundColor3 = Color3.fromRGB(150, 110, 255),
		BackgroundTransparency = 0.88, BorderSizePixel = 0, Parent = glassBG,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	create("Frame", {
		Size = UDim2.fromOffset(220, 220), Position = UDim2.new(0.5, 40, 1, -110), BackgroundColor3 = Color3.fromRGB(255, 100, 170),
		BackgroundTransparency = 0.93, BorderSizePixel = 0, Parent = glassBG,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	onAccent(function(c) decA.BackgroundColor3 = c end)
end
do -- garis cahaya aksen berputar di tepi jendela
	local glow = create("UIStroke", {
		Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = 0.15,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = glassBG,
	})
	local grad = create("UIGradient", { Parent = glow })
	onAccent(function(c)
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c),
			ColorSequenceKeypoint.new(0.35, Color3.fromRGB(150, 110, 255)),
			ColorSequenceKeypoint.new(0.65, Color3.fromRGB(255, 100, 170)),
			ColorSequenceKeypoint.new(1, c),
		})
	end)
	TweenService:Create(grad, TweenInfo.new(7, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 }):Play()
end
local mainScale = create("UIScale", { Parent = main })
create("UIAspectRatioConstraint", { AspectRatio = 16 / 9, Parent = main })

local function fitScale()
	local vp = gui.AbsoluteSize
	if vp.X < 50 or vp.Y < 50 then
		local cam = Workspace.CurrentCamera
		if cam then vp = cam.ViewportSize end
	end
	if vp.X < 50 or vp.Y < 50 then vp = Vector2.new(1280, 720) end
	local fit = math.min(vp.X * 0.92 / CONFIG.Design.X, vp.Y * (IS_TOUCH and 0.78 or 0.88) / CONFIG.Design.Y)
	return math.clamp(fit, 0.3, 1.35) * state.UserScale
end
local function updateScale()
	mainScale.Scale = fitScale()
end
connect(gui:GetPropertyChangedSignal("AbsoluteSize"), updateScale)
updateScale()

-- ============================================================
-- 7. HEADER
-- ============================================================
local failedTabs = {}
local function safeBuild(name, fn)
	local ok, err = pcall(fn)
	if not ok then
		table.insert(failedTabs, name)
		warn("[TheRichHUB] " .. name .. " failed to load: " .. tostring(err))
	end
end

local function buildHeader()
	local header = create("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Parent = main })
	create("Frame", {
		Size = UDim2.new(1, -32, 0, 1), Position = UDim2.new(0, 16, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.88, BorderSizePixel = 0, Parent = header,
	})

	-- garis aksen gradasi di bawah header
	local accentLine = create("Frame", {
		Size = UDim2.new(1, -32, 0, 2), Position = UDim2.new(0, 16, 1, -1),
		BackgroundColor3 = state.Accent, BorderSizePixel = 0, Parent = header,
	}, {
		create("UIGradient", {
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
		}),
	})
	onAccent(function(c) accentLine.BackgroundColor3 = c end)

	-- chip LIVE + jam
	local chip = create("Frame", {
		Size = UDim2.fromOffset(150, 28), Position = UDim2.new(1, -250, 0, 14),
		BackgroundColor3 = THEME.Dark, BackgroundTransparency = 0.2, Parent = header,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.8, Thickness = 1 }),
	})
	local dot = create("Frame", {
		Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(12, 10),
		BackgroundColor3 = Color3.fromRGB(80, 230, 130), BorderSizePixel = 0, Parent = chip,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local clock = label(chip, "LIVE", 12, {
		Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -34, 1, 0), Font = THEME.FontBold,
	})
	task.spawn(function()
		local on = true
		while gui.Parent do
			clock.Text = "LIVE  " .. os.date("%H:%M:%S")
			tween(dot, 0.5, { BackgroundTransparency = on and 0.65 or 0 })
			on = not on
			task.wait(1)
		end
	end)

	local logo = create("Frame", { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(20, 10), BackgroundColor3 = state.Accent, Parent = header }, {
		create("UICorner", { CornerRadius = UDim.new(0, 10) }),
		create("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150)), Rotation = 90, Transparency = NumberSequence.new(0.55, 0) }),
	})
	label(logo, "R", 22, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = THEME.FontBold })
	local logoGlow = create("UIStroke", { Color = state.Accent, Thickness = 2, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = logo })
	onAccent(function(c) logo.BackgroundColor3 = c; logoGlow.Color = c end)

	local titleLbl = label(header, CONFIG.Name, 21, { Position = UDim2.fromOffset(66, 4), Size = UDim2.fromOffset(300, 28), Font = THEME.FontBold })
	local titleGrad = create("UIGradient", { Parent = titleLbl })
	onAccent(function(c) titleGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), c:Lerp(Color3.new(1, 1, 1), 0.35)) end)
	label(header, CONFIG.Subtitle, 12, { Position = UDim2.fromOffset(66, 32), Size = UDim2.fromOffset(400, 18), TextColor3 = THEME.SubText })

	local function winButton(text, xOffset, hoverColor)
		local b = create("TextButton", {
			Text = text, TextSize = 20, Font = THEME.FontBold, TextColor3 = THEME.Text, AutoButtonColor = false,
			Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, xOffset, 0, 12),
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.7, Parent = header,
		}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		connect(b.MouseEnter, function() tween(b, 0.2, { BackgroundColor3 = hoverColor, BackgroundTransparency = 0.2 }) end)
		connect(b.MouseLeave, function() tween(b, 0.2, { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.7 }) end)
		addPress(b)
		return b
	end
	local minimizeBtn = winButton("−", -78, Color3.fromRGB(255, 190, 60))
	local closeBtn = winButton("×", -40, Color3.fromRGB(255, 80, 90))
	return header, minimizeBtn, closeBtn
end
local okHeader, header, minimizeBtn, closeBtn = pcall(buildHeader)
if not okHeader then
	warn("[TheRichHUB] Header failed to load: " .. tostring(header))
	header = create("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Parent = main })
	minimizeBtn = create("TextButton", { Text = "-", Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -78, 0, 12), Parent = header })
	closeBtn = create("TextButton", { Text = "x", Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -40, 0, 12), Parent = header })
end

-- Drag (mouse & touch)
do
	local dragging, startInput, startPos
	connect(header.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, startInput, startPos = true, input.Position, main.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					restPos = main.Position
				end
			end)
		end
	end)
	connect(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - startInput
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

-- ============================================================
-- 8. KOMPONEN UI (toggle, stepper, tombol aksi)
-- ============================================================
local function row(parent, height)
	local r = create("TextButton", {
		Text = "", AutoButtonColor = false, Size = UDim2.new(1, -10, 0, height or 62), Parent = parent,
	})
	glass(r, 0.55, 14, 0.85)
	local base = r.BackgroundTransparency
	local strip = create("Frame", {
		Size = UDim2.fromOffset(3, 28), Position = UDim2.new(0, 6, 0.5, -14), BackgroundColor3 = state.Accent,
		BackgroundTransparency = 0.3, BorderSizePixel = 0, Parent = r,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	onAccent(function(c) strip.BackgroundColor3 = c end)
	connect(r.MouseEnter, function() tween(r, 0.15, { BackgroundTransparency = math.max(0, base - 0.12) }) end)
	connect(r.MouseLeave, function() tween(r, 0.2, { BackgroundTransparency = base }) end)
	return r
end

local function rowTexts(r, title, desc)
	label(r, title, 15, { Position = UDim2.fromOffset(18, 8), Size = UDim2.new(1, -150, 0, 24), Font = THEME.FontBold, TextTruncate = Enum.TextTruncate.AtEnd })
	label(r, desc or "", 13, { Position = UDim2.fromOffset(18, 33), Size = UDim2.new(1, -150, 0, 20), TextColor3 = THEME.SubText, TextTruncate = Enum.TextTruncate.AtEnd })
end

local function createToggle(parent, title, desc, default, callback)
	local r = row(parent)
	rowTexts(r, title, desc)
	local sw = create("Frame", {
		Size = UDim2.fromOffset(50, 28), Position = UDim2.new(1, -66, 0.5, -14), BackgroundColor3 = THEME.Off, Parent = r,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local knob = create("Frame", {
		Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.new(1, 1, 1), Parent = sw,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local swGlow = create("UIStroke", { Color = state.Accent, Thickness = 2.5, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = sw })

	local value = default
	local function paint(animate)
		local t = animate and 0.25 or 0
		tween(sw, t, { BackgroundColor3 = value and state.Accent or THEME.Off })
		tween(swGlow, t, { Color = state.Accent, Transparency = value and 0.55 or 1 })
		tween(knob, t, { Position = value and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3) }, Enum.EasingStyle.Back)
	end
	onAccent(function() paint(false) end)
	connect(r.MouseButton1Click, function()
		value = not value
		paint(true)
		if callback then task.spawn(callback, value) end
	end)
	addPress(r)
	return r
end

local function createStepper(parent, title, desc, initial, min, max, step, format, callback)
	local r = row(parent)
	rowTexts(r, title, desc)
	local value = initial
	local function stepBtn(text, x)
		local b = create("TextButton", {
			Text = text, TextSize = 18, Font = THEME.FontBold, TextColor3 = THEME.Text, AutoButtonColor = false,
			Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, x, 0.5, -15),
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82, Parent = r,
		}, { create("UICorner", { CornerRadius = UDim.new(0, 9) }) })
		addPress(b)
		return b
	end
	local minus, plus = stepBtn("–", -138), stepBtn("+", -16)
	local valueLabel = label(r, format(value), 14, {
		Size = UDim2.fromOffset(70, 30), Position = UDim2.new(1, -106, 0.5, -15),
		TextXAlignment = Enum.TextXAlignment.Center, Font = THEME.FontBold,
	})
	local function change(delta)
		value = math.clamp(math.round((value + delta) * 100) / 100, min, max)
		valueLabel.Text = format(value)
		callback(value)
	end
	connect(minus.MouseButton1Click, function() change(-step) end)
	connect(plus.MouseButton1Click, function() change(step) end)
	return r
end

local function createAction(parent, title, desc, buttonText, callback)
	local r = row(parent)
	rowTexts(r, title, desc)
	local b = create("TextButton", {
		Text = buttonText, TextSize = 13, Font = THEME.FontBold, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false,
		Size = UDim2.fromOffset(100, 32), Position = UDim2.new(1, -116, 0.5, -16), BackgroundColor3 = state.Accent, Parent = r,
	}, { create("UICorner", { CornerRadius = UDim.new(0, 10) }) })
	onAccent(function(c) b.BackgroundColor3 = c end)
	addPress(b)
	connect(b.MouseButton1Click, function() task.spawn(callback, b) end)
	return b
end

-- ============================================================
-- 9. HALAMAN
-- ============================================================
local content = create("Frame", {
	Name = "Content", Position = UDim2.fromOffset(222, 72), Size = UDim2.fromOffset(722, 452),
	BackgroundTransparency = 1, ClipsDescendants = true, Parent = main,
})

local pages, pageOrder = {}, {}

local function newPage(name)
	local p = create("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = content })
	pages[name] = p
	table.insert(pageOrder, name)
	return p
end

local function newSettingsPage(name, title, desc)
	local p = newPage(name)
	local sf = create("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = THEME.SubText,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = p,
	}, {
		create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
		create("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }),
	})
	local pageTitle = label(sf, title, 22, { Size = UDim2.new(1, 0, 0, 34), Font = THEME.FontBold, LayoutOrder = -2, AutoLocalize = false })
	local pageGrad = create("UIGradient", { Parent = pageTitle })
	onAccent(function(c) pageGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), c:Lerp(Color3.new(1, 1, 1), 0.3)) end)
	label(sf, desc, 14, { Size = UDim2.new(1, 0, 0, 24), TextColor3 = THEME.SubText, LayoutOrder = -1 })
	return sf
end

-- ---------- HOME (gaya "Player Hub": kartu profil + info akun + detail game) ----------
local HARI = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
local BULAN = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }

-- HTTP lewat fungsi request milik executor (di Studio/LocalScript biasa akan nil -> fallback)
local function httpGet(url)
	local req = (syn and syn.request) or (http and http.request) or http_request or request
	if not req then return nil end
	local ok, res = pcall(req, { Url = url, Method = "GET" })
	if ok and res and res.Body and (res.StatusCode == nil or res.StatusCode == 200) then
		local ok2, data = pcall(function() return game:GetService("HttpService"):JSONDecode(res.Body) end)
		if ok2 then return data end
	end
	return nil
end

local function diffYMD(a, b) -- a = lebih awal, b = lebih akhir (tabel os.date)
	local y, m, d = b.year - a.year, b.month - a.month, b.day - a.day
	if d < 0 then
		m -= 1
		local pm, py = b.month - 1, b.year
		if pm < 1 then pm = 12; py -= 1 end
		d += os.date("!*t", os.time({ year = py, month = pm + 1, day = 0, hour = 12 })).day
	end
	if m < 0 then m += 12; y -= 1 end
	return y, m, d
end

local function fmtDur(s)
	s = math.max(0, math.floor(s))
	local h, m, sec = s // 3600, (s % 3600) // 60, s % 60
	if h > 0 then return ("%dh %dm %ds"):format(h, m, sec) end
	return ("%dm %ds"):format(m, sec)
end

local function buildHome()
	local p = newPage("INFO")
	local MarketplaceService = game:GetService("MarketplaceService")
	local LocalizationService = game:GetService("LocalizationService")
	local startClock = os.clock()

	local GREEN = Color3.fromRGB(90, 230, 140)
	local ACCENT = state.Accent
	local PURPLE = Color3.fromRGB(150, 120, 255)
	local YELLOW = Color3.fromRGB(255, 205, 70)
	local COL_W = 351 -- lebar tiap kolom (2 kolom + jarak 12 = 714)

	local function panel(parent, size, pos, stroke, radius, strokeT)
		local tinted = stroke ~= nil and stroke ~= Color3.new(1, 1, 1)
		return create("Frame", {
			Size = size, Position = pos or UDim2.new(), BackgroundColor3 = THEME.Dark, BackgroundTransparency = 0.3,
			BorderSizePixel = 0, Parent = parent,
		}, {
			create("UICorner", { CornerRadius = UDim.new(0, radius or 14) }),
			create("UIStroke", { Color = stroke or Color3.new(1, 1, 1), Thickness = 1, Transparency = tinted and 0.62 or 0.9, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		})
	end

	local function centered(parent, text, size, props)
		local q = { TextXAlignment = Enum.TextXAlignment.Center, Font = THEME.FontBold }
		for k, v in props or {} do q[k] = v end
		return label(parent, text, size, q)
	end

	-- ============ SATU HALAMAN SCROLL (profil + info jadi satu) ============
	local list = create("ScrollingFrame", {
		Position = UDim2.new(), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = ACCENT, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = p,
	}, {
		create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		create("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6) }),
	})
	local order = 0
	local function nextOrder() order += 1; return order end

	local cols = create("Frame", {
		Name = "Columns", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		LayoutOrder = nextOrder(), Parent = list,
	}, {
		create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local function column(order)
		return create("Frame", {
			Name = "Col" .. order, LayoutOrder = order, Size = UDim2.fromOffset(COL_W, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, Parent = cols,
		}, { create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	end
	local left, right = column(1), column(2)
	local cur = left -- kolom tujuan untuk header()/row()/dst

	-- ============ KARTU PROFIL (di atas) ============
	local card = create("Frame", { Name = "Profile", Size = UDim2.fromOffset(COL_W, 442), LayoutOrder = nextOrder(), Parent = left })
	glass(card, 0.5, 20, 0.45)
	card:FindFirstChildOfClass("UIStroke").Color = ACCENT

	create("Frame", { -- banner gradient ungu -> biru
		Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 84), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, Parent = card,
	}, {
		create("UICorner", { CornerRadius = UDim.new(0, 14) }),
		create("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(150, 100, 235), Color3.fromRGB(50, 100, 210)), Rotation = 20 }),
	})

	local premium = panel(card, UDim2.fromOffset(108, 24), UDim2.new(1, -124, 0, 16), YELLOW, 12, 0)
	centered(premium, "PREMIUM", 11, { Size = UDim2.fromScale(1, 1), TextColor3 = YELLOW })

	local ring = create("Frame", {
		Size = UDim2.fromOffset(84, 84), Position = UDim2.fromOffset(16, 50), BackgroundTransparency = 1, Parent = card,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local ringStroke = create("UIStroke", { Thickness = 3.5, Color = Color3.new(1, 1, 1), Parent = ring })
	create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 110, 150)), ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 205, 70)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(90, 230, 200)), ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 120, 255)),
		}),
		Rotation = 45, Parent = ringStroke,
	})
	local avatar = create("ImageLabel", {
		Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5), BackgroundColor3 = THEME.Dark, Parent = ring,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	task.spawn(function()
		local ok, img = pcall(function()
			return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok then avatar.Image = img end
	end)
	create("Frame", { -- titik status online
		Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -18, 1, -18), BackgroundColor3 = GREEN, Parent = ring,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UIStroke", { Color = THEME.Dark, Thickness = 2 }),
	})

	label(card, CONFIG.ProfileName or player.DisplayName, 18, {
		Position = UDim2.fromOffset(112, 96), Size = UDim2.new(1, -122, 0, 22), Font = THEME.FontBold, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	label(card, "@" .. player.Name, 12, { Position = UDim2.fromOffset(112, 118), Size = UDim2.new(1, -122, 0, 16), TextColor3 = ACCENT, Font = THEME.FontBold })

	local idPill = panel(card, UDim2.fromOffset(150, 24), UDim2.fromOffset(112, 140), Color3.new(1, 1, 1), 12, 0.4)
	local idBtn = create("TextButton", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "ID  " .. player.UserId, TextSize = 12,
		Font = THEME.FontBold, TextColor3 = THEME.Text, AutoButtonColor = false, Parent = idPill,
	})

	-- chip: hari bergabung, umur, ultah
	local function chip(x, w)
		local c = panel(card, UDim2.fromOffset(w, 24), UDim2.fromOffset(x, 178), Color3.fromRGB(120, 230, 200), 12, 0.35)
		return centered(c, "...", 12, { Size = UDim2.fromScale(1, 1) })
	end
	local chipDay, chipAge = chip(16, 154), chip(181, 154)

	-- 3 kartu angka: teman / pengikut / mengikuti
	local function statCard(x, color, title)
		local c = panel(card, UDim2.fromOffset(99, 62), UDim2.fromOffset(x, 214), color, 14, 0.1)
		local v = centered(c, "-", 22, { Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 28), TextColor3 = color })
		centered(c, title, 11, { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 14), TextColor3 = THEME.SubText })
		return v
	end
	local friendsVal = statCard(16, GREEN, "FRIENDS")
	local followersVal = statCard(126, ACCENT, "FOLLOWERS")
	local followingVal = statCard(236, PURPLE, "FOLLOWING")

	-- jam & sesi
	local clockCard = panel(card, UDim2.fromOffset(319, 64), UDim2.fromOffset(16, 288), ACCENT, 14, 0.3)
	local clockLbl = label(clockCard, "--:--:--", 24, { Position = UDim2.fromOffset(14, 6), Size = UDim2.new(0.6, 0, 0, 30), Font = THEME.FontBold })
	local sessLbl = label(clockCard, "Session 0m 0s", 11, {
		Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.new(0.5, -12, 0, 18), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = GREEN, Font = THEME.FontBold,
	})
	local dateLbl = label(clockCard, "-", 12, { Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -28, 0, 18), TextColor3 = THEME.SubText })

	-- ulang tahun akun + progress bar
	local anivCard = panel(card, UDim2.fromOffset(319, 64), UDim2.fromOffset(16, 362), GREEN, 14, 0.4)
	label(anivCard, "Account birthday", 12, { Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(100, 18), Font = THEME.FontBold })
	local anivVal = label(anivCard, "-", 12, { Position = UDim2.fromOffset(112, 8), Size = UDim2.new(1, -120, 0, 18), Font = THEME.FontBold, TextTruncate = Enum.TextTruncate.AtEnd })
	local barBg = create("Frame", {
		Position = UDim2.fromOffset(12, 40), Size = UDim2.new(1, -24, 0, 8), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.8, BorderSizePixel = 0, Parent = anivCard,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local barFill = create("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GREEN, BorderSizePixel = 0, Parent = barBg }, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})

	local function header(text)
		local h = create("Frame", { Size = UDim2.fromOffset(COL_W, 24), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = cur })
		create("Frame", {
			Position = UDim2.fromOffset(2, 6), Size = UDim2.fromOffset(3, 12), BackgroundColor3 = ACCENT, BorderSizePixel = 0, Parent = h,
		}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		label(h, text, 12, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -14, 1, 0), Font = THEME.FontBold, TextColor3 = THEME.SubText })
	end

	local function row(icon, title, height)
		local h = height or 38
		local r = panel(cur, UDim2.fromOffset(COL_W, h), nil, Color3.new(1, 1, 1), 12, 0.6)
		r.LayoutOrder = nextOrder()
		label(r, title, 13, { Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(100, h), Font = THEME.FontBold, TextColor3 = THEME.SubText })
		return label(r, "-", 13, {
			Position = UDim2.fromOffset(120, 0), Size = UDim2.new(1, -130, 1, 0), Font = THEME.FontBold,
			TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end

	local function button(parent, text, size, pos, onClick)
		local b = create("TextButton", {
			Size = size, Position = pos or UDim2.new(), BackgroundColor3 = THEME.Dark, BackgroundTransparency = 0.35, Text = text,
			TextSize = 12, Font = THEME.FontBold, TextColor3 = THEME.Text, AutoButtonColor = false, BorderSizePixel = 0, Parent = parent,
		}, {
			create("UICorner", { CornerRadius = UDim.new(0, 12) }),
			create("UIStroke", { Color = ACCENT, Thickness = 1.5, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		})
		addPress(b)
		connect(b.MouseButton1Click, function() onClick(b) end)
		return b
	end

	-- --- sedang bermain ---
	header("NOW PLAYING")
	local gameCard = panel(cur, UDim2.fromOffset(COL_W, 96), nil, Color3.new(1, 1, 1), 14, 0.5)
	gameCard.LayoutOrder = nextOrder()
	local icon = create("ImageLabel", {
		Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(72, 72), BackgroundColor3 = THEME.Dark,
		Image = "rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=150&h=150", Parent = gameCard,
	}, {
		create("UICorner", { CornerRadius = UDim.new(0, 14) }),
		create("UIStroke", { Color = YELLOW, Thickness = 2 }),
	})
	local gameName = label(gameCard, game.Name ~= "" and game.Name or "Game", 14, {
		Position = UDim2.fromOffset(96, 8), Size = UDim2.new(1, -106, 0, 38), Font = THEME.FontBold, TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local gameCreator = label(gameCard, "by -", 11, { Position = UDim2.fromOffset(96, 50), Size = UDim2.new(1, -106, 0, 16), TextColor3 = THEME.SubText })
	local gamePlayers = label(gameCard, "-", 12, { Position = UDim2.fromOffset(96, 68), Size = UDim2.new(1, -106, 0, 18), TextColor3 = GREEN, Font = THEME.FontBold })

	-- --- detail akun ---
	cur = right
	header("ACCOUNT DETAILS")
	local createdVal = row("", "Created")
	local ageVal = row("", "Account age")
	local localeVal = row("", "Locale")
	local teamVal = row("", "Team")
	local deviceVal = row("", "Device")
	local execVal = row("", "Executor")
	local bioVal = row("", "Bio", 52)

	-- --- detail game ---
	cur = left
	header("GAME DETAILS")
	local placeVal = row("", "Place ID")
	local jobVal = row("", "Job ID", 52)
	local playerVal = row("", "Player")
	local serverVal = row("", "Server")

	-- --- tombol ---
	local btnRow = create("Frame", { Size = UDim2.fromOffset(COL_W, 36), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = cur })
	local function copyText(text, btn, restore)
		local fn = setclipboard or toclipboard or (Clipboard and Clipboard.set)
		local ok = fn and pcall(fn, text)
		btn.Text = ok and "Copied" or "Not supported"
		task.delay(1.2, function() btn.Text = restore end)
	end
	button(btnRow, "Copy Place ID", UDim2.new(0.5, -4, 1, 0), UDim2.new(), function(b) copyText(tostring(game.PlaceId), b, "Copy Place ID") end)
	button(btnRow, "Copy Job ID", UDim2.new(0.5, -4, 1, 0), UDim2.new(0.5, 4, 0, 0), function(b) copyText(game.JobId, b, "Copy Job ID") end)
	local refreshBtn = button(cur, "Refresh Info", UDim2.fromOffset(COL_W, 36), nil, function() end)
	refreshBtn.LayoutOrder = nextOrder()
	connect(idBtn.MouseButton1Click, function() copyText(tostring(player.UserId), idBtn, "ID  " .. player.UserId) end)

	-- ============ SEBELAH KARTU PROFIL (kolom kanan) ============
	local RW = COL_W
	local TeleportService = game:GetService("TeleportService")
	local StatsService = game:GetService("Stats")

	local function rtitle(parent, text)
		label(parent, text, 12, { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 18), Font = THEME.FontBold, TextColor3 = THEME.SubText })
	end

	-- 1) statistik server
	local statPanel = panel(right, UDim2.new(1, 0, 0, 120), nil, ACCENT, 14, 0.3)
	statPanel.LayoutOrder = -3
	rtitle(statPanel, "SERVER STATS")
	local function miniStat(i, color, title)
		local c = panel(statPanel, UDim2.fromOffset(74, 62), UDim2.fromOffset(14 + (i - 1) * 83, 40), color, 12, 0.15)
		local v = centered(c, "-", 18, { Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 26), TextColor3 = color })
		centered(c, title, 11, { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 14), TextColor3 = THEME.SubText })
		return v
	end
	local sFps = miniStat(1, GREEN, "FPS")
	local sPing = miniStat(2, YELLOW, "PING")
	local sPlayers = miniStat(3, ACCENT, "PLAYER")
	local sUp = miniStat(4, PURPLE, "UPTIME")

	-- 2) tombol cepat
	local quickPanel = panel(right, UDim2.new(1, 0, 0, 128), nil, ACCENT, 14, 0.3)
	quickPanel.LayoutOrder = -2
	rtitle(quickPanel, "QUICK ACTIONS")
	local BW = (RW - 28 - 8) / 2
	local function qbtn(col, row, text, fn)
		return button(quickPanel, text, UDim2.fromOffset(BW, 34), UDim2.fromOffset(14 + col * (BW + 8), 40 + row * 42), fn)
	end
	local function flash(b, msg, restore)
		b.Text = msg
		task.delay(1.4, function() if b.Parent then b.Text = restore end end)
	end
	qbtn(0, 0, "Copy User ID", function(b) copyText(tostring(player.UserId), b, "Copy User ID") end)
	qbtn(1, 0, "Copy Profile Link", function(b) copyText("https://www.roblox.com/users/" .. player.UserId .. "/profile", b, "Copy Profile Link") end)
	qbtn(0, 1, "Rejoin", function(b)
		flash(b, "Connecting...", "Rejoin")
		pcall(function()
			if #Players:GetPlayers() <= 1 then TeleportService:Teleport(game.PlaceId, player)
			else TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player) end
		end)
	end)
	qbtn(1, 1, "Server Hop", function(b)
		b.Text = "Searching..."
		task.spawn(function()
			local data = httpGet("https://games.roproxy.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
			local target
			for _, sv in (data and data.data) or {} do
				if sv.id ~= game.JobId and sv.playing and sv.maxPlayers and sv.playing < sv.maxPlayers then target = sv.id break end
			end
			if target then
				flash(b, "Hopping...", "Server Hop")
				pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, target, player) end)
			else
				flash(b, "No server found", "Server Hop")
			end
		end)
	end)

	-- 3) tentang
	local aboutPanel = panel(right, UDim2.new(1, 0, 0, 178), nil, ACCENT, 14, 0.3)
	aboutPanel.LayoutOrder = -1
	rtitle(aboutPanel, "ABOUT")
	local function arow(i, key, val)
		label(aboutPanel, key, 13, { Position = UDim2.fromOffset(14, 40 + (i - 1) * 26), Size = UDim2.fromOffset(90, 18), TextColor3 = THEME.SubText })
		return label(aboutPanel, val, 13, {
			Position = UDim2.fromOffset(110, 40 + (i - 1) * 26), Size = UDim2.new(1, -124, 0, 18), Font = THEME.FontBold,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end
	arow(1, "Script", CONFIG.Name)
	arow(2, "Version", (CONFIG.Subtitle:match("v[%d%.]+")) or "-")
	arow(3, "Player", player.DisplayName .. " (@" .. player.Name .. ")")
	local aExec = arow(4, "Executor", "-")
	local okX, xn, xv = pcall(identifyexecutor)
	aExec.Text = (okX and xn) and (xn .. (xv and (" " .. xv) or "")) or "Not detected"
	arow(5, "Loaded", os.date("%H:%M:%S • %d/%m/%Y"))

	-- update statistik: FPS tiap 0.5 dtk, lainnya tiap 1 dtk
	do
		local frames, last = 0, os.clock()
		connect(RunService.RenderStepped, function()
			frames += 1
			local now = os.clock()
			if now - last >= 0.5 then
				sFps.Text = tostring(math.round(frames / (now - last)))
				frames, last = 0, now
			end
		end)
	end
	task.spawn(function()
		while card.Parent do
			local okP, ping = pcall(function() return StatsService.Network.ServerStatsItem["Data Ping"]:GetValue() end)
			sPing.Text = okP and (math.round(ping) .. "ms") or "-"
			sPlayers.Text = ("%d/%d"):format(#Players:GetPlayers(), Players.MaxPlayers)
			sUp.Text = fmtDur(workspace.DistributedGameTime)
			task.wait(1)
		end
	end)

	-- ============ ISI DATA ============
	local function fmtDate(t) return ("%s, %d %s %d"):format(HARI[t.wday], t.day, BULAN[t.month], t.year) end

	local function applyJoin(joinT)
		local nowT = os.time()
		local jd, nd = os.date("!*t", joinT), os.date("!*t", nowT)
		local y, m, d = diffYMD(jd, nd)
		local totalDays = math.floor((nowT - joinT) / 86400)

		createdVal.Text = fmtDate(jd)
		local parts = {}
		if y > 0 then table.insert(parts, y .. " years") end
		if m > 0 or y > 0 then table.insert(parts, m .. " months") end
		table.insert(parts, d .. " days")
		ageVal.Text = table.concat(parts, " ") .. (" (%d days)"):format(totalDays)
		chipDay.Text = "Joined " .. HARI[jd.wday]
		chipAge.Text = y > 0 and ("%d years+"):format(y) or ("%d months"):format(m)

		local todayMid = os.time({ year = nd.year, month = nd.month, day = nd.day, hour = 0 })
		local annivYear = nd.year
		local annivT = os.time({ year = annivYear, month = jd.month, day = jd.day, hour = 0 })
		if annivT < todayMid then
			annivYear += 1
			annivT = os.time({ year = annivYear, month = jd.month, day = jd.day, hour = 0 })
		end
		local daysLeft = math.floor((annivT - todayMid) / 86400 + 0.5)
		local nth = annivYear - jd.year
		anivVal.Text = daysLeft == 0 and ("Today! (year %d)"):format(nth) or ("%d days left (year %d)"):format(daysLeft, nth)
		tween(barFill, 0.9, { Size = UDim2.fromScale(math.clamp((365 - daysLeft) / 365, 0, 1), 1) })
	end

	local function refreshStatic()
		applyJoin(os.time() - player.AccountAge * 86400) -- fallback dari AccountAge
		bioVal.Text = (CONFIG.ProfileBio and CONFIG.ProfileBio ~= "") and CONFIG.ProfileBio or "-"
		followersVal.Text = CONFIG.ProfileFollowers and tostring(CONFIG.ProfileFollowers) or "-"
		followingVal.Text = CONFIG.ProfileFollowing and tostring(CONFIG.ProfileFollowing) or "-"

		local okL, loc = pcall(function() return LocalizationService.RobloxLocaleId end)
		localeVal.Text = okL and loc or "-"
		teamVal.Text = player.Team and player.Team.Name or "-"
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(0, 0)
		local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		deviceVal.Text = ("%s • %d×%d"):format(mobile and "Mobile / Tablet" or "PC", math.floor(vp.X), math.floor(vp.Y))
		local okE, en, ev = pcall(identifyexecutor)
		execVal.Text = (okE and en) and (en .. (ev and (" " .. ev) or "")) or "Not detected"
		placeVal.Text = tostring(game.PlaceId)
		jobVal.Text = game.JobId ~= "" and game.JobId or "-"
	end

	local function refreshRemote()
		task.spawn(function() -- teman (API game, selalu bisa)
			local ok, count = pcall(function()
				local pages = Players:GetFriendsAsync(player.UserId)
				local n = 0
				while true do
					n += #pages:GetCurrentPage()
					if pages.IsFinished then break end
					pages:AdvanceToNextPageAsync()
				end
				return n
			end)
			if ok then friendsVal.Text = tostring(count) end
		end)
		task.spawn(function() -- pengikut / mengikuti / bio / tanggal dibuat (butuh request executor)
			local id = player.UserId
			local f = httpGet("https://friends.roproxy.com/v1/users/" .. id .. "/followers/count")
			if f and f.count then followersVal.Text = tostring(f.count) end
			local g = httpGet("https://friends.roproxy.com/v1/users/" .. id .. "/followings/count")
			if g and g.count then followingVal.Text = tostring(g.count) end
			local u = httpGet("https://users.roproxy.com/v1/users/" .. id)
			if u then
				if u.description then bioVal.Text = u.description ~= "" and u.description or "-" end
				local y, mo, d, h, mi, s = tostring(u.created or ""):match("(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)")
				if y then
					applyJoin(os.time({ year = tonumber(y), month = tonumber(mo), day = tonumber(d), hour = tonumber(h), min = tonumber(mi), sec = tonumber(s) }))
				end
			end
		end)
		task.spawn(function() -- info game
			local ok, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
			if ok and info then
				gameName.Text = info.Name or gameName.Text
				gameCreator.Text = "by " .. ((info.Creator and info.Creator.Name) or "-")
			end
		end)
	end

	connect(refreshBtn.MouseButton1Click, function()
		refreshBtn.Text = "Loading..."
		refreshStatic()
		refreshRemote()
		task.delay(1, function() refreshBtn.Text = "Refresh Info" end)
	end)

	local function tick1()
		local t = os.date("*t")
		clockLbl.Text = ("%02d:%02d:%02d"):format(t.hour, t.min, t.sec)
		dateLbl.Text = fmtDate(t)
		sessLbl.Text = "Session " .. fmtDur(os.clock() - startClock)
		local up = fmtDur(workspace.DistributedGameTime)
		serverVal.Text = "up " .. up
		local cnt = ("%d/%d"):format(#Players:GetPlayers(), Players.MaxPlayers)
		playerVal.Text = cnt
		gamePlayers.Text = "" .. cnt .. " players • up " .. up
	end

	refreshStatic()
	refreshRemote()
	tick1()
	task.spawn(function()
		while card.Parent do
			task.wait(1)
			tick1()
		end
	end)
end

-- ---------- FPS HUD (melayang di luar jendela, bisa digeser) ----------
local hud = {}
do
	local frame = create("Frame", {
		Name = "FpsHud", Position = UDim2.fromOffset(14, 62), Size = UDim2.fromOffset(118, 40),
		BackgroundColor3 = THEME.Dark, BackgroundTransparency = 0.22, BorderSizePixel = 0, Active = true,
		Visible = true, ZIndex = 60, Parent = gui,
	}, { create("UICorner", { CornerRadius = UDim.new(0, 14) }) })
	create("UIGradient", { Color = ColorSequence.new(THEME.Mid, THEME.Dark), Rotation = 90, Parent = frame })
	local stroke = create("UIStroke", { Color = state.Accent, Thickness = 1.5, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = frame })
	local dot = create("Frame", {
		Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(12, 16), BackgroundColor3 = state.Accent, BorderSizePixel = 0, Parent = frame,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local value = label(frame, "--", 20, {
		Position = UDim2.fromOffset(26, 0), Size = UDim2.fromOffset(48, 40), Font = THEME.FontBold, TextXAlignment = Enum.TextXAlignment.Right,
	})
	label(frame, "FPS", 12, {
		Position = UDim2.fromOffset(80, 0), Size = UDim2.fromOffset(32, 40), Font = THEME.FontBold, TextColor3 = THEME.SubText,
	})
	onAccent(function(c)
		stroke.Color = c
		dot.BackgroundColor3 = c
		value.TextColor3 = c:Lerp(Color3.new(1, 1, 1), 0.35)
	end)

	-- geser dengan mouse / sentuhan
	local dragging, startInput, startPos
	connect(frame.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, startInput, startPos = true, input.Position, frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	connect(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - startInput
			frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)

	hud.frame, hud.value = frame, value
end

-- ---------- pemilih warna tema ----------
local function createAccentPicker(parent)
	local r = row(parent)
	rowTexts(r, "Theme Color", "Choose the UI accent color")
	local x = -16
	for _, name in ipairs({ "Mawar", "Ungu", "Cyan", "Biru" }) do
		local color = THEME.Accents[name]
		local dot = create("TextButton", {
			Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, x - 28, 0.5, -14),
			BackgroundColor3 = color, Parent = r,
		}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		local ring = create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2.5, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = dot })
		onAccent(function(c) tween(ring, 0.2, { Transparency = (c == color) and 0 or 1 }) end)
		addPress(dot)
		connect(dot.MouseButton1Click, function() setAccent(color) end)
		x = x - 36
	end
	return r
end

-- ---------- MISC ----------
local function buildMisc()
	local sf = newSettingsPage("Misc", "Misc", "Theme color, FPS counter, anti lag, anti AFK, rejoin, and server hop.")
	local TeleportService = game:GetService("TeleportService")
	local VirtualUser = game:GetService("VirtualUser")

	createAccentPicker(sf)

	-- ===== FPS COUNTER =====
	createToggle(sf, "FPS Counter", "Show a draggable FPS counter on screen (top-left). Drag it to move.", true, function(v)
		hud.frame.Visible = v
	end)

	-- ===== ANTI LAG =====
	local lag = {
		on = false, parts = setmetatable({}, { __mode = "k" }), fx = setmetatable({}, { __mode = "k" }),
		shadows = nil, quality = nil, conn = nil,
	}
	local FX = { "ParticleEmitter", "Trail", "Smoke", "Fire", "Sparkles", "Beam" }
	local function lagApply(d)
		if d:IsA("BasePart") then
			if not lag.parts[d] then lag.parts[d] = { d.Material, d.Reflectance, d.CastShadow } end
			d.Material, d.Reflectance, d.CastShadow = Enum.Material.Plastic, 0, false
			return
		end
		for _, cls in FX do
			if d:IsA(cls) then
				if lag.fx[d] == nil then lag.fx[d] = d.Enabled end
				d.Enabled = false
				return
			end
		end
	end
	local function setAntiLag(v)
		lag.on = v
		if v then
			lag.shadows = Lighting.GlobalShadows
			Lighting.GlobalShadows = false
			pcall(function()
				lag.quality = settings().Rendering.QualityLevel
				settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
			end)
			for _, e in Lighting:GetChildren() do
				if e:IsA("PostEffect") and lag.fx[e] == nil then lag.fx[e] = e.Enabled; e.Enabled = false end
			end
			lag.conn = connect(workspace.DescendantAdded, function(d) if lag.on then lagApply(d) end end)
			for i, d in workspace:GetDescendants() do
				if not lag.on then return end
				lagApply(d)
				if i % 400 == 0 then task.wait() end
			end
		else
			if lag.conn then lag.conn:Disconnect(); lag.conn = nil end
			if lag.shadows ~= nil then Lighting.GlobalShadows = lag.shadows end
			pcall(function() if lag.quality then settings().Rendering.QualityLevel = lag.quality end end)
			for d, o in lag.parts do
				if d.Parent then d.Material, d.Reflectance, d.CastShadow = o[1], o[2], o[3] end
			end
			for d, en in lag.fx do
				if d.Parent then d.Enabled = en end
			end
			table.clear(lag.parts)
			table.clear(lag.fx)
		end
	end
	createToggle(sf, "Anti Lag", "Lower graphics (no shadows, effects, or heavy textures) to boost FPS", false, setAntiLag)

	-- ===== ANTI AFK =====
	local afkConn
	createToggle(sf, "Anti AFK", "Prevent being kicked for idling too long (20 minutes)", false, function(v)
		if v then
			afkConn = connect(player.Idled, function()
				pcall(function()
					VirtualUser:CaptureController()
					VirtualUser:ClickButton2(Vector2.new())
				end)
			end)
		elseif afkConn then
			afkConn:Disconnect()
			afkConn = nil
		end
	end)

	-- ===== REJOIN =====
	createAction(sf, "Rejoin", "Rejoin the same server (or find a new one if you are alone)", "Rejoin", function(b)
		b.Text = "..."
		pcall(function()
			if #Players:GetPlayers() <= 1 then TeleportService:Teleport(game.PlaceId, player)
			else TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player) end
		end)
		task.delay(3, function() if b.Parent then b.Text = "Rejoin" end end)
	end)

	-- ===== SERVER HOP =====
	createAction(sf, "Server Hop", "Move to another server that is not full (needs an executor with HTTP requests)", "Hop", function(b)
		b.Text = "..."
		local data = httpGet("https://games.roproxy.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
		local target
		for _, sv in (data and data.data) or {} do
			if sv.id ~= game.JobId and sv.playing and sv.maxPlayers and sv.playing < sv.maxPlayers then target = sv.id break end
		end
		if target then
			b.Text = "OK"
			pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, target, player) end)
		else
			b.Text = "Failed"
		end
		task.delay(2, function() if b.Parent then b.Text = "Hop" end end)
	end)
end

-- ---------- komponen tambahan (collapsible, mini toggle, info) ----------
local function createCollapsible(parent, title, desc, onToggle)
	local wrap = create("Frame", {
		Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = parent,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right,
		}),
	})
	local head = create("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 56), LayoutOrder = 1, Parent = wrap })
	glass(head, 0.55, 14, 0.85)
	label(head, title, 15, { Position = UDim2.fromOffset(16, 9), Size = UDim2.new(1, -170, 0, 20), Font = THEME.FontBold })
	local descLbl = label(head, desc or "", 13, { Position = UDim2.fromOffset(16, 31), Size = UDim2.new(1, -170, 0, 18), TextColor3 = THEME.SubText })
	local chev = label(head, "›", 26, {
		Position = UDim2.new(1, -36, 0, 0), Size = UDim2.fromOffset(24, 56), TextXAlignment = Enum.TextXAlignment.Center, Font = THEME.FontBold,
		TextColor3 = THEME.SubText,
	})
	local body = create("Frame", {
		Size = UDim2.new(1, -16, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = 2, Parent = wrap,
	}, {
		create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	addPress(head)
	local open = false
	connect(head.MouseButton1Click, function()
		open = not open
		body.Visible = open
		tween(chev, 0.2, { Rotation = open and 90 or 0 })
		if onToggle then task.spawn(onToggle, open, body) end
	end)
	return { wrap = wrap, head = head, body = body, setDesc = function(t) descLbl.Text = t end, isOpen = function() return open end }
end

local function miniRow(parent, height)
	local r = create("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, height or 38), Parent = parent })
	glass(r, 0.6, 10, 0.88)
	return r
end

local function miniToggle(parent, text, default, callback)
	local r = miniRow(parent, 38)
	label(r, text, 13, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -90, 1, 0), Font = THEME.FontBold })
	local sw = create("Frame", {
		Size = UDim2.fromOffset(40, 22), Position = UDim2.new(1, -54, 0.5, -11), BackgroundColor3 = THEME.Off, Parent = r,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local knob = create("Frame", {
		Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.new(1, 1, 1), Parent = sw,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local value = default and true or false
	local function paint(animate)
		local t = animate and 0.2 or 0
		tween(sw, t, { BackgroundColor3 = value and state.Accent or THEME.Off })
		tween(knob, t, { Position = value and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3) })
	end
	onAccent(function() paint(false) end)
	connect(r.MouseButton1Click, function()
		value = not value
		paint(true)
		if callback then callback(value) end
	end)
	return r
end

local function createInfo(parent, title, text)
	local r = create("Frame", { Size = UDim2.new(1, -10, 0, 62), Parent = parent })
	glass(r, 0.55, 14, 0.85)
	label(r, title, 15, { Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 20), Font = THEME.FontBold })
	return label(r, text, 13, { Position = UDim2.fromOffset(16, 33), Size = UDim2.new(1, -32, 0, 18), TextColor3 = THEME.SubText, TextTruncate = Enum.TextTruncate.AtEnd })
end

local function clearBody(body)
	for _, ch in ipairs(body:GetChildren()) do
		if not ch:IsA("UIListLayout") then ch:Destroy() end
	end
end

-- ---------- TAB KOSONG (tab tetap ada, fitur dihapus) ----------
local fullbrightOriginal -- dipakai closeUI (tetap dipertahankan)
local fpsLabel -- dipakai FPS counter (nil = tidak ada label FPS)

-- dropdown pilihan (klik untuk buka daftar, pilih salah satu). Mengembalikan wrap dan api.setOptions
local function createDropdown(parent, title, desc, options, initial, callback)
	local wrap = create("Frame", {
		Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = parent,
	}, { create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local r = row(wrap)
	r.Size = UDim2.new(1, 0, 0, 62)
	r.LayoutOrder = 1
	rowTexts(r, title, desc)
	local current = initial
	local valLbl = label(r, tostring(current), 14, {
		Position = UDim2.new(1, -170, 0, 0), Size = UDim2.fromOffset(130, 62), TextXAlignment = Enum.TextXAlignment.Right, Font = THEME.FontBold,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local chev = label(r, "›", 26, {
		Position = UDim2.new(1, -34, 0, 0), Size = UDim2.fromOffset(24, 62), TextXAlignment = Enum.TextXAlignment.Center,
		Font = THEME.FontBold, TextColor3 = THEME.SubText,
	})
	local list = create("Frame", {
		Size = UDim2.new(1, -16, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, LayoutOrder = 2, Parent = wrap,
	}, { create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local labels = {}
	local function paint()
		for name, l in labels do
			l.TextColor3 = (name == current) and state.Accent or THEME.Text
		end
	end
	local function build(opts)
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		labels = {}
		for i, opt in ipairs(opts) do
			local o = miniRow(list, 36)
			o.LayoutOrder = i
			labels[opt] = label(o, opt, 13, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 1, 0), Font = THEME.FontBold })
			addPress(o)
			connect(o.MouseButton1Click, function()
				current = opt
				valLbl.Text = opt
				paint()
				list.Visible = false
				tween(chev, 0.2, { Rotation = 0 })
				if callback then task.spawn(callback, opt) end
			end)
		end
		paint()
	end
	build(options)
	onAccent(paint)
	connect(r.MouseButton1Click, function()
		list.Visible = not list.Visible
		tween(chev, 0.2, { Rotation = list.Visible and 90 or 0 })
	end)
	local api = {}
	function api.setOptions(opts)
		build(opts)
		if not table.find(opts, current) then
			current = opts[1] or ""
			valLbl.Text = tostring(current)
			paint()
			if callback then task.spawn(callback, current) end
		end
	end
	return wrap, api
end

-- slider: bisa digeser (mouse / sentuh) dan bisa diketik langsung di kotak nilai
local sliderDrag = { fromX = nil, scroller = nil }
local function isPointerInput(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
connect(UserInputService.InputChanged, function(input)
	if sliderDrag.fromX and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		sliderDrag.fromX(input.Position.X)
	end
end)
connect(UserInputService.InputEnded, function(input)
	if sliderDrag.fromX and isPointerInput(input) then
		sliderDrag.fromX = nil
		if sliderDrag.scroller then
			sliderDrag.scroller.ScrollingEnabled = true
			sliderDrag.scroller = nil
		end
	end
end)

local function createSlider(parent, title, desc, initial, min, max, step, format, callback)
	local r = row(parent, 84)
	rowTexts(r, title, desc)

	local function snap(v)
		v = math.clamp(v, min, max)
		v = min + math.floor((v - min) / step + 0.5) * step
		return math.clamp(math.floor(v * 10000 + 0.5) / 10000, min, max)
	end
	local value = snap(initial)

	local box = create("TextBox", {
		Text = format(value), TextSize = 14, Font = THEME.FontBold, TextColor3 = THEME.Text,
		PlaceholderText = "value", ClearTextOnFocus = false,
		Size = UDim2.fromOffset(92, 30), Position = UDim2.new(1, -108, 0, 9),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = r,
	}, { create("UICorner", { CornerRadius = UDim.new(0, 9) }) })

	local hit = create("TextButton", {
		Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
		Size = UDim2.new(1, -36, 0, 26), Position = UDim2.fromOffset(18, 54), Parent = r,
	})
	local track = create("Frame", {
		Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 0.5, -3),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = hit,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	local fill = create("Frame", {
		Size = UDim2.fromScale(0, 1), BackgroundColor3 = state.Accent, BorderSizePixel = 0, Parent = track,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	onAccent(function(c) fill.BackgroundColor3 = c end)
	local knob = create("Frame", {
		Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2, Parent = hit,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })

	local function render()
		local f = (max > min) and ((value - min) / (max - min)) or 0
		fill.Size = UDim2.fromScale(f, 1)
		knob.Position = UDim2.new(f, 0, 0.5, 0)
		box.Text = format(value)
	end
	local function setValue(v)
		local nv = snap(v)
		local changed = nv ~= value
		value = nv
		render()
		if changed then task.spawn(callback, value) end
	end
	render()

	-- geser (handler Changed/Ended dipakai bersama semua slider)
	local function fromX(x)
		local w = track.AbsoluteSize.X
		if w <= 0 then return end
		local f = math.clamp((x - track.AbsolutePosition.X) / w, 0, 1)
		setValue(min + f * (max - min))
	end
	connect(hit.InputBegan, function(input)
		if isPointerInput(input) then
			sliderDrag.fromX = fromX
			sliderDrag.scroller = parent:FindFirstAncestorWhichIsA("ScrollingFrame")
			if sliderDrag.scroller then sliderDrag.scroller.ScrollingEnabled = false end
			fromX(input.Position.X)
		end
	end)

	-- ketik langsung
	connect(box.Focused, function() box.Text = tostring(value) end)
	connect(box.FocusLost, function()
		local n = tonumber(string.match(box.Text, "%-?%d+%.?%d*"))
		if n then setValue(n) end
		render()
	end)
	return r
end

-- ---------- FEATURES (99 Nights in the Forest, dipasang di UI TheRichHUB) ----------
local feat = { alive = true, tokens = {} }
function feat.stop()
	feat.alive = false
	pcall(function() if feat.restore then feat.restore() end end)
end

local function buildFeatures()
	local sf = newSettingsPage("FEATURES", "Features", "Auto farm, combat, teleport, movement, ESP and class tools.")
	local WS = Workspace
	local UIS = UserInputService
	local VIM = game:GetService("VirtualInputManager")
	local RepSrv = game:GetService("ReplicatedStorage")

	local S = {
		-- toggle
		chop = false, bag = false, coin = false, chest = false, flower = false,
		aura = false, animals = false, grandma = false, ghost = false,
		speedOn = false, jumpOn = false, fly = false, noclip = false, infJump = false, antiGrav = false,
		reveal = false, esp = false, espChests = false, espMobs = false, espPlayers = false, autoClass = false,
		-- pengaturan
		lockPos = true, standGap = 2.4, treeRange = 200, chopDelay = 0.2,
		logRange = 120, bagDelay = 0.15,
		coinRange = 200, coinDelay = 0.15,
		chestRange = 250, chestDelay = 0.2, equipReward = true,
		flowerRange = 200, flowerDelay = 0.15,
		auraRange = 30, auraDelay = 0.1, animalRange = 200, animalDelay = 0.15,
		speed = 60, jump = 120, flySpeed = 80,
		revealHeight = 120, revealMax = 600, revealStart = 15, revealExpand = 18, revealAngle = 2.4, revealSpawn = true,
		espRange = 400,
		bringTarget = "Me",
		className = "Warrior",
		selPlayer = "",
		paused = false, god = false,
		retreatAt = 30, recoverAt = 80, healAt = 50,
	}
	local stats = { trees = 0, logs = 0, coins = 0, chests = 0, flowers = 0, kills = 0 }

	local function section(text)
		local l = label(sf, text, 13, { Size = UDim2.new(1, -10, 0, 22), Font = THEME.FontBold, TextColor3 = state.Accent })
		onAccent(function(c) l.TextColor3 = c end)
		return l
	end

	-- ===== LIVE STATUS =====
	section("Live Status")
	local lblStatus = createInfo(sf, "Status", "Idle")
	local lblStats = createInfo(sf, "Session", "...")
	local function setStatus(t) lblStatus.Text = tostring(t) end
	local function feedback(b, txt, back)
		b.Text = txt
		task.delay(1.5, function() if b.Parent then b.Text = back end end)
	end

	-- ===== HELPER DASAR =====
	local function getChar() return player.Character end
	local function getHRP() local c = player.Character; return c and c:FindFirstChild("HumanoidRootPart") end
	local function getHum() local c = player.Character; return c and c:FindFirstChildOfClass("Humanoid") end
	local function norm(s) return (s:lower():gsub("[%s_%-%.]", "")) end

	local function matchAny(nm, list)
		for _, k in ipairs(list) do
			if string.find(nm, k, 1, true) then return true end
		end
		return false
	end

	local function partOf(o)
		if o:IsA("BasePart") then return o end
		if o:IsA("Model") then return o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart") end
		return nil
	end

	local function tgtPart(o)
		return o:FindFirstChild("HumanoidRootPart") or o:FindFirstChild("Torso") or o:FindFirstChild("UpperTorso") or o:FindFirstChildWhichIsA("BasePart")
	end

	-- sedang dibawa pemain / NPC (bukan item di tanah)
	local function isCar(part)
		local t = part:FindFirstAncestorOfClass("Tool")
		if t and t.Parent then
			if t.Parent:IsA("Backpack") then return true end
			if t.Parent:IsA("Model") and t.Parent:FindFirstChildOfClass("Humanoid") then return true end
		end
		local m = part:FindFirstAncestorOfClass("Model")
		while m do
			if m:FindFirstChildOfClass("Humanoid") then return true end
			m = m:FindFirstAncestorOfClass("Model")
		end
		return false
	end

	-- toggle berbasis loop: token mencegah loop ganda, berhenti otomatis saat UI ditutup
	local NOPAUSE = { Retreat = true, Heal = true, Fullbright = true, AutoClass = true }
	local function loopToggle(name, step, onStop, onStart)
		return function(on)
			feat.tokens[name] = (feat.tokens[name] or 0) + 1
			local tk = feat.tokens[name]
			if not on then
				if onStop then pcall(onStop) end
				return
			end
			if onStart then pcall(onStart) end
			while feat.alive and feat.tokens[name] == tk do
				if S.paused and not NOPAUSE[name] then
					task.wait(0.3)
				else
					local ok, delay = pcall(step)
					if ok and delay == false then break end
					task.wait((ok and tonumber(delay)) or 0.4)
				end
			end
		end
	end

	-- ===== CACHE SCAN (satu kali scan untuk semua fitur, jauh lebih ringan) =====
	local TN = { "tree", "pine", "oak", "birch", "maple", "redwood", "spruce", "cedar" }
	local TEX = { "chip", "stump", "piece", "log", "debris", "branch", "leaf", "leaves", "sapling" }
	local COIN_K = { "coin", "gold", "cash", "money" }
	local CN = { "chest", "crate", "supply", "lootbox", "loot", "safe", "box", "container", "trunk", "trove", "reward", "package", "parcel", "case", "bin", "hamper", "carton", "coffer", "strongbox" }
	local CEX = { "toolbox", "animation", "hitbox", "textbox", "musicbox", "sandbox", "boombox", "ballotbox", "jumpbox", "chatbox" }
	local FN = { "flower", "rose", "tulip", "daisy", "sunflower", "lily", "orchid", "bloom", "blossom", "lavender", "hibiscus", "petunia", "iris", "poppy", "violet", "dandelion", "marigold", "carnation", "jasmine", "peony", "lotus", "bluebell", "buttercup", "crocus", "daffodil", "hyacinth" }
	local FEX = { "petal", "pollen", "seed", "bush", "grass", "leaf", "leaves", "flowerpot", "vase" }
	local KEX = { "pet", "summon", "friendly", "companion" }
	local AN = { "wolf", "wolves", "rabbit", "bunny", "hare", "fox", "deer", "boar", "bear", "serigala", "kelinci", "rubah", "rusa", "babi hutan", "beruang" }
	local GK = { "grandma", "granny", "nana", "grandmother", "oldwoman" }
	local GH = { "ghost", "hantu", "shadow", "phantom", "spirit", "specter" }

	local function findTrunk(m)
		return m:FindFirstChild("Trunk") or m:FindFirstChild("trunk") or m:FindFirstChild("Wood") or m:FindFirstChild("Base") or m:FindFirstChildWhichIsA("BasePart")
	end
	local function isTree(o)
		if not o or not o.Parent or not o:IsA("Model") then return false end
		local nm = o.Name:lower()
		if matchAny(nm, TEX) then return false end
		if not matchAny(nm, TN) then return false end
		local tr = findTrunk(o)
		return tr and tr:IsA("BasePart") or false
	end

	local cache = { trees = {}, logs = {}, coins = {}, chests = {}, flowers = {}, mobs = {} }
	local seen = { trees = {}, logs = {}, coins = {}, chests = {}, flowers = {}, mobs = {} }
	local index = { started = false, ready = false, count = 0 }
	local nameCache = {}

	-- nama objek sangat sering berulang, jadi hasil pencocokan nama disimpan (memoization)
	local function catsOf(nm)
		local c = nameCache[nm]
		if c then return c end
		local l = nm:lower()
		c = {
			coin = matchAny(l, COIN_K),
			chest = matchAny(l, CN) and not matchAny(l, CEX),
			flower = matchAny(l, FN) and not matchAny(l, FEX),
			tree = matchAny(l, TN) and not matchAny(l, TEX),
			kex = matchAny(l, KEX),
			trunkName = (l == "trunk"),
		}
		nameCache[nm] = c
		return c
	end

	local function addTo(cat, key, value)
		local st = seen[cat]
		if st[key] then return end
		st[key] = true
		table.insert(cache[cat], value)
	end

	local classify
	local function retryLater(o, retried)
		if retried then return end
		task.delay(1, function()
			if feat.alive and o.Parent then pcall(classify, o, true) end
		end)
	end

	classify = function(o, retried)
		if o.ClassName == "Humanoid" then
			local m = o.Parent
			if m and m:IsA("Model") and m ~= player.Character and not Players:GetPlayerFromCharacter(m) and not catsOf(m.Name).kex then
				addTo("mobs", m, m)
			end
			return
		end
		local isPart, isModel = o:IsA("BasePart"), o:IsA("Model")
		if o.Name == "Log" then
			local p = isPart and o or o:FindFirstChildWhichIsA("BasePart")
			if p then addTo("logs", p, p) else retryLater(o, retried) end
		end
		if not (isPart or isModel) then return end
		local c = catsOf(o.Name)
		if not (c.coin or c.chest or c.flower or c.tree) then return end
		if c.tree and isModel then
			local tr = findTrunk(o)
			if tr and tr:IsA("BasePart") then addTo("trees", tr, tr) else retryLater(o, retried) end
		end
		if c.coin then
			local p = partOf(o)
			if p then addTo("coins", p, p) else retryLater(o, retried) end
		end
		if c.chest then
			local skip = c.trunkName and o.Parent and isTree(o.Parent)
			if not skip then
				local p = partOf(o)
				if p then addTo("chests", p, p) else retryLater(o, retried) end
			end
		end
		if c.flower then
			local p = partOf(o)
			if p then addTo("flowers", p, p) else retryLater(o, retried) end
		end
	end

	-- dibangun bertahap (maks ~4 ms per frame) supaya game tidak patah-patah
	local function ensureIndex()
		if index.started then return end
		index.started = true
		connect(WS.DescendantAdded, function(o)
			if feat.alive then pcall(classify, o) end
		end)
		task.spawn(function()
			local queue, head = { WS }, 1
			local t0 = os.clock()
			setStatus("Indexing map...")
			while head <= #queue and feat.alive do
				local o = queue[head]
				queue[head] = false
				head += 1
				if o ~= WS then pcall(classify, o) end
				for _, ch in ipairs(o:GetChildren()) do queue[#queue + 1] = ch end
				index.count += 1
				if os.clock() - t0 > 0.004 then
					task.wait()
					t0 = os.clock()
				end
			end
			index.ready = true
			setStatus(("Map indexed (%d objects)"):format(index.count))
		end)
	end
	local function waitIndex(maxWait)
		ensureIndex()
		local w = 0
		while not index.ready and w < (maxWait or 4) and feat.alive do
			task.wait(0.1)
			w += 0.1
		end
	end

	-- buang objek yang sudah hilang dari daftar (ringan, tiap 10 detik)
	task.spawn(function()
		while feat.alive do
			task.wait(10)
			if index.ready then
				for cat, list in pairs(cache) do
					for i = #list, 1, -1 do
						local v = list[i]
						if not v.Parent then
							seen[cat][v] = nil
							table.remove(list, i)
						end
					end
				end
			end
		end
	end)

	-- target terdekat dari list cache; bl = blacklist sementara
	local function nearestFrom(list, range, bl, skipCarried)
		local hrp = getHRP()
		if not hrp then return nil end
		local now, best, bd = os.clock(), nil, math.huge
		for _, p in ipairs(list) do
			if p.Parent and not (bl and bl[p] and bl[p] > now) then
				local d = (p.Position - hrp.Position).Magnitude
				if d <= range and d < bd and not (skipCarried and isCar(p)) then
					best, bd = p, d
				end
			end
		end
		return best
	end

	local tB, lB, cB, chB, fB, lA = {}, {}, {}, {}, {}, {}
	local function nearestTrunk() return nearestFrom(cache.trees, S.treeRange, tB, false) end
	local function nearestLog() return nearestFrom(cache.logs, S.logRange, lB, true) end
	local function nearestCoin() return nearestFrom(cache.coins, S.coinRange, cB, false) end
	local function nearestChest() return nearestFrom(cache.chests, S.chestRange, chB, true) end
	local function nearestFlower() return nearestFrom(cache.flowers, S.flowerRange, fB, true) end

	local function hasNearLog()
		local hrp = getHRP()
		if not hrp then return false end
		for _, p in ipairs(cache.logs) do
			if p.Parent and (p.Position - hrp.Position).Magnitude <= S.logRange and not isCar(p) then return true end
		end
		return false
	end
	local function carriedLogs()
		local c = getChar()
		local o = {}
		if not c then return o end
		for _, d in ipairs(c:GetDescendants()) do
			if d.Name == "Log" and (d:IsA("BasePart") or d:IsA("Model")) then table.insert(o, d) end
		end
		return o
	end

	-- mob / hewan / nenek / hantu dari cache
	local function alive(m)
		local h = m.Parent and m:FindFirstChildOfClass("Humanoid")
		return h and h.Health > 0 and not Players:GetPlayerFromCharacter(m)
	end
	local function nearestMob(range, filter)
		local hrp = getHRP()
		if not hrp then return nil end
		local best, bd = nil, math.huge
		for _, m in ipairs(cache.mobs) do
			if alive(m) and (not filter or filter(string.lower(m.Name))) then
				local p = tgtPart(m)
				if p then
					local d = (p.Position - hrp.Position).Magnitude
					if d <= range and d < bd then best, bd = m, d end
				end
			end
		end
		return best
	end
	local function nearestAnyMob(range) return nearestMob(range, nil) end
	local function nearestAnimal() return nearestMob(S.animalRange, function(nm) return matchAny(nm, AN) end) end
	local function nearestGrandma() return nearestMob(500, function(nm) return matchAny(nm, GK) end) end
	local function nearestGhost() return nearestMob(500, function(nm) return matchAny(nm, GH) end) end

	-- ===== INPUT / TOOL =====
	local HK = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine }
	local AXE = { "axe", "hatchet", "chainsaw", "saw", "blade", "chopper" }
	local SACK = { "sack", "bag", "satchel", "pack", "pouch" }
	local AXEEX = { "pick" }
	local heldAxe, cLT = nil, nil

	local function pressK(kc, h)
		VIM:SendKeyEvent(true, kc, false, game)
		task.wait(h or 0.08)
		VIM:SendKeyEvent(false, kc, false, game)
	end
	local function clickAt(p, h)
		pcall(function() VIM:SendMouseMoveEvent(p.X, p.Y, game) end)
		task.wait(0.015)
		VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 0)
		task.wait(h or 0.06)
		VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 0)
	end
	local function clickP(p, h)
		local cam = WS.CurrentCamera
		if not cam or not p or not p.Parent then return false end
		local pos, on = cam:WorldToViewportPoint(p.Position)
		if not on then return false end
		clickAt(pos, h)
		return true
	end
	local function fireP(root, kws)
		if not root then return false end
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("ProximityPrompt") and d.Enabled then
				local at = (d.ActionText or ""):lower()
				local ot = (d.ObjectText or ""):lower()
				local m = false
				for _, kw in ipairs(kws) do
					if at:find(kw, 1, true) or ot:find(kw, 1, true) then m = true break end
				end
				if m then
					pcall(function() d:InputHoldBegin() end)
					task.wait(math.max(d.HoldDuration, 0.05) + 0.03)
					pcall(function() d:InputHoldEnd() end)
					return true
				end
			end
		end
		return false
	end
	local function clickGUI(kws)
		for _, d in ipairs(playerGui:GetDescendants()) do
			if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Visible and not d:IsDescendantOf(gui) then
				local nm = (d.Name or ""):lower()
				local tx = d:IsA("TextButton") and (d.Text or ""):lower() or ""
				local m = false
				for _, kw in ipairs(kws) do
					if nm:find(kw, 1, true) or tx:find(kw, 1, true) then m = true break end
				end
				if m and d.AbsoluteSize.X > 4 and d.AbsoluteSize.Y > 4 then
					local c = d.AbsolutePosition + d.AbsoluteSize * 0.5
					VIM:SendMouseButtonEvent(c.X, c.Y, 0, true, game, 0)
					task.wait(0.05)
					VIM:SendMouseButtonEvent(c.X, c.Y, 0, false, game, 0)
					return true
				end
			end
		end
		return false
	end
	local function tryTouch(p)
		local h = getHRP()
		if not h or not p or not p.Parent then return false end
		return pcall(function()
			firetouchinterest(h, p, 0)
			task.wait(0.03)
			firetouchinterest(h, p, 1)
		end)
	end

	local function snapT()
		local s = {}
		local c = getChar()
		if c then for _, d in ipairs(c:GetChildren()) do if d:IsA("Tool") then s[d] = true end end end
		local bp = player:FindFirstChild("Backpack")
		if bp then for _, d in ipairs(bp:GetChildren()) do if d:IsA("Tool") then s[d] = true end end end
		return s
	end
	local function diffT(b)
		local n = {}
		local c = getChar()
		if c then for _, d in ipairs(c:GetChildren()) do if d:IsA("Tool") and not b[d] then table.insert(n, d) end end end
		local bp = player:FindFirstChild("Backpack")
		if bp then for _, d in ipairs(bp:GetChildren()) do if d:IsA("Tool") and not b[d] then table.insert(n, d) end end end
		return n
	end

	local function toolMatch(t, kws, ex)
		local nm = norm(t.Name)
		if ex then for _, e in ipairs(ex) do if nm:find(e, 1, true) then return false end end end
		for _, k in ipairs(kws) do if nm:find(k, 1, true) then return true end end
		return false
	end
	local function equipHotbar(t)
		local bp = player:FindFirstChild("Backpack")
		if not bp then return false end
		local i = 0
		for _, c in ipairs(bp:GetChildren()) do
			if c:IsA("Tool") then
				i += 1
				if c == t and i <= 9 then pressK(HK[i], 0.05) return true end
			end
		end
		return false
	end
	local function equipKws(kws, ex)
		local c, h = getChar(), getHum()
		if not c or not h then return nil end
		for _, ch in ipairs(c:GetChildren()) do
			if ch:IsA("Tool") and toolMatch(ch, kws, ex) then return ch end
		end
		local bp = player:FindFirstChild("Backpack")
		if not bp then return nil end
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") and toolMatch(t, kws, ex) then
				h:EquipTool(t)
				task.wait(0.06)
				if t.Parent == c then return t end
				equipHotbar(t)
				task.wait(0.06)
				if t.Parent == c then return t end
			end
		end
		return nil
	end
	local function equipAny(t)
		local c, h = getChar(), getHum()
		if not t or not c or not h then return false end
		if t.Parent == c then return true end
		if t.Parent and t.Parent:IsA("Backpack") then
			h:EquipTool(t)
			task.wait(0.06)
			if t.Parent == c then return true end
			equipHotbar(t)
			task.wait(0.06)
			return t.Parent == c
		end
		return false
	end
	local function equipSack() return equipKws(SACK, nil) end

	local function forceEquip(t)
		local c, h = getChar(), getHum()
		if not t or not c or not h then return false end
		if t.Parent == c then return true end
		if not t.Parent then return false end
		pcall(function() h:EquipTool(t) end)
		task.wait(0.1)
		if t.Parent == c then return true end
		pressK(Enum.KeyCode.One, 0.05)
		task.wait(0.15)
		if t.Parent == c then return true end
		for _, k in ipairs(HK) do
			if t.Parent == c then break end
			if k ~= Enum.KeyCode.One then pressK(k, 0.05) task.wait(0.15) end
		end
		if t.Parent == c then return true end
		equipHotbar(t)
		task.wait(0.12)
		return t.Parent == c
	end

	local function ensureAxe()
		local c = getChar()
		if not c then return nil end
		if heldAxe and heldAxe.Parent == c then return heldAxe end
		local t = nil
		for _, ch in ipairs(c:GetChildren()) do
			if ch:IsA("Tool") and toolMatch(ch, AXE, AXEEX) then t = ch break end
		end
		local bp = player:FindFirstChild("Backpack")
		if not t and bp then
			for _, x in ipairs(bp:GetChildren()) do
				if x:IsA("Tool") and toolMatch(x, AXE, AXEEX) then t = x break end
			end
		end
		if not t then
			for _, ch in ipairs(c:GetChildren()) do
				if ch:IsA("Tool") and not toolMatch(ch, SACK, nil) then t = ch break end
			end
		end
		if not t and bp then
			for _, x in ipairs(bp:GetChildren()) do
				if x:IsA("Tool") and not toolMatch(x, SACK, nil) then t = x break end
			end
		end
		if not t then return nil end
		if forceEquip(t) then
			heldAxe = t
			task.wait(0.12)
			return t
		end
		return nil
	end

	local function swingAxe(tr)
		local c = getChar()
		if not c then return false end
		local t = ensureAxe()
		if not t then return false end
		if t.Parent ~= c then
			heldAxe = nil
			t = ensureAxe()
			if not t or t.Parent ~= c then return false end
		end
		local cam = WS.CurrentCamera
		local cp = Vector2.new(0, 0)
		if cam then
			cp = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
			if tr and tr.Parent then
				local p = cam:WorldToViewportPoint(tr.Position)
				cp = Vector2.new(p.X, p.Y)
			end
		end
		pcall(function()
			VIM:SendMouseMoveEvent(cp.X, cp.Y, game)
			task.wait(0.02)
			VIM:SendMouseButtonEvent(cp.X, cp.Y, 0, true, game, 0)
			task.wait(0.09)
			VIM:SendMouseButtonEvent(cp.X, cp.Y, 0, false, game, 0)
		end)
		pcall(function() t:Activate() end)
		pcall(function() mouse1click() end)
		pcall(function() mouse1press() task.wait(0.08) mouse1release() end)
		return true
	end

	-- ===== AUTO CHOP =====
	local function chopCF(tr)
		local hrp = getHRP()
		if not hrp then return nil end
		local dir = hrp.Position - tr.Position
		dir = Vector3.new(dir.X, 0, dir.Z)
		if dir.Magnitude < 0.1 then
			local lv = tr.CFrame.LookVector
			dir = Vector3.new(lv.X, 0, lv.Z)
			if dir.Magnitude < 0.05 then dir = Vector3.new(1, 0, 0) end
		end
		dir = dir.Unit
		local r = math.max(tr.Size.X, tr.Size.Z) * 0.5
		local dist = math.clamp(r + S.standGap, 1.5, 5)
		local by = tr.Position.Y - (tr.Size.Y * 0.5)
		local st = Vector3.new(tr.Position.X + dir.X * dist, by + 3, tr.Position.Z + dir.Z * dist)
		return CFrame.lookAt(st, Vector3.new(tr.Position.X, st.Y, tr.Position.Z))
	end

	local MAXS = 30
	local function chopTree(tr)
		local sw = 0
		heldAxe = nil
		while S.chop and feat.alive and not S.paused and sw < MAXS do
			if not tr or not tr.Parent then heldAxe = nil return true end
			local hrp = getHRP()
			if not hrp then return false end
			local sc = chopCF(tr)
			if sc then
				if S.lockPos then
					if (hrp.Position - sc.Position).Magnitude > 2 then hrp.CFrame = sc task.wait(0.08) end
				elseif (tr.Position - hrp.Position).Magnitude > 12 then
					hrp.CFrame = sc
					task.wait(0.08)
				end
			end
			local cam = WS.CurrentCamera
			if cam and tr.Parent then
				pcall(function() cam.CFrame = CFrame.lookAt(cam.CFrame.Position, tr.Position) end)
				task.wait(0.02)
			end
			if not swingAxe(tr) then
				heldAxe = nil
				task.wait(0.25)
			else
				sw += 1
				local par = tr.Parent
				if par and par:IsA("Model") then fireP(par, { "chop", "hit", "cut", "tree", "swing" }) end
				task.wait(0.22)
				if heldAxe and heldAxe.Parent ~= getChar() then heldAxe = nil end
			end
		end
		heldAxe = nil
		return (tr and not tr.Parent) or false
	end

	-- ===== AUTO BAG =====
	local P1 = { "pick", "take", "collect", "grab", "log", "wood", "ambil" }
	local P2 = { "store", "put", "bag", "sack", "wood", "simpan", "masuk", "deposit" }
	local PG2 = { "store", "bag", "sack", "simpan" }

	local function faceTo(p, dist)
		local hrp = getHRP()
		if not hrp then return end
		local dir = hrp.Position - p.Position
		dir = Vector3.new(dir.X, 0, dir.Z)
		if dir.Magnitude < 0.05 then dir = Vector3.new(1, 0, 0) end
		dir = dir.Unit
		local st = p.Position + dir * dist + Vector3.new(0, 2.5, 0)
		hrp.CFrame = CFrame.lookAt(st, Vector3.new(p.Position.X, st.Y, p.Position.Z))
	end

	local function pickLog(l)
		if not l or not l.Parent then return true end
		faceTo(l, 2.2)
		task.wait(0.08)
		clickP(l, 0.07)
		task.wait(0.05)
		if l.Parent and not isCar(l) then pressK(Enum.KeyCode.E, 0.06) task.wait(0.04) end
		if l.Parent and not isCar(l) then pressK(Enum.KeyCode.F, 0.12) task.wait(0.04) end
		if l.Parent and not isCar(l) then fireP(l, P1) task.wait(0.05) end
		if l.Parent and not isCar(l) then tryTouch(l) task.wait(0.05) end
		return (not l.Parent) or isCar(l)
	end

	local function storeLogs()
		if #carriedLogs() == 0 then return true end
		local s = equipSack()
		if not s then return false end
		task.wait(0.06)
		clickGUI(PG2) task.wait(0.05)
		fireP(getChar(), P2) task.wait(0.04)
		fireP(s, P2) task.wait(0.04)
		pressK(Enum.KeyCode.F, 0.18) task.wait(0.06)
		if #carriedLogs() > 0 then
			clickGUI(PG2) task.wait(0.04)
			pressK(Enum.KeyCode.F, 0.26) task.wait(0.06)
		end
		if #carriedLogs() > 0 then
			for _, c in ipairs(carriedLogs()) do
				local p = c:IsA("BasePart") and c or c:FindFirstChildWhichIsA("BasePart")
				if p then clickP(p, 0.06) end
				task.wait(0.04)
			end
		end
		return #carriedLogs() == 0
	end

	-- ===== AUTO COIN / FLOWER =====
	local CP = { "coin", "collect", "pick", "grab", "take", "ambil" }
	local FP = { "flower", "pick", "collect", "grab", "take", "pluck", "harvest", "ambil" }

	local function collectItem(p, kws, clickSize)
		if not p or not p.Parent then return true end
		local hrp = getHRP()
		if not hrp then return false end
		hrp.CFrame = CFrame.new(p.Position + Vector3.new(0, 2.5, 0))
		task.wait(0.07)
		tryTouch(p) task.wait(0.04)
		if p.Parent then
			local root = (p.Parent and p.Parent:IsA("Model")) and p.Parent or p
			local pr = root:FindFirstChildWhichIsA("ProximityPrompt", true) or p:FindFirstChildWhichIsA("ProximityPrompt", true)
			if pr and pr.Enabled then
				pcall(function() pr:InputHoldBegin() end)
				task.wait(math.max(pr.HoldDuration, 0.05) + 0.03)
				pcall(function() pr:InputHoldEnd() end)
				task.wait(0.03)
			end
		end
		if p.Parent then clickP(p, clickSize) task.wait(0.03) end
		if p.Parent then pressK(Enum.KeyCode.E, 0.05) task.wait(0.03) end
		if p.Parent then pressK(Enum.KeyCode.F, 0.08) task.wait(0.03) end
		if p.Parent then
			local root = (p.Parent and p.Parent:IsA("Model")) and p.Parent or p
			fireP(root, kws)
			task.wait(0.03)
		end
		if p.Parent then tryTouch(p) task.wait(0.03) end
		if p.Parent then clickP(p, 0.05) end
		return not p.Parent
	end

	-- ===== AUTO CHEST =====
	local CHP = { "open", "chest", "crate", "take", "collect", "unlock", "loot", "grab", "buka", "ambil" }
	local CHG = { "open", "chest", "loot", "claim", "take", "buka" }

	local function isChestOpened(p, ps)
		if not p or not p.Parent then return true end
		if ps then
			local pr = ps.prompt
			if pr and pr.Parent and pr.Enabled ~= ps.enabled then return true end
		end
		return false
	end

	local function pickChestTool(p)
		if not p or not p.Parent then return false end
		local t = p:FindFirstAncestorOfClass("Tool") or (p.Parent and p.Parent:FindFirstAncestorOfClass("Tool"))
		if not t then return false end
		tryTouch(p) task.wait(0.05)
		clickP(p, 0.08) task.wait(0.05)
		pressK(Enum.KeyCode.E, 0.07) task.wait(0.05)
		pressK(Enum.KeyCode.F, 0.1) task.wait(0.05)
		fireP(t, CHP) task.wait(0.05)
		if t.Parent and t.Parent:IsA("Backpack") then
			equipAny(t)
			return true
		end
		return false
	end

	local function openChest(p)
		if not p or not p.Parent then return true end
		if not getHRP() then return false end
		if pickChestTool(p) then return true end
		faceTo(p, 2.4)
		task.wait(0.08)
		local b = snapT()
		local root = p
		if p.Parent and p.Parent:IsA("Model") then root = p.Parent end
		local ps = nil
		do
			local pr = root:FindFirstChildWhichIsA("ProximityPrompt", true) or p:FindFirstChildWhichIsA("ProximityPrompt", true)
			if pr then ps = { prompt = pr, enabled = pr.Enabled } end
		end
		local function done() return (not p.Parent) or isChestOpened(p, ps) end
		if ps and ps.prompt and ps.prompt.Enabled then
			local pr = ps.prompt
			pcall(function() pr:InputHoldBegin() end)
			task.wait(math.max(pr.HoldDuration, 0.06) + 0.04)
			pcall(function() pr:InputHoldEnd() end)
			task.wait(0.08)
		end
		if not done() then tryTouch(p) task.wait(0.04) fireP(root, CHP) task.wait(0.04) end
		if not done() and p.Parent then clickP(p, 0.07) task.wait(0.05) end
		if not done() then
			if p.Parent then pressK(Enum.KeyCode.E, 0.08) task.wait(0.04) end
			if p.Parent then pressK(Enum.KeyCode.F, 0.12) task.wait(0.04) end
		end
		if not done() then clickGUI(CHG) task.wait(0.06) end
		if not done() and p.Parent then
			fireP(root, CHP) task.wait(0.05)
			pressK(Enum.KeyCode.F, 0.2) task.wait(0.05)
			clickGUI(CHG) task.wait(0.05)
		end
		if S.equipReward then
			task.wait(0.15)
			local nt = diffT(b)
			local function pickBest(ts)
				for _, kws in ipairs({ AXE, SACK }) do
					for _, x in ipairs(ts) do
						if x.Parent and toolMatch(x, kws, nil) then return x end
					end
				end
				return ts[#ts]
			end
			if #nt > 0 then
				local bs = pickBest(nt)
				if bs then equipAny(bs) task.wait(0.1) end
			end
			if (not p.Parent) and #nt == 0 then
				task.wait(0.35)
				local af = snapT()
				local ex = {}
				for x in pairs(af) do
					if not b[x] and x.Parent then table.insert(ex, x) end
				end
				if #ex > 0 then
					local bs = pickBest(ex)
					if bs then equipAny(bs) task.wait(0.1) end
				end
			end
		end
		return (not p.Parent) or isChestOpened(p, ps)
	end

	-- ===== KILL =====
	local KP = { "attack", "hit", "kill", "damage", "bite", "scratch", "serang", "pukul" }
	local function performKill(m, allowTP)
		if not m or not m.Parent then return true end
		local h = m:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 then return true end
		local tp = tgtPart(m)
		if not tp then return false end
		local hrp = getHRP()
		if not hrp then return false end
		if allowTP then
			local dir = hrp.Position - tp.Position
			dir = Vector3.new(dir.X, 0, dir.Z)
			if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
			dir = dir.Unit
			local st = tp.Position + dir * 2.5 + Vector3.new(0, 2, 0)
			hrp.CFrame = CFrame.lookAt(st, tp.Position)
			task.wait(0.05)
			heldAxe = nil
			pressK(Enum.KeyCode.One, 0.05)
			task.wait(0.12)
			local c = getChar()
			local eq = false
			if c then
				for _, ch in ipairs(c:GetChildren()) do
					if ch:IsA("Tool") and toolMatch(ch, AXE, AXEEX) then eq = true break end
				end
			end
			if not eq then ensureAxe() task.wait(0.05) end
		else
			local cam = WS.CurrentCamera
			if cam then pcall(function() cam.CFrame = CFrame.lookAt(cam.CFrame.Position, tp.Position) end) end
		end
		local ok = swingAxe(tp)
		if not ok then
			local c = getChar()
			if c then
				for _, ch in ipairs(c:GetChildren()) do
					if ch:IsA("Tool") then
						pcall(function() ch:Activate() end)
						pcall(function() mouse1click() end)
						break
					end
				end
			end
		end
		fireP(m, KP)
		local dead = (not h.Parent) or h.Health <= 0
		if dead then stats.kills += 1 end
		return dead
	end

	-- ===== TELEPORT HELPER =====
	local basePosCache, baseChecked = nil, 0
	local function getBasePos()
		if basePosCache then return basePosCache end
		if os.clock() - baseChecked < 30 then return nil end
		baseChecked = os.clock()
		for _, d in ipairs(WS:GetDescendants()) do
			if d:IsA("SpawnLocation") then
				basePosCache = d.Position
				return basePosCache
			end
		end
		return nil
	end
	local VKW = { "volcano", "lava", "volcanic", "magma", "crater" }
	local function findVolc()
		local best, bd = nil, math.huge
		local hrp = getHRP()
		for _, d in ipairs(WS:GetDescendants()) do
			if d:IsA("BasePart") or d:IsA("Model") then
				if matchAny(d.Name:lower(), VKW) then
					local p = partOf(d)
					if p and hrp then
						local dd = (p.Position - hrp.Position).Magnitude
						if dd < bd then best, bd = p, dd end
					elseif p and not best then
						best = p
					end
				end
			end
		end
		return best
	end
	local function otherPlayers()
		local l = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then table.insert(l, p.Name) end
		end
		if #l == 0 then table.insert(l, "(none)") end
		return l
	end
	local function bringItems(typ)
		local tgt = (S.bringTarget == "Base") and getBasePos() or (getHRP() and getHRP().Position)
		if not tgt then return 0 end
		waitIndex(4)
		local n = 0
		local function mv(it, check)
			if it and it.Parent and not (check and isCar(it)) then
				pcall(function() it.CFrame = CFrame.new(tgt + Vector3.new(math.random(-6, 6), 2, math.random(-6, 6))) end)
				n += 1
			end
		end
		if typ == "log" or typ == "all" then for _, x in ipairs(cache.logs) do mv(x, true) end end
		if typ == "coin" or typ == "all" then for _, x in ipairs(cache.coins) do mv(x, false) end end
		if typ == "chest" or typ == "all" then for _, x in ipairs(cache.chests) do mv(x, true) end end
		if typ == "flower" or typ == "all" then for _, x in ipairs(cache.flowers) do mv(x, true) end end
		return n
	end

	-- ===== STATISTIK LIVE =====
	task.spawn(function()
		while feat.alive do
			pcall(function()
				local txt = ("Trees: %d  |  Logs stored: %d  |  Coins: %d  |  Chests: %d  |  Flowers: %d  |  Kills: %d"):format(
					stats.trees, stats.logs, stats.coins, stats.chests, stats.flowers, stats.kills
				)
				if lblStats.Text ~= txt then lblStats.Text = txt end
			end)
			task.wait(0.5)
		end
	end)

	-- toggle loop yang juga menyalakan flag S dan scan awal
	local function flagLoop(flag, name, step, onStop)
		local runner = loopToggle(name, step, function()
			if onStop then onStop() end
			setStatus("Idle")
		end, function() ensureIndex() end)
		return function(on)
			S[flag] = on
			runner(on)
		end
	end
	local function setFlag(flag) return function(v) S[flag] = v end end
	local function secFmt(v) return string.format("%.2fs", v) end
	local function studFmt(v) return v .. " studs" end

	-- ===== AUTO CHOP =====
	local sChop = createCollapsible(sf, "Auto Chop", "Chop the nearest tree automatically").body
	createToggle(sChop, "Auto Chop", "Walk to the nearest tree and chop it down", false, flagLoop("chop", "Chop", function()
		if not getHRP() then return 0.3 end
		if S.bag and (hasNearLog() or #carriedLogs() > 0) then
			local w = 0
			while S.bag and feat.alive and (hasNearLog() or #carriedLogs() > 0) and w < 4 do
				task.wait(0.15)
				w += 0.15
			end
			if w < 4 then return S.chopDelay end
		end
		local tr = cLT
		if not tr or not tr.Parent then tr = nearestTrunk() cLT = tr end
		if not tr then
			setStatus("Auto Chop: no tree in range")
			return 0.4
		end
		setStatus("Chopping tree...")
		local fell = chopTree(tr)
		if fell then stats.trees += 1 end
		if not fell and tr and tr.Parent then tB[tr] = os.clock() + 10 end
		cLT = nil
		return S.chopDelay
	end, function() cLT = nil end))
	createToggle(sChop, "Lock Position", "Stay at the chopping spot while swinging", true, setFlag("lockPos"))
	createSlider(sChop, "Stand Gap", "Distance from the trunk while chopping", S.standGap, 1.5, 3.5, 0.1, studFmt, function(v) S.standGap = v end)
	createSlider(sChop, "Tree Range", "How far to look for trees", S.treeRange, 30, 500, 5, studFmt, function(v) S.treeRange = v end)
	createSlider(sChop, "Chop Delay", "Pause between trees", S.chopDelay, 0.05, 1, 0.05, secFmt, function(v) S.chopDelay = v end)
	createAction(sChop, "Chop Nearest Tree Once", "Chop one tree, then stop", "Chop", function(b)
		waitIndex(4)
		local tr = nearestTrunk()
		if not tr then setStatus("No tree in range") return end
		local prev = S.chop
		S.chop = true
		local fell = chopTree(tr)
		if fell then stats.trees += 1 end
		S.chop = prev
		feedback(b, fell and "Done" or "Failed", "Chop")
	end)

	-- ===== AUTO BAG =====
	local sBag = createCollapsible(sf, "Auto Bag", "Pick up logs and store them in the sack").body
	createToggle(sBag, "Auto Bag", "Pick up nearby logs and store them in your sack", false, flagLoop("bag", "Bag", function()
		if not getHum() then return 0.3 end
		local l = nearestLog()
		if l then
			setStatus("Picking up log...")
			local ok = pickLog(l)
			if ok then
				lA[l] = 0
			else
				lA[l] = (lA[l] or 0) + 1
				if lA[l] >= 5 then lB[l] = os.clock() + 10 lA[l] = 0 end
			end
			task.wait(0.05)
		end
		if #carriedLogs() > 0 then
			setStatus("Storing logs...")
			if storeLogs() then stats.logs += 1 end
			task.wait(0.06)
		end
		return S.bagDelay
	end))
	createSlider(sBag, "Log Range", "How far to look for logs", S.logRange, 20, 300, 5, studFmt, function(v) S.logRange = v end)
	createSlider(sBag, "Bag Delay", "Pause between pickups", S.bagDelay, 0.05, 0.8, 0.05, secFmt, function(v) S.bagDelay = v end)
	createAction(sBag, "Pick + Store Nearest Log", "Handle one log, then stop", "Run", function(b)
		waitIndex(4)
		local l = nearestLog()
		if l then pickLog(l) end
		if #carriedLogs() > 0 and storeLogs() then stats.logs += 1 end
		feedback(b, "Done", "Run")
	end)

	-- ===== AUTO COLLECT =====
	local sCol = createCollapsible(sf, "Auto Collect", "Coins, chests and flowers").body
	createToggle(sCol, "Auto Coin", "Teleport to nearby coins and collect them", false, flagLoop("coin", "Coin", function()
		if not getHum() then return 0.3 end
		local c = nearestCoin()
		if not c then return 0.3 end
		setStatus("Collecting coin...")
		if collectItem(c, CP, 0.05) then stats.coins += 1 cB[c] = nil else cB[c] = os.clock() + 8 end
		return S.coinDelay
	end))
	createSlider(sCol, "Coin Range", "How far to look for coins", S.coinRange, 30, 600, 10, studFmt, function(v) S.coinRange = v end)
	createSlider(sCol, "Coin Delay", "Pause between coins", S.coinDelay, 0.05, 0.8, 0.05, secFmt, function(v) S.coinDelay = v end)

	createToggle(sCol, "Auto Chest", "Open nearby chests and crates", false, flagLoop("chest", "Chest", function()
		if not getHum() then return 0.3 end
		local c = nearestChest()
		if not c then return 0.4 end
		setStatus("Opening chest...")
		if openChest(c) then
			stats.chests += 1
			chB[c] = c.Parent and (os.clock() + 30) or nil
		else
			chB[c] = os.clock() + 10
		end
		return S.chestDelay
	end))
	createToggle(sCol, "Auto Equip Reward", "Equip the best tool received from a chest", true, setFlag("equipReward"))
	createSlider(sCol, "Chest Range", "How far to look for chests", S.chestRange, 30, 800, 10, studFmt, function(v) S.chestRange = v end)
	createSlider(sCol, "Chest Delay", "Pause between chests", S.chestDelay, 0.05, 1, 0.05, secFmt, function(v) S.chestDelay = v end)

	createToggle(sCol, "Auto Flower", "Pick nearby flowers", false, flagLoop("flower", "Flower", function()
		if not getHum() then return 0.3 end
		local f = nearestFlower()
		if not f then return 0.3 end
		setStatus("Picking flower...")
		if collectItem(f, FP, 0.06) then stats.flowers += 1 fB[f] = nil else fB[f] = os.clock() + 8 end
		return S.flowerDelay
	end))
	createSlider(sCol, "Flower Range", "How far to look for flowers", S.flowerRange, 30, 600, 10, studFmt, function(v) S.flowerRange = v end)
	createSlider(sCol, "Flower Delay", "Pause between flowers", S.flowerDelay, 0.05, 0.8, 0.05, secFmt, function(v) S.flowerDelay = v end)

	createAction(sCol, "Collect Nearest Coin", "Collect one coin", "Collect", function(b)
		waitIndex(4)
		local c = nearestCoin()
		local ok = c and collectItem(c, CP, 0.05)
		if ok then stats.coins += 1 end
		feedback(b, ok and "Done" or "None", "Collect")
	end)
	createAction(sCol, "Open Nearest Chest", "Open one chest", "Open", function(b)
		waitIndex(4)
		local c = nearestChest()
		local ok = c and openChest(c)
		if ok then stats.chests += 1 end
		feedback(b, ok and "Done" or "None", "Open")
	end)
	createAction(sCol, "Collect Nearest Flower", "Pick one flower", "Collect", function(b)
		waitIndex(4)
		local f = nearestFlower()
		local ok = f and collectItem(f, FP, 0.06)
		if ok then stats.flowers += 1 end
		feedback(b, ok and "Done" or "None", "Collect")
	end)

	-- ===== COMBAT =====
	local sCom = createCollapsible(sf, "Combat", "Kill aura, animals, grandma and ghost").body
	createToggle(sCom, "Kill Aura", "Attack the nearest NPC in range without teleporting", false, flagLoop("aura", "Aura", function()
		if not getHum() then return 0.3 end
		local t = nearestAnyMob(S.auraRange)
		if not t then return 0.2 end
		performKill(t, false)
		return S.auraDelay
	end))
	createSlider(sCom, "Kill Aura Range", "Attack range", S.auraRange, 5, 200, 5, studFmt, function(v) S.auraRange = v end)
	createSlider(sCom, "Kill Aura Delay", "Pause between attacks", S.auraDelay, 0.05, 1, 0.05, secFmt, function(v) S.auraDelay = v end)

	createToggle(sCom, "Auto Kill Animals", "Teleport to wolves, bears, deer and more, then attack (hotbar slot 1)", false, flagLoop("animals", "Animals", function()
		if not getHum() then return 0.3 end
		local a = nearestAnimal()
		if not a then return 0.2 end
		setStatus("Hunting " .. a.Name)
		performKill(a, true)
		return S.animalDelay
	end))
	createSlider(sCom, "Animal Range", "How far to look for animals", S.animalRange, 30, 800, 10, studFmt, function(v) S.animalRange = v end)
	createSlider(sCom, "Animal Delay", "Pause between attacks", S.animalDelay, 0.05, 1, 0.05, secFmt, function(v) S.animalDelay = v end)

	createToggle(sCom, "Anti Grandma", "Teleport to grandma and attack her", false, flagLoop("grandma", "Grandma", function()
		if not getHum() then return 0.3 end
		local g = nearestGrandma()
		if not g then return 0.3 end
		performKill(g, true)
		return 0.2
	end))
	createToggle(sCom, "Anti Ghost / Shadow", "Teleport to ghosts and shadows and attack them", false, flagLoop("ghost", "Ghost", function()
		if not getHum() then return 0.3 end
		local g = nearestGhost()
		if not g then return 0.3 end
		performKill(g, true)
		return 0.2
	end))
	createAction(sCom, "Kill Nearest NPC", "Attack the closest NPC once", "Attack", function(b)
		waitIndex(4)
		local t = nearestAnyMob(S.auraRange * 2)
		if t then performKill(t, false) end
		feedback(b, t and "Done" or "None", "Attack")
	end)
	createAction(sCom, "Kill Nearest Animal", "Hunt the closest animal once", "Attack", function(b)
		waitIndex(4)
		local a = nearestAnimal()
		if a then performKill(a, true) end
		feedback(b, a and "Done" or "None", "Attack")
	end)

	-- ===== SURVIVAL =====
	local sSurv = createCollapsible(sf, "Survival", "Auto retreat, auto heal and experimental god mode").body
	local retreatPos, retreatSince, retreatCool = nil, 0, 0
	local lastHeal = 0
	local origHp = nil
	local HEAL_K = { "bandage", "medkit", "firstaid", "heal", "health", "potion", "syringe", "antidote" }
	local function hpPct()
		local h = getHum()
		if not h or h.MaxHealth <= 0 then return nil, nil end
		return h.Health / h.MaxHealth * 100, h
	end

	createToggle(sSurv, "Auto Retreat on Low HP", "Teleport to base when HP drops, farming pauses until you recover", false, loopToggle("Retreat", function()
		local pct, h = hpPct()
		local hrp = getHRP()
		if not pct or not hrp or h.Health <= 0 then
			S.paused = false
			return 0.3
		end
		if not S.paused then
			if pct < S.retreatAt and os.clock() >= retreatCool then
				local pos = getBasePos()
				if not pos then
					setStatus("Retreat: base not found")
					return 1
				end
				S.paused = true
				retreatPos = pos + Vector3.new(0, 5, 0)
				retreatSince = os.clock()
				hrp.CFrame = CFrame.new(retreatPos)
				setStatus(("HP %d%% - retreated to base"):format(pct))
			end
		else
			if pct >= S.recoverAt then
				S.paused = false
				setStatus("Recovered - farming resumed")
			elseif os.clock() - retreatSince > 120 then
				S.paused = false
				retreatCool = os.clock() + 20
				setStatus("Retreat timeout - farming resumed")
			elseif retreatPos and (hrp.Position - retreatPos).Magnitude > 8 then
				hrp.CFrame = CFrame.new(retreatPos)
			end
		end
		return 0.15
	end, function() S.paused = false end))
	createSlider(sSurv, "Retreat Below", "Retreat when HP falls under this value", S.retreatAt, 5, 90, 5, function(v) return v .. "%" end, function(v) S.retreatAt = v end)
	createSlider(sSurv, "Resume Above", "Go back to farming when HP is above this value", S.recoverAt, 30, 100, 5, function(v) return v .. "%" end, function(v) S.recoverAt = v end)

	createToggle(sSurv, "Auto Heal", "Use a bandage, medkit or potion when HP gets low", false, loopToggle("Heal", function()
		local pct, h = hpPct()
		if not pct or h.Health <= 0 then return 0.5 end
		if pct >= S.healAt then return 0.4 end
		if os.clock() - lastHeal < 2.5 then return 0.3 end
		lastHeal = os.clock()
		local t = equipKws(HEAL_K, nil)
		if not t then
			setStatus("Auto Heal: no healing item found")
			return 1
		end
		setStatus("Using " .. t.Name)
		pcall(function() t:Activate() end)
		local cam = WS.CurrentCamera
		if cam then clickAt(Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5), 0.08) end
		pcall(function() mouse1click() end)
		heldAxe = nil
		return 0.5
	end))
	createSlider(sSurv, "Heal Below", "Use a healing item when HP falls under this value", S.healAt, 10, 90, 5, function(v) return v .. "%" end, function(v) S.healAt = v end)

	createToggle(sSurv, "God Mode (Experimental)", "Client-side only: works only if the game trusts your HP. Auto Heal and Retreat cannot see your real HP while this is on", false, function(v)
		S.god = v
		local h = getHum()
		if v then
			if h and not origHp then origHp = h.MaxHealth end
		elseif h and origHp then
			h.MaxHealth = origHp
			h.Health = math.min(h.Health, origHp)
			origHp = nil
		end
	end)

	-- ===== TELEPORT =====
	local sTp = createCollapsible(sf, "Teleport", "Base, volcano, friends and item bring").body
	createAction(sTp, "TP to Base", "Teleport to the spawn point", "Teleport", function(b)
		local pos = getBasePos()
		local hrp = getHRP()
		local ok = pos and hrp
		if ok then hrp.CFrame = CFrame.new(pos + Vector3.new(0, 5, 0)) end
		feedback(b, ok and "Done" or "Not found", "Teleport")
	end)
	createAction(sTp, "TP to Volcano", "Teleport above the nearest volcano", "Teleport", function(b)
		local hrp = getHRP()
		local v = findVolc()
		local ok = hrp and v
		if ok then hrp.CFrame = CFrame.new(v.Position + Vector3.new(0, 25, 0)) end
		feedback(b, ok and "Done" or "Not found", "Teleport")
	end)

	local plrDropdown, plrApi = createDropdown(sTp, "Friend", "Player to teleport to", otherPlayers(), otherPlayers()[1], function(v) S.selPlayer = v end)
	S.selPlayer = otherPlayers()[1]
	local function refreshPlayers() if plrApi then plrApi.setOptions(otherPlayers()) end end
	connect(Players.PlayerAdded, function() task.defer(refreshPlayers) end)
	connect(Players.PlayerRemoving, function() task.defer(refreshPlayers) end)
	createAction(sTp, "TP to Friend", "Teleport to the selected player", "Teleport", function(b)
		local hrp = getHRP()
		local p = S.selPlayer ~= "" and Players:FindFirstChild(S.selPlayer)
		local th = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local ok = hrp and th
		if ok then hrp.CFrame = th.CFrame + Vector3.new(0, 3, 0) end
		feedback(b, ok and "Done" or "Failed", "Teleport")
	end)

	createDropdown(sTp, "Bring Target", "Where Bring moves the items", { "Me", "Base" }, S.bringTarget, function(v) S.bringTarget = v end)
	for _, it in ipairs({
		{ "Bring All Items", "all" }, { "Bring Logs", "log" }, { "Bring Coins", "coin" },
		{ "Bring Chests", "chest" }, { "Bring Flowers", "flower" },
	}) do
		createAction(sTp, it[1], "Move every matching item to the bring target", "Bring", function(b)
			local n = bringItems(it[2])
			setStatus("Brought " .. tostring(n) .. " item(s)")
			feedback(b, tostring(n), "Bring")
		end)
	end

	-- ===== MOVEMENT =====
	local sMove = createCollapsible(sf, "Movement", "Speed, jump, fly, noclip and more").body
	local orig = {}
	createToggle(sMove, "Speed Hack", "Keep your WalkSpeed at the value below", false, function(v)
		S.speedOn = v
		local h = getHum()
		if v then
			if h and orig.speed == nil then orig.speed = h.WalkSpeed end
		elseif h and orig.speed ~= nil then
			h.WalkSpeed = orig.speed
			orig.speed = nil
		end
	end)
	createSlider(sMove, "Walk Speed", "Speed used by Speed Hack", S.speed, 16, 300, 2, function(v) return v .. " st/s" end, function(v) S.speed = v end)
	createToggle(sMove, "Jump Power", "Keep your jump power at the value below", false, function(v)
		S.jumpOn = v
		local h = getHum()
		if v then
			if h and orig.jump == nil then orig.jump = { h.UseJumpPower, h.JumpPower } end
		elseif h and orig.jump then
			h.UseJumpPower = orig.jump[1]
			h.JumpPower = orig.jump[2]
			orig.jump = nil
		end
	end)
	createSlider(sMove, "Jump Value", "Power used by Jump Power", S.jump, 50, 400, 5, function(v) return tostring(v) end, function(v) S.jump = v end)

	local flyBV, flyBG
	local function stopFly()
		if flyBV then flyBV:Destroy() flyBV = nil end
		if flyBG then flyBG:Destroy() flyBG = nil end
	end
	local function startFly()
		stopFly()
		local hrp = getHRP()
		if not hrp then return end
		flyBV = create("BodyVelocity", { MaxForce = Vector3.new(1e5, 1e5, 1e5), Velocity = Vector3.zero, Parent = hrp })
		flyBG = create("BodyGyro", { MaxTorque = Vector3.new(1e5, 1e5, 1e5), P = 9000, D = 200, CFrame = hrp.CFrame, Parent = hrp })
	end
	local function moveInput()
		local cam = WS.CurrentCamera
		local look, right = Vector3.new(0, 0, -1), Vector3.new(1, 0, 0)
		if cam then
			look = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			right = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
			if look.Magnitude < 0.01 then look = Vector3.new(0, 0, -1) end
			look = look.Unit
			right = right.Unit
		end
		local dir = Vector3.zero
		if UIS:IsKeyDown(Enum.KeyCode.W) then dir += look end
		if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= look end
		if UIS:IsKeyDown(Enum.KeyCode.D) then dir += right end
		if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= right end
		if dir.Magnitude > 0 then return dir.Unit end
		local h = getHum()
		if h then
			local md = h.MoveDirection
			if md.Magnitude > 0.05 then
				local hh = Vector3.new(md.X, 0, md.Z)
				if hh.Magnitude > 0.01 then return hh.Unit end
			end
		end
		return Vector3.zero
	end
	createToggle(sMove, "Fly", "Fly with WASD, Space (up) and Ctrl or Shift (down); joystick on mobile", false, function(v)
		S.fly = v
		if v then startFly() else stopFly() end
	end)
	createSlider(sMove, "Fly Speed", "Speed used by Fly", S.flySpeed, 20, 400, 5, function(v) return v .. " st/s" end, function(v) S.flySpeed = v end)
	connect(RunService.RenderStepped, function()
		if not feat.alive or not S.fly then return end
		local hrp = getHRP()
		if not hrp then return end
		if not flyBV or flyBV.Parent ~= hrp then startFly() end
		if not flyBV or not flyBG then return end
		local dir = moveInput()
		if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0, 1, 0) end
		if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.new(0, 1, 0) end
		if dir.Magnitude > 0 then dir = dir.Unit * S.flySpeed end
		flyBV.Velocity = dir
		local cam = WS.CurrentCamera
		if cam then
			local lk = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			if lk.Magnitude > 0.01 then flyBG.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + lk.Unit) end
		end
	end)

	local ncParts = setmetatable({}, { __mode = "k" })
	local function restoreNoclip()
		for p in pairs(ncParts) do
			if typeof(p) == "Instance" and p.Parent then p.CanCollide = true end
		end
		ncParts = setmetatable({}, { __mode = "k" })
	end
	createToggle(sMove, "Noclip", "Walk through walls and objects", false, function(v)
		S.noclip = v
		if not v then restoreNoclip() end
	end)
	local ncList, ncT, ncChar = {}, 0, nil
	connect(RunService.Stepped, function()
		if not feat.alive or not S.noclip then return end
		local c = getChar()
		if not c then return end
		if c ~= ncChar or os.clock() - ncT > 1 then
			ncChar, ncT = c, os.clock()
			ncList = {}
			for _, d in ipairs(c:GetDescendants()) do
				if d:IsA("BasePart") then table.insert(ncList, d) end
			end
		end
		for _, d in ipairs(ncList) do
			if d.Parent and d.CanCollide then
				ncParts[d] = true
				d.CanCollide = false
			end
		end
	end)

	createToggle(sMove, "Infinite Jump", "Jump again in mid-air (hold Space to keep jumping)", false, setFlag("infJump"))
	connect(UIS.JumpRequest, function()
		if not feat.alive or not S.infJump then return end
		local h = getHum()
		if h then task.defer(function() pcall(function() h:ChangeState(Enum.HumanoidStateType.Jumping) end) end) end
	end)

	createToggle(sMove, "Anti Gravity", "Cancel falling speed so you float down gently", false, function(v)
		S.antiGrav = v
		if not v then
			local hrp = getHRP()
			if hrp then pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end) end
		end
	end)

	-- enforcer speed / jump / anti gravity / hold-space jump
	connect(RunService.Heartbeat, function()
		if not feat.alive then return end
		if not (S.god or S.speedOn or S.jumpOn or S.infJump or S.antiGrav) then return end
		local h = getHum()
		if not h then return end
		if S.god then
			if h.MaxHealth < 1e6 then h.MaxHealth = 1e6 end
			if h.Health < h.MaxHealth then h.Health = h.MaxHealth end
		end
		if S.speedOn and h.WalkSpeed ~= S.speed then h.WalkSpeed = S.speed end
		if S.jumpOn then
			if not h.UseJumpPower then h.UseJumpPower = true end
			if h.JumpPower ~= S.jump then h.JumpPower = S.jump end
		end
		if S.infJump and UIS:IsKeyDown(Enum.KeyCode.Space) then
			pcall(function() h:ChangeState(Enum.HumanoidStateType.Jumping) end)
		end
		if S.antiGrav then
			local hrp = getHRP()
			if hrp then
				local v = hrp.AssemblyLinearVelocity
				if v.Y < 0 then hrp.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z) end
			end
		end
	end)

	-- ===== MAP REVEAL =====
	local sRev = createCollapsible(sf, "Reveal Map", "Fly a spiral to uncover the whole map").body
	local rS = { center = nil, angle = 0, radius = 0 }
	local function revealCenter()
		if S.revealSpawn then
			local b = getBasePos()
			if b then return b end
		end
		local hrp = getHRP()
		return hrp and hrp.Position or Vector3.zero
	end
	createToggle(sRev, "Auto Reveal (Spiral)", "Spiral outward from the center; turn off to return", false, function(v)
		S.reveal = v
		if v then
			rS.center = revealCenter()
			rS.angle = 0
			rS.radius = S.revealStart
		else
			local ctr = rS.center
			rS.center = nil
			local hrp = getHRP()
			if hrp and ctr then hrp.CFrame = CFrame.new(ctr + Vector3.new(0, 20, 0)) end
		end
	end)
	createToggle(sRev, "Center at Spawn", "Use the spawn point as the spiral center", true, setFlag("revealSpawn"))
	createSlider(sRev, "Height", "Flight height", S.revealHeight, 30, 600, 10, studFmt, function(v) S.revealHeight = v end)
	createSlider(sRev, "Max Radius", "Outermost circle", S.revealMax, 100, 2000, 50, studFmt, function(v) S.revealMax = v end)
	createSlider(sRev, "Start Radius", "Innermost circle", S.revealStart, 5, 100, 5, studFmt, function(v) S.revealStart = v end)
	createSlider(sRev, "Expand per Turn", "Radius growth each lap", S.revealExpand, 5, 100, 1, studFmt, function(v) S.revealExpand = v end)
	createSlider(sRev, "Angle Speed", "How fast you circle", S.revealAngle, 0.5, 8, 0.1, function(v) return string.format("%.1f rad/s", v) end, function(v) S.revealAngle = v end)
	connect(RunService.RenderStepped, function(dt)
		if not feat.alive or not S.reveal or not rS.center or S.paused then return end
		local hrp = getHRP()
		if not hrp then return end
		rS.angle += dt * S.revealAngle
		if rS.angle >= math.pi * 2 then
			rS.angle -= math.pi * 2
			rS.radius += S.revealExpand
		end
		if rS.radius > S.revealMax then
			rS.radius = S.revealStart
			rS.angle = 0
		end
		local pos = Vector3.new(rS.center.X + math.cos(rS.angle) * rS.radius, rS.center.Y + S.revealHeight, rS.center.Z + math.sin(rS.angle) * rS.radius)
		hrp.CFrame = CFrame.new(pos)
		pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
	end)

	-- ===== VISUALS =====
	local sVis = createCollapsible(sf, "Visuals", "ESP and fullbright").body
	local espFolder = Instance.new("Folder")
	espFolder.Name = "TR_ESP"
	espFolder.Parent = playerGui
	local espTags = {}
	local function dropTag(k)
		local t = espTags[k]
		if t then
			pcall(function()
				t.bb:Destroy()
				if t.hl then t.hl:Destroy() end
			end)
			espTags[k] = nil
		end
	end
	local function clearEsp()
		for k in pairs(espTags) do dropTag(k) end
	end
	local function tagUpsert(want, adornee, text, col, hl)
		if not adornee or not adornee.Parent then return end
		want[adornee] = true
		local t = espTags[adornee]
		if t and t.bb.Parent then
			if t.lbl.Text ~= text then t.lbl.Text = text end
			return
		end
		local hlObj = nil
		if hl then
			hlObj = create("Highlight", {
				Adornee = adornee, FillColor = col, OutlineColor = col, FillTransparency = 0.7, OutlineTransparency = 0.2,
				DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Parent = espFolder,
			})
		end
		local bb = create("BillboardGui", {
			Adornee = adornee, Size = UDim2.fromOffset(150, 22), StudsOffset = Vector3.new(0, 2.5, 0), AlwaysOnTop = true, Parent = espFolder,
		})
		local lbl = create("TextLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.4, BackgroundColor3 = Color3.fromRGB(20, 23, 30),
			TextColor3 = col, TextScaled = true, Font = Enum.Font.GothamBold, Text = text, Parent = bb,
		})
		espTags[adornee] = { bb = bb, lbl = lbl, hl = hlObj }
	end
	local function espNearest(list, check, maker)
		local hrp = getHRP()
		if not hrp then return end
		local arr = {}
		for _, p in ipairs(list) do
			if p.Parent and check(p) then
				local pp = p:IsA("Model") and (tgtPart(p) or p.PrimaryPart) or p
				if pp then
					local d = (pp.Position - hrp.Position).Magnitude
					if d <= S.espRange then table.insert(arr, { p, d }) end
				end
			end
		end
		table.sort(arr, function(a, b) return a[2] < b[2] end)
		for i = 1, math.min(#arr, 40) do maker(arr[i][1], arr[i][2]) end
	end

	createToggle(sVis, "ESP Master Switch", "Turn all ESP overlays on or off", false, function(v)
		S.esp = v
		if v then ensureIndex() end
	end)
	createToggle(sVis, "ESP Chests", "Show chests and crates with distance", false, setFlag("espChests"))
	createToggle(sVis, "ESP Animals & NPCs", "Show animals and NPCs with distance", false, setFlag("espMobs"))
	createToggle(sVis, "ESP Players", "Highlight other players", false, setFlag("espPlayers"))
	createSlider(sVis, "ESP Range", "Maximum distance for ESP labels", S.espRange, 50, 1000, 10, studFmt, function(v) S.espRange = v end)

	task.spawn(function()
		while feat.alive do
			if S.esp then
				pcall(function()
					local want = {}
					if S.espChests then
						espNearest(cache.chests, function(p) return not isCar(p) end, function(p, d)
							local ad = (p.Parent and p.Parent:IsA("Model")) and p.Parent or p
							tagUpsert(want, ad, ("%s [%dm]"):format(p.Name, d), Color3.fromRGB(206, 178, 92), false)
						end)
					end
					if S.espMobs then
						espNearest(cache.mobs, alive, function(m, d)
							tagUpsert(want, m, ("%s [%dm]"):format(m.Name, d), Color3.fromRGB(204, 102, 112), false)
						end)
					end
					if S.espPlayers then
						for _, p in ipairs(Players:GetPlayers()) do
							if p ~= player and p.Character then tagUpsert(want, p.Character, p.DisplayName, Color3.fromRGB(118, 126, 214), true) end
						end
					end
					for k in pairs(espTags) do
						if not want[k] then dropTag(k) end
					end
				end)
			elseif next(espTags) then
				clearEsp()
			end
			task.wait(1)
		end
	end)

	local savedLight = nil
	createToggle(sVis, "Fullbright & No Fog", "Remove darkness, shadows and fog (great at night)", false, loopToggle("Fullbright", function()
		Lighting.Brightness = 3
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.new(1, 1, 1)
		Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
		Lighting.FogEnd = 1e6
		local atm = Lighting:FindFirstChildOfClass("Atmosphere")
		if atm then atm.Density = 0 end
		return 1
	end, function()
		if savedLight then
			Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = savedLight.b, savedLight.a, savedLight.o
			Lighting.GlobalShadows, Lighting.FogEnd = savedLight.s, savedLight.f
			local atm = Lighting:FindFirstChildOfClass("Atmosphere")
			if atm and savedLight.d then atm.Density = savedLight.d end
			savedLight = nil
			fullbrightOriginal = nil
		end
	end, function()
		if not savedLight then
			local atm = Lighting:FindFirstChildOfClass("Atmosphere")
			savedLight = {
				b = Lighting.Brightness, a = Lighting.Ambient, o = Lighting.OutdoorAmbient,
				s = Lighting.GlobalShadows, f = Lighting.FogEnd, d = atm and atm.Density or nil,
			}
			fullbrightOriginal = { savedLight.b, savedLight.a, savedLight.o }
		end
	end))

	-- ===== CLASS =====
	local sCls = createCollapsible(sf, "Class", "Equip one of your owned classes").body
	local CL = { "Warrior", "Lumberjack", "Explorer", "Medic", "Camper", "Scavenger", "Poison Master", "Firebrand", "Bunny", "Nightcrawler", "Egg Hunter", "Mammoth", "Alien", "Woodsman", "Feaster", "Elemental", "Grenadier", "Gunslinger", "Santa's Helper", "Engineer", "Gambler", "Vampire", "Assassin", "Cyborg", "Base Defender", "Ranger", "Chef" }
	local BAD = { "buy", "unlock", "purchase", "shop", "free", "give", "own", "grant" }
	local remoteCache, remoteT = {}, -100
	local function equipRemotes()
		if os.clock() - remoteT < 30 then return remoteCache end
		remoteT = os.clock()
		local f = {}
		for _, d in ipairs(RepSrv:GetDescendants()) do
			if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
				local nm = d.Name:lower()
				if not matchAny(nm, BAD) and matchAny(nm, { "equip", "select", "class" }) then table.insert(f, d) end
			end
		end
		remoteCache = f
		return f
	end
	local function equipClass(cn)
		local rs = equipRemotes()
		if #rs == 0 then return false, "No equip remote found" end
		for _, rm in ipairs(rs) do
			for _, args in ipairs({ { cn }, { "Equip", cn } }) do
				if rm:IsA("RemoteEvent") then
					pcall(function() rm:FireServer(table.unpack(args)) end)
				else
					pcall(function() rm:InvokeServer(table.unpack(args)) end)
				end
			end
			task.wait(0.03)
		end
		return true, "Equip sent: " .. cn .. " (" .. #rs .. " remote)"
	end
	createDropdown(sCls, "Class", "Only classes you already own can be equipped", CL, S.className, function(v) S.className = v end)
	createAction(sCls, "Equip Class Now", "Equip the selected class once", "Equip", function(b)
		local ok, msg = equipClass(S.className)
		setStatus(msg)
		feedback(b, ok and "Sent" or "Failed", "Equip")
	end)
	createToggle(sCls, "Auto Equip Class", "Re-equip the selected class every 2 seconds", false, flagLoop("autoClass", "AutoClass", function()
		if getHum() then equipClass(S.className) end
		return 2
	end))

	-- dibersihkan saat UI ditutup
	feat.restore = function()
		stopFly()
		restoreNoclip()
		pcall(function()
			local h = getHum()
			if h then
				if orig.speed ~= nil then h.WalkSpeed = orig.speed end
				if orig.jump then h.UseJumpPower = orig.jump[1] h.JumpPower = orig.jump[2] end
			end
		end)
		pcall(function()
			if savedLight then
				Lighting.GlobalShadows, Lighting.FogEnd = savedLight.s, savedLight.f
				local atm = Lighting:FindFirstChildOfClass("Atmosphere")
				if atm and savedLight.d then atm.Density = savedLight.d end
			end
		end)
		pcall(function()
			local h = getHum()
			if h and origHp then h.MaxHealth = origHp h.Health = math.min(h.Health, origHp) end
		end)
		pcall(function() espFolder:Destroy() end)
	end
end

safeBuild("Info", buildHome)
safeBuild("Features", buildFeatures)
safeBuild("Misc", buildMisc)

-- FPS counter
do
	local frames, last = 0, os.clock()
	connect(RunService.RenderStepped, function()
		frames += 1
		local now = os.clock()
		if now - last >= 0.5 then
			local fpsText = tostring(math.round(frames / (now - last)))
			if fpsLabel then fpsLabel.Text = fpsText end
			if hud.value then hud.value.Text = fpsText end
			frames, last = 0, now
		end
	end)
end

-- ============================================================
-- 10. SIDEBAR + PINDAH HALAMAN (TweenService)
-- ============================================================
local navItems = {}

local function paintNav(item)
	local active = item.name == state.CurrentPage
	tween(item.button, 0.25, active
		and { BackgroundColor3 = state.Accent, BackgroundTransparency = 0.6 }
		or { BackgroundColor3 = THEME.NavIdle, BackgroundTransparency = item.hover and 0.55 or 0.8 })
	tween(item.stroke, 0.25, { Color = active and state.Accent or Color3.new(1, 1, 1), Transparency = active and 0.45 or 0.92 })
	tween(item.tile, 0.25, { BackgroundColor3 = active and state.Accent or THEME.NavIdle })
	tween(item.tileText, 0.25, { TextColor3 = active and Color3.new(1, 1, 1) or THEME.SubText })
	tween(item.indicator, 0.25, { BackgroundTransparency = active and 0 or 1 })
	tween(item.text, 0.25, { TextColor3 = active and Color3.new(1, 1, 1) or (item.hover and THEME.Text or THEME.SubText) })
end

local switchToken = 0
local function switchPage(name)
	if name == state.CurrentPage or not pages[name] then return end
	switchToken += 1
	local token = switchToken
	local oldPage, newPage_ = pages[state.CurrentPage], pages[name]
	local dir = table.find(pageOrder, name) > table.find(pageOrder, state.CurrentPage) and 1 or -1
	state.CurrentPage = name

	tween(oldPage, 0.15, { Position = UDim2.fromOffset(-24 * dir, 0) })
	task.delay(0.15, function()
		if token ~= switchToken then return end
		oldPage.Visible = false
		oldPage.Position = UDim2.new()
		newPage_.Position = UDim2.fromOffset(28 * dir, 0)
		newPage_.Visible = true
		tween(newPage_, 0.3, { Position = UDim2.fromOffset(0, 0) })
	end)
	for _, item in navItems do paintNav(item) end
end

local function buildSidebar()
	local sidebar = create("Frame", { Name = "Sidebar", Position = UDim2.fromOffset(16, 72), Size = UDim2.fromOffset(190, 452), Parent = main })
	glass(sidebar, 0.55, 18, 0.82)
	create("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = sidebar })
	create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sidebar })

	for i, nav in CONFIG.Nav do
		local b = create("TextButton", {
			Name = nav.Name, LayoutOrder = i, Text = "", AutoButtonColor = false,
			Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = THEME.NavIdle, BackgroundTransparency = 0.8, Parent = sidebar,
		}, { create("UICorner", { CornerRadius = UDim.new(0, 12) }) })
		local stroke = create("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.92, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
		local indicator = create("Frame", {
			Size = UDim2.fromOffset(4, 28), Position = UDim2.fromOffset(4, 17), BackgroundColor3 = state.Accent,
			BackgroundTransparency = 1, BorderSizePixel = 0, Parent = b,
		}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		onAccent(function(c) indicator.BackgroundColor3 = c end)
		local tile = create("Frame", {
			Size = UDim2.fromOffset(42, 42), Position = UDim2.fromOffset(14, 10), BackgroundColor3 = THEME.NavIdle, BorderSizePixel = 0, Parent = b,
		}, { create("UICorner", { CornerRadius = UDim.new(0, 12) }) })
		local tileText = label(tile, nav.Icon, 17, {
			Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = THEME.FontBold, TextColor3 = THEME.SubText,
		})
		local text = label(b, nav.Label or nav.Name, 15, {
			Position = UDim2.fromOffset(64, 9), Size = UDim2.new(1, -70, 0, 24), Font = THEME.FontBold, TextColor3 = THEME.SubText, AutoLocalize = false,
		})
		label(b, nav.Sub or "", 12, {
			Position = UDim2.fromOffset(64, 35), Size = UDim2.new(1, -70, 0, 20), TextColor3 = THEME.SubText, TextTransparency = 0.2,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})

		local item = { name = nav.Name, button = b, stroke = stroke, tile = tile, tileText = tileText, indicator = indicator, text = text, hover = false }
		navItems[nav.Name] = item
		addPress(b)
		connect(b.MouseEnter, function() item.hover = true; paintNav(item) end)
		connect(b.MouseLeave, function() item.hover = false; paintNav(item) end)
		connect(b.MouseButton1Click, function() switchPage(nav.Name) end)
	end
	onAccent(function()
		for _, item in navItems do paintNav(item) end
	end)

	-- kartu status (FPS live) mengisi ruang kosong sidebar
	do
		local st = create("Frame", {
			Name = "StatusCard", Position = UDim2.fromOffset(26, 296), Size = UDim2.fromOffset(170, 122),
			BackgroundColor3 = state.Accent, BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = main,
		}, { create("UICorner", { CornerRadius = UDim.new(0, 16) }) })
		local stStroke = create("UIStroke", { Color = state.Accent, Thickness = 1.5, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = st })
		local stGrad = create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 0.55), Parent = st })
		onAccent(function(c) st.BackgroundColor3 = c; stStroke.Color = c end)
		label(st, CONFIG.Name, 15, { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 22), Font = THEME.FontBold, TextTruncate = Enum.TextTruncate.AtEnd })
		label(st, "Premium Interface", 11, { Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -28, 0, 16), TextColor3 = THEME.SubText })
		create("Frame", { Position = UDim2.fromOffset(14, 52), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = st })
		fpsLabel = label(st, "--", 30, { Position = UDim2.fromOffset(14, 58), Size = UDim2.fromOffset(66, 36), Font = THEME.FontBold })
		onAccent(function(c) fpsLabel.TextColor3 = c:Lerp(Color3.new(1, 1, 1), 0.35) end)
		label(st, "FPS", 11, { Position = UDim2.fromOffset(14, 94), Size = UDim2.new(1, -28, 0, 18), TextColor3 = THEME.SubText })
		local pill = create("Frame", {
			Position = UDim2.fromOffset(84, 64), Size = UDim2.fromOffset(76, 26), BackgroundColor3 = THEME.Dark, BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = st,
		}, {
			create("UICorner", { CornerRadius = UDim.new(1, 0) }),
			create("UIStroke", { Color = Color3.fromRGB(80, 230, 130), Thickness = 1, Transparency = 0.55 }),
		})
		create("Frame", { Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(12, 9), BackgroundColor3 = Color3.fromRGB(80, 230, 130), BorderSizePixel = 0, Parent = pill }, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		label(pill, "Online", 12, { Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -34, 1, 0), Font = THEME.FontBold, TextColor3 = Color3.fromRGB(150, 245, 185) })
	end

	-- hint tombol toggle
	label(main, CONFIG.ToggleKey.Name .. "  to open / close", 11, {
		Position = UDim2.fromOffset(28, 426), Size = UDim2.fromOffset(170, 20), TextColor3 = THEME.SubText,
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	-- kartu profil di dasar sidebar
	local card = create("Frame", { Name = "ProfileFooter", Position = UDim2.fromOffset(26, 452), Size = UDim2.fromOffset(170, 60), Parent = main })
	glass(card, 0.5, 14, 0.7)
	local av = create("ImageLabel", {
		Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = THEME.Dark,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150", Parent = card,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})
	local avStroke = create("UIStroke", { Color = state.Accent, Thickness = 2, Parent = av })
	onAccent(function(c) avStroke.Color = c end)
	create("Frame", {
		Size = UDim2.fromOffset(10, 10), Position = UDim2.fromOffset(40, 40), BackgroundColor3 = Color3.fromRGB(80, 230, 130),
		BorderSizePixel = 0, Parent = card,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UIStroke", { Color = THEME.Dark, Thickness = 2 }),
	})
	label(card, player.DisplayName, 14, {
		Position = UDim2.fromOffset(58, 11), Size = UDim2.new(1, -64, 0, 18), Font = THEME.FontBold,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	label(card, "@" .. player.Name, 12, {
		Position = UDim2.fromOffset(58, 30), Size = UDim2.new(1, -64, 0, 16), TextColor3 = THEME.SubText,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
end
safeBuild("Sidebar", buildSidebar)

if pages[state.CurrentPage] then pages[state.CurrentPage].Visible = true end

-- ============================================================
-- 11. MINIMIZE / CLOSE / REOPEN
-- ============================================================
local reopen = create("TextButton", {
	Name = "Reopen", Text = "", AutoButtonColor = false,
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(160, 40), Visible = false, Parent = gui,
})
glass(reopen, 0.35, 20, 0.7)
label(reopen, "Open " .. CONFIG.Name, 14, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = THEME.FontBold })
local reopenScale = create("UIScale", { Scale = 0, Parent = reopen })

local function setOpen(open)
	if state.Open == open then return end
	state.Open = open
	if open then
		tween(reopenScale, 0.2, { Scale = 0 })
		task.delay(0.2, function() if state.Open then reopen.Visible = false end end)
		backdrop.Visible = true
		main.Visible = true
		mainScale.Scale = fitScale() * 0.9
		main.Position = restPos + UDim2.fromOffset(0, 24)
		tween(mainScale, 0.4, { Scale = fitScale() }, Enum.EasingStyle.Back)
		tween(main, 0.4, { Position = restPos })
		tween(backdrop, 0.45, { BackgroundTransparency = CONFIG.BackdropTransparency })
		tween(blur, 0.45, { Size = state.BlurEnabled and CONFIG.BlurSize or 0 })
	else
		tween(mainScale, 0.3, { Scale = fitScale() * 0.88 })
		tween(main, 0.3, { Position = restPos + UDim2.fromOffset(0, 24) })
		tween(backdrop, 0.35, { BackgroundTransparency = 1 })
		tween(blur, 0.35, { Size = 0 })
		task.delay(0.35, function()
			if state.Open then return end
			main.Visible = false
			backdrop.Visible = false
			reopen.Visible = true
			reopenScale.Scale = 0
			tween(reopenScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		end)
	end
end

local function destroyAll()
	if feat and feat.stop then pcall(feat.stop) end
	if fullbrightOriginal then
		Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = table.unpack(fullbrightOriginal)
	end
	for _, c in connections do c:Disconnect() end
	pcall(function() blur:Destroy() end)
	pcall(function() gui:Destroy() end)
end

local function closeUI()
	tween(mainScale, 0.3, { Scale = fitScale() * 0.88 })
	tween(main, 0.3, { Position = restPos + UDim2.fromOffset(0, 24) })
	tween(backdrop, 0.3, { BackgroundTransparency = 1 })
	tween(blur, 0.3, { Size = 0 })
	task.wait(0.35)
	destroyAll()
end

-- ---------- Dialog konfirmasi close (English) ----------
local confirm = create("TextButton", {
	Name = "ConfirmClose", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 50, Parent = gui,
})
local dlg = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(400, 196), Parent = confirm,
})
glass(dlg, 0.2, 18, 0.7)
local dlgScale = create("UIScale", { Scale = 1, Parent = dlg })
local DANGER = Color3.fromRGB(255, 84, 96)
create("Frame", {
	Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(24, 24), BackgroundColor3 = DANGER, BackgroundTransparency = 0.78,
	BorderSizePixel = 0, Parent = dlg,
}, {
	create("UICorner", { CornerRadius = UDim.new(1, 0) }),
	create("UIStroke", { Color = DANGER, Thickness = 1.5, Transparency = 0.2 }),
	label(nil, "!", 22, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = THEME.FontBold, TextColor3 = DANGER }),
})
label(dlg, "Close " .. CONFIG.Name .. "?", 20, { Position = UDim2.fromOffset(78, 24), Size = UDim2.new(1, -100, 0, 26), Font = THEME.FontBold })
label(dlg, "This will remove the interface and stop all running features. You will need to run the script again to reopen it.", 14, {
	Position = UDim2.fromOffset(78, 54), Size = UDim2.new(1, -102, 0, 64), TextColor3 = THEME.SubText,
	TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
})

local function dlgButton(text, xScale, xOff, fill, fillT, textColor)
	local b = create("TextButton", {
		Text = text, TextSize = 15, Font = THEME.FontBold, TextColor3 = textColor, AutoButtonColor = false,
		Size = UDim2.new(0.5, -17, 0, 40), Position = UDim2.new(xScale, xOff, 1, -62),
		BackgroundColor3 = fill, BackgroundTransparency = fillT, Parent = dlg,
	}, {
		create("UICorner", { CornerRadius = UDim.new(0, 11) }),
		create("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.88, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
	addPress(b)
	connect(b.MouseEnter, function() tween(b, 0.15, { BackgroundTransparency = math.max(0, fillT - 0.15) }) end)
	connect(b.MouseLeave, function() tween(b, 0.15, { BackgroundTransparency = fillT }) end)
	return b
end
local cancelBtn = dlgButton("Cancel", 0, 24, THEME.NavIdle, 0.45, THEME.Text)
local confirmBtn = dlgButton("Close", 0.5, 7, DANGER, 0.1, Color3.new(1, 1, 1))

local function dlgBase() return math.clamp(gui.AbsoluteSize.Y / 450, 0.7, 1.15) end
local function showConfirm()
	confirm.Visible = true
	confirm.BackgroundTransparency = 1
	dlgScale.Scale = dlgBase() * 0.9
	tween(confirm, 0.2, { BackgroundTransparency = 0.45 })
	tween(dlgScale, 0.3, { Scale = dlgBase() }, Enum.EasingStyle.Back)
end
local function hideConfirm()
	tween(confirm, 0.15, { BackgroundTransparency = 1 })
	tween(dlgScale, 0.15, { Scale = dlgBase() * 0.9 })
	task.delay(0.15, function() confirm.Visible = false end)
end
connect(cancelBtn.MouseButton1Click, hideConfirm)
connect(confirmBtn.MouseButton1Click, function()
	confirm.Visible = false
	task.spawn(closeUI)
end)
connect(confirm.MouseButton1Click, hideConfirm)

connect(minimizeBtn.MouseButton1Click, function() setOpen(false) end)
connect(closeBtn.MouseButton1Click, showConfirm)
connect(reopen.MouseButton1Click, function() setOpen(true) end)
addPress(reopen)
connect(UserInputService.InputBegan, function(input, processed)
	if processed then return end
	if input.KeyCode == CONFIG.ToggleKey then setOpen(not state.Open) end
end)

-- Animasi masuk awal
mainScale.Scale = fitScale() * 0.9
main.Position = restPos + UDim2.fromOffset(0, 30)
backdrop.BackgroundTransparency = 1
tween(mainScale, 0.6, { Scale = fitScale() }, Enum.EasingStyle.Back)
tween(main, 0.6, { Position = restPos })
tween(backdrop, 0.6, { BackgroundTransparency = CONFIG.BackdropTransparency })
tween(blur, 0.6, { Size = CONFIG.BlurSize })

env.__TheRichStop = destroyAll
if #failedTabs > 0 then warn("[TheRichHUB] Parts failed: " .. table.concat(failedTabs, ", ")) end

end, function(m)
	if debug and debug.traceback then return debug.traceback(tostring(m), 2) end
	return tostring(m)
end)
if not __ok then
	warn("[TheRichHUB] FAILED TO LOAD: " .. tostring(__err))
	pcall(print, "[TheRichHUB] FAILED TO LOAD: " .. tostring(__err))
end
