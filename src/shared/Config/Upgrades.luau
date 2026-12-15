--!strict
-- Upgrades bought with in-game cash. Ids are saved in player data: never
-- rename or remove one once it has shipped. All numbers are drafts (*tune*).
--
-- Each upgrade has levels 0..MaxLevel. Level L costs Cost(L) to buy the
-- next level, and its effect is read through the helpers below, so the
-- server and the panel always agree.

local ShotRules = require(script.Parent.Parent.ShotRules)
local Spots = require(script.Parent.Spots)

export type UpgradeId =
	"GreenZone"
	| "BiggerRim"
	| "SmallerBall"
	| "StartingSpot"
	| "RollLuck"
	| "MutationLuck"
	| "IncomeMultiplier"
	| "OfflineCap"
	| "EggSlots"

export type UpgradeInfo = {
	Id: UpgradeId,
	Name: string,
	Description: string,
	MaxLevel: number,
	BaseCost: number,
	CostGrowth: number, -- cost of each level is BaseCost * CostGrowth ^ level
	Format: (level: number) -> string, -- the effect at a level, for the panel
}

export type Levels = { [string]: number }

local Upgrades = {}

local function percent(value: number): string
	return `{math.floor(value * 100 + 0.5)}%`
end

-- Effect per level.
local GREEN_PER_LEVEL = 0.06 -- green width +6% of its size
local RIM_PER_LEVEL = 0.03 -- grey make chance +3 points
local BALL_PER_LEVEL = 0.008 -- grey band +0.8% of the meter on each side
local RIM_SCALE_PER_LEVEL = 0.03 -- the hoop drawn 3% larger (visual only)
local BALL_SCALE_PER_LEVEL = 0.04 -- the ball drawn 4% smaller (visual only)
local ROLL_LUCK_PER_LEVEL = 0.05
local MUTATION_LUCK_PER_LEVEL = 0.08
local INCOME_PER_LEVEL = 0.1
local OFFLINE_CAP_BASE_HOURS = 2
local OFFLINE_CAP_PER_LEVEL_HOURS = 1
local EGG_SLOTS_BASE = 2

Upgrades.List = {
	{
		Id = "GreenZone",
		Name = "Green Zone",
		Description = "Wider green window on the meter.",
		MaxLevel = 10,
		BaseCost = 800,
		CostGrowth = 1.95,
		Format = function(level)
			return `Green {percent(1 + GREEN_PER_LEVEL * level)} wide`
		end,
	},
	{
		Id = "BiggerRim",
		Name = "Bigger Rim",
		Description = "A larger hoop: grey releases go in more often.",
		MaxLevel = 10,
		BaseCost = 1000,
		CostGrowth = 1.95,
		Format = function(level)
			return `Grey makes {percent(ShotRules.GREY_MAKE_CHANCE + RIM_PER_LEVEL * level)}`
		end,
	},
	{
		Id = "SmallerBall",
		Name = "Smaller Ball",
		Description = "A smaller ball: the edges of red turn grey.",
		MaxLevel = 8,
		BaseCost = 1200,
		CostGrowth = 2.1,
		Format = function(level)
			return `Grey band +{string.format("%.1f", BALL_PER_LEVEL * level * 100)}`
		end,
	},
	{
		Id = "StartingSpot",
		Name = "Starting Spot",
		Description = "Start your series further back. Make a shot from a spot to unlock it.",
		MaxLevel = #Spots.List - 1,
		BaseCost = 5000,
		CostGrowth = 3.5,
		Format = function(level)
			return `Up to {Spots.List[level + 1].Name}`
		end,
	},
	{
		Id = "RollLuck",
		Name = "Roll Luck",
		Description = "Better odds of rarer units when you cash out.",
		MaxLevel = 10,
		BaseCost = 2000,
		CostGrowth = 2.1,
		Format = function(level)
			return `Luck x{string.format("%.2f", 1 + ROLL_LUCK_PER_LEVEL * level)}`
		end,
	},
	{
		Id = "MutationLuck",
		Name = "Mutation Luck",
		Description = "Better odds of Gold, Diamond and Rainbow units.",
		MaxLevel = 10,
		BaseCost = 2000,
		CostGrowth = 2.1,
		Format = function(level)
			return `Luck x{string.format("%.2f", 1 + MUTATION_LUCK_PER_LEVEL * level)}`
		end,
	},
	{
		Id = "IncomeMultiplier",
		Name = "Income",
		Description = "Every placed unit earns more.",
		MaxLevel = 20,
		BaseCost = 1000,
		CostGrowth = 1.7,
		Format = function(level)
			return `Income x{string.format("%.1f", 1 + INCOME_PER_LEVEL * level)}`
		end,
	},
	{
		Id = "OfflineCap",
		Name = "Offline Cap",
		Description = "Your plot keeps earning longer between collections.",
		MaxLevel = 10,
		BaseCost = 2000,
		CostGrowth = 1.7,
		Format = function(level)
			return `{OFFLINE_CAP_BASE_HOURS + OFFLINE_CAP_PER_LEVEL_HOURS * level} hours`
		end,
	},
	{
		Id = "EggSlots",
		Name = "Egg Slots",
		Description = "Hatch more eggs at once.",
		MaxLevel = 4,
		BaseCost = 25000,
		CostGrowth = 3,
		Format = function(level)
			return `{EGG_SLOTS_BASE + level} eggs at once`
		end,
	},
} :: { UpgradeInfo }

