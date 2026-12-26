local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local LP = Players.LocalPlayer
local gui0 = LP:WaitForChild("PlayerGui")
local old = gui0:FindFirstChild("BuzDock")
if old then old:Destroy() end

local BLUE, ICE, WHITE, INK = Color3.fromRGB(11,92,171), Color3.fromRGB(233,244,251), Color3.new(1,1,1), Color3.fromRGB(15,37,56)
local GOLD = Color3.fromRGB(240,170,60)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function round(o, r) make("UICorner", {CornerRadius = UDim.new(0, r)}, o) end
local function button(text, parent, size, pos)
	local b = make("TextButton", {Text = text, Size = size, Position = pos or UDim2.new(), BackgroundColor3 = WHITE,
		TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0, AutoButtonColor = false}, parent)
	round(b, 12)
	return b
end

local gui = make("ScreenGui", {Name = "BuzDock", ResetOnSpawn = false, DisplayOrder = 50}, gui0)
local fx = make("Folder", {Name = "BuzFX"}, workspace)

local panel = make("Frame", {Size = UDim2.fromOffset(340, 250), Position = UDim2.new(0.5, -170, 0.5, -125), BackgroundColor3 = ICE, Active = true}, gui)
round(panel, 22)
local panelStroke = make("UIStroke", {Color = BLUE, Thickness = 2}, panel)

local title = make("TextLabel", {Text = "Buz Dock", Size = UDim2.new(1, -70, 0, 34), Position = UDim2.fromOffset(16, 4), BackgroundTransparency = 1,
	TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Active = true}, panel)
local mini = button("—", panel, UDim2.fromOffset(36, 30), UDim2.new(1, -46, 0, 6))
local body = make("Frame", {Size = UDim2.new(1, -20, 1, -52), Position = UDim2.fromOffset(10, 44), BackgroundTransparency = 1}, panel)
local dock = make("ScrollingFrame", {Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 1, -36), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = 2, ScrollingDirection = Enum.ScrollingDirection.X,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X}, body)
make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5)}, dock)

--== TEMA ==--
local theme = {accent = BLUE, bg = ICE}
local refs = {accent = {}, bg = {}, text = {}, stroke = {}}
local function reg(kind, o) table.insert(refs[kind], o); return o end
reg("bg", panel); reg("stroke", panelStroke); reg("bg", mini); reg("text", mini); reg("text", title)

local function pruneRefs()
	for _, list in pairs(refs) do
		for i = #list, 1, -1 do
			if not list[i].Parent then table.remove(list, i) end
		end
	end
end

local currentTab, tabs, onSelect = nil, {}, {}
local modeBtns = {}
local hl2Recolor = function() end
local stopAll
local targetLabel, posLabel, statusLabel

local function lum(c) return 0.299*c.R + 0.587*c.G + 0.114*c.B end
local function txtOn() return lum(theme.bg) < 0.5 and WHITE or INK end
local function txtOnAccent() return lum(theme.accent) < 0.55 and WHITE or INK end

local hl = make("Highlight", {FillTransparency = 0.65, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Enabled = false}, fx)

local marker = make("Part", {Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Anchored = true, CanCollide = false,
	CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Transparency = 1, Color = BLUE}, workspace)

--== DURUM ==--
local S = {mode = "Oto", target = nil, pos = nil, flingPower = 12000, flingCarPower = 14000, flingLift = 120,
	loopSpeed = 600, loopPower = 200, flingOn = false, loopOn = false, lock = false, autoTarget = false, tpOffset = 8,
	car = nil, contact = true}
local tlp = {on = false}
local holdCar = false
local holdPart, holdCF, hoverPart, hoverCF
local noFlip = true

local function char() return LP.Character end
local function hrp()
	local c = char()
	return c and c:FindFirstChild("HumanoidRootPart")
end
local function hum() local c = char(); return c and c:FindFirstChildOfClass("Humanoid") end
local function seat()
	local h = hum()
	return h and h.SeatPart
end
local function resolveMover(mode)
	mode = mode or S.mode
	local s = seat()
	if mode == "Karakter" then return hrp(), false end
	if mode == "Araç" then
		if s then return s.AssemblyRootPart or s, true end
		if S.car and S.car.Parent then return S.car, true end
		return nil, false
	end
	if s then return s.AssemblyRootPart or s, true end
	return hrp(), false
end
local function targetPos()
	if S.target and S.target.Parent then
		local c = S.target.Character
		local p = c and c:FindFirstChild("HumanoidRootPart")
		if p then return p.Position end
	end
	return S.pos
end
local function flingDir(m)
	local tp = targetPos()
	if tp then
		local d = tp - m.Position
		if d.Magnitude >= 1 then return d.Unit, tp end
	end
	local cam = workspace.CurrentCamera
	if cam then return cam.CFrame.LookVector, nil end
	return nil
end
local function isAlive(p)
	local c = p and p.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return h and r and h.Health > 0
end
local function nearestPlayer()
	local m = hrp()
	if not m then return nil end
	local best, bestD = nil, math.huge
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and isAlive(p) then
			local ph = p.Character:FindFirstChild("HumanoidRootPart")
			local d = (ph.Position - m.Position).Magnitude
			if d < bestD then best, bestD = p, d end
		end
	end
	return best
end
local function setStand(v)
	local h = hum()
	if h then h.PlatformStand = v end
end
local function standForMove()
	if not seat() then setStand(true) end
end
local function report(msg)
	if statusLabel then statusLabel.Text = "Durum: " .. tostring(msg) end
end

