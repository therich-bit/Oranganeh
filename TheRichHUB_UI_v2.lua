--[[
	TheRichHUB  |  UI v1.5 (tab Info + Misc + FPS HUD)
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
	Subtitle = "Premium Interface  •  v1.7",
	ProfileName = nil, -- nil = pakai DisplayName pemain
	ProfileSubtitle = "DARLING",
	ProfileBio = "No bio yet. Set it in CONFIG.ProfileBio", -- bio akun (Roblox tidak mengizinkan script membaca bio asli)
	ProfileFollowers = nil, -- opsional: isi angka manual (API followers tidak bisa dibaca dari client)
	ProfileFollowing = nil, -- opsional: isi angka manual
	ProfileImageId = "", -- isi "rbxassetid://ID" gambar karakter anime (milik/izin Anda)
	BackgroundImageId = "", -- opsional: gambar langit 2D di belakang UI
	ApplyEnvironment = false, -- true = ubah Sky/Atmosphere/Clouds/jam game (lebih berat, bisa mengubah tampilan game)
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

-- deklarasi awal (diisi di bagian bawah)
local applyPerf, ask, notify, queueSave
local glowTween, decoGroup
local fpsTargets = {}

state.Perf = false
state.Notifications = true
state.NotifyPos = "Top Right"
state.FpsHud = true
state.AccentName = "Biru"

-- ---------- SIMPAN PENGATURAN (otomatis, butuh writefile/readfile) ----------
local HttpService = game:GetService("HttpService")
local SETTINGS_FILE = "TheRichHUB_settings.json"
do
	if type(isfile) == "function" and type(readfile) == "function" then
		local ok, data = pcall(function()
			if not isfile(SETTINGS_FILE) then return nil end
			return HttpService:JSONDecode(readfile(SETTINGS_FILE))
		end)
		if ok and type(data) == "table" then
			if THEME.Accents[data.Accent] then
				state.Accent = THEME.Accents[data.Accent]
				state.AccentName = data.Accent
			end
			if type(data.UserScale) == "number" then state.UserScale = math.clamp(data.UserScale, 0.6, 1.3) end
			if type(data.Blur) == "boolean" then state.BlurEnabled = data.Blur end
			if type(data.Perf) == "boolean" then state.Perf = data.Perf end
			if type(data.Notifications) == "boolean" then state.Notifications = data.Notifications end
			if type(data.NotifyPos) == "string" then state.NotifyPos = data.NotifyPos end
			if type(data.FpsHud) == "boolean" then state.FpsHud = data.FpsHud end
			if type(data.ToggleKey) == "string" then
				local okK, kc = pcall(function() return Enum.KeyCode[data.ToggleKey] end)
				if okK and kc then CONFIG.ToggleKey = kc end
			end
		end
	end
end
local saveToken = 0
queueSave = function()
	if type(writefile) ~= "function" then return end
	saveToken += 1
	local t = saveToken
	task.delay(0.6, function()
		if t ~= saveToken then return end
		pcall(function()
			writefile(SETTINGS_FILE, HttpService:JSONEncode({
				Accent = state.AccentName, UserScale = state.UserScale, Blur = state.BlurEnabled, Perf = state.Perf,
				Notifications = state.Notifications, NotifyPos = state.NotifyPos, FpsHud = state.FpsHud,
				ToggleKey = CONFIG.ToggleKey.Name,
			}))
		end)
	end)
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

local tweenInfos = {}
local function tween(inst, time, props, style, dir)
	style = style or Enum.EasingStyle.Quint
	dir = dir or Enum.EasingDirection.Out
	local key = time .. "|" .. style.Value .. "|" .. dir.Value
	local info = tweenInfos[key]
	if not info then
		info = TweenInfo.new(time, style, dir)
		tweenInfos[key] = info
	end
	local tw = TweenService:Create(inst, info, props)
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
	decoGroup = create("Frame", { Name = "Deco", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = glassBG })
	local decA = create("Frame", {
		Size = UDim2.fromOffset(460, 460), Position = UDim2.new(1, -290, 0, -250), BackgroundColor3 = state.Accent,
		BackgroundTransparency = 0.84, BorderSizePixel = 0, Parent = decoGroup,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	create("Frame", {
		Size = UDim2.fromOffset(400, 400), Position = UDim2.new(0, -200, 1, -180), BackgroundColor3 = Color3.fromRGB(150, 110, 255),
		BackgroundTransparency = 0.88, BorderSizePixel = 0, Parent = decoGroup,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	create("Frame", {
		Size = UDim2.fromOffset(220, 220), Position = UDim2.new(0.5, 40, 1, -110), BackgroundColor3 = Color3.fromRGB(255, 100, 170),
		BackgroundTransparency = 0.93, BorderSizePixel = 0, Parent = decoGroup,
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
	glowTween = TweenService:Create(grad, TweenInfo.new(7, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 })
	if not state.Perf then glowTween:Play() end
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

-- ---------- penjadwal ringan: satu loop 1 detik untuk semua pembaruan berkala (berhenti saat UI disembunyikan) ----------
local tickers = {}
local function every(fn) table.insert(tickers, fn) end
task.spawn(function()
	while gui.Parent do
		if state.Open then
			for _, fn in tickers do pcall(fn) end
		end
		task.wait(1)
	end
end)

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
	local on = true
	every(function()
		clock.Text = "LIVE  " .. os.date("%H:%M:%S")
		if not state.Perf then tween(dot, 0.5, { BackgroundTransparency = on and 0.65 or 0 }) end
		on = not on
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
	connect(r.MouseEnter, function()
		tween(r, 0.15, { BackgroundTransparency = math.max(0, base - 0.12) })
		tween(strip, 0.2, { Size = UDim2.fromOffset(3, 38), Position = UDim2.new(0, 6, 0.5, -19), BackgroundTransparency = 0.05 })
	end)
	connect(r.MouseLeave, function()
		tween(r, 0.2, { BackgroundTransparency = base })
		tween(strip, 0.25, { Size = UDim2.fromOffset(3, 28), Position = UDim2.new(0, 6, 0.5, -14), BackgroundTransparency = 0.3 })
	end)
	return r
end

local function rowTexts(r, title, desc)
	label(r, title, 15, { Position = UDim2.fromOffset(18, 8), Size = UDim2.new(1, -150, 0, 24), Font = THEME.FontBold, TextTruncate = Enum.TextTruncate.AtEnd })
	label(r, desc or "", 13, { Position = UDim2.fromOffset(18, 33), Size = UDim2.new(1, -150, 0, 20), TextColor3 = THEME.SubText, TextTruncate = Enum.TextTruncate.AtEnd })
end

local function createToggle(parent, title, desc, default, callback, confirmCfg)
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
	local function flip()
		value = not value
		paint(true)
		if callback then task.spawn(callback, value) end
	end
	connect(r.MouseButton1Click, function()
		-- confirmCfg = { Title, Description, Yes, No, Danger }: minta konfirmasi sebelum MENYALAKAN
		if confirmCfg and ask and not value then
			ask(confirmCfg, flip)
		else
			flip()
		end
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

local function createAction(parent, title, desc, buttonText, callback, confirmCfg)
	local r = row(parent)
	rowTexts(r, title, desc)
	local b = create("TextButton", {
		Text = buttonText, TextSize = 13, Font = THEME.FontBold, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false,
		Size = UDim2.fromOffset(100, 32), Position = UDim2.new(1, -116, 0.5, -16), BackgroundColor3 = state.Accent, Parent = r,
	}, { create("UICorner", { CornerRadius = UDim.new(0, 10) }) })
	onAccent(function(c) b.BackgroundColor3 = c end)
	addPress(b)
	connect(b.MouseButton1Click, function()
		if confirmCfg and ask then
			ask(confirmCfg, function() task.spawn(callback, b) end)
		else
			task.spawn(callback, b)
		end
	end)
	return b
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


-- ============================================================
-- 8b. KOMPONEN BARU: slider (geser + ketik), dropdown, keybind, notifikasi
-- ============================================================

-- pelacak keybind bersama (satu handler untuk semua chip keybind)
local kb = { active = nil, at = 0 }
connect(UserInputService.InputBegan, function(input)
	if not kb.active or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local a = kb.active
	kb.active = nil
	kb.at = os.clock()
	a.finish(input.KeyCode)
end)

local function createKeybind(parent, title, desc, initial, callback)
	local r = row(parent)
	rowTexts(r, title, desc)
	local current = initial
	local chip = create("TextButton", {
		Text = current.Name, TextSize = 13, Font = THEME.FontBold, TextColor3 = THEME.Text, AutoButtonColor = false,
		Size = UDim2.fromOffset(120, 32), Position = UDim2.new(1, -136, 0.5, -16),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82, Parent = r,
	}, {
		create("UICorner", { CornerRadius = UDim.new(0, 10) }),
		create("UIStroke", { Color = state.Accent, Thickness = 1.5, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
	local stroke = chip:FindFirstChildOfClass("UIStroke")
	onAccent(function(c) stroke.Color = c end)
	addPress(chip)
	connect(chip.MouseButton1Click, function()
		if kb.active then kb.active.finish(nil) end
		chip.Text = "Press a key..."
		tween(stroke, 0.15, { Transparency = 0.1 })
		kb.active = {
			finish = function(kc)
				tween(stroke, 0.2, { Transparency = 1 })
				if kc and kc ~= Enum.KeyCode.Escape and kc ~= Enum.KeyCode.Unknown then
					current = kc
					if callback then task.spawn(callback, kc) end
				end
				chip.Text = current.Name
			end,
		}
	end)
	return r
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
		local t = format(value)
		if box.Text ~= t then box.Text = t end
	end
	local function setValue(v)
		local nv = snap(v)
		local changed = nv ~= value
		value = nv
		render()
		if changed and callback then task.spawn(callback, value) end
	end
	render()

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

	connect(box.Focused, function() box.Text = tostring(value) end)
	connect(box.FocusLost, function()
		local n = tonumber(string.match(box.Text, "%-?%d+%.?%d*"))
		if n then setValue(n) end
		render()
	end)
	return r
end

-- dropdown pilihan: klik untuk buka daftar lalu pilih salah satu. Mengembalikan wrap dan api.setOptions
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
		Position = UDim2.new(1, -170, 0, 0), Size = UDim2.fromOffset(130, 62), TextXAlignment = Enum.TextXAlignment.Right,
		Font = THEME.FontBold, TextTruncate = Enum.TextTruncate.AtEnd,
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
			o.MouseButton1Click:Connect(function()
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

-- ---------- NOTIFIKASI (toast bertumpuk, maksimal 4) ----------
local NOTIFY_KINDS = {
	Success = { Color = Color3.fromRGB(80, 230, 130), Icon = "✓" },
	Warning = { Color = Color3.fromRGB(255, 190, 60), Icon = "!" },
	Error = { Color = Color3.fromRGB(255, 84, 96), Icon = "×" },
	Info = { Color = nil, Icon = "i" },
}
local NOTIFY_POS = {
	["Top Right"] = { anchor = Vector2.new(1, 0), pos = UDim2.new(1, -16, 0, 64), v = Enum.VerticalAlignment.Top, h = Enum.HorizontalAlignment.Right, from = 1.2 },
	["Top Left"] = { anchor = Vector2.new(0, 0), pos = UDim2.new(0, 16, 0, 112), v = Enum.VerticalAlignment.Top, h = Enum.HorizontalAlignment.Left, from = -1.2 },
	["Bottom Right"] = { anchor = Vector2.new(1, 1), pos = UDim2.new(1, -16, 1, -16), v = Enum.VerticalAlignment.Bottom, h = Enum.HorizontalAlignment.Right, from = 1.2 },
	["Bottom Left"] = { anchor = Vector2.new(0, 1), pos = UDim2.new(0, 16, 1, -16), v = Enum.VerticalAlignment.Bottom, h = Enum.HorizontalAlignment.Left, from = -1.2 },
}
local notifyHolder = create("Frame", {
	Name = "Notifications", BackgroundTransparency = 1, Size = UDim2.fromOffset(320, 300), ZIndex = 80, Parent = gui,
})
local notifyLayout = create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = notifyHolder })
local activeToasts, notifyOrder = {}, 0

local function setNotifyPos(name)
	local p = NOTIFY_POS[name] or NOTIFY_POS["Top Right"]
	state.NotifyPos = NOTIFY_POS[name] and name or "Top Right"
	notifyHolder.AnchorPoint = p.anchor
	notifyHolder.Position = p.pos
	notifyLayout.VerticalAlignment = p.v
	notifyLayout.HorizontalAlignment = p.h
end
setNotifyPos(state.NotifyPos)

notify = function(title, text, kind, duration)
	if not state.Notifications or not gui.Parent then return end
	local k = NOTIFY_KINDS[kind or "Info"] or NOTIFY_KINDS.Info
	local col = k.Color or state.Accent
	duration = duration or 4
	local fromX = (NOTIFY_POS[state.NotifyPos] or NOTIFY_POS["Top Right"]).from

	while #activeToasts >= 4 do
		local old = table.remove(activeToasts, 1)
		if old then old.dismiss(true) end
	end

	notifyOrder += 1
	local slot = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, LayoutOrder = notifyOrder, Parent = notifyHolder,
	})
	local card = create("TextButton", {
		Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 64), Position = UDim2.new(fromX, 0, 0, 0), Parent = slot,
	})
	glass(card, 0.25, 14, 0.7)
	local icon = create("Frame", {
		Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(12, 16), BackgroundColor3 = col, BackgroundTransparency = 0.78,
		BorderSizePixel = 0, Parent = card,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UIStroke", { Color = col, Thickness = 1.5, Transparency = 0.25 }),
	})
	label(icon, k.Icon, 18, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = THEME.FontBold, TextColor3 = col })
	label(card, tostring(title or ""), 14, {
		Position = UDim2.fromOffset(56, 8), Size = UDim2.new(1, -68, 0, 20), Font = THEME.FontBold, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	label(card, tostring(text or ""), 12, {
		Position = UDim2.fromOffset(56, 28), Size = UDim2.new(1, -68, 0, 28), TextColor3 = THEME.SubText,
		TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local bar = create("Frame", {
		Size = UDim2.new(1, -24, 0, 2), Position = UDim2.new(0, 12, 1, -5), BackgroundColor3 = col, BorderSizePixel = 0, Parent = card,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })

	local done = false
	local entry = {}
	local function dismiss(instant)
		if done then return end
		done = true
		local idx = table.find(activeToasts, entry)
		if idx then table.remove(activeToasts, idx) end
		if instant or not gui.Parent then
			slot:Destroy()
			return
		end
		tween(card, 0.2, { Position = UDim2.new(fromX, 0, 0, 0) })
		task.delay(0.15, function()
			if slot.Parent then tween(slot, 0.2, { Size = UDim2.new(1, 0, 0, 0) }) end
		end)
		task.delay(0.4, function() if slot.Parent then slot:Destroy() end end)
	end
	entry.dismiss = dismiss
	table.insert(activeToasts, entry)

	tween(slot, 0.25, { Size = UDim2.new(1, 0, 0, 64) })
	tween(card, 0.4, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Back)
	local tw = tween(bar, duration, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
	tw.Completed:Connect(function() dismiss(false) end)
	card.MouseButton1Click:Connect(function() dismiss(false) end)
end

local hintLabel
local function setToggleKey(kc)
	CONFIG.ToggleKey = kc
	if hintLabel then hintLabel.Text = kc.Name .. "  to open / close" end
	if queueSave then queueSave() end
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
	sf.ScrollBarThickness = 4
	onAccent(function(c) sf.ScrollBarImageColor3 = c end)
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

	-- update statistik: FPS dihitung satu pengukur bersama, lainnya tiap 1 dtk (hanya saat halaman Info terlihat)
	table.insert(fpsTargets, sFps)
	every(function()
		if state.CurrentPage ~= "INFO" or not card.Parent then return end
		local okP, ping = pcall(function() return StatsService.Network.ServerStatsItem["Data Ping"]:GetValue() end)
		sPing.Text = okP and (math.round(ping) .. "ms") or "-"
		sPlayers.Text = ("%d/%d"):format(#Players:GetPlayers(), Players.MaxPlayers)
		sUp.Text = fmtDur(workspace.DistributedGameTime)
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
	every(function()
		if state.CurrentPage == "INFO" and card.Parent then tick1() end
	end)
end

-- ---------- FPS HUD (melayang di luar jendela, bisa digeser) ----------
local hud = {}
do
	local frame = create("Frame", {
		Name = "FpsHud", Position = UDim2.fromOffset(14, 62), Size = UDim2.fromOffset(118, 40),
		BackgroundColor3 = THEME.Dark, BackgroundTransparency = 0.22, BorderSizePixel = 0, Active = true,
		Visible = state.FpsHud, ZIndex = 60, Parent = gui,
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
		connect(dot.MouseButton1Click, function()
			state.AccentName = name
			setAccent(color)
			queueSave()
		end)
		x = x - 36
	end
	return r
end

-- ---------- MISC ----------
local function buildMisc()
	local sf = newSettingsPage("Misc", "Misc", "Interface settings, theme color, FPS counter, anti lag, anti AFK, rejoin, and server hop.")
	local TeleportService = game:GetService("TeleportService")
	local VirtualUser = game:GetService("VirtualUser")

	createAccentPicker(sf)

	-- ===== FPS COUNTER =====
	createToggle(sf, "FPS Counter", "Show a draggable FPS counter on screen (top-left). Drag it to move.", state.FpsHud, function(v)
		hud.frame.Visible = v
		state.FpsHud = v
		queueSave()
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
	end, { Title = "Rejoin server?", Description = "You will leave this server and join it again. Unsaved progress may be lost.", Yes = "Rejoin", No = "Cancel", Danger = false })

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
			notify("Server Hop", "No open server was found. Try again in a moment.", "Warning", 4)
		end
		task.delay(2, function() if b.Parent then b.Text = "Hop" end end)
	end, { Title = "Switch server?", Description = "You will leave this server and join a different one.", Yes = "Hop", No = "Cancel", Danger = false })

	-- ===== INTERFACE =====
	local sUI = createCollapsible(sf, "Interface", "Window scale, toggle key, blur, notifications and performance").body
	local function blurTarget()
		return (state.BlurEnabled and not state.Perf and state.Open) and CONFIG.BlurSize or 0
	end
	createSlider(sUI, "UI Scale", "Make the window bigger or smaller", state.UserScale, 0.6, 1.3, 0.05,
		function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end,
		function(v)
			state.UserScale = v
			updateScale()
			queueSave()
		end)
	createKeybind(sUI, "Toggle Key", "Key that opens or hides the window (tap, then press a key; Esc cancels)", CONFIG.ToggleKey, function(kc)
		setToggleKey(kc)
		notify("Toggle key changed", kc.Name .. " now opens or hides the window.", "Success", 3)
	end)
	createToggle(sUI, "Background Blur", "Blur the game behind the window", state.BlurEnabled, function(v)
		state.BlurEnabled = v
		tween(blur, 0.25, { Size = blurTarget() })
		queueSave()
	end)
	createToggle(sUI, "Performance Mode", "Turns off blur, glow animation, decorations and page slides for smoother gameplay", state.Perf, function(v)
		applyPerf(v)
		queueSave()
		notify("Performance Mode", v and "Enabled: lighter visuals for higher FPS." or "Disabled: full visuals restored.", "Info", 3)
	end)
	createToggle(sUI, "Notifications", "Show small pop-up messages", state.Notifications, function(v)
		state.Notifications = v
		queueSave()
	end)
	createDropdown(sUI, "Notification Position", "Where pop-up messages appear", { "Top Right", "Top Left", "Bottom Right", "Bottom Left" }, state.NotifyPos, function(v)
		setNotifyPos(v)
		queueSave()
		notify("Notification position", "Messages will appear here.", "Info", 2.5)
	end)
	createAction(sUI, "Test Notification", "Show a sample message", "Test", function()
		notify("TheRichHUB", "This is how notifications look.", "Success", 3.5)
	end)
end

-- ---------- TAB KOSONG (tab tetap ada, fitur dihapus) ----------
local fullbrightOriginal -- dipakai closeUI (tetap dipertahankan)
local fpsLabel -- dipakai FPS counter (nil = tidak ada label FPS)

safeBuild("Info", buildHome)
safeBuild("Misc", buildMisc)

-- FPS counter: satu pengukur untuk semua label, teks hanya ditulis bila berubah, warna menurut kualitas FPS
do
	local frames, last = 0, os.clock()
	local GOOD, MID, BAD = Color3.fromRGB(90, 230, 140), Color3.fromRGB(255, 205, 70), Color3.fromRGB(255, 90, 100)
	connect(RunService.Heartbeat, function()
		frames += 1
		local now = os.clock()
		if now - last < 0.5 then return end
		local fps = math.round(frames / (now - last))
		frames, last = 0, now
		if not state.Open and not (hud.frame and hud.frame.Visible) then return end
		local txt = tostring(fps)
		for _, l in fpsTargets do
			if l.Text ~= txt then l.Text = txt end
		end
		if fpsLabel and fpsLabel.Text ~= txt then fpsLabel.Text = txt end
		if hud.value then
			if hud.value.Text ~= txt then hud.value.Text = txt end
			hud.value.TextColor3 = fps >= 50 and GOOD or (fps >= 30 and MID or BAD)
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

	if state.Perf then
		oldPage.Visible = false
		oldPage.Position = UDim2.new()
		newPage_.Position = UDim2.new()
		newPage_.Visible = true
		for _, item in navItems do paintNav(item) end
		return
	end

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
			Name = "StatusCard", Position = UDim2.fromOffset(26, 226), Size = UDim2.fromOffset(170, 190),
			BackgroundColor3 = state.Accent, BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = main,
		}, { create("UICorner", { CornerRadius = UDim.new(0, 16) }) })
		local stStroke = create("UIStroke", { Color = state.Accent, Thickness = 1.5, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = st })
		local stGrad = create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 0.55), Parent = st })
		onAccent(function(c) st.BackgroundColor3 = c; stStroke.Color = c end)
		label(st, CONFIG.Name, 15, { Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 24), Font = THEME.FontBold, TextTruncate = Enum.TextTruncate.AtEnd })
		label(st, "Premium Interface", 11, { Position = UDim2.fromOffset(14, 36), Size = UDim2.new(1, -28, 0, 18), TextColor3 = THEME.SubText })
		create("Frame", { Position = UDim2.fromOffset(14, 62), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = st })
		fpsLabel = label(st, "--", 30, { Position = UDim2.fromOffset(14, 72), Size = UDim2.new(1, -28, 0, 42), Font = THEME.FontBold })
		onAccent(function(c) fpsLabel.TextColor3 = c:Lerp(Color3.new(1, 1, 1), 0.35) end)
		label(st, "FPS", 11, { Position = UDim2.fromOffset(14, 114), Size = UDim2.new(1, -28, 0, 18), TextColor3 = THEME.SubText })
		local pill = create("Frame", {
			Position = UDim2.fromOffset(14, 148), Size = UDim2.fromOffset(104, 28), BackgroundColor3 = THEME.Dark, BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = st,
		}, {
			create("UICorner", { CornerRadius = UDim.new(1, 0) }),
			create("UIStroke", { Color = Color3.fromRGB(80, 230, 130), Thickness = 1, Transparency = 0.55 }),
		})
		create("Frame", { Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(12, 10), BackgroundColor3 = Color3.fromRGB(80, 230, 130), BorderSizePixel = 0, Parent = pill }, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		label(pill, "Online", 12, { Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -34, 1, 0), Font = THEME.FontBold, TextColor3 = Color3.fromRGB(150, 245, 185) })
	end

	-- hint tombol toggle
	hintLabel = label(main, CONFIG.ToggleKey.Name .. "  to open / close", 11, {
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
		if glowTween and not state.Perf then glowTween:Play() end
		mainScale.Scale = fitScale() * 0.9
		main.Position = restPos + UDim2.fromOffset(0, 24)
		tween(mainScale, 0.4, { Scale = fitScale() }, Enum.EasingStyle.Back)
		tween(main, 0.4, { Position = restPos })
		tween(backdrop, 0.45, { BackgroundTransparency = CONFIG.BackdropTransparency })
		tween(blur, 0.45, { Size = (state.BlurEnabled and not state.Perf) and CONFIG.BlurSize or 0 })
	else
		tween(mainScale, 0.3, { Scale = fitScale() * 0.88 })
		tween(main, 0.3, { Position = restPos + UDim2.fromOffset(0, 24) })
		tween(backdrop, 0.35, { BackgroundTransparency = 1 })
		tween(blur, 0.35, { Size = 0 })
		task.delay(0.35, function()
			if state.Open then return end
			main.Visible = false
			backdrop.Visible = false
			if glowTween then glowTween:Pause() end
			reopen.Visible = true
			reopenScale.Scale = 0
			tween(reopenScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		end)
	end
end

applyPerf = function(on)
	state.Perf = on and true or false
	if decoGroup then decoGroup.Visible = not state.Perf end
	if glowTween then
		if state.Perf or not state.Open then glowTween:Pause() else glowTween:Play() end
	end
	tween(blur, 0.25, { Size = (state.BlurEnabled and not state.Perf and state.Open) and CONFIG.BlurSize or 0 })
end

local function destroyAll()
	env.TheRich = nil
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

-- ---------- Dialog konfirmasi (dipakai untuk Close dan tombol/toggle berisiko) ----------
local confirm = create("TextButton", {
	Name = "ConfirmDialog", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 50, Parent = gui,
})
local dlg = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(400, 196), Parent = confirm,
})
glass(dlg, 0.2, 18, 0.7)
local dlgScale = create("UIScale", { Scale = 1, Parent = dlg })
local DANGER = Color3.fromRGB(255, 84, 96)
local iconBox = create("Frame", {
	Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(24, 24), BackgroundColor3 = DANGER, BackgroundTransparency = 0.78,
	BorderSizePixel = 0, Parent = dlg,
}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
local iconStroke = create("UIStroke", { Color = DANGER, Thickness = 1.5, Transparency = 0.2, Parent = iconBox })
local iconLbl = label(iconBox, "!", 22, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = THEME.FontBold, TextColor3 = DANGER })
local dlgTitle = label(dlg, "", 20, { Position = UDim2.fromOffset(78, 24), Size = UDim2.new(1, -100, 0, 26), Font = THEME.FontBold })
local dlgDesc = label(dlg, "", 14, {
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
local confirmBtn = dlgButton("Yes", 0.5, 7, DANGER, 0.1, Color3.new(1, 1, 1))

local pending = nil
local function dlgBase() return math.clamp(gui.AbsoluteSize.Y / 450, 0.7, 1.15) end
local function hideConfirm()
	tween(confirm, 0.15, { BackgroundTransparency = 1 })
	tween(dlgScale, 0.15, { Scale = dlgBase() * 0.9 })
	task.delay(0.15, function() if not pending then confirm.Visible = false end end)
end

-- cfg = { Title, Description, Yes, No, Danger }. onYes dipanggil hanya bila pemain menekan tombol Yes
ask = function(cfg, onYes, onNo)
	cfg = cfg or {}
	local danger = cfg.Danger ~= false
	local col = danger and DANGER or state.Accent
	iconBox.BackgroundColor3, iconStroke.Color, iconLbl.TextColor3 = col, col, col
	iconLbl.Text = danger and "!" or "?"
	confirmBtn.BackgroundColor3 = col
	dlgTitle.Text = cfg.Title or "Are you sure?"
	dlgDesc.Text = cfg.Description or ""
	confirmBtn.Text = cfg.Yes or "Yes"
	cancelBtn.Text = cfg.No or "Cancel"
	pending = { yes = onYes, no = onNo }
	confirm.Visible = true
	confirm.BackgroundTransparency = 1
	dlgScale.Scale = dlgBase() * 0.9
	tween(confirm, 0.2, { BackgroundTransparency = 0.45 })
	tween(dlgScale, 0.3, { Scale = dlgBase() }, Enum.EasingStyle.Back)
end

local function answer(isYes)
	local p = pending
	pending = nil
	hideConfirm()
	if p then
		local fn = isYes and p.yes or p.no
		if fn then task.spawn(fn) end
	end
end
connect(cancelBtn.MouseButton1Click, function() answer(false) end)
connect(confirmBtn.MouseButton1Click, function() answer(true) end)
connect(confirm.MouseButton1Click, function() answer(false) end)

local closeCfg = {
	Title = "Close " .. CONFIG.Name .. "?",
	Description = "This will remove the interface and stop all running features. You will need to run the script again to reopen it.",
	Yes = "Close", No = "Cancel", Danger = true,
}
local function showConfirm()
	ask(closeCfg, function() task.spawn(closeUI) end)
end

connect(minimizeBtn.MouseButton1Click, function() setOpen(false) end)
connect(closeBtn.MouseButton1Click, showConfirm)
connect(reopen.MouseButton1Click, function() setOpen(true) end)
addPress(reopen)
connect(UserInputService.InputBegan, function(input, processed)
	if processed or kb.active or os.clock() - kb.at < 0.25 then return end
	if input.KeyCode == CONFIG.ToggleKey then setOpen(not state.Open) end
end)

-- Animasi masuk awal
mainScale.Scale = fitScale() * 0.9
main.Position = restPos + UDim2.fromOffset(0, 30)
backdrop.BackgroundTransparency = 1
tween(mainScale, 0.6, { Scale = fitScale() }, Enum.EasingStyle.Back)
tween(main, 0.6, { Position = restPos })
tween(backdrop, 0.6, { BackgroundTransparency = CONFIG.BackdropTransparency })
tween(blur, 0.6, { Size = (state.BlurEnabled and not state.Perf) and CONFIG.BlurSize or 0 })

env.__TheRichStop = destroyAll
env.TheRich = { Notify = notify, Ask = ask } -- bisa dipakai script lain: env.TheRich.Notify("Judul", "Isi", "Success")
applyPerf(state.Perf)
if #failedTabs > 0 then
	warn("[TheRichHUB] Parts failed: " .. table.concat(failedTabs, ", "))
	notify("Some tabs failed", table.concat(failedTabs, ", "), "Warning", 6)
end
task.delay(0.8, function()
	notify(CONFIG.Name .. " loaded", CONFIG.ToggleKey.Name .. " opens or hides the window.", "Success", 4)
end)

end, function(m)
	if debug and debug.traceback then return debug.traceback(tostring(m), 2) end
	return tostring(m)
end)
if not __ok then
	warn("[TheRichHUB] FAILED TO LOAD: " .. tostring(__err))
	pcall(print, "[TheRichHUB] FAILED TO LOAD: " .. tostring(__err))
end
