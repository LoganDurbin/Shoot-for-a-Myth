--!strict
-- Shot styles: the shooting animation plus the routine played while waiting
-- in stance (e.g. a free-throw dribble). Everyone owns the default. Later
-- milestones add styles sold for Robux (via ProcessReceipt) and free but
-- hard-to-obtain reward styles. Ids are saved in player data once ownership
-- exists: never rename or remove a shipped id.
--
-- ShotAnimationId / StanceAnimationId: "rbxassetid://<id>" of an animation
-- the game owner can use. While one is empty, Studio playtests fall back to
-- the KeyframeSequence named by DevShotKeyframes / DevStanceKeyframes in
-- ReplicatedStorage.DevAnimations; live games play nothing.

export type ShotStyle = {
	Id: string,
	Name: string,
	Source: "Default" | "Robux" | "Reward",
	ShotAnimationId: string,
	StanceAnimationId: string,
	DevShotKeyframes: string?,
	DevStanceKeyframes: string?,
}

local ShotStyles = {}

ShotStyles.DEFAULT_ID = "Classic"

ShotStyles.List = {
	{
		Id = "Classic",
		Name = "Classic Jumper",
		Source = "Default",
		ShotAnimationId = "rbxassetid://109387319045712",
		StanceAnimationId = "rbxassetid://138913366685403",
		DevShotKeyframes = "JumpShot",
		DevStanceKeyframes = "StanceDribble",
	},
} :: { ShotStyle }

ShotStyles.ById = {} :: { [string]: ShotStyle }
for _, style in ShotStyles.List do
	ShotStyles.ById[style.Id] = style
end

return ShotStyles
