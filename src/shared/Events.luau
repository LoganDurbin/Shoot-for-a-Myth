--!strict
-- The event schedule: time is split into PERIOD-long rounds, and each round
-- starts with a DURATION-long event. The event is picked from the round
-- number alone (seeded shuffles, never the same event twice in a row), so
-- every server agrees without storing anything. `now` is os.time() on the
-- server, workspace:GetServerTimeNow() on a client.

local RunService = game:GetService("RunService")

local EventsConfig = require(script.Parent.Config.Events)

export type Window = {
	Event: EventsConfig.EventInfo,
	Start: number,
	End: number,
}

local Events = {}

-- TESTING: Studio playtests run a 25 s event every 60 s; set STUDIO_PERIOD
-- to nil to test the real timing in Studio.
local LIVE_PERIOD = 60 * 60 -- a 15-minute event, then a 45-minute gap
local LIVE_DURATION = 15 * 60
local STUDIO_PERIOD: number? = 60
local STUDIO_DURATION = 25
local SEED_SALT = 70913

local isStudioTiming = RunService:IsStudio() and STUDIO_PERIOD ~= nil
Events.PERIOD = if isStudioTiming then STUDIO_PERIOD :: number else LIVE_PERIOD
Events.DURATION = if isStudioTiming then STUDIO_DURATION else LIVE_DURATION

-- Rounds are dealt in cycles of #List: each cycle is a seeded shuffle of
-- every event, so all events come up equally often. If a cycle would start
-- with the event that ended the previous one, its first two are swapped.
local function shuffled(cycle: number): { number }
	local order = {}
	for i = 1, #EventsConfig.List do
		order[i] = i
	end
	local random = Random.new(cycle * SEED_SALT + 17)
	for i = #order, 2, -1 do
		local j = random:NextInteger(1, i)
		order[i], order[j] = order[j], order[i]
	end
	return order
end

local function cycleOrder(cycle: number): { number }
	local order = shuffled(cycle)
	local previous = shuffled(cycle - 1)
	if #order > 2 and order[1] == previous[#previous] then
		order[1], order[2] = order[2], order[1]
	end
	return order
end

local function pick(round: number): EventsConfig.EventInfo
	local count = #EventsConfig.List
	local order = cycleOrder(math.floor(round / count))
	return EventsConfig.List[order[round % count + 1]]
end

local function round(now: number): number
	return math.floor(now / Events.PERIOD)
end

-- The event running at `now`, if any.
function Events.Active(now: number): Window?
	local r = round(now)
	local start = r * Events.PERIOD
	if now < start + Events.DURATION then
		return { Event = pick(r), Start = start, End = start + Events.DURATION }
	end
	return nil
end

-- The next event to start after `now`.
function Events.Next(now: number): Window
	local r = round(now) + 1
	local start = r * Events.PERIOD
	return { Event = pick(r), Start = start, End = start + Events.DURATION }
end

-- The running event's multipliers (all 1 between events).
function Events.Multipliers(now: number): EventsConfig.EventInfo?
	local window = Events.Active(now)
	return if window then window.Event else nil
end

return Events