--== TIKLAMA ==--
local function onClick(btn, fn)
	local pressed, startPos, startT, fired = false, nil, 0, false
	local function fire()
		if fired then return end
		fired = true
		local ok, err = pcall(fn)
		if not ok then
			report(err)
			warn(err)
		end
		task.delay(0.2, function() fired = false end)
	end
	btn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			pressed = true
			startPos = i.Position
			startT = os.clock()
		end
	end)
	local function release(i)
		if not pressed then return end
		if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		pressed = false
		if startPos and (i.Position - startPos).Magnitude <= 16 and os.clock() - startT < 2 then
			fire()
		end
	end
	btn.InputEnded:Connect(release)
	btn.Activated:Connect(fire)
	btn.MouseButton1Click:Connect(fire)
end

--== SEKME ==--
local function select(name)
	currentTab = name
	for n, t in pairs(tabs) do
		local active = n == name
		t.page.Visible = active
		t.btn.BackgroundColor3 = active and theme.accent or theme.bg
		t.btn.TextColor3 = active and txtOnAccent() or txtOn()
		if active then t.page.CanvasPosition = Vector2.zero end
	end
	local hook = onSelect[name]
	if hook then task.spawn(hook) end
end

local function applyTheme()
	for _, o in ipairs(refs.bg) do if o.Parent then o.BackgroundColor3 = theme.bg end end
	for _, o in ipairs(refs.text) do if o.Parent then o.TextColor3 = txtOn() end end
	for _, o in ipairs(refs.accent) do if o.Parent then o.BackgroundColor3 = theme.accent end end
	for _, o in ipairs(refs.stroke) do if o.Parent then o.Color = theme.accent end end
	hl.FillColor = theme.accent
	hl.OutlineColor = theme.accent
	marker.Color = theme.accent
	hl2Recolor()
	for n, t in pairs(tabs) do
		if t.btn.Parent then
			local active = n == currentTab
			t.btn.BackgroundColor3 = active and theme.accent or theme.bg
			t.btn.TextColor3 = active and txtOnAccent() or txtOn()
		end
	end
	for _, e in ipairs(modeBtns) do
		if e.btn.Parent then
			local active = e.mode == S.mode
			e.btn.BackgroundColor3 = active and theme.accent or theme.bg
			e.btn.TextColor3 = active and txtOnAccent() or txtOn()
		end
	end
end

local tabNames = {"Ana", "Araç TLP", "Araç Fling", "Fling", "Fly", "Loop", "ESP", "Target", "Hedef", "Görsel", "Ayar"}
for _, name in ipairs(tabNames) do
	local page = make("ScrollingFrame", {Size = UDim2.new(1, 0, 1, -42), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, body)
	make("UIListLayout", {Padding = UDim.new(0, 6)}, page)
	local btn = button(name, dock, UDim2.fromOffset(76, 32))
	btn.TextSize = 10
	reg("bg", btn); reg("text", btn)
	tabs[name] = {page = page, btn = btn}
	onClick(btn, function() select(name) end)
end

local function addButton(tab, name, callback)
	local b = button(name, tabs[tab].page, UDim2.new(1, -6, 0, 40))
	reg("bg", b); reg("text", b)
	onClick(b, callback)
	return b
end
local function addLabel(tab, text)
	local l = make("TextLabel", {Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = text,
		TextColor3 = INK, Font = Enum.Font.GothamMedium, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left}, tabs[tab].page)
	reg("text", l)
	return l
end
local function addToggle(tab, name, callback, initial)
	local on = initial or false
	local b
	local function set(v)
		if on == v then return end
		on = v
		b.Text = name .. (on and ": AÇIK" or ": KAPALI")
		callback(on)
	end
	b = addButton(tab, name .. (on and ": AÇIK" or ": KAPALI"), function() set(not on) end)
	return set
end

--== KAYDIRICI ==--
local drag = nil
local function sliderIn(parent, name, min, max, def, callback, pos, size)
	local row = make("Frame", {Size = size or UDim2.new(1, -6, 0, 54), Position = pos or UDim2.new(), BackgroundColor3 = WHITE}, parent)
	round(row, 12)
	reg("bg", row)
	local lbl = make("TextLabel", {Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 4), BackgroundTransparency = 1,
		Text = name .. ": " .. def, TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left}, row)
	reg("text", lbl)
	local track = make("Frame", {Size = UDim2.new(1, -16, 0, 16), Position = UDim2.new(0, 8, 1, -22), BackgroundColor3 = ICE}, row)
	round(track, 8)
	reg("bg", track)
	local fill = make("Frame", {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = BLUE, BorderSizePixel = 0}, track)
	round(fill, 8)
	reg("accent", fill)

	local function set(v, fire)
		v = math.clamp(math.floor(v + 0.5), min, max)
		fill.Size = UDim2.new((v - min) / math.max(1, max - min), 0, 1, 0)
		lbl.Text = name .. ": " .. v
		if fire then callback(v) end
		return v
	end
	set(def, true)

	local function fromX(x)
		local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		set(min + (max - min) * rel, true)
	end

	track.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			drag = {set = fromX, page = parent}
			if parent:IsA("ScrollingFrame") then parent.ScrollingEnabled = false end
			fromX(i.Position.X)
		end
	end)
	return set
end
local function addSlider(tab, name, min, max, def, callback)
	return sliderIn(tabs[tab].page, name, min, max, def, callback)
end
UIS.InputChanged:Connect(function(i)
	if drag and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
		drag.set(i.Position.X)
	end
end)
UIS.InputEnded:Connect(function(i)
	if drag and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) then
		if drag.page and drag.page:IsA("ScrollingFrame") then drag.page.ScrollingEnabled = true end
		drag = nil
	end
end)

