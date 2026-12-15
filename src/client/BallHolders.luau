--!strict
-- Decides, for every player in the server, which held ball this client
-- draws for them:
--   * a dribbling ball while they hold the Basketball tool (not in stance);
--   * for other players, the stance ball while they are in shooting stance,
--     hidden while their shot is in flight (the local player's stance ball
--     is run by ShotController, which knows its own shot state).
-- Redrawn when their equipped ball or dribble style changes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)
local ShotStyles = require(ReplicatedStorage.Shared.Config.ShotStyles)
local DribbleBall = require(script.Parent.DribbleBall)
local StanceBall = require(script.Parent.StanceBall)

local TOOL_NAME = "Basketball"
local TRACK_LOOKUP_INTERVAL = 0.5

type Holder = {
	Mode: "None" | "Dribble" | "Stance",
	Stop: (() -> ())?,
	Flying: boolean,
	Connections: { RBXScriptConnection },
	CharacterConnections: { RBXScriptConnection },
}

local BallHolders = {}

local holders: { [Player]: Holder } = {}

local stanceIds: { [string]: boolean } = {}
for _, style in ShotStyles.List do
	if style.StanceAnimationId ~= "" then
		stanceIds[style.StanceAnimationId] = true
	end
end

-- Another player's stance track, as replicated to this client.
local function stanceTrackGetter(character: Model): () -> AnimationTrack?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local cached: AnimationTrack? = nil
	local lookedAt = -math.huge
	return function()
		if cached and cached.IsPlaying then
			return cached
		end
		if animator == nil or os.clock() - lookedAt < TRACK_LOOKUP_INTERVAL then
			return nil
		end
		lookedAt = os.clock()
		cached = nil
		for _, track in animator:GetPlayingAnimationTracks() do
			local animation = track.Animation
			if animation and stanceIds[animation.AnimationId] then
				cached = track
				break
			end
		end
		return cached
	end
end

local function stop(holder: Holder)
	if holder.Stop then
		holder.Stop()
		holder.Stop = nil
	end
	holder.Mode = "None"
end

local function refresh(player: Player, force: boolean?)
	local holder = holders[player]
	if holder == nil then
		return
	end
	local character = player.Character
	local inStance = player:GetAttribute("ShotStance") == true
	local want: "None" | "Dribble" | "Stance" = "None"
	if character and character.Parent then
		if not inStance and character:FindFirstChild(TOOL_NAME) then
			want = "Dribble"
		elseif inStance and player ~= Players.LocalPlayer and not holder.Flying then
			want = "Stance"
		end
	end
	if want == holder.Mode and not force then
		return
	end
	stop(holder)
	if want == "Dribble" and character then
		holder.Stop = DribbleBall.New(character, player)
	elseif want == "Stance" and character then
		holder.Stop = StanceBall.New(character, stanceTrackGetter(character))
	end
	holder.Mode = if holder.Stop then want else "None"
end

local function watchCharacter(player: Player, character: Model)
	local holder = holders[player]
	for _, connection in holder.CharacterConnections do
		connection:Disconnect()
	end
	holder.CharacterConnections = {}
	stop(holder)
	character:WaitForChild("HumanoidRootPart", 10)
	local function onChild(child: Instance)
		if child.Name == TOOL_NAME then
			refresh(player)
		end
	end
	table.insert(holder.CharacterConnections, character.ChildAdded:Connect(onChild))
	table.insert(holder.CharacterConnections, character.ChildRemoved:Connect(onChild))
	refresh(player)
end

local function addPlayer(player: Player)
	local holder: Holder = { Mode = "None", Stop = nil, Flying = false, Connections = {}, CharacterConnections = {} }
	holders[player] = holder
	table.insert(
		holder.Connections,
		player.CharacterAdded:Connect(function(character)
			watchCharacter(player, character)
		end)
	)
	table.insert(
		holder.Connections,
		player:GetAttributeChangedSignal("ShotStance"):Connect(function()
			refresh(player)
		end)
	)
	for _, category in { "Ball", "Dribble" } :: { Cosmetics.Category } do
		table.insert(
			holder.Connections,
			player:GetAttributeChangedSignal(Cosmetics.AttributeName(category)):Connect(function()
				refresh(player, true)
			end)
		)
	end
	if player.Character then
		task.spawn(watchCharacter, player, player.Character)
	end
end

local function removePlayer(player: Player)
	local holder = holders[player]
	if holder == nil then
		return
	end
	stop(holder)
	for _, connection in holder.Connections do
		connection:Disconnect()
	end
	for _, connection in holder.CharacterConnections do
		connection:Disconnect()
	end
	holders[player] = nil
end

-- Another player's shot is in the air: hide their stance ball until it lands.
function BallHolders.SetFlying(player: Player, flying: boolean)
	local holder = holders[player]
	if holder then
		holder.Flying = flying
		refresh(player)
	end
end

function BallHolders.Start()
	Players.PlayerAdded:Connect(addPlayer)
	Players.PlayerRemoving:Connect(removePlayer)
	for _, player in Players:GetPlayers() do
		addPlayer(player)
	end
end

return BallHolders
