-- Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")


local Player = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local Character = Player.Character
local Humanoid = Character:WaitForChild("Humanoid")
local Animator = Humanoid:WaitForChild("Animator")

-- Config that stores all movement settings
local Config = {
	Sprinting = {
		WalkSpeed = 20,
		JumpHeight = 5,
		FOV = 80,
		Animation = ReplicatedStorage.Animations.Sprint,
		Highlight = ReplicatedStorage.Highlights.Sprint,
		Sounds = {
			Start = SoundService.Sounds.Sprint.Start,
			Stop = SoundService.Sounds.Sprint.Stop,
		},
		Bind = Enum.KeyCode.LeftShift
	},
	Crouching = {
		WalkSpeed = 6,
		JumpHeight = 0,
		FOV = 65,
		Animations = {
			Walk = ReplicatedStorage.Animations.Crouch.Walk,
			Idle = ReplicatedStorage.Animations.Crouch.Idle,
		},
		Highlight = ReplicatedStorage.Highlights.Crouch,
		Sounds = {
			Start = SoundService.Sounds.Crouch.Start,
			Stop = SoundService.Sounds.Crouch.Stop,
		},
		Bind = Enum.KeyCode.LeftControl
	},
	Dashing = {
		WalkSpeed = 8,
		JumpHeight = 0,
		FOV = 75,
		Animation = ReplicatedStorage.Animations.Dash,
		Highlight = ReplicatedStorage.Highlights.Dash,
		Sound = SoundService.Sounds.Dash,
		Velocity = {
			Force = 50,
			Duration = 0.6
		},
		Bind = Enum.KeyCode.Q
	},
	Base = {
		WalkSpeed = 16,
		JumpHeight = 7.2,
		FOV = 70,
	}
}

-- States table that keeps track of the current states of the Player
local States = {
	Sprinting = false,
	Crouching = false,
	Dashing = false,
}

-- Animation cache that prevents animations from being played over
local AnimationTracks = {}

local function PlayAnimation(Animation: Animation)
	local Track = AnimationTracks[Animation]
	
	if Track then
		if not Track.IsPlaying then
			Track:Play()
		end
		return Track
	end
	
	Track = Animator:LoadAnimation(Animation)
	AnimationTracks[Animation] = Track
	Track:Play()
	
	return Track
end

local function StopAnimation(Animation: Animation)
	if AnimationTracks[Animation] then
		AnimationTracks[Animation]:Stop()
	end
end

-- Camera FOV transitions
local FOVTween -- Localizes current FOV Tween

local function SetFOV(FOV: number)
	if FOVTween then -- Stops ongoing FOV Tweens
		FOVTween:Cancel()
	end
	
	FOVTween = TweenService:Create(Camera, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {FieldOfView = FOV} ) -- Creates the FOV Tween
	FOVTween:Play()
end

-- Highlight effects
local function SetHighlight(Highlight: Highlight)
	Highlight.Parent = Character
	
	TweenService:Create(Highlight, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {FillTransparency = 1} ):Play()
	Debris:AddItem(Highlight, 0.25)
end

local ExclusiveStates = { "Sprinting", "Crouching", "Dashing" } -- Lists states that are meant to be exclusive

local function SetExclusiveStates(StateName)
	for i = 1, #ExclusiveStates do
		local name = ExclusiveStates[i]
		States[name] = (name == StateName)
	end
end

-- State manager
local function SetState(StateName: string)
	local StateConfig = Config[StateName] -- Localizes the state config
	if not StateConfig then return end -- Checks if the state config exists
	
	Humanoid.WalkSpeed = StateConfig.WalkSpeed -- Sets the Walkspeed
	Humanoid.JumpHeight = StateConfig.JumpHeight -- Sets the JumpHeight
	
	SetFOV(StateConfig.FOV) -- Uses the SetFOV function to give the player the FOV of that specific state
	
	local Highlight = StateConfig.Highlight 
	if Highlight then -- Checks if the Highlight exists for that specific state
		SetHighlight(Highlight:Clone()) -- Uses the SetHighlight function to give the player the highlight 
	end
	
	SetExclusiveStates(StateName)
end

