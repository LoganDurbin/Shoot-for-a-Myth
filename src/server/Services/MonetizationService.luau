--!strict
-- Robux purchases (shared Config/Monetization).
--   * Developer products are granted only in ProcessReceipt: once per
--     purchase id (logged in Robux.Receipts), and reported granted only after
--     a save that includes the grant.
--   * Gamepass ownership is read from Roblox on join and after a purchase in
--     this server, and kept in Robux.Passes (so refunds are picked up).
--   * The client asks for a purchase prompt with Store_Prompt; the server
--     refuses items the player may not buy (paid random items for restricted
--     players, passes already owned) and opens the prompt itself.
-- Remotes Store_Prompt, Store_Get; server-to-client Store_Update.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Services.DataService)
local Net = require(ServerScriptService.Services.Net)
local PaidRandomPolicy = require(ServerScriptService.Util.PaidRandomPolicy)

local Shared = ReplicatedStorage.Shared
local Income = require(Shared.Income)
local Monetization = require(Shared.Config.Monetization)
local Perks = require(Shared.Perks)

type Data = DataService.Data

local REMOTE_LIMIT = { Capacity = 4, RefillPerSecond = 1 }
local MAX_KEY_LENGTH = 40
local RECEIPT_LOG_SIZE = 100
local SAVE_TIMEOUT = 30
local LOAD_WAIT = 30

local MonetizationService = {}

local update: RemoteEvent
local lastSent: { [Player]: string } = {}

local function bankIncome(data: Data, now: number)
	data.IncomeBanked = Income.Pending(data, now)
	data.IncomeSince = now
end

local function payload(player: Player, data: Data): { [string]: any }
	return {
		Restricted = PaidRandomPolicy.IsRestricted(player),
		Passes = table.clone(data.Robux.Passes),
		Boosts = table.clone(data.Robux.Boosts),
	}
end

-- Only when something the store shows has changed, not on every cash change.
local function sendIfChanged(player: Player, data: Data)
	local body = payload(player, data)
	local parts = { tostring(body.Restricted) }
	for _, pass in Monetization.Passes do
		table.insert(parts, tostring(body.Passes[pass.Key]))
	end
	for key, window in body.Boosts do
		table.insert(parts, `{key}:{window.Start}:{window.End}`)
	end
	table.sort(parts)
	local signature = table.concat(parts, "|")
	if lastSent[player] ~= signature then
		lastSent[player] = signature
		update:FireClient(player, body)
	end
end

local function setPassAttributes(player: Player, data: Data)
	player:SetAttribute("VIP", Perks.HasPass(data, "VIP") or nil)
end

----------------------------------------------------------------------------
-- Developer products

local function grant(data: Data, product: Monetization.Product, now: number)
	if product.Kind == "Cash" then
		data.Cash += product.Cash :: number
		data.Robux.BoughtCurrency = true
	else
		local key = product.Boost :: Monetization.BoostKey
		-- Bank first, so income before the boost is paid at the old rate and
		-- only the newest window can overlap the unbanked time.
		bankIncome(data, now)
		local window = data.Robux.Boosts[key]
		if window and now < window.End then
			window.End += Monetization.BOOST_SECONDS
		else
			data.Robux.Boosts[key] = { Start = now, End = now + Monetization.BOOST_SECONDS }
		end
	end
end

local function pruneReceipts(receipts: { [string]: number })
	local ids = {}
	for id in receipts do
		table.insert(ids, id)
	end
	if #ids <= RECEIPT_LOG_SIZE then
		return
	end
	table.sort(ids, function(a, b)
		return receipts[a] < receipts[b]
	end)
	for index = 1, #ids - RECEIPT_LOG_SIZE do
		receipts[ids[index]] = nil
	end
end