--== MOD ==--
local function setMode(m)
	S.mode = m
	for _, e in ipairs(modeBtns) do
		if e.btn.Parent then
			local active = e.mode == m
			e.btn.BackgroundColor3 = active and theme.accent or theme.bg
			e.btn.TextColor3 = active and txtOnAccent() or txtOn()
		end
	end
end
local function addModeRow(tab)
	local row = make("Frame", {Size = UDim2.new(1, -6, 0, 38), BackgroundTransparency = 1}, tabs[tab].page)
	make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, row)
	for _, m in ipairs({"Oto", "Araç", "Karakter"}) do
		local b = button(m, row, UDim2.new(1/3, -4, 1, 0))
		b.TextSize = 11
		reg("bg", b); reg("text", b)
		table.insert(modeBtns, {btn = b, mode = m})
		onClick(b, function() setMode(m) end)
	end
end

--== HEDEF ==--
local targetConn
local function setTarget(p)
	S.target = p
	S.pos = nil
	marker.Transparency = 1
	hl.Adornee = p and p.Character or nil
	hl.Enabled = p ~= nil
	if targetLabel then targetLabel.Text = "Hedef oyuncu: " .. (p and p.DisplayName or "yok") end
	if posLabel then posLabel.Text = "Konum hedefi: yok" end
	if targetConn then targetConn:Disconnect() end
	targetConn = nil
	if p then
		targetConn = p.CharacterAdded:Connect(function()
			if S.target ~= p then return end
			task.wait(0.2)
			if S.target == p and p.Character then hl.Adornee = p.Character end
		end)
	end
end
local function setPos(v)
	S.target = nil
	S.pos = v
	hl.Enabled = false
	hl.Adornee = nil
	marker.Position = v
	marker.Transparency = 0.4
	if targetLabel then targetLabel.Text = "Hedef oyuncu: yok" end
	if posLabel then posLabel.Text = string.format("Konum: %.0f, %.0f, %.0f", v.X, v.Y, v.Z) end
end
local function clearPos()
	S.pos = nil
	marker.Transparency = 1
	if posLabel then posLabel.Text = "Konum hedefi: yok" end
end

local listFrame, rows = nil, {}
local function refreshList()
	if listFrame then listFrame:Destroy() end
	rows = {}
	pruneRefs()
	listFrame = make("Frame", {Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, tabs.Target.page)
	make("UIListLayout", {Padding = UDim.new(0, 6)}, listFrame)
	local n = 0
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then
			n += 1
			local b = button(p.DisplayName .. "  @" .. p.Name, listFrame, UDim2.new(1, 0, 0, 42))
			if not isAlive(p) then b.BackgroundTransparency = 0.4 end
			reg("bg", b); reg("text", b)
			rows[p] = b
			onClick(b, function() setTarget(p) end)
		end
	end
	if n == 0 then
		local l = make("TextLabel", {Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = "Başka oyuncu yok",
			TextColor3 = INK, Font = Enum.Font.GothamMedium, TextSize = 12}, listFrame)
		reg("text", l)
	end
end
onSelect.Target = refreshList

task.spawn(function()
	while gui.Parent do
		task.wait(1)
		if currentTab == "Target" and listFrame and listFrame.Parent then
			local m = hrp()
			for p, b in pairs(rows) do
				if b.Parent and m and p.Character then
					local ph = p.Character:FindFirstChild("HumanoidRootPart")
					local d = ph and math.floor((ph.Position - m.Position).Magnitude) or 0
					b.Text = p.DisplayName .. "  @" .. p.Name .. "  [" .. d .. "m]"
				end
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(p)
	if S.target == p then setTarget(nil) end
end)
Players.PlayerAdded:Connect(function()
	if currentTab == "Target" then refreshList() end
end)
LP.CharacterAdded:Connect(function()
	if S.target then hl.Adornee = S.target.Character end
end)

--== HAREKET ==--
local function push(m, vec, dt, cframe)
	if cframe or m.Anchored then
		m.AssemblyLinearVelocity = Vector3.zero
		m.CFrame = m.CFrame + vec * dt
	else
		m.AssemblyLinearVelocity = vec
	end
	m.AssemblyAngularVelocity = Vector3.zero
end

local function upright(m)
	local cf = m.CFrame
	local look = cf.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.05 then flat = Vector3.new(0, 0, 1) end
	m.CFrame = CFrame.lookAt(m.Position, m.Position + flat.Unit)
end

local function carName()
	if S.car and S.car.Parent then
		local model = S.car:FindFirstAncestorOfClass("Model")
		return model and model.Name or S.car.Name
	end
	return nil
end

local function contactFling(m, power)
	if not S.contact then return end
	local pos = m.Position
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and isAlive(p) then
			local c = p.Character
			local ph = c and c:FindFirstChild("HumanoidRootPart")
			if ph and (ph.Position - pos).Magnitude < 14 then
				local dir = ph.Position - pos
				if dir.Magnitude < 1 then dir = Vector3.new(0, 1, 0) end
				ph.AssemblyLinearVelocity = dir.Unit * power * 0.9 + Vector3.new(0, math.max(90, power * 0.3), 0)
				ph.AssemblyAngularVelocity = Vector3.new(math.random(-40, 40), math.random(-40, 40), math.random(-40, 40))
			end
		end
	end
end

local function stopMove()
	local m = resolveMover("Karakter")
	if m then m.AssemblyLinearVelocity = Vector3.zero end
	local v = resolveMover("Araç")
	if v then
		v.AssemblyLinearVelocity = Vector3.zero
		v.AssemblyAngularVelocity = Vector3.zero
	end
	local h = hum()
	if h then h.PlatformStand = false end
end

local function freeze()
	local m = resolveMover("Araç")
	if not m then return end
	m.AssemblyLinearVelocity = Vector3.zero
	m.AssemblyAngularVelocity = Vector3.zero
	local cf = m.CFrame
	for _ = 1, 8 do
		if not m.Parent then break end
		m.CFrame = cf
		RunService.Heartbeat:Wait()
	end
end

local function burst(power, lift, dur)
	local m, veh = resolveMover()
	if not m then
		report("Hareket edecek araç/karakter yok (arabaya bir kez bin)")
		return
	end
	local d = flingDir(m)
	if not d then return end
	if not veh then standForMove() end
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (dur or 0.6) do
			local mm, vv = resolveMover()
			if not mm then break end
			local dd, tp = flingDir(mm)
			if not dd then break end
			local dt = RunService.Heartbeat:Wait()
			local vec = dd * power + Vector3.new(0, lift, 0)
			if vv or mm.Anchored then
				if tp then
					local remain = (tp - mm.Position).Magnitude
					if remain < 6 then break end
					local len = math.min(vec.Magnitude * dt, remain)
					mm.CFrame = mm.CFrame + vec.Unit * len
				else
					mm.CFrame = mm.CFrame + vec * dt
				end
				if vv and noFlip then upright(mm) end
			else
				mm.AssemblyLinearVelocity = vec
			end
			mm.AssemblyAngularVelocity = Vector3.zero
			if vv then contactFling(mm, power) end
		end
		if not veh then setStand(false) end
		if veh then freeze() end
	end)
