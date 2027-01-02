repeat task.wait() until game:IsLoaded() and game:GetService("Players").LocalPlayer

local safeRef = cloneref or function(obj) return obj end
local Players = safeRef(game:GetService("Players"))
local ReplicatedStorage = safeRef(game:GetService("ReplicatedStorage"))
local RunService = game:GetService("RunService")
local TweenService = safeRef(game:GetService("TweenService"))
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local GuiService = safeRef(game:GetService("GuiService"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local CommF_ = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CommF_")

-- Anti AFK
player.Idled:Connect(function()
	VirtualUser:CaptureController()
	VirtualUser:ClickButton2(Vector2.new())
end)

--==================================================
-- CHARACTER
--==================================================

local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local hrp = character:WaitForChild("HumanoidRootPart")

--==================================================
-- TARGET COORDINATES (MANUAL TP & TOGGLE LOCK)
--==================================================

local TARGET_PRISON = Vector3.new(4872.84, 10.86, 716.06)
local TARGET_FROZEN = Vector3.new(1298.14, 23.89, -1362.61)
local TARGET_CAFE   = Vector3.new(-380.41, 73.36, 303.24)
local TARGET_PIRATE = Vector3.new(-1004.15, 7.00, 3856.12)

local TARGET_P1 = Vector3.new(5351.27, 8.91, 1095.33)
local TARGET_P2 = Vector3.new(5522.91, 10.63, 930.93)
local TARGET_P3 = Vector3.new(5075.45, 12.05, 453.28)

--==================================================
-- REDEEM CODES LIST (AKTIF)
--==================================================

local REDEEM_CODES = {
	-- 2x EXP Codes
	"EASTEREXP",
	"SUB2GAMERROBOT_EXP1",
	"Sub2Fer999",
	"Enyu_is_Pro",
	"Magicbus",
	"JCWK",
	"Starcodeheo",
	"Bluxxy",
	"StrawHatMaine",
	"Sub2OfficialNoobie",
	"Sub2NoobMaster123",
	"Sub2Daigrock",
	"Axiore",
	"TantaiGaming",
	"TheGreatAce",
	"Sub2CaptainMaui",
	"kittgaming",
	-- Title & Beli Codes
	"BIGNEWS",
	"Fudd10",
	"fudd10_v2",
	"CHANDLER",
	-- Stat Reset Codes (hapus "--" jika memang ingin reset stat)
	-- "KITT_RESET",
	-- "Sub2UncleKizaru",
	-- "SUB2GAMERROBOT_RESET1",
}

--==================================================
-- SETTINGS & VARIABLES
--==================================================

local FLY_SPEED = 175
local ARRIVE_DISTANCE = 3
local SMOOTHNESS = 0.3

local flying = false
local flyConnection = nil

local p1Active = false
local p2Active = false
local p3Active = false
local lockConnection = nil

local highJump = false
local autoAttack = false
local autoMelee = false
local autoSea2 = false
local isRedeeming = false

local ActiveTween = nil
local LastTweenTarget = nil
local LastTravel = 0
local LastTakeQuest = 0
local SpawnPatrolIndex = 1

local prisonerTalkDone = false
local ATTACK_DELAY = 0.3
local LastAttack = 0
local LastBusoTry = 0

local isGrounding = false      -- jeda menapak tanah saat ambil quest (reset air-time)
local USE_BRING_MOB = false    -- false = matikan BringMob & SimulationRadius sepenuhnya
local BRING_DELAY = 1.5        -- jeda tarik mob jika USE_BRING_MOB diubah ke true
local LastBring = 0
local LastSimRadius = 0

local NextAttackDelay = 0.5 -- taruh di SETTINGS & VARIABLES
--==================================================
-- CLEANUP GUI LAMA
--==================================================

for _, name in ipairs({"PremiumHilmi", "SimpleUI", "KaitunUIKrita"}) do
	local oldGui = playerGui:FindFirstChild(name)
	if oldGui then
		oldGui:Destroy()
	end
end

--==================================================
-- GUI SETUP (PREMIUM HILMI)
--==================================================

local EXPANDED_SIZE = UDim2.new(0, 340, 0, 456)
local MINIMIZED_SIZE = UDim2.new(0, 220, 0, 44)

local BTN_OFF_COLOR = Color3.fromRGB(22, 28, 36)
local BTN_ON_COLOR = Color3.fromRGB(35, 155, 80)

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PremiumHilmi"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.AnchorPoint = Vector2.new(0.5, 0)
frame.Size = EXPANDED_SIZE
frame.Position = UDim2.new(0.5, 0, 0, 60)
frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
frame.BackgroundTransparency = 0.05
frame.ClipsDescendants = true
frame.Parent = screenGui

Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)

local gradient = Instance.new("UIGradient", frame)
gradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(172, 224, 112)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 199, 164)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(72, 133, 245))
})
gradient.Rotation = 0

local edge = Instance.new("UIStroke", frame)
edge.Color = Color3.fromRGB(196, 196, 196)
edge.Thickness = 3
edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

-- Auto Scale untuk HP / Layar Kecil (PC tetap 1.0)
local uiScale = Instance.new("UIScale", frame)

local function updateResponsiveScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

	if isMobile or vp.Y < 600 then
		-- Skala otomatis menyesuaikan tinggi layar HP (kisaran 0.65 - 0.78)
		local targetScale = math.clamp((vp.Y * 0.82) / 500, 0.62, 0.78)
		uiScale.Scale = targetScale
		frame.Position = UDim2.new(0.5, 0, 0, 24)
	else
		uiScale.Scale = 1
	end
end

updateResponsiveScale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveScale)
end

--==================================================
-- HEADER (DRAGGABLE + TITLE + MINIMIZE BUTTON)
--==================================================

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 44)
header.BackgroundTransparency = 1
header.Parent = frame

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Size = UDim2.new(1, -54, 1, 0)
title.Position = UDim2.new(0, 14, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Premium Hilmi"
title.Font = Enum.Font.GothamBold
title.TextSize = 18
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextStrokeTransparency = 0.75
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Name = "MinimizeButton"
minBtn.AnchorPoint = Vector2.new(1, 0.5)
minBtn.Size = UDim2.new(0, 28, 0, 28)
minBtn.Position = UDim2.new(1, -8, 0.5, 0)
minBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
minBtn.BackgroundTransparency = 0.65
minBtn.Text = "-"
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 18
minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minBtn.ZIndex = 5
minBtn.Parent = header

Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 8)

-- Dragging (PC & Mobile)
do
	local dragging = false
	local dragInput = nil
	local dragStart = nil
	local startPos = nil

	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	header.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
end

--==================================================
-- CONTENT CONTAINER
--==================================================

local content = Instance.new("Frame")
content.Name = "Content"
content.Size = UDim2.new(1, 0, 1, -44)
content.Position = UDim2.new(0, 0, 0, 44)
content.BackgroundTransparency = 1
content.Parent = frame

local divider = Instance.new("Frame")
divider.Size = UDim2.new(1, -24, 0, 1)
divider.Position = UDim2.new(0, 12, 0, 0)
divider.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
divider.BackgroundTransparency = 0.6
divider.BorderSizePixel = 0
divider.Parent = content