-- Sprinting System
function Sprint(IsSprinting: boolean)
	local SprintConfig = Config.Sprinting -- Localizes the state config
	
	local function Start()
		if States.Dashing or States.Crouching then return end -- Makes sure the player cant sprint while Dashing or Sprinting
		
		SetState("Sprinting") -- Gives the player the Sprinting State
		PlayAnimation(SprintConfig.Animation)
		SprintConfig.Sounds.Start:Play()
		
		task.spawn(function()
			while States.Sprinting do
				if Humanoid.MoveDirection.Magnitude < 0.1 then -- Stops the sprint when the player is idle
					Sprint(false)
					break
				end
				task.wait(0.1)
			end
		end)
	end
	
	local function Stop()
		if States.Sprinting then -- Does the following only if the Sprinting state is active
			SetState("Base")
			SprintConfig.Sounds.Stop:Play()
		end
		
		StopAnimation(SprintConfig.Animation)
	end
	
	(IsSprinting and Start or Stop)()
end

-- Crouching System
function Crouch(IsCrouching: boolean)
	local CrouchConfig = Config.Crouching -- Localizes the crouch config
	
	local function Start()
		if States.Dashing then return end -- Prevents the player from Crouching while Dashing
		if States.Sprinting then Sprint(false) end -- Stops the player from sprinting if they are about to crouch
		
		SetState("Crouching") -- Gives the player the Crouching State
		CrouchConfig.Sounds.Start:Play() -- Plays the Crouch Start sound
		
		task.spawn(function()
			while States.Crouching do
				if Humanoid.MoveDirection.Magnitude > 0 then -- Plays the walking animation if the player is moving
					PlayAnimation(CrouchConfig.Animations.Walk) -- Plays the Walk anim
					StopAnimation(CrouchConfig.Animations.Idle) -- Stops the Idle anim
				else
					StopAnimation(CrouchConfig.Animations.Walk) -- Stpps the Walk anim
					PlayAnimation(CrouchConfig.Animations.Idle) -- Plays the Idle anim
				end
				task.wait(0.1)
			end
		end)
	end

	local function Stop()
		if States.Crouching then -- Does the following only if the crouching state is active 
			SetState("Base")
			CrouchConfig.Sounds.Stop:Play()
		end
		
		StopAnimation(CrouchConfig.Animations.Walk)
		StopAnimation(CrouchConfig.Animations.Idle)
	end

	(IsCrouching and Start or Stop)()
end

-- Dashing
function Dash()
	local DashConfig = Config.Dashing -- Localizes the dash config
	
	if States.Dashing then return end -- Prevents the player to dash while already dashing
	
	if States.Sprinting then Sprint(false) end -- Stops sprinting
	if States.Crouching then Crouch(false) end -- Stops crouching
	
	SetState("Dashing") -- Gives the player the dashing state
	DashConfig.Sound:Play()
	PlayAnimation(DashConfig.Animation)
	
	local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
	if not HumanoidRootPart then return end -- Prevents the player 
	
	local Attachment = Instance.new("Attachment")
	Attachment.Name = "DashAttachment"
	Attachment.Parent = HumanoidRootPart
	
	local LinearVelocity = Instance.new("LinearVelocity")
	LinearVelocity.Attachment0 = Attachment
	LinearVelocity.MaxForce = math.huge
	LinearVelocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	LinearVelocity.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
	LinearVelocity.VectorVelocity = Vector3.new(0, 0, -DashConfig.Velocity.Force)
	LinearVelocity.Parent = HumanoidRootPart
	
 	task.delay(DashConfig.Velocity.Duration, function() -- Stops the LinearVelocity after the duration
		LinearVelocity:Destroy()
		Attachment:Destroy()
		SetState("Base")
   end)
end

-- Input Handling (Maps the key presses to the movement)
UserInputService.InputBegan:Connect(function(input, Processed)
	if Processed then return end
	
	if input.KeyCode == Config.Sprinting.Bind then -- Binds sprint
		Sprint(true)
	end
	
	if input.KeyCode == Config.Crouching.Bind then -- Binds crouching
		Crouch(true)
	end
	
	if input.KeyCode == Config.Dashing.Bind then -- Binds dashing
		Dash()
	end
end)

UserInputService.InputEnded:Connect(function(input, Processed)
	if Processed then return end
	
	if input.KeyCode == Config.Sprinting.Bind then -- Binds sprint
		Sprint(false)
	end
	
	if input.KeyCode == Config.Crouching.Bind then -- Binds crouching
		Crouch(false)
	end
end)