end

--== TELEPORT ==--
local function teleportToTarget()
	local m = resolveMover("Araç")
	if not m then
		report("Araç yok (arabaya bir kez bin)")
		return false
	end
	local tp = targetPos()
	if not tp then
		report("Hedef yok")
		return false
	end
	hoverPart = nil
	hoverCF = nil
	local dir = m.Position - tp
	if dir.Magnitude < 1 then dir = Vector3.new(0, 0, 1) end
	local pos = tp + dir.Unit * S.tpOffset + Vector3.new(0, 3, 0)
	m.CFrame = CFrame.new(pos, Vector3.new(tp.X, pos.Y, tp.Z))
	m.AssemblyLinearVelocity = Vector3.zero
	m.AssemblyAngularVelocity = Vector3.zero
	report("Işınlandı")
	return true
end

local tFling, tLoop, tLock, tHold, tTlp, tFlipA, tFlipB, tContact

--== ARAÇ TLP ==--
addLabel("Araç TLP", "Araçla hedefe ışınlanır ve fırlatır. Araçta olmasan da hafızadaki arabayı kullanır.")
addButton("Araç TLP", "Hedefe ışınlan", function()
	setMode("Araç")
	teleportToTarget()
end)
addButton("Araç TLP", "Işınlan + fırlat", function()
	setMode("Araç")
	if teleportToTarget() then
		task.wait(0.1)
		burst(S.flingCarPower, S.flingLift, 0.3)
	end
end)
tTlp = addToggle("Araç TLP", "Işınlan + sürekli fling", function(on)
	tlp.on = on
	if on then
		setMode("Araç")
		task.spawn(function()
			while tlp.on and gui.Parent do
				if teleportToTarget() then
					task.wait(0.08)
					burst(S.flingCarPower, S.flingLift, 0.25)
				end
				task.wait(0.35)
			end
		end)
	end
end)
tHold = addToggle("Araç TLP", "Aracı burada tut", function(on)
	holdCar = on
	holdPart = nil
	holdCF = nil
end)
addSlider("Araç TLP", "Işınlanma mesafesi", 2, 30, S.tpOffset, function(v) S.tpOffset = v end)
addButton("Araç TLP", "En yakın oyuncuya ışınlan", function()
	local p = nearestPlayer()
	if p then
		setTarget(p)
		setMode("Araç")
		teleportToTarget()
	end
end)
addButton("Araç TLP", "Aracın yanına ışınlan", function()
	local c = S.car
	local m = hrp()
	if c and c.Parent and m then
		m.CFrame = c.CFrame * CFrame.new(0, 3, 6)
	end
end)
addButton("Araç TLP", "Hedefi temizle", function() setTarget(nil) end)

--== ARAÇ FLING ==--
addLabel("Araç Fling", "Araçta olmasan da hafızadaki arabayı fırlatır. Bir kez binmen yeterli.")
addModeRow("Araç Fling")
local carLabel = addLabel("Araç Fling", "Araç: yok")
addButton("Araç Fling", "ARACI FIRLAT (tek atış)", function() burst(S.flingCarPower, S.flingLift) end)
addButton("Araç Fling", "KARAKTERİ FIRLAT (tek atış)", function() burst(S.flingPower, S.flingLift) end)
tFling = addToggle("Araç Fling", "Sürekli fling", function(on)
	S.flingOn = on
	if on then standForMove() else stopMove() end
end)
tFlipA = addToggle("Araç Fling", "Takla önleyici", function(on) noFlip = on end, true)
tContact = addToggle("Araç Fling", "Temas fırlatma", function(on) S.contact = on end, true)
addSlider("Araç Fling", "Araç güç", 1000, 80000, S.flingCarPower, function(v) S.flingCarPower = v end)
addSlider("Araç Fling", "Karakter güç", 1000, 80000, S.flingPower, function(v) S.flingPower = v end)
addSlider("Araç Fling", "Yukarı itiş", 0, 2000, S.flingLift, function(v) S.flingLift = v end)
addButton("Araç Fling", "Hareketi durdur", function()
	stopMove()
	freeze()
end)
addButton("Araç Fling", "Aracı unut", function()
	S.car = nil
	report("Araç hafızadan silindi")
end)

