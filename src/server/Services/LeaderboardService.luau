--!strict
-- Persistent leaderboards. Each board ranks one score per player, kept in its
-- own OrderedDataStore keyed "User_<UserId>" (so Roblox's player list can
-- show Friends and Global tabs once a store is registered in Creator Hub).
-- Scores come from saved data and are written by the server only: when they
-- change (checked every WRITE_INTERVAL) and when the player leaves. The hub
-- boards (tag Leaderboard, attribute BoardId) show the Global top TOP_COUNT,
-- refreshed every READ_INTERVAL.

local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local UserService = game:GetService("UserService")

local DataService = require(ServerScriptService.Services.DataService)
local PullScore = require(ServerScriptService.Util.PullScore)
local MapTags = require(ReplicatedStorage.Shared.MapTags)

type Data = DataService.Data

local IS_STUDIO = RunService:IsStudio()
local WRITE_INTERVAL = if IS_STUDIO then 15 else 120 -- seconds between score checks
local READ_INTERVAL = if IS_STUDIO then 15 else 60 -- seconds between board refreshes
local TOP_COUNT = 10
local BOARD_PIXELS_PER_STUD = 40

local COLORS = {
	Text = Color3.fromRGB(240, 240, 245),
	Muted = Color3.fromRGB(150, 155, 170),
	Gold = Color3.fromRGB(255, 205, 60),
	Silver = Color3.fromRGB(205, 210, 220),
	Bronze = Color3.fromRGB(215, 140, 80),
	Value = Color3.fromRGB(120, 220, 140),
}

local function formatCash(amount: number): string
	local units = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
	for _, unit in units do
		if amount >= unit[1] then
			return string.format("$%.1f%s", amount / unit[1], unit[2])
		end
	end
	return `${math.floor(amount)}`
end

type Board = {
	Id: string,
	Store: OrderedDataStore,
	Score: (data: Data) -> number,
	Format: (score: number) -> string,
}

local function store(name: string): OrderedDataStore
	return DataStoreService:GetOrderedDataStore(if IS_STUDIO then name .. "_Studio" else name)
end

local BOARDS: { Board } = {
	{
		Id = "MostCash",
		Store = store("LB_Cash_v1"),
		Score = function(data)
			return math.floor(data.Cash)
		end,
		Format = formatCash,
	},
	{
		Id = "LongestSeries",
		Store = store("LB_Series_v1"),
		Score = function(data)
			return data.Stats.LongestSeries
		end,
		Format = function(score)
			return if score == 1 then "1 make" else `{score} makes`
		end,
	},
	{
		Id = "RarestPull",
		Store = store("LB_RarestPull_v2"),
		Score = PullScore.Best,
		Format = function(score)
			return PullScore.Describe(score) or "?"
		end,
	},
}

local LeaderboardService = {}

local latestData: { [Player]: Data } = {}
local written: { [Player]: { [string]: number } } = {}
local names: { [number]: string } = {} -- user id to display name

local function keyFor(userId: number): string
	return `User_{userId}`
end

-- Writes the player's changed scores (zero scores are not listed).
local function writeScores(player: Player)
	local data = latestData[player]
	if data == nil then
		return
	end
	local last = written[player] or {}
	written[player] = last
	for _, board in BOARDS do
		local score = board.Score(data)
		if score > 0 and score ~= last[board.Id] then
			local ok, err = pcall(function()
				board.Store:SetAsync(keyFor(player.UserId), score)
			end)
			if ok then
				last[board.Id] = score
			else
				warn(`[LeaderboardService] {board.Id} write failed for {player.UserId}: {err}`)
			end
		end
	end
end

local function fetchNames(userIds: { number })
	local missing = {}
	for _, id in userIds do
		if names[id] == nil then
			table.insert(missing, id)
		end
	end
	if #missing == 0 then
		return
	end
	local ok, infos = pcall(function()
		return UserService:GetUserInfosByUserIdsAsync(missing)
	end)
	if ok then
		for _, info in infos do
			names[info.Id] = info.DisplayName
		end
	end
end

------------------------------------------------------------------------------
-- Hub boards

type Row = { Frame: Frame, Rank: TextLabel, Name: TextLabel, Value: TextLabel }
type View = { Rows: { Row }, Empty: TextLabel }

local views: { [string]: View } = {}