local timeLabel = Instance.new("TextLabel")
timeLabel.Name = "TimeLabel"
timeLabel.Size = UDim2.new(1, -24, 0, 20)
timeLabel.Position = UDim2.new(0, 12, 0, 6)
timeLabel.BackgroundTransparency = 1
timeLabel.Text = "00:00:00"
timeLabel.Font = Enum.Font.GothamSemibold
timeLabel.TextSize = 12
timeLabel.TextColor3 = Color3.fromRGB(240, 250, 255)
timeLabel.TextStrokeTransparency = 0.8
timeLabel.Parent = content

local infoBox = Instance.new("Frame")
infoBox.Size = UDim2.new(1, -24, 0, 56)
infoBox.Position = UDim2.new(0, 12, 0, 30)
infoBox.BackgroundColor3 = Color3.fromRGB(15, 20, 28)
infoBox.BackgroundTransparency = 0.4
infoBox.BorderSizePixel = 0
infoBox.Parent = content
Instance.new("UICorner", infoBox).CornerRadius = UDim.new(0, 8)

local coordLabel = Instance.new("TextLabel")
coordLabel.Size = UDim2.new(1, -16, 0, 24)
coordLabel.Position = UDim2.new(0, 8, 0, 5)
coordLabel.BackgroundTransparency = 1
coordLabel.TextColor3 = Color3.fromRGB(230, 235, 240)
coordLabel.Font = Enum.Font.GothamSemibold
coordLabel.TextSize = 12
coordLabel.Text = "X: 0.00  |  Y: 0.00  |  Z: 0.00"
coordLabel.Parent = infoBox

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -16, 0, 22)
statusLabel.Position = UDim2.new(0, 8, 0, 29)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Status: Ready"
statusLabel.TextColor3 = Color3.fromRGB(115, 255, 130)
statusLabel.Font = Enum.Font.GothamBold
statusLabel.TextSize = 12
statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
statusLabel.Parent = infoBox

local function setStatus(msg, color)
	statusLabel.Text = "Status: " .. tostring(msg)
	statusLabel.TextColor3 = color or Color3.fromRGB(115, 255, 130)
end

--==================================================
-- BUTTONS GRID (2 KOLOM x 5 BARIS) + REDEEM & AUTO SEA 2
--==================================================

local buttonGrid = Instance.new("Frame")
buttonGrid.Name = "ButtonGrid"
buttonGrid.Size = UDim2.new(1, -24, 0, 214)
buttonGrid.Position = UDim2.new(0, 12, 0, 96)
buttonGrid.BackgroundTransparency = 1
buttonGrid.Parent = content

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0.5, -5, 0, 36)
gridLayout.CellPadding = UDim2.new(0, 10, 0, 8)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = buttonGrid

local function createButton(name, text, order)
	local button = Instance.new("TextButton")
	button.Name = name
	button.LayoutOrder = order
	button.BackgroundColor3 = BTN_OFF_COLOR
	button.BackgroundTransparency = 0.25
	button.BorderSizePixel = 0
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 13
	button.Text = text
	button.Parent = buttonGrid

	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
	return button
end

-- Row 1: Fly TP
local tpPrisonButton = createButton("GoToPrison", "Prison", 1)
local tpFrozenButton = createButton("GoToFrozen", "Frozen", 2)

-- Row 2: Fly TP
local tpCafeButton   = createButton("GoToCafe", "Cafe", 3)
local tpPirateButton = createButton("GoToPirate", "Pirate", 4)

-- Row 3: Lock Position Toggles
local btnP1 = createButton("ToggleP1", "P1: OFF", 5)
local btnP2 = createButton("ToggleP2", "P2: OFF", 6)

-- Row 4: P3 & HighJump
local btnP3      = createButton("ToggleP3", "P3: OFF", 7)
local jumpButton = createButton("HighJump", "High Jump: OFF", 8)

-- Row 5: Auto Attack & Auto Melee Stat
local autoAttackButton = createButton("AutoAttack", "Auto Attack: OFF", 9)
local autoMeleeButton  = createButton("AutoMelee", "Melee: OFF", 10)

-- Row 6 (Full-Width): Redeem All Codes
local redeemButton = Instance.new("TextButton")
redeemButton.Name = "RedeemCodes"
redeemButton.Size = UDim2.new(1, -24, 0, 36)
redeemButton.Position = UDim2.new(0, 12, 0, 316)
redeemButton.BackgroundColor3 = BTN_OFF_COLOR
redeemButton.BackgroundTransparency = 0.25
redeemButton.BorderSizePixel = 0
redeemButton.TextColor3 = Color3.new(1, 1, 1)
redeemButton.Font = Enum.Font.GothamBold
redeemButton.TextSize = 13
redeemButton.Text = "Redeem All Codes"
redeemButton.Parent = content
Instance.new("UICorner", redeemButton).CornerRadius = UDim.new(0, 8)

-- Row 7 (Full-Width): Auto Sea 2 Toggle
local sea2Button = Instance.new("TextButton")
sea2Button.Name = "AutoSea2"
sea2Button.Size = UDim2.new(1, -24, 0, 36)
sea2Button.Position = UDim2.new(0, 12, 0, 360)
sea2Button.BackgroundColor3 = BTN_OFF_COLOR
sea2Button.BackgroundTransparency = 0.25
sea2Button.BorderSizePixel = 0
sea2Button.TextColor3 = Color3.new(1, 1, 1)
sea2Button.Font = Enum.Font.GothamBold
sea2Button.TextSize = 13
sea2Button.Text = "Auto Sea 2: OFF"
sea2Button.Parent = content
Instance.new("UICorner", sea2Button).CornerRadius = UDim.new(0, 8)

--==================================================
-- LOGIKA MINIMIZE / MAXIMIZE
--==================================================

local isMinimized = false
local tweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

minBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	if isMinimized then
		minBtn.Text = "+"
		content.Visible = false
		TweenService:Create(frame, tweenInfo, { Size = MINIMIZED_SIZE }):Play()
	else
		minBtn.Text = "-"
		content.Visible = true
		TweenService:Create(frame, tweenInfo, { Size = EXPANDED_SIZE }):Play()
	end
end)

--==================================================
-- HELPERS: COLLISION, BODYVELOCITY & TWEEN
--==================================================

local function setCollision(enabled)
	local char = player.Character
	if not char then return end
	for _, obj in ipairs(char:GetDescendants()) do
		if obj:IsA("BasePart") then
			obj.CanCollide = enabled
		end
	end
end

local function clearBodyVelocity()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		for _, v in ipairs(root:GetChildren()) do
			if v.Name == "BodyGyrozz" then
				v:Destroy()
			end
		end
	end
end

local function CancelActiveTween()
	if ActiveTween then
		pcall(function() ActiveTween:Cancel() end)
		ActiveTween = nil
	end
	LastTweenTarget = nil
end

--==================================================
-- MODERN AUTO FARM ENGINE (ANTI-SANGKUT NPC QUEST)
--==================================================

local function GetCurrentSea()
	local ok, sea = pcall(function()
		return require(ReplicatedStorage.Util.Realm).getCurrentSeaAsync()
	end)
	if ok and type(sea) == "string" then
		return sea
	end
	if game.PlaceId == 2753915549 then return "Sea1" end
	if game.PlaceId == 4442272183 then return "Sea2" end
	if game.PlaceId == 7449423635 then return "Sea3" end
	return "Sea1"
end