task.spawn(function()
	while gui.Parent do
		task.wait(1)
		local n = carName()
		carLabel.Text = "Araç: " .. (n or "yok (arabaya bir kez bin)")
	end
end)

--== FLING ==--
addLabel("Fling", "Hedef yoksa kameranın baktığı yöne fırlatır. Fly açıkken de çalışır.")
addModeRow("Fling")
addButton("Fling", "Fırlat (tek atış)", function()
	local _, veh = resolveMover()
	burst(veh and S.flingCarPower or S.flingPower, S.flingLift)
end)
addToggle("Fling", "Sürekli fling", function(on)
	S.flingOn = on
	if on then standForMove() else stopMove() end
end)
tFlipB = addToggle("Fling", "Takla önleyici", function(on) noFlip = on end, true)
addSlider("Fling", "Karakter güç", 1000, 80000, S.flingPower, function(v) S.flingPower = v end)
addSlider("Fling", "Araç güç", 1000, 80000, S.flingCarPower, function(v) S.flingCarPower = v end)
addSlider("Fling", "Yukarı itiş", 0, 2000, S.flingLift, function(v) S.flingLift = v end)
addButton("Fling", "Hareketi durdur", stopMove)

--== FLY ==--
local fly = {on = false, speed = 400}
local held = {}
local flyPanel, flyToggleBtn, flyTitle, flyClose, flyTabSpeedSet

local function flyStop()
	fly.on = false
	held = {}
	hoverPart = nil
	hoverCF = nil
	if flyToggleBtn then flyToggleBtn.Text = "Fly: KAPALI" end
	setStand(false)
end

local function bindHold(btn, key)
	local active = nil
	btn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			active = i
			held[key] = true
		end
	end)
	local function off(i)
		if i == active then
			active = nil
			held[key] = nil
		end
	end
	btn.InputEnded:Connect(off)
	UIS.InputEnded:Connect(off)
end

flyPanel = make("Frame", {Size = UDim2.fromOffset(214, 330), Position = UDim2.new(0, 12, 0.5, -165), BackgroundColor3 = ICE,
	Visible = false, Active = true}, gui)
round(flyPanel, 18)
local flyStroke = make("UIStroke", {Color = BLUE, Thickness = 2}, flyPanel)
reg("bg", flyPanel); reg("stroke", flyStroke)
flyTitle = make("TextLabel", {Text = "Fly", Size = UDim2.new(1, -50, 0, 28), Position = UDim2.fromOffset(12, 4), BackgroundTransparency = 1,
	TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Active = true}, flyPanel)
reg("text", flyTitle)
flyClose = button("X", flyPanel, UDim2.fromOffset(30, 26), UDim2.new(1, -38, 0, 6))
reg("bg", flyClose); reg("text", flyClose)

local grid = make("Frame", {Size = UDim2.new(0, 190, 0, 116), Position = UDim2.fromOffset(12, 38), BackgroundTransparency = 1}, flyPanel)

local dUp = button("▲", grid, UDim2.fromOffset(58, 36), UDim2.fromOffset(64, 0))
local dLeft = button("◀", grid, UDim2.fromOffset(58, 36), UDim2.fromOffset(0, 40))
local dStop = button("■", grid, UDim2.fromOffset(58, 36), UDim2.fromOffset(64, 40))
local dRight = button("▶", grid, UDim2.fromOffset(58, 36), UDim2.fromOffset(128, 40))
local dDown = button("▼", grid, UDim2.fromOffset(58, 36), UDim2.fromOffset(64, 80))
for _, b in ipairs({dUp, dLeft, dStop, dRight, dDown}) do reg("bg", b); reg("text", b) end
bindHold(dUp, "u"); bindHold(dLeft, "l"); bindHold(dRight, "r"); bindHold(dDown, "d")
onClick(dStop, function()
	held = {}
	hoverPart = nil
	hoverCF = nil
end)

local fwdRow = make("Frame", {Size = UDim2.new(0, 190, 0, 36), Position = UDim2.fromOffset(12, 160), BackgroundTransparency = 1}, flyPanel)
local dFwd = button("İLERİ", fwdRow, UDim2.fromOffset(92, 36), UDim2.fromOffset(0, 0))
local dBack = button("GERİ", fwdRow, UDim2.fromOffset(92, 36), UDim2.fromOffset(98, 0))
reg("bg", dFwd); reg("text", dFwd); reg("bg", dBack); reg("text", dBack)
bindHold(dFwd, "f"); bindHold(dBack, "b")

local flyPanelSpeedSet = sliderIn(flyPanel, "Hız", 50, 3000, fly.speed, function(v)
	fly.speed = v
	if flyTabSpeedSet then flyTabSpeedSet(v, false) end
end, UDim2.fromOffset(12, 204), UDim2.new(0, 190, 0, 54))
flyPanelSpeedSet(400, true)

flyToggleBtn = button("Fly: KAPALI", flyPanel, UDim2.new(0, 190, 0, 38), UDim2.fromOffset(12, 268))
reg("bg", flyToggleBtn); reg("text", flyToggleBtn)

local function flyStart()
	if not hrp() then return end
	fly.on = true
	flyPanel.Visible = true
	flyToggleBtn.Text = "Fly: AÇIK"
	hoverPart = nil
	hoverCF = nil
	standForMove()
	report("Fly açık")
end

onClick(flyToggleBtn, function()
	if fly.on then flyStop() else flyStart() end
end)
onClick(flyClose, function()
	flyStop()
	flyPanel.Visible = false
end)