local function label(props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = Font.fromEnum(Enum.Font.FredokaOne) -- the game's UI font (client UIStyle)
	l.TextColor3 = COLORS.Text
	l.TextScaled = true
	for k, v in props do
		(l :: any)[k] = v
	end
	local outline = Instance.new("UIStroke")
	outline.Color = Color3.fromRGB(16, 16, 28)
	outline.Thickness = 3
	outline.LineJoinMode = Enum.LineJoinMode.Round
	outline.Parent = l
	return l
end

-- Replaces a board's placeholder text with TOP_COUNT rows.
local function buildView(model: Instance): View?
	local board = model:FindFirstChild("Board")
	local gui = board and board:FindFirstChildOfClass("SurfaceGui")
	if gui == nil then
		return nil
	end
	gui.PixelsPerStud = BOARD_PIXELS_PER_STUD
	for _, child in gui:GetChildren() do
		if child:IsA("GuiObject") then
			child.Visible = false -- the "Coming soon" placeholder
		end
	end
	local list = Instance.new("Frame")
	list.Name = "Rows"
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromScale(0.04, 0.04)
	list.Size = UDim2.fromScale(0.92, 0.92)
	list.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0.01, 0)
	layout.Parent = list

	local rows: { Row } = {}
	for rank = 1, TOP_COUNT do
		local frame = Instance.new("Frame")
		frame.Name = `Row{rank}`
		frame.LayoutOrder = rank
		frame.Size = UDim2.fromScale(1, 0.09)
		frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		frame.BackgroundTransparency = if rank % 2 == 1 then 0.93 else 1
		frame.Visible = false
		frame.Parent = list
		local rankColor = if rank == 1
			then COLORS.Gold
			elseif rank == 2 then COLORS.Silver
			elseif rank == 3 then COLORS.Bronze
			else COLORS.Muted
		local row: Row = {
			Frame = frame,
			Rank = label({
				Size = UDim2.fromScale(0.1, 0.8),
				Position = UDim2.fromScale(0.01, 0.1),
				TextColor3 = rankColor,
				Text = `#{rank}`,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = frame,
			}),
			Name = label({
				Size = UDim2.fromScale(0.44, 0.8),
				Position = UDim2.fromScale(0.12, 0.1),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = frame,
			}),
			Value = label({
				Size = UDim2.fromScale(0.43, 0.8),
				Position = UDim2.fromScale(0.56, 0.1),
				TextColor3 = COLORS.Value,
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = frame,
			}),
		}
		table.insert(rows, row)
	end
	local empty = label({
		Name = "Empty",
		Size = UDim2.fromScale(1, 0.2),
		Position = UDim2.fromScale(0, 0.4),
		TextColor3 = COLORS.Muted,
		Text = "No scores yet",
		Parent = gui,
	})
	return { Rows = rows, Empty = empty }
end

local function refreshBoard(board: Board)
	local view = views[board.Id]
	if view == nil then
		return
	end
	local ok, entries = pcall(function()
		return board.Store:GetSortedAsync(false, TOP_COUNT):GetCurrentPage()
	end)
	if not ok then
		warn(`[LeaderboardService] {board.Id} read failed: {entries}`)
		return
	end
	local ranked: { { UserId: number, Score: number } } = {}
	for _, entry in entries do
		local userId = tonumber(string.match(entry.key, "^User_(%d+)$"))
		if userId then
			table.insert(ranked, { UserId = userId, Score = entry.value })
		end
	end
	local ids = {}
	for _, entry in ranked do
		table.insert(ids, entry.UserId)
	end
	fetchNames(ids)
	for rank, row in view.Rows do
		local entry = ranked[rank]
		row.Frame.Visible = entry ~= nil
		if entry then
			row.Name.Text = names[entry.UserId] or `Player {entry.UserId}`
			row.Value.Text = board.Format(entry.Score)
		end
	end
	view.Empty.Visible = #ranked == 0
end

------------------------------------------------------------------------------

function LeaderboardService.Start()
	for _, model in CollectionService:GetTagged(MapTags.Leaderboard) do
		local id = model:GetAttribute("BoardId")
		if type(id) == "string" and views[id] == nil then
			local view = buildView(model)
			if view then
				views[id] = view
			end
		end
	end

	DataService.OnChanged(function(player, data)
		if player.Parent == Players then
			latestData[player] = data
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		writeScores(player)
		latestData[player] = nil
		written[player] = nil
	end)
	game:BindToClose(function()
		local pending = 0
		for player in latestData do
			pending += 1
			task.spawn(function()
				writeScores(player)
				pending -= 1
			end)
		end
		local started = os.clock()
		while pending > 0 and os.clock() - started < 10 do
			task.wait(0.1)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(WRITE_INTERVAL)
			for player in latestData do
				writeScores(player)
			end
		end
	end)
	task.spawn(function()
		while true do
			for _, board in BOARDS do
				refreshBoard(board)
			end
			task.wait(READ_INTERVAL)
		end
	end)
end

return LeaderboardService
