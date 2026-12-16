local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

local SCRIPTS_URL = "https://raw.githubusercontent.com/universalscripts-afk/hub-loader/main/scripts.json"
local RAW_IMAGE_URL = "https://raw.githubusercontent.com/universalscripts-afk/hub-loader/main/premium_photo-1711434824963-ca894373272e.jpg"
local LOCAL_BG_FILE = "hub_menu_bg.jpg"

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local function getUiParent()
	local ok, result = pcall(function()
		return gethui and gethui()
	end)
	if ok and result then
		return result
	end
	local coreOk, core = pcall(function()
		return CoreGui
	end)
	if coreOk and core then
		return core
	end
	return PlayerGui
end

local UiParent = getUiParent()

local Palette = {
	WindowBg = Color3.fromRGB(16, 18, 24),
	SidebarBg = Color3.fromRGB(20, 22, 30),
	NavActiveBg = Color3.fromRGB(58, 66, 96),
	CardBg = Color3.fromRGB(26, 29, 39),
	CardInnerBg = Color3.fromRGB(18, 20, 27),
	TextLight = Color3.fromRGB(245, 247, 252),
	TextMuted = Color3.fromRGB(156, 163, 184),
	TextDim = Color3.fromRGB(115, 122, 145),
	AccentIndigo = Color3.fromRGB(99, 102, 241),
	AccentBlue = Color3.fromRGB(59, 130, 246),
	AccentGreen = Color3.fromRGB(34, 197, 94),
	AccentRed = Color3.fromRGB(239, 68, 68),
	BtnGreen = Color3.fromRGB(29, 155, 86),
	BtnRed = Color3.fromRGB(185, 52, 64),
}

local Config = {
	MenuBackgroundAssetId = "rbxassetid://108677386535314",
	MenuBackgroundTransparency = 0.25,
	UseCustomBackgroundFile = false,
}

local State = {
	Collapsed = false,
	LoadedScripts = {},
	LastFetchError = nil,
}

local function DetectMobileLayout()
	local cam = workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	if vp.X < 640 then
		mobile = true
	end
	return mobile, vp
end

