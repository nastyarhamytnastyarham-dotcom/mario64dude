--[[ LOCAL MAP LOADER (client-side only)
 Paste an asset ID (or toolbox link) of a Model/Map -> it loads into YOUR workspace only.
 Other players can't see it. You can walk on it, move / rotate / scale it, TP to it, delete it.

 RUN: execute in your client executor (needs game:GetObjects), or as a LocalScript in your own game.
 Use the MODEL asset ID from the toolbox URL: create.roblox.com/store/asset/<ID>/...
]]

local CONFIG = {
	StripScripts = true,   -- removes Scripts/LocalScripts from loaded maps (safer + faster)
	AnchorAll = true,      -- anchors every part so the map doesn't fall apart
	SpawnDistance = 14,    -- studs in front of you
	NudgeStep = 5,         -- default move step (editable in the UI)
	RotateStep = 15,       -- degrees
}

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local lp = Players.LocalPlayer

pcall(function()
	for _, p in ipairs({(gethui and gethui()) or lp.PlayerGui, lp.PlayerGui}) do
		local o = p:FindFirstChild("LocalMapLoaderUI")
		if o then o:Destroy() end
	end
end)

---------------------------------------------------------------- STATE
local maps, selected = {}, nil
local holder = workspace:FindFirstChild("LocalMaps") or Instance.new("Folder")
holder.Name = "LocalMaps"
holder.Parent = workspace

---------------------------------------------------------------- LOADING
local function fetch(id)
	local ok, res = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
	if ok and type(res) == "table" and #res > 0 then return res end
	ok, res = pcall(function() return game:GetService("InsertService"):LoadAsset(id):GetChildren() end)
	if ok and type(res) == "table" and #res > 0 then return res end
	return nil
end

local function getHRP()
	local c = lp.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function placeInFront(model)
	local hrp = getHRP()
	if not hrp then return end
	local ok, cf, size = pcall(function() return model:GetBoundingBox() end)
	if not ok then return end
	local look = hrp.CFrame.LookVector * Vector3.new(1, 0, 1)
	local target = hrp.Position + look.Unit * (CONFIG.SpawnDistance + size.Z / 2)
	target = Vector3.new(target.X, hrp.Position.Y - 3 + size.Y / 2, target.Z)
	model:PivotTo(model:GetPivot() + (target - cf.Position))
end

local function prep(model)
	for _, d in ipairs(model:GetDescendants()) do
		if CONFIG.StripScripts and (d:IsA("Script") or d:IsA("LocalScript")) then
			d:Destroy()
		elseif CONFIG.AnchorAll and d:IsA("BasePart") then
			d.Anchored = true
		end
	end
end

---------------------------------------------------------------- UI
local gui = Instance.new("ScreenGui")
gui.Name = "LocalMapLoaderUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
local okp = pcall(function() gui.Parent = (gethui and gethui()) or lp.PlayerGui end)
if not okp or not gui.Parent then gui.Parent = lp.PlayerGui end

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(270, 360)
panel.Position = UDim2.new(0, 10, 0.5, -180)
panel.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
panel.BackgroundTransparency = 0.08
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", panel)
stroke.Color, stroke.Thickness = Color3.fromRGB(90, 200, 255), 1.5

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 0, 30)
title.BackgroundTransparency = 1
title.Text = "  LOCAL MAP LOADER"
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextColor3 = Color3.new(1, 1, 1)
title.Parent = panel

local content = Instance.new("ScrollingFrame")
content.Size = UDim2.new(1, -12, 1, -38)
content.Position = UDim2.fromOffset(6, 34)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 3
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.CanvasSize = UDim2.new()
content.Parent = panel
local lay = Instance.new("UIListLayout", content)
lay.Padding = UDim.new(0, 6)

local function mkBtn(parent, text, color, cb)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 32)
	b.BackgroundColor3 = color or Color3.fromRGB(50, 60, 80)
	b.Text = text
	b.Font = Enum.Font.GothamMedium
	b.TextSize = 13
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
	if cb then b.Activated:Connect(cb) end
	return b
end

local function mkBox(placeholder, default)
	local t = Instance.new("TextBox")
	t.Size = UDim2.new(1, 0, 0, 32)
	t.BackgroundColor3 = Color3.fromRGB(35, 38, 50)
	t.PlaceholderText = placeholder
	t.Text = default or ""
	t.ClearTextOnFocus = false
	t.Font = Enum.Font.Gotham
	t.TextSize = 14
	t.TextColor3 = Color3.new(1, 1, 1)
	t.PlaceholderColor3 = Color3.fromRGB(140, 145, 160)
	t.Parent = content
	Instance.new("UICorner", t).CornerRadius = UDim.new(0, 7)
	return t
end

local idBox = mkBox("Asset ID or toolbox link")

local row = Instance.new("Frame")
row.Size = UDim2.new(1, 0, 0, 32)
row.BackgroundTransparency = 1
row.Parent = content
local rl = Instance.new("UIGridLayout", row)
rl.CellSize = UDim2.new(0.5, -3, 1, 0)
rl.CellPadding = UDim2.fromOffset(6, 0)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, 0, 0, 18)
status.BackgroundTransparency = 1
status.Text = "Ready"
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextColor3 = Color3.fromRGB(160, 220, 255)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = content

