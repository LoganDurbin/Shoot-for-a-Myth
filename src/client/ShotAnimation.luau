--!strict
-- Plays the equipped shot style's animations on the local character: the
-- looped stance routine while waiting, and the shot itself. Tracks played
-- from the local player's Animator replicate to other players.
--
-- Previewing animations: in Studio only, a KeyframeSequence in
-- ReplicatedStorage.DevAnimations named by the style's Dev*Keyframes takes
-- priority over the published id, registered for the session (the temporary
-- id only exists on this client). Live games always use the published id.
-- Delete the preview copy once it is published.

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ShotStyles = require(ReplicatedStorage.Shared.Config.ShotStyles)

local ShotAnimation = {}

local animator: Animator? = nil
local tracks: { [string]: AnimationTrack } = {}
local devIds: { [string]: string } = {}
local stanceTrack: AnimationTrack? = nil

function ShotAnimation.Attach(character: Model)
	table.clear(tracks)
	stanceTrack = nil
	animator = nil
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		animator = humanoid:FindFirstChildOfClass("Animator") or humanoid:WaitForChild("Animator", 10) :: Animator?
	end
end

local function devAnimationId(name: string?): string?
	if name == nil or not RunService:IsStudio() then
		return nil
	end
	if devIds[name] then
		return devIds[name]
	end
	local folder = ReplicatedStorage:FindFirstChild("DevAnimations")
	local sequence = folder and folder:FindFirstChild(name)
	if sequence == nil or not sequence:IsA("KeyframeSequence") then
		return nil
	end
	local ok, id = pcall(KeyframeSequenceProvider.RegisterKeyframeSequence, KeyframeSequenceProvider, sequence)
	if not ok then
		warn(`[ShotAnimation] Could not register {name}: {id}`)
		return nil
	end
	devIds[name] = id
	return id
end

local function load(
	published: string,
	devName: string?,
	priority: Enum.AnimationPriority,
	looped: boolean
): AnimationTrack?
	local id = devAnimationId(devName) or (if published ~= "" then published else nil)
	if id == nil or animator == nil then
		return nil
	end
	local track = tracks[id]
	if track == nil then
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, loaded = pcall(function()
			return (animator :: Animator):LoadAnimation(animation)
		end)
		if not ok then
			warn(`[ShotAnimation] Could not load {id}: {loaded}`)
			return nil
		end
		track = loaded
		track.Priority = priority
		track.Looped = looped
		tracks[id] = track
	end
	return track
end

local function styleFor(styleId: string): ShotStyles.ShotStyle
	return ShotStyles.ById[styleId] or ShotStyles.ById[ShotStyles.DEFAULT_ID]
end

-- Loads the style's tracks ahead of use, so the first shot isn't missing its
-- animation while the asset downloads.
function ShotAnimation.Preload(styleId: string)
	local style = styleFor(styleId)
	load(style.StanceAnimationId, style.DevStanceKeyframes, Enum.AnimationPriority.Movement, true)
	load(style.ShotAnimationId, style.DevShotKeyframes, Enum.AnimationPriority.Action, false)
end

-- Starts the looped stance routine; returns its track (nil if none).
function ShotAnimation.PlayStance(styleId: string): AnimationTrack?
	local style = styleFor(styleId)
	local track = load(style.StanceAnimationId, style.DevStanceKeyframes, Enum.AnimationPriority.Movement, true)
	if track and not track.IsPlaying then
		track:Play(0.2)
	end
	stanceTrack = track
	return track
end

function ShotAnimation.StopStance()
	if stanceTrack then
		stanceTrack:Stop(0.1)
		stanceTrack = nil
	end
end

function ShotAnimation.PlayShot(styleId: string)
	ShotAnimation.StopStance()
	local style = styleFor(styleId)
	local track = load(style.ShotAnimationId, style.DevShotKeyframes, Enum.AnimationPriority.Action, false)
	if track then
		track:Play(0.1)
	end
end

return ShotAnimation