local function CleanName(rawName)
	local s = tostring(rawName or "")
	s = s:gsub("%s*%[Lv%.?%s*%d+%]", "")
	s = s:gsub("%s*%[Boss%]", "")
	s = s:gsub("%s*%[Raid Boss%]", "")
	s = s:gsub("^%s+", ""):gsub("%s+$", "")
	return s
end

-- Normalisasi tunggal/jamak (exact match agar "Bandit" tidak nyasar ke "Desert Bandit")
local function NormalizeName(rawName)
	local s = CleanName(rawName):lower()
	if s:sub(-3) == "ies" then
		s = s:sub(1, -4) .. "y"
	elseif s:sub(-3) == "men" then
		s = s:sub(1, -4) .. "man"
	elseif s:sub(-3) == "ves" then
		s = s:sub(1, -4) .. "f"
	elseif s:sub(-1) == "s" and s:sub(-2) ~= "ss" then
		s = s:sub(1, -2)
	end
	return s
end

local function MatchEnemy(enemyName, targetName)
	if not enemyName or not targetName then return false end
	local a = NormalizeName(enemyName)
	local b = NormalizeName(targetName)
	if a == "" or b == "" then return false end
	return a == b
end

-- Detektor remote serangan terenkripsi
local attackRemote, attackRemoteId
for _, folder in ipairs({
	ReplicatedStorage:FindFirstChild("Util"),
	ReplicatedStorage:FindFirstChild("Common"),
	ReplicatedStorage:FindFirstChild("Remotes"),
	ReplicatedStorage:FindFirstChild("Assets"),
	ReplicatedStorage:FindFirstChild("FX")
}) do
	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			if child:IsA("RemoteEvent") and child:GetAttribute("Id") then
				attackRemote, attackRemoteId = child, child:GetAttribute("Id")
			end
		end
		folder.ChildAdded:Connect(function(child)
			if child:IsA("RemoteEvent") and child:GetAttribute("Id") then
				attackRemote, attackRemoteId = child, child:GetAttribute("Id")
			end
		end)
	end
end

-- Quest Tracker (tersinkron dengan Main.Quest.Visible)
local QuestController = {
	CurrentQuest = "",
	CurrentQuestName = "",
}

local questUpdateConn
pcall(function()
	local qu = ReplicatedStorage.Remotes:FindFirstChild("QuestUpdate")
	if qu then
		questUpdateConn = qu.OnClientEvent:Connect(function(data)
			if data and typeof(data) == "table" then
				if data.Progress then
					for mobName, _ in pairs(data.Progress) do
						QuestController.CurrentQuest = CleanName(mobName)
						break
					end
				end
				QuestController.CurrentQuestName = tostring(data.InternalQuestName or "")
			else
				QuestController.CurrentQuest = ""
				QuestController.CurrentQuestName = ""
			end
		end)
	end
end)

local function GetGuideData()
	local ok, mod = pcall(function()
		return require(ReplicatedStorage.GuideModule)
	end)
	if ok and mod and mod.Data then
		return mod.Data
	end
	return nil
end

local function GetQuestsTable()
	local ok, tbl = pcall(function()
		return require(ReplicatedStorage.Quests)
	end)
	if ok and type(tbl) == "table" then
		return tbl
	end
	return nil
end

local function GetQuestGui()
	local mainGui = playerGui:FindFirstChild("Main")
	return mainGui and mainGui:FindFirstChild("Quest")
end

local function HasActiveQuest()
	local qGui = GetQuestGui()
	if qGui then
		if not qGui.Visible then
			QuestController.CurrentQuest = ""
			QuestController.CurrentQuestName = ""
			return false
		end
		return true
	end
	return QuestController.CurrentQuest ~= ""
end

local function GetActiveQuestMonster()
	if QuestController.CurrentQuest ~= "" then
		return QuestController.CurrentQuest
	end
	local guide = GetGuideData()
	if guide and guide.QuestData and guide.QuestData.Task then
		for mobName, _ in pairs(guide.QuestData.Task) do
			return CleanName(mobName)
		end
	end
	local qGui = GetQuestGui()
	if qGui and qGui.Visible then
		local ok, text = pcall(function()
			return qGui.Container.QuestTitle.Title.Text
		end)
		if ok and type(text) == "string" then
			local parsed = text:match("Defeat%s+%d+%s+(.-)%s*%(") or text:match("Defeat%s+(.-)%s*%(")
			if parsed and parsed ~= "" then
				return CleanName(parsed)
			end
		end
	end
	return nil
end

local function TableContainsValue(tbl, target)
	for _, val in pairs(tbl) do
		if val == target then
			return true
		elseif typeof(val) == "table" then
			for _, subVal in pairs(val) do
				if subVal == target then
					return true
				end
			end
		end
	end
	return false
end

local function GetQuestNPCPosition(questName, levelReq)
	local guide = GetGuideData()
	if not guide or not guide.NPCList then return nil end

	local nearestPos = nil
	local shortest = math.huge

	for _, npc in pairs(guide.NPCList) do
		if typeof(npc) == "table" and npc.Position then
			local npcNameLower = tostring(npc.NPCName or ""):lower()

			-- Cegah Lv 0-14 (BanditQuest1) nyasar ke NPC Marine Starter
			if questName == "BanditQuest1" and npcNameLower:find("marine") then
				continue
			end

			local matched = false

			-- Cara utama Kaitun: cocokkan angka LevelReq dengan npc.Levels
			if levelReq ~= nil and typeof(npc.Levels) == "table" then
				for _, reqLv in pairs(npc.Levels) do
					if tonumber(reqLv) == tonumber(levelReq) then
						matched = true
						break
					end
				end
			end

			-- Fallback jika ada data string questName di NPCList
			if not matched and questName then
				matched = TableContainsValue(npc, questName)
			end

			if matched then
				local pos = typeof(npc.Position) == "CFrame" and npc.Position.Position or npc.Position
				local d = player:DistanceFromCharacter(pos)
				if d < shortest then
					shortest = d
					nearestPos = pos
				end
			end
		end
	end

	return nearestPos
end

local function GetBestQuest()
	local quests = GetQuestsTable()
	if not quests then return nil end

	local lv = player.Data.Level.Value
	local sea = GetCurrentSea()

	-- Override standar Kaitun (Krita++)
	if lv >= 700 and sea == "Sea1" then
		return {
			NameQuest = "FountainQuest",
			NameMonster = "Galley Captain",
			ID = 2,
			LevelReq = 650,
			NPCPos = GetQuestNPCPosition("FountainQuest", 650),
		}
	elseif lv >= 1450 and sea == "Sea2" then
		return {
			NameQuest = "ForgottenQuest",
			NameMonster = "Water Fighter",
			ID = 2,
			LevelReq = 1450,
			NPCPos = GetQuestNPCPosition("ForgottenQuest", 1450),
		}
	elseif lv >= 275 and lv < 300 and sea == "Sea1" then
		return {
			NameQuest = "ColosseumQuest",
			NameMonster = "Toga Warrior",
			ID = 1,
			LevelReq = 250,
			NPCPos = GetQuestNPCPosition("ColosseumQuest", 250),
		}
	elseif lv >= 190 and lv <= 210 and sea == "Sea1" then
		return {
			NameQuest = "SkyQuest",
			NameMonster = "Dark Master",
			ID = 2,
			LevelReq = 175,
			NPCPos = GetQuestNPCPosition("SkyQuest", 175),
		}
	end

	local bestReq = -1
	local best = nil
	local skipList = {
		BartiloQuest = true,
		Trainees = true,
		MarineQuest = true,
		CitizenQuest = true,
	}

	for questName, questEntries in pairs(quests) do
		if not skipList[tostring(questName)] and typeof(questEntries) == "table" then
			for questId, info in pairs(questEntries) do
				if typeof(info) == "table" and type(info.LevelReq) == "number" and info.LevelReq >= 0 and lv >= info.LevelReq and type(info.Task) == "table" then
					if info.LevelReq > bestReq then
						-- Cek apakah quest ini ada di Sea saat ini lewat npc.Levels
						local npcPos = GetQuestNPCPosition(questName, info.LevelReq)
						if npcPos then
							for mobName, count in pairs(info.Task) do
								if tonumber(count) and count > 1 then
									bestReq = info.LevelReq
									best = {
										NameQuest = questName,
										NameMonster = CleanName(mobName),
										ID = questId,
										LevelReq = info.LevelReq,
										NPCPos = npcPos,
									}
									break
								end
							end
						end
					end
				end
			end
		end
	end

	return best