local listFrame = Instance.new("Frame")
listFrame.Size = UDim2.new(1, 0, 0, 0)
listFrame.AutomaticSize = Enum.AutomaticSize.Y
listFrame.BackgroundTransparency = 1
listFrame.Parent = content
local ll = Instance.new("UIListLayout", listFrame)
ll.Padding = UDim.new(0, 4)

local stepBox = mkBox("Move step (studs)", tostring(CONFIG.NudgeStep))

local grid = Instance.new("Frame")
grid.Size = UDim2.new(1, 0, 0, 0)
grid.AutomaticSize = Enum.AutomaticSize.Y
grid.BackgroundTransparency = 1
grid.Parent = content
local gl = Instance.new("UIGridLayout", grid)
gl.CellSize = UDim2.new(0.25, -5, 0, 32)
gl.CellPadding = UDim2.fromOffset(6, 6)

local function setStatus(t) status.Text = t end

local function rebuildList()
	for _, c in ipairs(listFrame:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	for i, m in ipairs(maps) do
		local b = mkBtn(listFrame, (i == selected and "> " or "") .. m.Name, i == selected and Color3.fromRGB(40, 130, 200) or nil, function()
			selected = i
			rebuildList()
		end)
		b.Size = UDim2.new(1, 0, 0, 28)
	end
end

local function sel()
	return selected and maps[selected]
end

local function stepVal()
	return tonumber(stepBox.Text) or CONFIG.NudgeStep
end

local function move(v)
	local m = sel()
	if m then m:PivotTo(m:GetPivot() + v * stepVal()) end
end

local function spin(deg)
	local m = sel()
	if m then m:PivotTo(m:GetPivot() * CFrame.Angles(0, math.rad(deg), 0)) end
end

local function rescale(f)
	local m = sel()
	if m then pcall(function() m:ScaleTo(m:GetScale() * f) end) end
end

local function loadMap()
	local id = tonumber(idBox.Text:match("%d+"))
	if not id then setStatus("Enter a valid asset ID") return end
	setStatus("Loading " .. id .. "...")
	task.spawn(function()
		local objs = fetch(id)
		if not objs then setStatus("Failed (not a public model, or executor can't load it)") return end
		local model = Instance.new("Model")
		model.Name = "Map_" .. id
		for _, o in ipairs(objs) do o.Parent = model end
		prep(model)
		model.Parent = holder
		placeInFront(model)
		table.insert(maps, model)
		selected = #maps
		rebuildList()
		setStatus("Loaded " .. #model:GetDescendants() .. " objects")
	end)
end

mkBtn(row, "Load Map", Color3.fromRGB(40, 150, 90), loadMap)
mkBtn(row, "Clear All", Color3.fromRGB(170, 60, 60), function()
	for _, m in ipairs(maps) do m:Destroy() end
	table.clear(maps)
	selected = nil
	rebuildList()
	setStatus("Cleared")
end)

local controls = {
	{"X -", function() move(Vector3.new(-1, 0, 0)) end}, {"X +", function() move(Vector3.new(1, 0, 0)) end},
	{"Z -", function() move(Vector3.new(0, 0, -1)) end}, {"Z +", function() move(Vector3.new(0, 0, 1)) end},
	{"Up", function() move(Vector3.new(0, 1, 0)) end}, {"Down", function() move(Vector3.new(0, -1, 0)) end},
	{"Rot L", function() spin(-CONFIG.RotateStep) end}, {"Rot R", function() spin(CONFIG.RotateStep) end},
	{"Bigger", function() rescale(1.15) end}, {"Smaller", function() rescale(1 / 1.15) end},
	{"Pull to me", function() local m = sel() if m then placeInFront(m) end end},
	{"TP to it", function()
		local m, hrp = sel(), getHRP()
		if m and hrp then
			local cf, size = m:GetBoundingBox()
			hrp.CFrame = CFrame.new(cf.Position + Vector3.new(0, size.Y / 2 + 5, 0))
		end
	end},
	{"Delete", function()
		if selected then
			maps[selected]:Destroy()
			table.remove(maps, selected)
			selected = #maps > 0 and #maps or nil
			rebuildList()
		end
	end},
}
for _, c in ipairs(controls) do mkBtn(grid, c[1], nil, c[2]) end

-- collapse + drag
local collapsed = false
local cbtn = Instance.new("TextButton")
cbtn.Size = UDim2.fromOffset(30, 26)
cbtn.Position = UDim2.new(1, -34, 0, 2)
cbtn.BackgroundColor3 = Color3.fromRGB(50, 60, 80)
cbtn.Text = "-"
cbtn.TextColor3 = Color3.new(1, 1, 1)
cbtn.Font = Enum.Font.GothamBold
cbtn.TextSize = 18
cbtn.Parent = panel
Instance.new("UICorner", cbtn).CornerRadius = UDim.new(0, 6)
cbtn.Activated:Connect(function()
	collapsed = not collapsed
	content.Visible = not collapsed
	panel.Size = collapsed and UDim2.fromOffset(270, 34) or UDim2.fromOffset(270, 360)
	cbtn.Text = collapsed and "+" or "-"
end)

do
	local dragging, startPos, startIn
	title.Active = true
	title.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging, startPos, startIn = true, panel.Position, i.Position
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - startIn
			panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end
