--!strict
-- CollectionService tags on map parts that scripts look up. The map is built
-- in Studio (Workspace.Map), so code finds parts by tag, never by path.

return {
	ShotSpot = "ShotSpot", -- spot marker; attribute SpotId matches Config/Spots
	RimCenter = "RimCenter", -- invisible part at the centre of the rim
	ShootZone = "ShootZone", -- pad that puts a player into shooting stance
	CourtExit = "CourtExit", -- where a player is placed when leaving the court
	Stall = "Stall", -- a hub stall's Interact part; attribute StallId (Upgrades, Shop, Eggs, BallWheel)
	Leaderboard = "Leaderboard", -- hub leaderboard model with a Board part; attribute BoardId (MostCash, LongestSeries, RarestPull)
	Plot = "Plot", -- plot model; attribute PlotIndex, slots are parts with SlotIndex under Floors.FloorN
}
