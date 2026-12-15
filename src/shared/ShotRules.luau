--!strict
-- Pure shot-meter rules, shared so the client draws exactly what the server
-- judges. The server is the only side that decides makes and rewards.
--
-- The meter fills once from 0 to 1 over METER_DURATION seconds. Green sits
-- around a per-shot centre; a grey band of GreyWidth sits on each side.
-- Green is a near-certain make, grey a coin flip, and red (everything else,
-- including releasing after the meter ends) a certain miss.

local Spots = require(script.Parent.Config.Spots)

export type Zone = "Green" | "Grey" | "Miss"

export type Zones = {
	GreenStart: number,
	GreenEnd: number,
	GreyStart: number,
	GreyEnd: number,
}

-- Upgrade hooks (filled by the upgrades milestone). Defaults change nothing.
export type Modifiers = {
	GreenWidthMultiplier: number, -- Green Zone upgrade
	GreyWidthBonus: number, -- Smaller Ball: turns the edge of red into grey
	GreyChanceBonus: number, -- Bigger Rim: more grey-zone makes
}

local ShotRules = {}

ShotRules.METER_DURATION = 1.2 -- seconds (*tune*)
ShotRules.GREEN_MAKE_CHANCE = 0.98 -- (*tune*)
ShotRules.GREY_MAKE_CHANCE = 0.5 -- coin flip (*tune*)
ShotRules.GREEN_CENTER_MIN = 0.6
ShotRules.GREEN_CENTER_MAX = 0.85
ShotRules.MAX_LATENCY_COMPENSATION = 0.35 -- seconds of delay credited at most
ShotRules.FRAME_SLACK = 0.1 -- seconds of frame/scheduling delay allowed on top of measured ping
ShotRules.RELEASE_GRACE = 1.0 -- seconds after the meter ends before a shot is abandoned

ShotRules.DEFAULT_MODIFIERS = table.freeze({
	GreenWidthMultiplier = 1,
	GreyWidthBonus = 0,
	GreyChanceBonus = 0,
}) :: Modifiers

function ShotRules.zones(spot: Spots.SpotInfo, greenCenter: number, mods: Modifiers): Zones
	local halfGreen = spot.GreenWidth * mods.GreenWidthMultiplier / 2
	local grey = spot.GreyWidth + mods.GreyWidthBonus
	return {
		GreenStart = math.clamp(greenCenter - halfGreen, 0, 1),
		GreenEnd = math.clamp(greenCenter + halfGreen, 0, 1),
		GreyStart = math.clamp(greenCenter - halfGreen - grey, 0, 1),
		GreyEnd = math.clamp(greenCenter + halfGreen + grey, 0, 1),
	}
end

-- `position` is how far the meter had filled at release (0..1, >1 means late).
function ShotRules.zoneAt(zones: Zones, position: number): Zone
	if position < 0 or position > 1 then
		return "Miss"
	elseif position >= zones.GreenStart and position <= zones.GreenEnd then
		return "Green"
	elseif position >= zones.GreyStart and position <= zones.GreyEnd then
		return "Grey"
	end
	return "Miss"
end

-- How much of the server-measured elapsed time is credited as delay.
-- The client reports its own meter time; it may be earlier than the server's
-- measurement by at most (ping + FRAME_SLACK), capped. A report outside that
-- range is clamped; a missing report falls back to ping alone.
function ShotRules.latencyCredit(serverElapsed: number, clientElapsed: number?, ping: number): number
	local maxCredit = math.min(ShotRules.MAX_LATENCY_COMPENSATION, math.max(ping, 0) + ShotRules.FRAME_SLACK)
	if clientElapsed == nil then
		return math.clamp(ping, 0, maxCredit)
	end
	return math.clamp(serverElapsed - clientElapsed, 0, maxCredit)
end

function ShotRules.makeChance(zone: Zone, mods: Modifiers): number
	if zone == "Green" then
		return ShotRules.GREEN_MAKE_CHANCE
	elseif zone == "Grey" then
		return math.clamp(ShotRules.GREY_MAKE_CHANCE + mods.GreyChanceBonus, 0, 1)
	end
	return 0
end

return ShotRules