Upgrades.ById = {} :: { [string]: UpgradeInfo }
for _, info in Upgrades.List do
	assert(Upgrades.ById[info.Id] == nil, `Duplicate upgrade id {info.Id}`)
	Upgrades.ById[info.Id] = info
end

function Upgrades.Level(levels: Levels?, id: UpgradeId): number
	local info = Upgrades.ById[id]
	local level = if levels then levels[id] else nil
	if type(level) ~= "number" or info == nil then
		return 0
	end
	return math.clamp(math.floor(level), 0, info.MaxLevel)
end

-- Cash to buy the next level, or nil at max level.
function Upgrades.NextCost(levels: Levels?, id: UpgradeId): number?
	local info = Upgrades.ById[id]
	local level = Upgrades.Level(levels, id)
	if info == nil or level >= info.MaxLevel then
		return nil
	end
	return math.floor(info.BaseCost * info.CostGrowth ^ level)
end

function Upgrades.ShotModifiers(levels: Levels?): ShotRules.Modifiers
	return {
		GreenWidthMultiplier = 1 + GREEN_PER_LEVEL * Upgrades.Level(levels, "GreenZone"),
		GreyWidthBonus = BALL_PER_LEVEL * Upgrades.Level(levels, "SmallerBall"),
		GreyChanceBonus = RIM_PER_LEVEL * Upgrades.Level(levels, "BiggerRim"),
	}
end

-- How much larger the hoop and smaller the ball are drawn for this player.
-- Visual only, on their own screen; the server uses ShotModifiers.
function Upgrades.RimScale(levels: Levels?): number
	return 1 + RIM_SCALE_PER_LEVEL * Upgrades.Level(levels, "BiggerRim")
end

function Upgrades.BallScale(levels: Levels?): number
	return 1 - BALL_SCALE_PER_LEVEL * Upgrades.Level(levels, "SmallerBall")
end

-- (rarity luck, mutation luck) for Odds.
function Upgrades.Luck(levels: Levels?): (number, number)
	return 1 + ROLL_LUCK_PER_LEVEL * Upgrades.Level(levels, "RollLuck"),
		1 + MUTATION_LUCK_PER_LEVEL * Upgrades.Level(levels, "MutationLuck")
end

function Upgrades.IncomeMultiplier(levels: Levels?): number
	return 1 + INCOME_PER_LEVEL * Upgrades.Level(levels, "IncomeMultiplier")
end

function Upgrades.IncomeCapSeconds(levels: Levels?): number
	return (OFFLINE_CAP_BASE_HOURS + OFFLINE_CAP_PER_LEVEL_HOURS * Upgrades.Level(levels, "OfflineCap")) * 3600
end

-- How many eggs may incubate at once.
function Upgrades.EggSlots(levels: Levels?): number
	return EGG_SLOTS_BASE + Upgrades.Level(levels, "EggSlots")
end

-- The furthest spot index a player may start from.
function Upgrades.MaxStartSpot(levels: Levels?): number
	return 1 + Upgrades.Level(levels, "StartingSpot")
end

return Upgrades
