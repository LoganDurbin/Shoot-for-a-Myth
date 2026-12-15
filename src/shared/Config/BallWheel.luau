--!strict
-- The ball wheel at the BallWheel stall. A spin costs in-game cash and lands
-- on one ball. Spins cost cash only, so the wheel is not a paid random item;
-- if spins are ever sold for Robux, the wheel needs the PolicyService check
-- and a direct-purchase alternative. Weights and prices are drafts (*tune*).
--
-- A ball the player already owns pays back DUPLICATE_REFUND of the spin.

local BallWheel = {}

BallWheel.SPIN_PRICE = 10000
BallWheel.DUPLICATE_REFUND = 0.5

-- Ball ids (shared Config/Cosmetics, Source "Wheel") and relative weights.
BallWheel.Entries = {
	{ Id = "ChromeBall", Weight = 50 },
	{ Id = "IceBall", Weight = 30 },
	{ Id = "GoldBall", Weight = 14 },
	{ Id = "LavaBall", Weight = 5 },
	{ Id = "GalaxyBall", Weight = 1 },
}

-- Entries with Chance (0..1, summing to 1), for display and for the roll.
function BallWheel.Odds(): { { Id: string, Chance: number } }
	local total = 0
	for _, entry in BallWheel.Entries do
		total += entry.Weight
	end
	local odds = {}
	for _, entry in BallWheel.Entries do
		table.insert(odds, { Id = entry.Id, Chance = entry.Weight / total })
	end
	return odds
end

return BallWheel