addLabel("Fly", "Fly butonu mini paneli açar. Araçta arabayı, yaya karakteri uçurur. Tuş bırakılınca havada asılı kalır.")
addButton("Fly", "Fly panelini aç / kapat", function()
	if flyPanel.Visible then
		flyStop()
		flyPanel.Visible = false
	else
		flyPanel.Visible = true
	end
end)
addButton("Fly", "Fly'ı başlat / durdur", function()
	if fly.on then flyStop() else flyStart() end
end)
flyTabSpeedSet = addSlider("Fly", "Uçuş hızı", 50, 3000, fly.speed, function(v)
	fly.speed = v
	if flyPanelSpeedSet then flyPanelSpeedSet(v, false) end
end)

--== LOOP ==--
addLabel("Loop", "Seçili hedefe sürekli iter. Hedef yoksa kamera yönüne gider.")
addModeRow("Loop")
tLoop = addToggle("Loop", "Loop target", function(on)
	S.loopOn = on
	if on then standForMove() else stopMove() end
end)
addSlider("Loop", "Hız", 50, 3000, S.loopSpeed, function(v) S.loopSpeed = v end)
addSlider("Loop", "Yukarı itiş", 0, 2000, S.loopPower, function(v) S.loopPower = v end)
tLock = addToggle("Loop", "Yön kilidi (hedefe bakar)", function(on) S.lock = on end)
addButton("Loop", "Hareketi durdur", stopMove)

--== ESP ==--
local esp = {on = false, veh = false, dist = true}
local espObjs = {}
local espVehBoxes = {}

local function destroyEsp(o)
	if o.box then o.box:Destroy() end
	if o.bill then o.bill:Destroy() end
end

function hl2Recolor()
	for _, o in pairs(espObjs) do
		if o.box then o.box.Color3 = theme.accent end
		if o.label then o.label.TextColor3 = theme.accent end
	end
end

local function newEsp(p)
	local o = {}
	o.box = make("BoxHandleAdornment", {Name = "BuzESPBox", Size = Vector3.new(4, 6, 2), AlwaysOnTop = true, ZIndex = 5,
		Transparency = 0.35, Color3 = theme.accent, Adornee = nil}, fx)
	o.bill = make("BillboardGui", {Name = "BuzESPTag", Size = UDim2.fromOffset(220, 40), AlwaysOnTop = true,
		MaxDistance = 800, StudsOffset = Vector3.new(0, 3.4, 0), Adornee = nil}, fx)
	o.label = make("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
		TextSize = 13, TextColor3 = theme.accent, TextStrokeTransparency = 0.35, TextStrokeColor3 = Color3.new(0,0,0),
		Text = p.DisplayName}, o.bill)
	return o
end

local function attachEsp(p)
	local o = espObjs[p]
	if not o then return end
	local c = p.Character
	local h = c and c:FindFirstChild("HumanoidRootPart")
	o.box.Adornee = h
	o.box.Size = h and Vector3.new(h.Size.X + 2, h.Size.Y + 2, h.Size.Z + 2) or Vector3.new(4, 6, 2)
	o.bill.Adornee = h
end

local function refreshEsp()
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and esp.on and not espObjs[p] then
			espObjs[p] = newEsp(p)
			attachEsp(p)
		end
	end
	for p, o in pairs(espObjs) do
		if not esp.on or not p.Parent then
			destroyEsp(o)
			espObjs[p] = nil
		end
	end
end

local function scanVehicles()
	for _, b in pairs(espVehBoxes) do b:Destroy() end
	espVehBoxes = {}
	if not esp.veh then return end
	local m = hrp()
	if not m then return end
	local count = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if count >= 60 then break end
		if d:IsA("VehicleSeat") then
			local root = d.AssemblyRootPart or d
			if (root.Position - m.Position).Magnitude < 700 then
				count += 1
				local box = make("BoxHandleAdornment", {Name = "BuzVehESP", Size = Vector3.new(7, 5, 7), AlwaysOnTop = true,
					ZIndex = 4, Transparency = 0.55, Color3 = GOLD, Adornee = root}, fx)
				table.insert(espVehBoxes, box)
			end
		end
	end
end

task.spawn(function()
	while gui.Parent do
		task.wait(0.35)
		if esp.on then
			refreshEsp()
			local m = hrp()
			for p, o in pairs(espObjs) do
				local c = p.Character
				local ph = c and c:FindFirstChild("HumanoidRootPart")
				if ph then
					if o.box.Adornee ~= ph then attachEsp(p) end
					local d = m and math.floor((ph.Position - m.Position).Magnitude) or 0
					o.label.Text = esp.dist and (p.DisplayName .. "  [" .. d .. "m]") or p.DisplayName
					o.box.Color3 = isAlive(p) and theme.accent or Color3.fromRGB(150,150,150)
				else
					o.box.Adornee = nil
					o.bill.Adornee = nil
				end
			end
		elseif next(espObjs) then
			refreshEsp()
		end
	end
end)

task.spawn(function()
	while gui.Parent do
		task.wait(1.5)
		if esp.veh then scanVehicles() end
	end
end)

Players.PlayerRemoving:Connect(function(p)
	local o = espObjs[p]
	if o then destroyEsp(o); espObjs[p] = nil end
end)

local tEsp = addToggle("ESP", "Oyuncu ESP", function(on)
	esp.on = on
	refreshEsp()
end)
local tVehEsp = addToggle("ESP", "Araç ESP", function(on)
	esp.veh = on
	scanVehicles()
end)
local tDist = addToggle("ESP", "Mesafe göster", function(on) esp.dist = on end, true)
addButton("ESP", "ESP'yi temizle", function()
	tEsp(false)
	tVehEsp(false)
	for _, b in pairs(espVehBoxes) do b:Destroy() end
	espVehBoxes = {}
	refreshEsp()
end)

