--!strict
-- Client entry point. The client only renders state and sends requests;
-- the server validates every request and decides the outcome.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local _remotes = ReplicatedStorage:WaitForChild("Remotes")
