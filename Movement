local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer
local Character = Player.Character
local Humanoid = Character:WaitForChild("Humanoid")

local Config = {
	Sprint = {
		Walkspeed = 20,
		Animation = ReplicatedStorage.Animations.Sprint,
		Bind = Enum.KeyCode.LeftShift
	},
	Crouch = {
		Walkspeed = 6,
		Animations = {
			Walk = ReplicatedStorage.Animations.Crouch.Walk,
			Idle = ReplicatedStorage.Animations.Crouch.Idle,
			Bind = Enum.KeyCode.LeftControl
		}
	},
	Base = {
		Walkspeed = 16,
	}
}

local States = {
	Sprinting = false,
	Crouching = false,
}

local AnimationTracks = {}

local function PlayAnimation(Animation: Animation)
	local Track = AnimationTracks[Animation]
	
	if Track then
		if not Track.IsPlaying then
			Track:Play()
		end
		return Track
	end
	
	Track = Humanoid:LoadAnimation(Animation)
	AnimationTracks[Animation] = Track
	Track:Play()
	
	return Track
end

local function StopAnimation(Animation: Animation)
	if AnimationTracks[Animation] then
		AnimationTracks[Animation]:Stop()
	end
end

function Sprint(IsSprinting: boolean)
	local function Start()
		if States.Crouching then return end
		
		States.Sprinting = true
		Humanoid.WalkSpeed = Config.Sprint.Walkspeed
		
		PlayAnimation(Config.Sprint.Animation)
		
		task.spawn(function()
			while States.Sprinting do
				if Humanoid.MoveDirection.Magnitude < 0.1 then
					Sprint(false)
					break
				end
				task.wait(0.1)
			end
		end)
	end
	
	local function Stop()
		States.Sprinting = false
		Humanoid.WalkSpeed = Config.Base.Walkspeed
		
		StopAnimation(Config.Sprint.Animation)
	end
	
	(IsSprinting and Start or Stop)()
end

function Crouch(IsCrouching: boolean)
	local function Start()
		if States.Sprinting then
			Sprint(false)
		end
		
		States.Crouching = true
		Humanoid.WalkSpeed = Config.Crouch.Walkspeed
		
		task.spawn(function()
			while States.Crouching do
				if Humanoid.MoveDirection.Magnitude > 0 then
					PlayAnimation(Config.Crouch.Animations.Walk)
					StopAnimation(Config.Crouch.Animations.Idle)
				else
					StopAnimation(Config.Crouch.Animations.Walk)
					PlayAnimation(Config.Crouch.Animations.Idle)
				end
				task.wait(0.1)
			end
		end)
	end

	local function Stop()
		States.Crouching = false
		Humanoid.WalkSpeed = Config.Base.Walkspeed
		
		StopAnimation(Config.Crouch.Animations.Walk)
		StopAnimation(Config.Crouch.Animations.Idle)
	end

	(IsCrouching and Start or Stop)()
end

UserInputService.InputBegan:Connect(function(input, Processed)
	if Processed then return end
	
	if input.KeyCode == Config.Sprint.Bind then
		Sprint(true)
	end
	
	if input.KeyCode == Config.Crouch.Animations.Bind then
		Crouch(true)
	end
end)

UserInputService.InputEnded:Connect(function(input, Processed)
	if Processed then return end
	
	if input.KeyCode == Config.Sprint.Bind then
		Sprint(false)
	end
	
	if input.KeyCode == Config.Crouch.Animations.Bind then
		Crouch(false)
	end
end)