end

local function EquipBestWeapon()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum or hum.Health <= 0 then return end

	if not char:FindFirstChild("HasBuso") and (tick() - LastBusoTry) >= 5 then
		LastBusoTry = tick()
		task.spawn(function()
			pcall(function() CommF_:InvokeServer("Buso") end)
		end)
	end

	local current = char:FindFirstChildOfClass("Tool")
	if current and (current.ToolTip == "Melee" or current.ToolTip == "Sword") then
		return
	end

	for _, tool in ipairs(player.Backpack:GetChildren()) do
		if tool:IsA("Tool") and tool.ToolTip == "Melee" then
			hum:EquipTool(tool)
			return
		end
	end
	for _, tool in ipairs(player.Backpack:GetChildren()) do
		if tool:IsA("Tool") and tool.ToolTip == "Sword" then
			hum:EquipTool(tool)
			return
		end
	end
end

local function Attack()
	local char = player.Character
	if not char then return end
local parts = {}
	for _, enemy in ipairs(workspace.Enemies:GetChildren()) do
		local eHrp = enemy:FindFirstChild("HumanoidRootPart")
		local eHum = enemy:FindFirstChildOfClass("Humanoid")
		if enemy ~= char and eHrp and eHum and eHum.Health > 0 then
			if player:DistanceFromCharacter(eHrp.Position) <= 55 then
				local targetPart = enemy:FindFirstChild("Head") or eHrp
				parts[#parts + 1] = { enemy, targetPart }
			end
		end
	end
	if #parts == 0 then return end

	local tool = char:FindFirstChildOfClass("Tool")
	if not tool or (tool.ToolTip ~= "Melee" and tool.ToolTip ~= "Sword") then
		return
	end

	pcall(function()
		if (tool.Name == "Black Leg" and tool.Level.Value >= 150) or (tool.Name == "Death Step" and tool.Level.Value >= 400) then
			local skillGui = player.PlayerGui.Main.Skills:FindFirstChild(tool.Name)
			if skillGui and skillGui.V.Cooldown.AbsoluteSize.X <= 0 then
				VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.V, false, game)
				VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.V, false, game)
				task.wait(1.5)
			end
		end
	end)

	local head = parts[1][1]:FindFirstChild("Head") or parts[1][1]:FindFirstChild("HumanoidRootPart")
	local netFolder = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
	local remoteOk = false

	if netFolder and head then
		local regAttack = netFolder:FindFirstChild("RE/RegisterAttack")
		local regHit = netFolder:FindFirstChild("RE/RegisterHit")
		if regAttack and regHit then
			pcall(function()
				regAttack:FireServer(0)
				regHit:FireServer(
					head,
					parts,
					{},
					tostring(player.UserId):sub(2, 4) .. tostring(coroutine.running()):sub(11, 15)
				)
				remoteOk = true
			end)
		end
		if not remoteOk and attackRemote and attackRemoteId then
			pcall(function()
				local seedRemote = netFolder:FindFirstChild("seed")
				if seedRemote then
					local encName = string.gsub("RE/RegisterHit", ".", function(c)
						return string.char(bit32.bxor(string.byte(c), math.floor(workspace:GetServerTimeNow() / 10 % 10) + 1))
					end)
					safeRef(attackRemote):FireServer(
						encName,
						bit32.bxor(attackRemoteId + 909090, seedRemote:InvokeServer() * 2),
						head,
						parts
					)
				end
			end)
		end
	end

	if not remoteOk then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton1(Vector2.new(0, 0))
		end)
	end
end

local function BringMobsNear(targetName, anchorCF)
	if not USE_BRING_MOB then return end

	local now = tick()
	if (now - LastBring) < BRING_DELAY then return end
	LastBring = now

	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") or not anchorCF then return end

	-- Tanpa SimulationRadius: hanya geser mob yang memang sudah natural dimiliki client
	local count = 0
	for _, mob in ipairs(workspace.Enemies:GetChildren()) do
		local mHrp = mob:FindFirstChild("HumanoidRootPart")
		local mHum = mob:FindFirstChildOfClass("Humanoid")
		if mHrp and mHum and mHum.Health > 0 and MatchEnemy(mob.Name, targetName) then
			local distToAnchor = (mHrp.Position - anchorCF.Position).Magnitude
			if distToAnchor <= 65 then
				count = count + 1
				if distToAnchor > 6 then
					local canOwn = false
					if isnetworkowner then
						local ok, res = pcall(isnetworkowner, mHrp)
						if ok then canOwn = res end
					end
					if canOwn then
						mHrp.CanCollide = false
						mHum.WalkSpeed = 0
						mHum.JumpPower = 0
						mHrp.CFrame = anchorCF
					end
				end
				if count >= 2 then break end
			end
		end
	end
end