--== TARGET ==--
targetLabel = addLabel("Target", "Hedef oyuncu: yok")
addButton("Target", "En yakın oyuncu", function()
	local p = nearestPlayer()
	if p then setTarget(p) end
end)
local tAuto = addToggle("Target", "Oto hedef (en yakın)", function(on)
	S.autoTarget = on
	if on then
		task.spawn(function()
			while S.autoTarget and gui.Parent do
				local p = nearestPlayer()
				if p and p ~= S.target then setTarget(p) end
				task.wait(1.5)
			end
		end)
	end
end)
addButton("Target", "Listeyi yenile", refreshList)
addButton("Target", "Hedefi temizle", function() setTarget(nil) end)

--== HEDEF (konum) ==--
posLabel = addLabel("Hedef", "Konum hedefi: yok")
addButton("Hedef", "Dokunduğum yer", function()
	local h = LP:GetMouse().Hit
	if h then setPos(h.Position) end
end)
addButton("Hedef", "Bulunduğum yer", function()
	local m = hrp()
	if m then setPos(m.Position) end
end)
addButton("Hedef", "En yakın oyuncunun yeri", function()
	local p = nearestPlayer()
	local ph = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if ph then setPos(ph.Position) end
end)
addButton("Hedef", "Konumu temizle", clearPos)

--== ANA ==--
statusLabel = addLabel("Ana", "Durum: hazır")
addButton("Ana", "Merhaba de (konsol)", function() print("Merhaba boss man") end)
addButton("Ana", "Hedefe fırlat", function()
	local _, veh = resolveMover()
	burst(veh and S.flingCarPower or S.flingPower, S.flingLift)
end)
addButton("Ana", "Fly'ı aç", flyStart)
addButton("Ana", "TLP'ye ışınlan", function()
	setMode("Araç")
	teleportToTarget()
end)
addButton("Ana", "Her şeyi durdur", function() stopAll() end)
addButton("Ana", "Durum testi", function()
	local m, veh = resolveMover()
	if m then
		report((veh and "Araç: " or "Karakter: ") .. m:GetFullName())
	else
		report("Hareket parçası yok (arabaya bir kez bin)")
	end
end)

--== DÖNGÜ ==--
local moveConn = RunService.Stepped:Connect(function(_, dt)
	local s = seat()
	local m = s and (s.AssemblyRootPart or s) or hrp()
	if not m then return end

	if s then
		local root = s.AssemblyRootPart or s
		if S.car ~= root then
			S.car = root
			report("Araç hafızaya alındı")
		end
	end
	if S.car and not S.car.Parent then S.car = nil end

	if holdCar and not fly.on and not S.flingOn and not S.loopOn then
		if holdPart ~= m then
			holdPart = m
			holdCF = m.CFrame
		end
		if holdCF then
			m.CFrame = holdCF
			m.AssemblyLinearVelocity = Vector3.zero
			m.AssemblyAngularVelocity = Vector3.zero
		end
		return
	end
	holdPart = nil
	holdCF = nil

	local veh = s ~= nil
	local vec = Vector3.zero
	local moving = false

	if fly.on then
		local cam = workspace.CurrentCamera
		local dir = Vector3.zero
		if cam then
			local cf = cam.CFrame
			if held.f then dir += cf.LookVector end
			if held.b then dir -= cf.LookVector end
			if held.r then dir += cf.RightVector end
			if held.l then dir -= cf.RightVector end
		end
		if held.u then dir += Vector3.new(0, 1, 0) end
		if held.d then dir -= Vector3.new(0, 1, 0) end
		if dir.Magnitude > 0 then
			vec += dir.Unit * fly.speed
			moving = true
		end
	end

	if S.flingOn then
		local d = flingDir(m)
		if d then
			vec += d * (veh and S.flingCarPower or S.flingPower) + Vector3.new(0, S.flingLift, 0)
			moving = true
			if veh then contactFling(m, S.flingCarPower) end
		end
	elseif S.loopOn then
		local d = flingDir(m)
		if d then
			vec += d * S.loopSpeed + Vector3.new(0, S.loopPower, 0)
			moving = true
			if S.lock then
				local tp = targetPos()
				if tp then
					m.CFrame = CFrame.lookAt(m.Position, Vector3.new(tp.X, m.Position.Y, tp.Z))
				end
			end
		end
	end

	if moving then
		hoverPart = nil
		hoverCF = nil
		if not veh then
			standForMove()
		else
			local h = hum()
			if h and h.PlatformStand then h.PlatformStand = false end
		end
		push(m, vec, dt, veh)
		if veh and noFlip then upright(m) end
	elseif fly.on then
		if hoverPart ~= m or not hoverCF then
			hoverPart = m
			hoverCF = m.CFrame
			if veh and noFlip then
				upright(m)
				hoverCF = m.CFrame
			end
		end
		m.CFrame = hoverCF
		m.AssemblyLinearVelocity = Vector3.zero
		m.AssemblyAngularVelocity = Vector3.zero
	else
		hoverPart = nil
		hoverCF = nil
	end
end)

--== AYAR ==--
local setR, setG, setB
addLabel("Ayar", "Menü rengi (RGB). Yazı rengi okunabilirlik için otomatik seçilir.")

local function setBoth(acc, bg)
	theme.accent = acc
	theme.bg = bg
	if setR then setR(math.floor(acc.R * 255 + 0.5)) end
	if setG then setG(math.floor(acc.G * 255 + 0.5)) end
	if setB then setB(math.floor(acc.B * 255 + 0.5)) end
	applyTheme()
