--!strict
-- Shot animations ("shot styles"). Everyone owns the default. Later milestones
-- add styles sold for Robux (via ProcessReceipt) and free but hard-to-obtain
-- reward styles. Ids are saved in player data once ownership exists: never
-- rename or remove a shipped id.
--
-- AnimationId: "rbxassetid://<id>" of an animation the game owner can use.
-- Empty means no animation is played yet.

export type ShotStyle = {
	Id: string,
	Name: string,
	AnimationId: string,
	Source: "Default" | "Robux" | "Reward",
}

local ShotStyles = {}

ShotStyles.DEFAULT_ID = "Classic"

ShotStyles.List = {
	{ Id = "Classic", Name = "Classic Jumper", AnimationId = "", Source = "Default" },
} :: { ShotStyle }

ShotStyles.ById = {} :: { [string]: ShotStyle }
for _, style in ShotStyles.List do
	ShotStyles.ById[style.Id] = style
end

return ShotStyles
