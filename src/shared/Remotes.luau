--!strict
-- Client-side access to remotes created by the server's Net service.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local function folder(): Instance
	return ReplicatedStorage:WaitForChild("Remotes")
end

function Remotes.Event(name: string): RemoteEvent
	return folder():WaitForChild(name) :: RemoteEvent
end

function Remotes.Function(name: string): RemoteFunction
	return folder():WaitForChild(name) :: RemoteFunction
end

return Remotes
