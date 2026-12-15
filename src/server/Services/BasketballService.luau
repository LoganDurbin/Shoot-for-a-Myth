--!strict
-- The Basketball tool: a hotbar item every player gets on spawn. It has no
-- handle and does nothing on its own; while it is equipped (the Tool sits in
-- the character, which replicates), every client draws that player dribbling
-- with their equipped ball and dribble style (client BallHolders). It is put
-- away while the player is in shooting stance, where the stance ball takes
-- over.

local Players = game:GetService("Players")

local TOOL_NAME = "Basketball"

local BasketballService = {}

local function giveTool(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack == nil or backpack:FindFirstChild(TOOL_NAME) then
		return
	end
	local tool = Instance.new("Tool")
	tool.Name = TOOL_NAME
	tool.ToolTip = "Dribble your ball"
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool.ManualActivationOnly = true
	tool.Parent = backpack
end

local function putAway(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and character:FindFirstChild(TOOL_NAME) then
		humanoid:UnequipTools()
	end
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		-- The Backpack is replaced on each spawn; give the tool once it exists.
		player:WaitForChild("Backpack", 10)
		giveTool(player)
		character.ChildAdded:Connect(function(child)
			if child.Name == TOOL_NAME and player:GetAttribute("ShotStance") == true then
				-- Equipped while in stance: put it straight back (deferred, as
				-- reparenting during ChildAdded is not allowed).
				task.defer(putAway, player)
			end
		end)
	end)
	player:GetAttributeChangedSignal("ShotStance"):Connect(function()
		if player:GetAttribute("ShotStance") == true then
			putAway(player)
		end
	end)
	if player.Character then
		giveTool(player)
	end
end

function BasketballService.Start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
end

return BasketballService
