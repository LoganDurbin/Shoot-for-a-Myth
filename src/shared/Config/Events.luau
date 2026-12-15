--!strict
-- Server-wide events: short bonuses that run on a fixed schedule, the same
-- in every server (see src/shared/Events.luau). Numbers are *tune*.

export type EventId = "LuckyHour" | "MutationStorm" | "HotHands" | "QuickHatch"

export type EventInfo = {
	Id: EventId,
	Name: string,
	Icon: string,
	Description: string,
	Color: Color3,
	RollLuck: number, -- multiplies rarity luck on cash-outs and hatches
	MutationLuck: number, -- multiplies mutation luck
	GreenWidth: number, -- multiplies the green window
	HatchTime: number, -- multiplies the hatch time of eggs bought during it
}

local function event(info: EventInfo): EventInfo
	return info
end

local List: { EventInfo } = {
	event({
		Id = "LuckyHour",
		Name = "Lucky Hour",
		Icon = "🍀",
		Description = "2x Roll Luck on every cash-out and hatch.",
		Color = Color3.fromRGB(90, 210, 140),
		RollLuck = 2,
		MutationLuck = 1,
		GreenWidth = 1,
		HatchTime = 1,
	}),
	event({
		Id = "MutationStorm",
		Name = "Mutation Storm",
		Icon = "🌈",
		Description = "3x Mutation Luck: Gold, Diamond and Rainbow beasts are far more common.",
		Color = Color3.fromRGB(200, 120, 255),
		RollLuck = 1,
		MutationLuck = 3,
		GreenWidth = 1,
		HatchTime = 1,
	}),
	event({
		Id = "HotHands",
		Name = "Hot Hands",
		Icon = "🔥",
		Description = "A 30% wider green window on every shot.",
		Color = Color3.fromRGB(255, 140, 60),
		RollLuck = 1,
		MutationLuck = 1,
		GreenWidth = 1.3,
		HatchTime = 1,
	}),
	event({
		Id = "QuickHatch",
		Name = "Quick Hatch",
		Icon = "🥚",
		Description = "Eggs bought now hatch in half the time.",
		Color = Color3.fromRGB(240, 210, 110),
		RollLuck = 1,
		MutationLuck = 1,
		GreenWidth = 1,
		HatchTime = 0.5,
	}),
}

local ById: { [EventId]: EventInfo } = {}
for _, info in List do
	ById[info.Id] = info
end

return {
	List = List,
	ById = ById,
}