local function processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local product = Monetization.ProductById[receipt.ProductId]
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if product == nil then
		warn(`[MonetizationService] Receipt for unknown product {receipt.ProductId}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if player == nil or not DataService.IsLoaded(player) then
		-- Granted when they are next here with their data loaded.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(receipt.PurchaseId)
	local ok = DataService.Mutate(player, function(data)
		if data.Robux.Receipts[purchaseId] then
			return -- already granted; still wait for it to be saved below
		end
		local now = os.time()
		grant(data, product, now)
		data.Robux.Receipts[purchaseId] = now
		pruneReceipts(data.Robux.Receipts)
	end)
	if not ok then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local saved = DataService.SaveAndWait(player, function(savedData)
		return savedData.Robux ~= nil and savedData.Robux.Receipts[purchaseId] ~= nil
	end, SAVE_TIMEOUT)
	if not saved then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

----------------------------------------------------------------------------
-- Gamepasses

local function setPass(player: Player, pass: Monetization.Pass, owned: boolean)
	DataService.Mutate(player, function(data)
		if (data.Robux.Passes[pass.Key] == true) == owned then
			return
		end
		bankIncome(data, os.time()) -- 2x Income changes the rate
		data.Robux.Passes[pass.Key] = if owned then true else nil
	end)
end

local function refreshPasses(player: Player)
	for _, pass in Monetization.Passes do
		if pass.PassId ~= 0 then
			local ok, owned =
				pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.PassId)
			if ok then
				setPass(player, pass, owned == true)
			else
				warn(`[MonetizationService] Could not check pass {pass.Key} for {player.UserId}: {owned}`)
			end
		end
	end
end

local function onPlayerAdded(player: Player)
	local started = os.clock()
	while not DataService.IsLoaded(player) and player.Parent == Players and os.clock() - started < LOAD_WAIT do
		task.wait(0.5)
	end
	if DataService.IsLoaded(player) then
		refreshPasses(player)
	end
end

----------------------------------------------------------------------------
-- Prompts

local function prompt(player: Player, key: unknown)
	if type(key) ~= "string" or #key > MAX_KEY_LENGTH then
		return { Ok = false, Reason = "BadRequest" }
	end
	local data = DataService.GetSnapshot(player)
	if data == nil then
		return { Ok = false, Reason = "NotLoaded" }
	end
	local pass = Monetization.PassByKey[key]
	if pass then
		if Perks.HasPass(data, pass.Key) then
			return { Ok = false, Reason = "AlreadyOwned" }
		end
		if pass.PassId == 0 then
			return { Ok = false, Reason = "NotAvailable" }
		end
		MarketplaceService:PromptGamePassPurchase(player, pass.PassId)
		return { Ok = true }
	end
	local product = Monetization.ProductByKey[key]
	if product == nil then
		return { Ok = false, Reason = "BadRequest" }
	end
	if product.PaidRandom and PaidRandomPolicy.IsRestricted(player) then
		return { Ok = false, Reason = "Restricted" }
	end
	if product.ProductId == 0 then
		return { Ok = false, Reason = "NotAvailable" }
	end
	MarketplaceService:PromptProductPurchase(player, product.ProductId)
	return { Ok = true }
end

local function get(player: Player)
	local data = DataService.GetSnapshot(player)
	return if data then payload(player, data) else nil
end

function MonetizationService.Start()
	update = Net.ServerToClient("Store_Update")
	Net.HandleFunction("Store_Prompt", REMOTE_LIMIT, prompt)
	Net.HandleFunction("Store_Get", REMOTE_LIMIT, get)

	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local pass = Monetization.PassById[passId]
		if pass and purchased then
			-- Re-read from Roblox rather than trusting the event alone.
			task.spawn(refreshPasses, player)
		end
	end)

	DataService.OnChanged(function(player, data)
		if player.Parent == Players then
			setPassAttributes(player, data)
			sendIfChanged(player, data)
		end
	end)
	-- The policy arrives after data may have loaded; resend when it does.
	Players.PlayerAdded:Connect(function(player)
		player:GetAttributeChangedSignal("PaidRandomRestricted"):Connect(function()
			local data = DataService.GetSnapshot(player)
			if data then
				sendIfChanged(player, data)
			end
		end)
		onPlayerAdded(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastSent[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return MonetizationService