end

addButton("Ayar", "Mavi (varsayılan)", function() setBoth(Color3.fromRGB(11,92,171), Color3.fromRGB(233,244,251)) end)
addButton("Ayar", "Mor", function() setBoth(Color3.fromRGB(122,58,196), Color3.fromRGB(242,236,251)) end)
addButton("Ayar", "Yeşil", function() setBoth(Color3.fromRGB(24,140,86), Color3.fromRGB(233,250,241)) end)
addButton("Ayar", "Kırmızı", function() setBoth(Color3.fromRGB(190,48,48), Color3.fromRGB(252,236,236)) end)
addButton("Ayar", "Gece (koyu)", function() setBoth(Color3.fromRGB(90,150,255), Color3.fromRGB(26,34,48)) end)

setR = addSlider("Ayar", "Aksan R", 0, 255, 11, function(v)
	theme.accent = Color3.fromRGB(v, math.floor(theme.accent.G * 255 + 0.5), math.floor(theme.accent.B * 255 + 0.5))
	applyTheme()
end)
setG = addSlider("Ayar", "Aksan G", 0, 255, 92, function(v)
	theme.accent = Color3.fromRGB(math.floor(theme.accent.R * 255 + 0.5), v, math.floor(theme.accent.B * 255 + 0.5))
	applyTheme()
end)
setB = addSlider("Ayar", "Aksan B", 0, 255, 171, function(v)
	theme.accent = Color3.fromRGB(math.floor(theme.accent.R * 255 + 0.5), math.floor(theme.accent.G * 255 + 0.5), v)
	applyTheme()
end)

--== GÖRSEL / FPS ==--
local fps = make("TextLabel", {Visible = false, Size = UDim2.fromOffset(90, 28), Position = UDim2.fromOffset(10, 60),
	BackgroundColor3 = ICE, TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 14}, gui)
round(fps, 10)
reg("bg", fps); reg("text", fps)
local frames, last = 0, os.clock()
local fpsConn = RunService.RenderStepped:Connect(function()
	frames += 1
	if os.clock() - last >= 1 then
		fps.Text = "FPS: " .. frames
		frames, last = 0, os.clock()
	end
end)
gui.Destroying:Connect(function() fpsConn:Disconnect() end)

local tFps = addToggle("Görsel", "FPS göstergesi", function(on) fps.Visible = on end)
local shadows = Lighting.GlobalShadows
local tShadow = addToggle("Görsel", "Gölgeleri kapat", function(on)
	Lighting.GlobalShadows = not on and shadows
end)
local ambient = Lighting.Ambient
local tAmb = addToggle("Görsel", "Gece parlaklığı", function(on)
	Lighting.Ambient = on and Color3.fromRGB(180,180,180) or ambient
end)

--== SIFIRLAMA / KAPATMA ==--
function stopAll()
	tFling(false)
	tLoop(false)
	tLock(false)
	tHold(false)
	tTlp(false)
	tFlipA(false)
	tFlipA(true)
	tFlipB(false)
	tFlipB(true)
	tContact(false)
	tContact(true)
	tFps(false)
	tShadow(false)
	tAmb(false)
	tEsp(false)
	tVehEsp(false)
	tDist(false)
	tDist(true)
	tAuto(false)
	flyStop()
	flyPanel.Visible = false
	S.lock = false
	S.autoTarget = false
	setMode("Oto")
	drag = nil
	setTarget(nil)
	clearPos()
	hl.Enabled = false
	hl.Adornee = nil
	marker.Transparency = 1
	for _, o in pairs(espObjs) do destroyEsp(o) end
	espObjs = {}
	for _, b in pairs(espVehBoxes) do b:Destroy() end
	espVehBoxes = {}
	esp.on = false
	esp.veh = false
	stopMove()
	report("Sıfırlandı")
end

local function shutdown()
	stopAll()
	fps.Visible = false
	Lighting.GlobalShadows = shadows
	Lighting.Ambient = ambient
	theme.accent = BLUE
	theme.bg = ICE
	if moveConn then moveConn:Disconnect() end
	if gui then gui:Destroy() end
end

addButton("Ayar", "Menüyü kapat", shutdown)
gui.Destroying:Connect(function()
	drag = nil
	if targetConn then targetConn:Disconnect() end
	if moveConn then moveConn:Disconnect() end
	if hl and hl.Parent then hl:Destroy() end
	if marker and marker.Parent then marker:Destroy() end
	if fx and fx.Parent then fx:Destroy() end
	for _, o in pairs(espObjs) do destroyEsp(o) end
end)

--== SÜRÜKLEME ==--
local open = true
onClick(mini, function()
	open = not open
	body.Visible = open
	panel.Size = UDim2.fromOffset(340, open and 250 or 44)
	mini.Text = open and "—" or "+"
end)

local function makeDraggable(frame, handle)
	local dragging, start, origin
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging, start, origin = i, i.Position, frame.Position
		end
	end)
	local c1 = UIS.InputChanged:Connect(function(i)
		if dragging and (i == dragging or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - start
			frame.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
		end
	end)
	local c2 = UIS.InputEnded:Connect(function(i)
		if i == dragging or i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = nil end
	end)
	gui.Destroying:Connect(function()
		c1:Disconnect()
		c2:Disconnect()
	end)
end
makeDraggable(panel, title)
makeDraggable(flyPanel, flyTitle)

--== BAŞLAT ==--
applyTheme()
setMode("Oto")
select("Ana")
report("Hazır - arabaya bir kez bin, sonra fırlat")
