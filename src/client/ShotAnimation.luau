--!strict
-- Plays the equipped shot style's animation on the local character. Tracks
-- played from the local player's Animator replicate to other players.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShotStyles = require(ReplicatedStorage.Shared.Config.ShotStyles)

local ShotAnimation = {}

local tracks: { [string]: AnimationTrack } = {}
local animator: Animator? = nil

function ShotAnimation.Attach(character: Model)
	table.clear(tracks)
	animator = nil
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		animator = humanoid:FindFirstChildOfClass("Animator") or humanoid:WaitForChild("Animator", 10) :: Animator?
	end
end

local function trackFor(styleId: string): AnimationTrack?
	local style = ShotStyles.ById[styleId] or ShotStyles.ById[ShotStyles.DEFAULT_ID]
	if style.AnimationId == "" or animator == nil then
		return nil
	end
	local track = tracks[style.Id]
	if track == nil then
		local animation = Instance.new("Animation")
		animation.AnimationId = style.AnimationId
		local ok, loaded = pcall(function()
			return (animator :: Animator):LoadAnimation(animation)
		end)
		if not ok then
			warn(`[ShotAnimation] Could not load {style.AnimationId}: {loaded}`)
			return nil
		end
		track = loaded
		track.Priority = Enum.AnimationPriority.Action
		track.Looped = false
		tracks[style.Id] = track
	end
	return track
end

function ShotAnimation.Play(styleId: string)
	local track = trackFor(styleId)
	if track then
		track:Play(0.1)
	end
end

return ShotAnimation
