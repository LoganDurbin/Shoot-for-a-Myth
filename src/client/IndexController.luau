--!strict
-- The local player's side of the Index: keeps the entries the server sends
-- and announces newly completed sets.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Index = require(ReplicatedStorage.Shared.Index)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local IndexUI = require(script.Parent.IndexUI)
local ShotUI = require(script.Parent.ShotUI)

local SET_COLOR = Color3.fromRGB(120, 220, 140)

local IndexController = {}

-- Every completed set, as a message.
local function completedSets(found: Index.Found): { [string]: string }
	local sets: { [string]: string } = {}
	for _, rarity in Rarities.Order do
		if Index.RarityComplete(found, rarity) then
			sets[`R:{rarity}`] = `Index: {Rarities.Info[rarity].Name} set complete! Plot income +{math.floor(
				Index.RARITY_SET_INCOME * 100
			)}%`
		end
	end
	for _, mutation in Index.SET_MUTATIONS do
		if Index.MutationComplete(found, mutation) then
			sets[`M:{mutation}`] = `Index: {Mutations.Info[mutation].Name} set complete! Mutation Luck +{math.floor(
				Index.MUTATION_SET_LUCK * 100
			)}%`
		end
	end
	if Index.IsComplete(found) then
		sets.Full = "Index complete! The Collector ball is yours."
	end
	return sets
end

function IndexController.Start()
	IndexUI.Mount()
	local known: { [string]: string }? = nil
	local function apply(payload: any)
		if type(payload) ~= "table" or type(payload.Found) ~= "table" then
			return
		end
		IndexUI.SetFound(payload.Found)
		local sets = completedSets(payload.Found)
		if known then
			for key, message in sets do
				if known[key] == nil then
					ShotUI.Toast(message, SET_COLOR)
				end
			end
		end
		known = sets
	end
	Remotes.Event("Index_Update").OnClientEvent:Connect(apply)
	task.spawn(function()
		apply(Remotes.Function("Index_Get"):InvokeServer())
	end)
end

return IndexController