local function IsPointerDownInput(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local function IsPointerMoveInput(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch
end

local function ExtractRawUrl(rawVal)
	if type(rawVal) ~= "string" then
		return nil
	end
	local trimmed = string.match(rawVal, "^%s*(.-)%s*$") or ""
	local extracted = string.match(trimmed, 'https?://[%w%-._~:/?#%[%]@!$&\'()*+,;=]+')
	return extracted or trimmed
end

local function ResolveBackgroundImage()
	if Config.UseCustomBackgroundFile and writefile and getcustomasset then
		local ok = pcall(function()
			local imgBytes = game:HttpGet(RAW_IMAGE_URL)
			if type(imgBytes) == "string" and #imgBytes > 0 then
				writefile(LOCAL_BG_FILE, imgBytes)
			end
		end)
		if ok then
			local assetOk, customId = pcall(getcustomasset, LOCAL_BG_FILE)
			if assetOk and customId then
				return tostring(customId)
			end
		end
	end
	return tostring(Config.MenuBackgroundAssetId or "")
end

local function FetchScripts()
	local url = SCRIPTS_URL .. "?t=" .. tostring(os.clock())
	local ok, raw = pcall(function()
		return game:HttpGet(url)
	end)
	if not ok or type(raw) ~= "string" or raw == "" then
		return {}, "Failed to fetch scripts.json"
	end

	local decodedOk, parsed = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not decodedOk or type(parsed) ~= "table" then
		return {}, "Invalid JSON in scripts.json"
	end

	local valid = {}
	for _, entry in ipairs(parsed) do
		local cleanUrl = type(entry) == "table" and ExtractRawUrl(entry.url) or nil
		if type(entry) == "table" and type(entry.name) == "string" and cleanUrl and cleanUrl ~= "" then
			table.insert(valid, {
				name = entry.name,
				url = cleanUrl,
			})
		end
	end

	return valid, nil
end

local oldGui = UiParent:FindFirstChild("ArabSpinPvpHubUI")
if oldGui then pcall(function() oldGui:Destroy() end) end
local oldPlayerGui = PlayerGui:FindFirstChild("ArabSpinPvpHubUI")
if oldPlayerGui then pcall(function() oldPlayerGui:Destroy() end) end

local uiOk, uiErr = pcall(function()
	local isMobile, initVp = DetectMobileLayout()

	local function ComputeWindowGeometry(vpSize, mobileMode)
		local pad = mobileMode and 12 or 24
		local availW = math.max(280, vpSize.X - pad)
		local availH = math.max(220, vpSize.Y - pad)
		if mobileMode then
			return math.floor(math.clamp(availW, 300, 540)), math.floor(math.clamp(availH, 225, 340))
		else
			return math.floor(math.clamp(availW, 440, 620)), math.floor(math.clamp(availH, 290, 400))
		end
	end

	local WIN_W, WIN_H = ComputeWindowGeometry(initVp, isMobile)
	local SIDEBAR_W = isMobile and 104 or 124

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "ArabSpinPvpHubUI"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.DisplayOrder = 2147483647
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ScreenGui.IgnoreGuiInset = true
	ScreenGui.Parent = UiParent

	local window = Instance.new("Frame")
	window.Name = "MainWindow"
	window.Size = UDim2.new(0, WIN_W, 0, WIN_H)
	window.Position = UDim2.new(0.5, -WIN_W * 0.5, 0.5, -WIN_H * 0.5)
	window.BackgroundColor3 = Palette.WindowBg
	window.BackgroundTransparency = 0.24
	window.ClipsDescendants = true
	window.BorderSizePixel = 0
	window.ZIndex = 500
	window.Parent = ScreenGui
	Instance.new("UICorner", window).CornerRadius = UDim.new(0, 10)

	local menuBgImage = Instance.new("ImageLabel")
	menuBgImage.Name = "MenuBackgroundImage"
	menuBgImage.Size = UDim2.new(1, 0, 1, 0)
	menuBgImage.BackgroundTransparency = 1
	menuBgImage.Image = ResolveBackgroundImage()
	menuBgImage.ImageTransparency = tonumber(Config.MenuBackgroundTransparency) or 0
	menuBgImage.ScaleType = Enum.ScaleType.Crop
	menuBgImage.ZIndex = 0
	menuBgImage.Parent = window
	Instance.new("UICorner", menuBgImage).CornerRadius = UDim.new(0, 10)

	local winStroke = Instance.new("UIStroke")
	winStroke.Color = Color3.fromRGB(255, 255, 255)
	winStroke.Transparency = 0.9
	winStroke.Thickness = 1
	winStroke.Parent = window

	local sidebar = Instance.new("Frame")
	sidebar.Name = "Sidebar"
	sidebar.Size = UDim2.new(0, SIDEBAR_W, 1, 0)
	sidebar.BackgroundColor3 = Palette.SidebarBg
	sidebar.BackgroundTransparency = 0.35
	sidebar.BorderSizePixel = 0
	sidebar.ZIndex = 2
	sidebar.Parent = window
	Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 10)

	local dotsRow = Instance.new("Frame")
	dotsRow.Size = UDim2.new(1, 0, 0, 26)
	dotsRow.BackgroundTransparency = 1
	dotsRow.ZIndex = 3
	dotsRow.Parent = sidebar

	local function MakeDot(xOff, color, fn)
		local d = Instance.new("TextButton")
		d.Size = UDim2.new(0, 10, 0, 10)
		d.Position = UDim2.new(0, xOff, 0.5, -5)
		d.BackgroundColor3 = color
		d.Text = ""
		d.AutoButtonColor = true
		d.BorderSizePixel = 0
		d.ZIndex = 4
		d.Parent = dotsRow
		Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
		if fn then d.MouseButton1Click:Connect(fn) end
		return d
	end

	local contentPane = Instance.new("Frame")
	contentPane.Name = "ContentPane"
	contentPane.Size = UDim2.new(1, -(SIDEBAR_W + 1), 1, 0)
	contentPane.Position = UDim2.new(0, SIDEBAR_W + 1, 0, 0)
	contentPane.BackgroundTransparency = 1
	contentPane.ZIndex = 2
	contentPane.Parent = window

	local divider = Instance.new("Frame")
	divider.Size = UDim2.new(0, 1, 1, 0)
	divider.Position = UDim2.new(0, SIDEBAR_W, 0, 0)
	divider.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	divider.BackgroundTransparency = 0.9
	divider.BorderSizePixel = 0
	divider.ZIndex = 2
	divider.Parent = window

	MakeDot(11, Color3.fromRGB(255, 95, 86), function()
		ScreenGui:Destroy()
	end)

	MakeDot(26, Color3.fromRGB(255, 189, 46), function()
		State.Collapsed = not State.Collapsed
		contentPane.Visible = not State.Collapsed
		divider.Visible = not State.Collapsed
		for _, child in ipairs(sidebar:GetChildren()) do
			if child ~= dotsRow and child:IsA("GuiObject") then
				child.Visible = not State.Collapsed
			end
		end
		window.Size = State.Collapsed and UDim2.new(0, 168, 0, 28) or UDim2.new(0, WIN_W, 0, WIN_H)
	end)

	MakeDot(41, Color3.fromRGB(39, 201, 63), function()
		State.Collapsed = false
		contentPane.Visible = true
		divider.Visible = true
		for _, child in ipairs(sidebar:GetChildren()) do
			if child:IsA("GuiObject") then child.Visible = true end
		end
		window.Size = UDim2.new(0, WIN_W, 0, WIN_H)
		window.Position = UDim2.new(0.5, -WIN_W * 0.5, 0.5, -WIN_H * 0.5)
	end)

	local navHeader = Instance.new("TextLabel")
	navHeader.Size = UDim2.new(1, -14, 0, 14)
	navHeader.Position = UDim2.new(0, 10, 0, 28)
	navHeader.BackgroundTransparency = 1
	navHeader.Font = Enum.Font.GothamBold
	navHeader.TextSize = 9
	navHeader.TextXAlignment = Enum.TextXAlignment.Left
	navHeader.TextColor3 = Palette.TextDim
	navHeader.ZIndex = 3
	navHeader.Text = "HUB MENU"
	navHeader.Parent = sidebar

	local TABS = {
		{ id = "SCRIPTS", label = "Scripts" },
		{ id = "SEARCH",  label = "Search" },
	}

	local navButtons = {}
	local pages = {}
	local pageTitle = nil
	local subStripText = nil
	local refreshAllLists = nil

	local function SetActiveTab(tabId)
		for id, pg in pairs(pages) do
			pg.Visible = (id == tabId)
		end
		for id, btn in pairs(navButtons) do
			local active = (id == tabId)
			btn.BackgroundTransparency = active and 0.35 or 1
			btn.TextColor3 = active and Palette.TextLight or Palette.TextMuted
		end
		if pageTitle then
			for _, t in ipairs(TABS) do
				if t.id == tabId then
					pageTitle.Text = t.label
					break
				end
			end
		end
	end

	local tabStep = isMobile and 19 or 21
	for i, tab in ipairs(TABS) do
		local btn = Instance.new("TextButton")
		btn.Name = "Nav_" .. tab.id
		btn.Size = UDim2.new(1, -12, 0, isMobile and 17 or 19)
		btn.Position = UDim2.new(0, 6, 0, 42 + ((i - 1) * tabStep))
		btn.BackgroundColor3 = Palette.NavActiveBg
		btn.BackgroundTransparency = (i == 1) and 0.35 or 1
		btn.BorderSizePixel = 0
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = isMobile and 9 or 10
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.TextColor3 = (i == 1) and Palette.TextLight or Palette.TextMuted
		btn.ZIndex = 3
		btn.Text = "  " .. tab.label
		btn.Parent = sidebar
		Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
		btn.MouseButton1Click:Connect(function() SetActiveTab(tab.id) end)
		navButtons[tab.id] = btn
	end

	local statusHeaderY = 42 + (#TABS * tabStep) + 8
	local sideSummaryLbl = Instance.new("TextLabel")
	sideSummaryLbl.Size = UDim2.new(1, -14, 0, 14)
	sideSummaryLbl.Position = UDim2.new(0, 10, 0, statusHeaderY)
	sideSummaryLbl.BackgroundTransparency = 1
	sideSummaryLbl.Font = Enum.Font.GothamBold
	sideSummaryLbl.TextSize = 9
	sideSummaryLbl.TextXAlignment = Enum.TextXAlignment.Left
	sideSummaryLbl.TextColor3 = Palette.TextDim
	sideSummaryLbl.ZIndex = 3
	sideSummaryLbl.Text = "HUB STATUS"
	sideSummaryLbl.Parent = sidebar

	local sideSummaryBody = Instance.new("TextLabel")
	sideSummaryBody.Size = UDim2.new(1, -14, 1, -(statusHeaderY + 18))
	sideSummaryBody.Position = UDim2.new(0, 10, 0, statusHeaderY + 15)
	sideSummaryBody.BackgroundTransparency = 1
	sideSummaryBody.Font = Enum.Font.Gotham
	sideSummaryBody.TextSize = 9
	sideSummaryBody.TextWrapped = true
	sideSummaryBody.TextXAlignment = Enum.TextXAlignment.Left
	sideSummaryBody.TextYAlignment = Enum.TextYAlignment.Top
	sideSummaryBody.TextColor3 = Palette.TextMuted
	sideSummaryBody.ZIndex = 3
	sideSummaryBody.Text = "Loading..."
	sideSummaryBody.Parent = sidebar

	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.new(1, -16, 0, 34)
	topBar.Position = UDim2.new(0, 8, 0, 4)
	topBar.BackgroundTransparency = 1
	topBar.ZIndex = 3
	topBar.Parent = contentPane

	pageTitle = Instance.new("TextLabel")
	pageTitle.Size = UDim2.new(0.42, 0, 1, 0)
	pageTitle.Position = UDim2.new(0, 2, 0, 0)
	pageTitle.BackgroundTransparency = 1
	pageTitle.Font = Enum.Font.GothamBold
	pageTitle.TextSize = isMobile and 12.5 or 14
	pageTitle.TextXAlignment = Enum.TextXAlignment.Left
	pageTitle.TextColor3 = Palette.TextLight
	pageTitle.ZIndex = 3
	pageTitle.Text = "Scripts"
	pageTitle.Parent = topBar

	subStripText = Instance.new("TextLabel")
	subStripText.Size = UDim2.new(0.58, -4, 1, 0)
	subStripText.Position = UDim2.new(0.42, 4, 0, 0)
	subStripText.BackgroundTransparency = 1
	subStripText.Font = Enum.Font.Gotham
	subStripText.TextSize = isMobile and 8.5 or 9.5
	subStripText.TextXAlignment = Enum.TextXAlignment.Right
	subStripText.TextTruncate = Enum.TextTruncate.AtEnd
	subStripText.TextColor3 = Palette.TextMuted
	subStripText.ZIndex = 3
	subStripText.Text = "universalscripts-afk/hub-loader"
	subStripText.Parent = topBar

	local pageHost = Instance.new("Frame")
	pageHost.Size = UDim2.new(1, 0, 1, -40)
	pageHost.Position = UDim2.new(0, 0, 0, 40)
	pageHost.BackgroundTransparency = 1
	pageHost.ZIndex = 2
	pageHost.Parent = contentPane

	local function MakePage(name)
		local sf = Instance.new("ScrollingFrame")
		sf.Name = name
		sf.Size = UDim2.new(1, 0, 1, 0)
		sf.BackgroundTransparency = 1
		sf.BorderSizePixel = 0
		sf.ScrollBarThickness = isMobile and 3 or 4
		sf.ScrollBarImageColor3 = Palette.TextMuted
		sf.Visible = false
		sf.ZIndex = 3
		sf.Parent = pageHost

		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 2)
		pad.PaddingBottom = UDim.new(0, 12)
		pad.PaddingLeft = UDim.new(0, 10)
		pad.PaddingRight = UDim.new(0, 10)
		pad.Parent = sf

		local layout = Instance.new("UIListLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0, 6)
		layout.Parent = sf

		layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			sf.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 18)
		end)
		return sf
	end

	local function StyleCard(frame)
		frame.BackgroundColor3 = Palette.CardBg
		frame.BackgroundTransparency = 0.42
		frame.BorderSizePixel = 0
		frame.ZIndex = 4
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromRGB(255, 255, 255)
		st.Transparency = 0.94
		st.Thickness = 1
		st.Parent = frame
	end

	local function MakeScriptCard(item, order)
		local card = Instance.new("Frame")
		card.LayoutOrder = order
		card.Size = UDim2.new(1, 0, 0, isMobile and 46 or 50)
		card.Parent = nil
		StyleCard(card)

		local tLbl = Instance.new("TextLabel")
		tLbl.Size = UDim2.new(1, -136, 0, 16)
		tLbl.Position = UDim2.new(0, 10, 0, 7)
		tLbl.BackgroundTransparency = 1
		tLbl.Font = Enum.Font.GothamBold
		tLbl.TextSize = isMobile and 10.5 or 11.5
		tLbl.TextXAlignment = Enum.TextXAlignment.Left
		tLbl.TextTruncate = Enum.TextTruncate.AtEnd
		tLbl.TextColor3 = Palette.TextLight
		tLbl.ZIndex = 5
		tLbl.Text = item.name
		tLbl.Parent = card

		local dLbl = Instance.new("TextLabel")
		dLbl.Size = UDim2.new(1, -136, 0, 14)
		dLbl.Position = UDim2.new(0, 10, 0, 25)
		dLbl.BackgroundTransparency = 1
		dLbl.Font = Enum.Font.Gotham
		dLbl.TextSize = isMobile and 8.5 or 9
		dLbl.TextXAlignment = Enum.TextXAlignment.Left
		dLbl.TextTruncate = Enum.TextTruncate.AtEnd
		dLbl.TextColor3 = Palette.TextMuted
		dLbl.ZIndex = 5
		dLbl.Text = item.url
		dLbl.Parent = card

		local copyBtn = Instance.new("TextButton")
		copyBtn.Size = UDim2.new(0, 48, 0, 22)
		copyBtn.Position = UDim2.new(1, -116, 0.5, -11)
		copyBtn.BackgroundColor3 = Palette.CardInnerBg
		copyBtn.BorderSizePixel = 0
		copyBtn.Font = Enum.Font.GothamBold
		copyBtn.TextSize = 9
		copyBtn.TextColor3 = Palette.TextLight
		copyBtn.ZIndex = 5
		copyBtn.Text = "Copy"
		copyBtn.Parent = card
		Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(1, 0)

		local runBtn = Instance.new("TextButton")
		runBtn.Size = UDim2.new(0, 58, 0, 22)
		runBtn.Position = UDim2.new(1, -64, 0.5, -11)
		runBtn.BackgroundColor3 = Palette.AccentIndigo
		runBtn.BorderSizePixel = 0
		runBtn.Font = Enum.Font.GothamBold
		runBtn.TextSize = 9
		runBtn.TextColor3 = Palette.TextLight
		runBtn.ZIndex = 5
		runBtn.Text = "Execute"
		runBtn.Parent = card
		Instance.new("UICorner", runBtn).CornerRadius = UDim.new(1, 0)

		copyBtn.MouseButton1Click:Connect(function()
			if setclipboard then
				pcall(setclipboard, item.url)
				copyBtn.Text = "Copied"
				copyBtn.BackgroundColor3 = Palette.AccentGreen
				task.delay(1.2, function()
					if copyBtn and copyBtn.Parent then
						copyBtn.Text = "Copy"
						copyBtn.BackgroundColor3 = Palette.CardInnerBg
					end
				end)
			else
				copyBtn.Text = "N/A"
				task.delay(1.2, function()
					if copyBtn and copyBtn.Parent then
						copyBtn.Text = "Copy"
					end
				end)
			end
		end)

		runBtn.MouseButton1Click:Connect(function()
			runBtn.Text = "..."
			local ok, err = pcall(function()
				local targetUrl = ExtractRawUrl(item.url)
				if not targetUrl or not string.match(targetUrl, "^https?://") then
					error("Invalid URL in scripts.json")
				end
				local code = game:HttpGet(targetUrl)
				local fn = loadstring(code)
				if type(fn) ~= "function" then
					error("Invalid Lua chunk")
				end
				fn()
			end)
			if ok then
				runBtn.Text = "Ran!"
				runBtn.BackgroundColor3 = Palette.AccentGreen
			else
				runBtn.Text = "Err"
				runBtn.BackgroundColor3 = Palette.AccentRed
				warn("[HubLoader] Error executing '" .. item.name .. "':", err)
			end
			task.delay(1.4, function()
				if runBtn and runBtn.Parent then
					runBtn.Text = "Execute"
					runBtn.BackgroundColor3 = Palette.AccentIndigo
				end
			end)
		end)

		return card
	end

	pages.SCRIPTS = MakePage("Page_SCRIPTS")
	pages.SEARCH = MakePage("Page_SEARCH")

	-- 1. SCRIPTS PAGE
	local headerCard = Instance.new("Frame")
	headerCard.LayoutOrder = 1
	headerCard.Size = UDim2.new(1, 0, 0, 44)
	headerCard.Parent = pages.SCRIPTS
	StyleCard(headerCard)

	local countLbl = Instance.new("TextLabel")
	countLbl.Size = UDim2.new(1, -110, 0, 16)
	countLbl.Position = UDim2.new(0, 10, 0, 6)
	countLbl.BackgroundTransparency = 1
	countLbl.Font = Enum.Font.GothamBold
	countLbl.TextSize = 11
	countLbl.TextXAlignment = Enum.TextXAlignment.Left
	countLbl.TextColor3 = Palette.TextLight
	countLbl.ZIndex = 5
	countLbl.Text = "Available Scripts (0)"
	countLbl.Parent = headerCard

	local fetchStatusLbl = Instance.new("TextLabel")
	fetchStatusLbl.Size = UDim2.new(1, -110, 0, 14)
	fetchStatusLbl.Position = UDim2.new(0, 10, 0, 23)
	fetchStatusLbl.BackgroundTransparency = 1
	fetchStatusLbl.Font = Enum.Font.Gotham
	fetchStatusLbl.TextSize = 9
	fetchStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
	fetchStatusLbl.TextColor3 = Palette.TextMuted
	fetchStatusLbl.ZIndex = 5
	fetchStatusLbl.Text = "Synced with scripts.json"
	fetchStatusLbl.Parent = headerCard

	local refreshBtn = Instance.new("TextButton")
	refreshBtn.Size = UDim2.new(0, 82, 0, 24)
	refreshBtn.Position = UDim2.new(1, -92, 0.5, -12)
	refreshBtn.BackgroundColor3 = Palette.AccentBlue
	refreshBtn.BorderSizePixel = 0
	refreshBtn.Font = Enum.Font.GothamBold
	refreshBtn.TextSize = 9.5
	refreshBtn.TextColor3 = Palette.TextLight
	refreshBtn.ZIndex = 5
	refreshBtn.Text = "Refresh List"
	refreshBtn.Parent = headerCard
	Instance.new("UICorner", refreshBtn).CornerRadius = UDim.new(1, 0)

	local scriptsListHolder = Instance.new("Frame")
	scriptsListHolder.LayoutOrder = 2
	scriptsListHolder.Size = UDim2.new(1, 0, 0, 0)
	scriptsListHolder.AutomaticSize = Enum.AutomaticSize.Y
	scriptsListHolder.BackgroundTransparency = 1
	scriptsListHolder.ZIndex = 4
	scriptsListHolder.Parent = pages.SCRIPTS

	local scriptsLayout = Instance.new("UIListLayout")
	scriptsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	scriptsLayout.Padding = UDim.new(0, 6)
	scriptsLayout.Parent = scriptsListHolder

	-- 2. SEARCH PAGE
	local searchCard = Instance.new("Frame")
	searchCard.LayoutOrder = 1
	searchCard.Size = UDim2.new(1, 0, 0, 44)
	searchCard.Parent = pages.SEARCH
	StyleCard(searchCard)

	local searchBox = Instance.new("TextBox")
	searchBox.Size = UDim2.new(1, -20, 0, 28)
	searchBox.Position = UDim2.new(0, 10, 0.5, -14)
	searchBox.BackgroundColor3 = Palette.CardInnerBg
	searchBox.BorderSizePixel = 0
	searchBox.Font = Enum.Font.Gotham
	searchBox.TextSize = 10
	searchBox.TextColor3 = Palette.TextLight
	searchBox.PlaceholderText = "Filter scripts by name..."
	searchBox.PlaceholderColor3 = Palette.TextDim
	searchBox.ClearTextOnFocus = false
	searchBox.Text = ""
	searchBox.ZIndex = 6
	searchBox.Parent = searchCard
	Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 8)

	local searchResultsHolder = Instance.new("Frame")
	searchResultsHolder.LayoutOrder = 2
	searchResultsHolder.Size = UDim2.new(1, 0, 0, 0)
	searchResultsHolder.AutomaticSize = Enum.AutomaticSize.Y
	searchResultsHolder.BackgroundTransparency = 1
	searchResultsHolder.ZIndex = 4
	searchResultsHolder.Parent = pages.SEARCH

	local searchResultsLayout = Instance.new("UIListLayout")
	searchResultsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	searchResultsLayout.Padding = UDim.new(0, 6)
	searchResultsLayout.Parent = searchResultsHolder

	refreshAllLists = function()
		for _, child in ipairs(scriptsListHolder:GetChildren()) do
			if child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
		end
		for _, child in ipairs(searchResultsHolder:GetChildren()) do
			if child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
		end

		local total = #State.LoadedScripts
		countLbl.Text = string.format("Available Scripts (%d)", total)
		sideSummaryBody.Text = State.LastFetchError and ("Error:\n" .. State.LastFetchError) or ("Scripts: " .. tostring(total) .. "\nSource: GitHub")
		subStripText.Text = State.LastFetchError or (tostring(total) .. " scripts loaded")

		if State.LastFetchError then
			fetchStatusLbl.Text = State.LastFetchError
			fetchStatusLbl.TextColor3 = Palette.AccentRed
		else
			fetchStatusLbl.Text = "Synced with scripts.json"
			fetchStatusLbl.TextColor3 = Palette.TextMuted
		end

		if total == 0 then
			local emptyLbl = Instance.new("TextLabel")
			emptyLbl.Size = UDim2.new(1, 0, 0, 32)
			emptyLbl.BackgroundTransparency = 1
			emptyLbl.Font = Enum.Font.Gotham
			emptyLbl.TextSize = 10
			emptyLbl.TextColor3 = Palette.TextMuted
			emptyLbl.ZIndex = 5
			emptyLbl.Text = State.LastFetchError or "No scripts found in scripts.json"
			emptyLbl.Parent = scriptsListHolder
		else
			for idx, item in ipairs(State.LoadedScripts) do
				local c = MakeScriptCard(item, idx)
				c.Parent = scriptsListHolder
			end
		end

		local q = string.lower(searchBox.Text or "")
		local matchIdx = 0
		for _, item in ipairs(State.LoadedScripts) do
			if q == "" or string.find(string.lower(item.name), q, 1, true) then
				matchIdx += 1
				local c = MakeScriptCard(item, matchIdx)
				c.Parent = searchResultsHolder
			end
		end
		if matchIdx == 0 then
			local noMatch = Instance.new("TextLabel")
			noMatch.Size = UDim2.new(1, 0, 0, 32)
			noMatch.BackgroundTransparency = 1
			noMatch.Font = Enum.Font.Gotham
			noMatch.TextSize = 10
			noMatch.TextColor3 = Palette.TextMuted
			noMatch.ZIndex = 5
			noMatch.Text = "No matching scripts"
			noMatch.Parent = searchResultsHolder
		end
	end

	local function ReloadFromGitHub()
		refreshBtn.Text = "..."
		local list, err = FetchScripts()
		State.LoadedScripts = list
		State.LastFetchError = err
		refreshAllLists()
		if refreshBtn and refreshBtn.Parent then
			refreshBtn.Text = "Refresh List"
		end
	end

	refreshBtn.MouseButton1Click:Connect(ReloadFromGitHub)
	searchBox:GetPropertyChangedSignal("Text"):Connect(refreshAllLists)

	-- Dragging
	local dragging, dragStart, startPos = false, nil, nil
	local function HookDrag(frame)
		frame.InputBegan:Connect(function(input)
			if IsPointerDownInput(input) then
				dragging, dragStart, startPos = true, input.Position, window.Position
			end
		end)
	end
	HookDrag(dotsRow)
	HookDrag(sidebar)
	HookDrag(topBar)

	UserInputService.InputChanged:Connect(function(input)
		if IsPointerMoveInput(input) and dragging and dragStart then
			local d = input.Position - dragStart
			window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if IsPointerDownInput(input) then
			dragging = false
		end
	end)

	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			if State.Collapsed then return end
			local cam = workspace.CurrentCamera
			if not cam then return end
			local nw, nh = ComputeWindowGeometry(cam.ViewportSize, isMobile)
			WIN_W, WIN_H = nw, nh
			window.Size = UDim2.new(0, WIN_W, 0, WIN_H)
		end)
	end

	SetActiveTab("SCRIPTS")
	ReloadFromGitHub()
end)

if not uiOk then
	warn("[HUB-LOADER] UI init failed:", tostring(uiErr))
end
