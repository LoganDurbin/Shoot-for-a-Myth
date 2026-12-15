--!strict
-- Per-player PolicyService check for paid random items. Fetched once per
-- player on join (retried); until it is known, or if it can't be fetched,
-- the player counts as restricted, the safe side. Also sets the player
-- attribute PaidRandomRestricted so the client hides those items.
--
-- Restricted players are never sold PaidRandom products (cash, luck and
-- green boosts). A restricted player who once bought cash elsewhere may not
-- buy eggs or wheel spins with cash (MayBuyRandomWithCash).

local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")

local ATTRIBUTE = "PaidRandomRestricted"
local ATTEMPTS = 3

local PaidRandomPolicy = {}

local restricted: { [Player]: boolean } = {}

local function fetch(player: Player)
	for attempt = 1, ATTEMPTS do
		local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		if ok and type(info) == "table" then
			local value = info.ArePaidRandomItemsRestricted == true
			restricted[player] = value
			player:SetAttribute(ATTRIBUTE, value)
			return
		end
		if attempt < ATTEMPTS then
			task.wait(2 * attempt)
		else
			warn(`[PaidRandomPolicy] Could not read policy for {player.UserId}; treating as restricted. {info}`)
		end
	end
end

function PaidRandomPolicy.IsRestricted(player: Player): boolean
	local value = restricted[player]
	return value == nil or value
end

-- Eggs and wheel spins are bought with cash; cash bought with Robux makes
-- them paid random items.
function PaidRandomPolicy.MayBuyRandomWithCash(player: Player, boughtCurrency: boolean): boolean
	return not (boughtCurrency and PaidRandomPolicy.IsRestricted(player))
end

function PaidRandomPolicy.Start()
	Players.PlayerAdded:Connect(function(player)
		player:SetAttribute(ATTRIBUTE, true)
		fetch(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		restricted[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(fetch, player)
	end
end

return PaidRandomPolicy