local function TweenTo(target, waitFinish)
	if not (autoAttack or autoSea2) then
		CancelActiveTween()
		return false
	end

	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return false end

	hum.Sit = false

	local targetPos = typeof(target) == "CFrame" and target.Position or target
	local rot = root.CFrame - root.Position
	local targetCF = CFrame.new(targetPos) * rot
	local distance = (targetPos - root.Position).Magnitude

	if distance <= 4 then
		CancelActiveTween()
		root.CFrame = targetCF
		return true
	end

	if not waitFinish and ActiveTween and ActiveTween.PlaybackState == Enum.PlaybackState.Playing and LastTweenTarget then
		if (LastTweenTarget - targetPos).Magnitude < 6 then
			return true
		end
	end

	local speed
	if distance < 250 then
		speed = 180
	elseif distance < 500 then
		speed = 170
	elseif distance < 1000 then
		speed = 160
	else
		speed = 150
	end

	local travelTime = math.max(distance / speed, 0.05)

	CancelActiveTween()
	LastTweenTarget = targetPos
	ActiveTween = TweenService:Create(
		root,
		TweenInfo.new(travelTime, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
		{ CFrame = targetCF }
	)
	ActiveTween:Play()

	if waitFinish then
		while (autoAttack or autoSea2) and ActiveTween and ActiveTween.PlaybackState == Enum.PlaybackState.Playing do
			if not root.Parent or hum.Health <= 0 then
				CancelActiveTween()
				return false
			end
			task.wait(0.05)
		end
	end

	return true
end

local function TrySmartPortal(targetPos)
	if (tick() - LastTravel) < 2 then return end
	local sea = GetCurrentSea()
	local portals = nil

	if sea == "Sea1" then
		portals = {
			Vector3.new(61163.8515625, 11.6796875, 1819.7841796875),
			Vector3.new(-4607.82275, 872.54248, -1667.55688),
			Vector3.new(-7894.6176757813, 5547.1416015625, -380.29119873047),
		}
	elseif sea == "Sea2" then
		portals = {
			Vector3.new(923.21252441406, 126.9760055542, 32852.83203125),
			Vector3.new(-6508.5581054688, 89.034996032715, -132.83953857422),
		}
	end

	if not portals then return end

	local curDist = player:DistanceFromCharacter(targetPos)
	if curDist < 2500 then return end

	for _, entrance in ipairs(portals) do
		if (targetPos - entrance).Magnitude + 500 < curDist then
			LastTravel = tick()
			CancelActiveTween()
			if not CollectionService:HasTag(player, "Teleporting") then
				pcall(function()
					CommF_:InvokeServer("requestEntrance", entrance)
				end)
				task.wait(0.4)
			end
			return
		end
	end
end

local function FindLiveEnemy(targetName, allowBoss)
	local closest, minDist = nil, math.huge
	for _, v in ipairs(workspace.Enemies:GetChildren()) do
		if allowBoss or not v.Name:find("Boss") then
			local mHrp = v:FindFirstChild("HumanoidRootPart")
			local mHum = v:FindFirstChildOfClass("Humanoid")
			if mHrp and mHum and mHum.Health > 0 and MatchEnemy(v.Name, targetName) then
				local d = player:DistanceFromCharacter(mHrp.Position)
				if d < minDist then
					minDist = d
					closest = v
				end
			end
		end
	end
	return closest
end

-- Kumpulkan semua posisi spawn monster target untuk patroli (anti diam di NPC)
local function FindAllEnemySpawns(targetName, refPos)
	local positions = {}

	local function addUnique(pos)
		for _, p in ipairs(positions) do
			if (p - pos).Magnitude < 15 then return end
		end
		positions[#positions + 1] = pos
	end

	for _, v in ipairs(ReplicatedStorage:GetChildren()) do
		if not v.Name:find("Boss") and MatchEnemy(v.Name, targetName) and v:FindFirstChild("HumanoidRootPart") then
			addUnique(v.HumanoidRootPart.Position)
		end
	end

	local fortFolder = ReplicatedStorage:FindFirstChild("FortBuilderReplicatedSpawnPositionsFolder")
	if fortFolder then
		for _, v in ipairs(fortFolder:GetChildren()) do
			if not v.Name:find("Boss") and MatchEnemy(v.Name, targetName) then
				addUnique(v:GetPivot().Position)
			end
		end
	end

	local worldOrigin = workspace:FindFirstChild("_WorldOrigin")
	local spawns = worldOrigin and worldOrigin:FindFirstChild("EnemySpawns")
	if spawns then
		for _, v in ipairs(spawns:GetChildren()) do
			if not v.Name:find("Boss") and MatchEnemy(v.Name, targetName) then
				addUnique(v:GetPivot().Position)
			end
		end
	end

	if refPos and #positions > 1 then
		table.sort(positions, function(a, b)
			return (a - refPos).Magnitude < (b - refPos).Magnitude
		end)
	end

	return positions
end

--==================================================
-- AUTO TALK TAHANAN P1-P3 (OTOMATIS SAAT LV 190+)
--==================================================

local function ClickGuiButton(btn)
	if not btn or not btn.Visible then return false end

	if type(firesignal) == "function" then
		pcall(firesignal, btn.Activated)
		pcall(firesignal, btn.MouseButton1Click)
	end

	local pos = btn.AbsolutePosition
	local size = btn.AbsoluteSize
	if size.X > 0 and size.Y > 0 then
		local inset = Vector2.zero
		local sg = btn:FindFirstAncestorOfClass("ScreenGui")
		if sg and not sg.IgnoreGuiInset then
			inset = GuiService:GetGuiInset()
		end
		local cx = pos.X + (size.X * 0.5) + inset.X
		local cy = pos.Y + (size.Y * 0.5) + inset.Y
		pcall(function()
			VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
			task.wait(0.05)
			VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
		end)
		return true
	end
	return false
end

local function FindNearestPrisonerNPC(targetPos, maxDist)
	maxDist = maxDist or 35
	local bestNpc, shortest = nil, maxDist

	local function scanFolder(folder)
		if not folder then return end
		for _, obj in ipairs(folder:GetChildren()) do
			if obj:IsA("Model") and obj ~= player.Character and not obj.Name:find("%[Lv") then
				local part = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head") or obj.PrimaryPart
				if part then
					local d = (part.Position - targetPos).Magnitude
					local nameLower = obj.Name:lower()
					if d < shortest then
						if folder.Name == "NPCs" or nameLower:find("prison") or nameLower:find("tahanan") or nameLower:find("escap") then
							shortest = d
							bestNpc = obj
						end
					end
				end
			end
		end
	end

	scanFolder(workspace:FindFirstChild("NPCs"))
	if not bestNpc then
		scanFolder(workspace)
	end
	return bestNpc
end

local function TriggerNPCInteract(npc)
	if not npc then return end

	local prompt = npc:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		if type(fireproximityprompt) == "function" then
			pcall(fireproximityprompt, prompt)
		else
			local key = prompt.KeyboardKeyCode ~= Enum.KeyCode.Unknown and prompt.KeyboardKeyCode or Enum.KeyCode.E
			VirtualInputManager:SendKeyEvent(true, key, false, game)
			task.wait(math.max(prompt.HoldDuration + 0.1, 0.15))
			VirtualInputManager:SendKeyEvent(false, key, false, game)
		end
		return
	end

	local cd = npc:FindFirstChildWhichIsA("ClickDetector", true)
	if cd and type(fireclickdetector) == "function" then
		pcall(fireclickdetector, cd)
		return
	end

	local part = npc:FindFirstChild("Head") or npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart
	local cam = workspace.CurrentCamera
	if part and cam then
		local screenPos, onScreen = cam:WorldToViewportPoint(part.Position)
		if onScreen then
			pcall(function()
				VirtualInputManager:SendMouseButtonEvent(screenPos.X, screenPos.Y, 0, true, game, 0)
				task.wait(0.05)
				VirtualInputManager:SendMouseButtonEvent(screenPos.X, screenPos.Y, 0, false, game, 0)
			end)
		end
	end
	VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
	task.wait(0.1)
	VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
end

local function HandleDialogueChoices()
	local mainGui = playerGui:FindFirstChild("Main")
	local dialogue = mainGui and mainGui:FindFirstChild("Dialogue")
	if not dialogue then return false end

	local t0 = tick()
	while autoAttack and not dialogue.Visible and (tick() - t0) < 2 do
		task.wait(0.1)
	end
	if not dialogue.Visible then return false end

	for _ = 1, 4 do
		if not autoAttack or not dialogue.Visible then break end
		task.wait(0.35)

		local targetBtn = nil
		for _, child in ipairs(dialogue:GetDescendants()) do
			if (child:IsA("TextButton") or child:IsA("ImageButton")) and child.Visible then
				local btnName = child.Name:lower()
				local btnText = child:IsA("TextButton") and child.Text:lower() or ""
				local isCancel = btnName:find("cancel")
					or btnName:find("close")
					or btnText:find("bukan kali ini")
					or btnText:find("nevermind")
					or btnText:find("tidak")
					or btnText:find("cancel")

				if not isCancel and (btnName:find("option") or btnText ~= "") then
					targetBtn = child
					break
				end
			end
		end

		if targetBtn then
			ClickGuiButton(targetBtn)
		else
			ClickGuiButton(dialogue)
		end
		task.wait(0.4)
	end

	return true
end

local function RunAutoTalkPrisoners()
	local points = {
		{ name = "P1", pos = TARGET_P1 },
		{ name = "P2", pos = TARGET_P2 },
		{ name = "P3", pos = TARGET_P3 },
	}

	for _, point in ipairs(points) do
		if not autoAttack then return false end

		setStatus("Lv 190 Talk " .. point.name .. "...", Color3.fromRGB(255, 225, 90))
		TrySmartPortal(point.pos)
		TweenTo(point.pos + Vector3.new(0, 2, 0), true)
		if not autoAttack then return false end

		task.wait(0.35)
		local npc = FindNearestPrisonerNPC(point.pos, 35)
		if npc then
			local npcPart = npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChild("Head") or npc.PrimaryPart
			if npcPart then
				-- Dekati lewat TweenTo agar tidak memicu snap CFrame / Error 267
				TweenTo(npcPart.Position + Vector3.new(0, 1, 4), true)
			end
			if not autoAttack then return false end

			setStatus("Bicara ke " .. npc.Name .. " (" .. point.name .. ")", Color3.fromRGB(115, 255, 130))
			TriggerNPCInteract(npc)
			HandleDialogueChoices()
		else
			setStatus("Talk " .. point.name .. ": NPC tidak ketemu", Color3.fromRGB(255, 140, 100))
		end

		task.wait(0.6)
	end

	return true
end

--==================================================
-- UNLOCK SECOND SEA (DARI KRITA++)
--==================================================

local function UnlockSecondSea()
	local travel = CommF_:InvokeServer("TravelDressrosa")
	if typeof(travel) == "string" and travel:find("Cannot") then
		local data = CommF_:InvokeServer("DressrosaQuestProgress")
		if typeof(data) ~= "table" then return end

		if not data.UsedKey then
			if not data.TalkedDetective then
				setStatus("Sea 2: Bicara ke Detective", Color3.fromRGB(255, 225, 90))
				CommF_:InvokeServer("DressrosaQuestProgress", "Detective")
				task.wait(0.5)
			end

			local keyTool = player.Backpack:FindFirstChild("Key")
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if keyTool and hum then
				hum:EquipTool(keyTool)
				task.wait(0.3)
			end

			setStatus("Sea 2: Pakai Key", Color3.fromRGB(255, 225, 90))
			CommF_:InvokeServer("DressrosaQuestProgress", "UseKey")
			task.wait(0.5)
		elseif not data.KilledIceBoss then
			setStatus("Sea 2: Lawan Ice Admiral", Color3.fromRGB(255, 190, 90))
			local boss = FindLiveEnemy("Ice Admiral")
			if boss then
				local bHrp = boss:FindFirstChild("HumanoidRootPart")
				local bHum = boss:FindFirstChildOfClass("Humanoid")
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")

				if bHrp and bHum and bHum.Health > 0 and root and hum then
					local startTick = tick()
					repeat
						if not autoSea2 or not root.Parent or hum.Health <= 0 then break end
						if not boss.Parent or not bHrp.Parent or bHum.Health <= 0 then break end

						local hoverPos = bHrp.Position + Vector3.new(0, 20, 5)
						if player:DistanceFromCharacter(bHrp.Position) > 45 then
							TweenTo(hoverPos, false)
						else
							CancelActiveTween()
							root.CFrame = CFrame.new(hoverPos)
							EquipBestWeapon()
							Attack()
						end
						task.wait(0.08)
					until (tick() - startTick) >= 90
				end
			else
				setStatus("Sea 2: Ke ruang Ice Admiral", Color3.fromRGB(255, 225, 90))
				TweenTo(Vector3.new(1328, 43, -1346), false)
			end
		else
			setStatus("Sea 2: Pindah ke Dressrosa...", Color3.fromRGB(115, 255, 130))
			CommF_:InvokeServer("TravelDressrosa")
			task.wait(3)
		end
	else
		setStatus("Sea 2: Menuju Dressrosa...", Color3.fromRGB(115, 255, 130))
		task.wait(3)
	end
end

--==================================================
-- STOP ALL MOVEMENT, LOCKS, AUTO ATTACK & AUTO SEA 2
--==================================================

local function stopAutoAttack()
	autoAttack = false
	CancelActiveTween()
	clearBodyVelocity()
	setCollision(true)
	autoAttackButton.Text = "Auto Attack: OFF"
	autoAttackButton.BackgroundColor3 = BTN_OFF_COLOR
end

local function stopAutoSea2()
	autoSea2 = false
	CancelActiveTween()
	clearBodyVelocity()
	setCollision(true)
	sea2Button.Text = "Auto Sea 2: OFF"
	sea2Button.BackgroundColor3 = BTN_OFF_COLOR
end

local function stopFlying()
	flying = false
	if flyConnection then
		flyConnection:Disconnect()
		flyConnection = nil
	end
	if hrp and hrp.Parent then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end
	if humanoid and humanoid.Parent then
		humanoid.AutoRotate = true
	end
	setCollision(true)
	setStatus("Ready", Color3.fromRGB(115, 255, 130))
end

local function stopLocking()
	p1Active = false
	p2Active = false
	p3Active = false

	btnP1.Text = "P1: OFF"
	btnP1.BackgroundColor3 = BTN_OFF_COLOR
	btnP2.Text = "P2: OFF"
	btnP2.BackgroundColor3 = BTN_OFF_COLOR
	btnP3.Text = "P3: OFF"
	btnP3.BackgroundColor3 = BTN_OFF_COLOR

	if lockConnection then
		lockConnection:Disconnect()
		lockConnection = nil
	end

	if hrp and hrp.Parent then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end

	setStatus("Ready", Color3.fromRGB(115, 255, 130))
end

--==================================================
-- TOGGLE LOCK & MANUAL FLY TP
--==================================================

local function toggleLockPosition(targetPos, targetName, activeStateSetter, currentActive)
	stopAutoAttack()
	stopAutoSea2()
	stopFlying()

	if currentActive then
		stopLocking()
	else
		stopLocking()
		activeStateSetter(true)
		setStatus("Locked to " .. targetName, Color3.fromRGB(255, 115, 115))

		lockConnection = RunService.Stepped:Connect(function()
			if hrp and hrp.Parent then
				hrp.CFrame = CFrame.new(targetPos)
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end
		end)
	end
end

local function flyToPosition(targetPosition)
	stopAutoAttack()
	stopAutoSea2()
	stopLocking()
	stopFlying()
	task.wait()

	if not character or not hrp or not humanoid then return end

	flying = true
	humanoid.AutoRotate = false
	setCollision(false)
	setStatus("Flying...", Color3.fromRGB(255, 225, 90))

	flyConnection = RunService.Heartbeat:Connect(function(deltaTime)
		if not flying then return end
		if not character.Parent or not hrp.Parent then
			stopFlying()
			return
		end

		local currentPosition = hrp.Position
		local offset = targetPosition - currentPosition
		local distance = offset.Magnitude

		if distance <= ARRIVE_DISTANCE then
			hrp.CFrame = CFrame.new(targetPosition)
			stopFlying()
			setStatus("Arrived", Color3.fromRGB(115, 255, 130))
			return
		end

		local direction = offset.Unit
		local moveDistance = FLY_SPEED * deltaTime
		if moveDistance > distance then moveDistance = distance end

		local newPosition = currentPosition + direction * moveDistance
		local targetCFrame = CFrame.lookAt(newPosition, newPosition + direction)
		local smoothCFrame = hrp.CFrame:Lerp(targetCFrame, math.clamp(SMOOTHNESS, 0, 1))

		hrp.CFrame = smoothCFrame
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end)
end

--==================================================
-- BUTTON EVENTS
--==================================================

tpPrisonButton.MouseButton1Click:Connect(function()
	task.spawn(function() flyToPosition(TARGET_PRISON) end)
end)

tpFrozenButton.MouseButton1Click:Connect(function()
	task.spawn(function() flyToPosition(TARGET_FROZEN) end)
end)

tpCafeButton.MouseButton1Click:Connect(function()
	task.spawn(function() flyToPosition(TARGET_CAFE) end)
end)

tpPirateButton.MouseButton1Click:Connect(function()
	task.spawn(function() flyToPosition(TARGET_PIRATE) end)
end)

btnP1.MouseButton1Click:Connect(function()
	local nextState = not p1Active
	toggleLockPosition(TARGET_P1, "P1", function(val) p1Active = val end, p1Active)
	if nextState then
		btnP1.Text = "P1: ON"
		btnP1.BackgroundColor3 = BTN_ON_COLOR
	end
end)

btnP2.MouseButton1Click:Connect(function()
	local nextState = not p2Active
	toggleLockPosition(TARGET_P2, "P2", function(val) p2Active = val end, p2Active)
	if nextState then
		btnP2.Text = "P2: ON"
		btnP2.BackgroundColor3 = BTN_ON_COLOR
	end
end)

btnP3.MouseButton1Click:Connect(function()
	local nextState = not p3Active
	toggleLockPosition(TARGET_P3, "P3", function(val) p3Active = val end, p3Active)
	if nextState then
		btnP3.Text = "P3: ON"
		btnP3.BackgroundColor3 = BTN_ON_COLOR
	end
end)

jumpButton.MouseButton1Click:Connect(function()
	highJump = not highJump
	if humanoid and humanoid.Parent then
		humanoid.UseJumpPower = true
		humanoid.JumpPower = highJump and 100 or 50
	end
	jumpButton.Text = highJump and "High Jump: ON" or "High Jump: OFF"
	jumpButton.BackgroundColor3 = highJump and BTN_ON_COLOR or BTN_OFF_COLOR
end)

autoAttackButton.MouseButton1Click:Connect(function()
	if autoAttack then
		stopAutoAttack()
		setStatus("Ready", Color3.fromRGB(115, 255, 130))
	else
		stopAutoSea2()
		stopFlying()
		stopLocking()
		autoAttack = true
		autoAttackButton.Text = "Auto Attack: ON"
		autoAttackButton.BackgroundColor3 = BTN_ON_COLOR
		setStatus("Auto Farm dimulai...", Color3.fromRGB(255, 225, 90))
	end
end)

autoMeleeButton.MouseButton1Click:Connect(function()
	autoMelee = not autoMelee
	autoMeleeButton.Text = autoMelee and "Melee: ON" or "Melee: OFF"
	autoMeleeButton.BackgroundColor3 = autoMelee and BTN_ON_COLOR or BTN_OFF_COLOR
end)

redeemButton.MouseButton1Click:Connect(function()
	if isRedeeming then return end
	isRedeeming = true
	redeemButton.BackgroundColor3 = BTN_ON_COLOR

	task.spawn(function()
		local redeemRemote = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("Redeem")
		if redeemRemote then
			for i, code in ipairs(REDEEM_CODES) do
				if not screenGui.Parent then break end
				redeemButton.Text = string.format("Redeeming (%d/%d)...", i, #REDEEM_CODES)
				setStatus("Redeem: " .. code, Color3.fromRGB(255, 225, 90))
				pcall(function()
					redeemRemote:InvokeServer(code)
				end)
				task.wait(0.15)
			end
			setStatus("Semua kode selesai di-redeem!", Color3.fromRGB(115, 255, 130))
		else
			setStatus("Remote Redeem tidak ditemukan", Color3.fromRGB(255, 115, 115))
		end

		if redeemButton and redeemButton.Parent then
			redeemButton.Text = "Redeem All Codes"
			redeemButton.BackgroundColor3 = BTN_OFF_COLOR
		end
		isRedeeming = false
	end)
end)

sea2Button.MouseButton1Click:Connect(function()
	if autoSea2 then
		stopAutoSea2()
		setStatus("Ready", Color3.fromRGB(115, 255, 130))
	else
		if GetCurrentSea() ~= "Sea1" then
			setStatus("Sudah di luar Sea 1!", Color3.fromRGB(255, 115, 115))
			return
		end
		if player.Data.Level.Value < 700 then
			setStatus("Butuh Lv 700 untuk Sea 2!", Color3.fromRGB(255, 115, 115))
			return
		end

		stopAutoAttack()
		stopFlying()
		stopLocking()
		autoSea2 = true
		sea2Button.Text = "Auto Sea 2: ON"
		sea2Button.BackgroundColor3 = BTN_ON_COLOR
		setStatus("Auto Sea 2 dimulai...", Color3.fromRGB(255, 225, 90))
	end
end)

--==================================================
-- BACKGROUND LOOPS: NOCLIP, AUTO ATTACK, AUTO MELEE & AUTO SEA 2
--==================================================

local noclipConn = RunService.Stepped:Connect(function()
	if (autoAttack or autoSea2) and not isGrounding then
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if char and root then
			setCollision(false)
			if not root:FindFirstChild("BodyGyrozz") then
				local bv = Instance.new("BodyVelocity")
				bv.Name = "BodyGyrozz"
				bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
				bv.Velocity = Vector3.zero
				bv.Parent = root
			end
		end
	end
end)

-- Loop Utama Auto Attack (Quest Lv 1 - Tamat)
task.spawn(function()
	while screenGui.Parent do
		task.wait(0.1)
		if autoAttack then
			local ok, err = pcall(function()
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if not root or not hum or hum.Health <= 0 then
					setStatus("Menunggu karakter...", Color3.fromRGB(255, 225, 90))
					return
				end

				local q = GetBestQuest()
				if not q then
					setStatus("Quest tidak ditemukan", Color3.fromRGB(255, 115, 115))
					task.wait(1)
					return
				end

				-- 1. Jika quest aktif sudah ketinggalan level (pindah pulau), langsung batal agar ambil quest baru
				if HasActiveQuest() then
					local curMob = GetActiveQuestMonster()
					if curMob and not MatchEnemy(curMob, q.NameMonster) then
						CommF_:InvokeServer("AbandonQuest")
						QuestController.CurrentQuest = ""
						QuestController.CurrentQuestName = ""
						task.wait(0.35)
						return
					end
				end

				-- 2. Ambil Quest jika belum ada quest aktif
				if not HasActiveQuest() then
					if (tick() - LastTakeQuest) < 0.75 then return end
					local npcPos = q.NPCPos or GetQuestNPCPosition(q.NameQuest, q.LevelReq)
					if not npcPos then
						setStatus("NPC tidak ketemu: " .. tostring(q.NameQuest), Color3.fromRGB(255, 115, 115))
						task.wait(1)
						return
					end

					setStatus("Ke NPC: " .. q.NameMonster, Color3.fromRGB(255, 225, 90))
					TrySmartPortal(npcPos)
					TweenTo(npcPos + Vector3.new(0, 3, 0), true)

					if not autoAttack then return end

					if player:DistanceFromCharacter(npcPos) <= 25 then
						CancelActiveTween()

						-- Matikan float & aktifkan kolisi sementara agar karakter menapak tanah di NPC
						isGrounding = true
						clearBodyVelocity()
						setCollision(true)
						root.AssemblyLinearVelocity = Vector3.zero
						root.CFrame = CFrame.new(npcPos + Vector3.new(0, 2.5, 0))

						QuestController.CurrentQuest = ""
						QuestController.CurrentQuestName = ""
						SpawnPatrolIndex = 1

						CommF_:InvokeServer("StartQuest", q.NameQuest, q.ID)
						CommF_:InvokeServer("SetSpawnPoint")
						LastTakeQuest = tick()

						-- Tunggu quest masuk & karakter sempat menyentuh lantai (FloorMaterial ~= Air)
						local waitStart = tick()
						repeat
							task.wait(0.1)
						until not autoAttack
							or (HasActiveQuest() and (tick() - waitStart) >= 0.6 and hum.FloorMaterial ~= Enum.Material.Air)
							or (tick() - waitStart) >= 1.8

						isGrounding = false
					end
					return
				end

				-- 3. Tentukan target monster sesuai quest aktif / terbaik
				local activeMob = GetActiveQuestMonster()
				local targetMobName = activeMob or q.NameMonster
				local enemy = FindLiveEnemy(targetMobName)

				if enemy then
					local eHrp = enemy:FindFirstChild("HumanoidRootPart")
					local eHum = enemy:FindFirstChildOfClass("Humanoid")
					if eHrp and eHum and eHum.Health > 0 then
						setStatus("Serang: " .. CleanName(enemy.Name), Color3.fromRGB(255, 190, 90))
						local startTick = tick()
						repeat
							if not autoAttack or not root.Parent or hum.Health <= 0 then break end
							if not enemy.Parent or not eHrp.Parent or eHum.Health <= 0 then break end

							local hoverPos = eHrp.Position + Vector3.new(0, 20, 5)
							local dist = (hoverPos - root.Position).Magnitude

							if dist > 15 then
								TrySmartPortal(eHrp.Position)
								TweenTo(hoverPos, false)
							else
								CancelActiveTween()
								if dist > 2.5 then
									root.CFrame = CFrame.new(hoverPos)
								end
								BringMobsNear(targetMobName, eHrp.CFrame)
								EquipBestWeapon()
								if (tick() - LastAttack) >= NextAttackDelay then
									LastAttack = tick()
									NextAttackDelay = 0.48 + (math.random(0, 14) / 100)
									Attack()
								end
							end
							task.wait(0.05)
						until not HasActiveQuest() or (tick() - startTick) >= 60
					end
				else
					-- 4. Patroli titik spawn monster (tidak nongkrong di NPC quest)
					local spawns = FindAllEnemySpawns(targetMobName)
					if #spawns > 0 then
						if SpawnPatrolIndex > #spawns then
							SpawnPatrolIndex = 1
						end
						local spawnPos = spawns[SpawnPatrolIndex]
						SpawnPatrolIndex = SpawnPatrolIndex + 1

						setStatus("Cari: " .. targetMobName, Color3.fromRGB(255, 225, 90))
						TrySmartPortal(spawnPos)
						TweenTo(spawnPos + Vector3.new(0, 25, 0), true)
						task.wait(0.25)
					else
						-- Cadangan: tunggu spawn jika posisi belum termuat
						setStatus("Tunggu spawn: " .. targetMobName, Color3.fromRGB(255, 225, 90))
						task.wait(0.5)
					end
				end
			end)

			if not ok then
				warn("[Premium Hilmi AutoAttack Error]:", err)
				setStatus("Err: " .. tostring(err):sub(1, 35), Color3.fromRGB(255, 100, 100))
				task.wait(1)
			end
		end
	end
end)

-- Loop Auto Naikkan Semua Stat ke Melee
task.spawn(function()
	while screenGui.Parent do
		if autoMelee then
			pcall(function()
				local data = player:FindFirstChild("Data")
				local points = data and data:FindFirstChild("Points")
				if points and points.Value > 0 then
					CommF_:InvokeServer("AddPoint", "Melee", points.Value)
				end
			end)
		end
		task.wait(0.5)
	end
end)

-- Loop Auto Sea 2 (Unlock Second Sea)
task.spawn(function()
	while screenGui.Parent do
		task.wait(0.2)
		if autoSea2 then
			if GetCurrentSea() ~= "Sea1" then
				stopAutoSea2()
				setStatus("Sudah di Sea 2!", Color3.fromRGB(115, 255, 130))
			else
				local ok, err = pcall(UnlockSecondSea)
				if not ok then
					warn("[Premium Hilmi AutoSea2 Error]:", err)
					setStatus("Err Sea 2: " .. tostring(err):sub(1, 28), Color3.fromRGB(255, 100, 100))
					task.wait(1)
				end
			end
		end
	end
end)

--==================================================
-- UPDATE COORDINATE & CLOCK
--==================================================

task.spawn(function()
	while screenGui.Parent do
		if hrp and hrp.Parent then
			local pos = hrp.Position
			coordLabel.Text = string.format("X: %.2f  |  Y: %.2f  |  Z: %.2f", pos.X, pos.Y, pos.Z)
		end
		task.wait(0.1)
	end
end)

task.spawn(function()
	while screenGui.Parent do
		local t = os.date("*t")
		timeLabel.Text = string.format("%02d:%02d:%02d  |  %s, %s %d, %d", t.hour, t.min, t.sec, os.date("%A"), os.date("%B"), t.day, t.year)
		task.wait(1)
	end
end)

--==================================================
-- CHARACTER RESPAWN & CLEANUP
--==================================================

local charConn = player.CharacterAdded:Connect(function(newCharacter)
	stopFlying()
	stopLocking()
	CancelActiveTween()

	character = newCharacter
	humanoid = character:WaitForChild("Humanoid")
	hrp = character:WaitForChild("HumanoidRootPart")

	humanoid.UseJumpPower = true
	humanoid.JumpPower = highJump and 100 or 50
end)

screenGui.Destroying:Connect(function()
	stopAutoAttack()
	stopAutoSea2()
	autoMelee = false
	stopFlying()
	stopLocking()
	if noclipConn then noclipConn:Disconnect() end
	if charConn then charConn:Disconnect() end
	if questUpdateConn then questUpdateConn:Disconnect() end
end)

--==================================================
-- INITIAL SETUP
--==================================================

humanoid.UseJumpPower = true
humanoid.JumpPower = 50
