-- Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

-- Player and character references
local Player = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Character = Player.Character
local Humanoid = Character:WaitForChild("Humanoid")
local Animator = Humanoid:WaitForChild("Animator")

-- Configs for the movement states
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

-- Tracks movement states
local States = {
	Sprinting = false,
	Crouching = false,
	Dashing = false,
}

-- Cache for animations
local AnimationTracks = {}

-- Function that plays the animation given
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

-- Function to stop an animation
local function StopAnimation(Animation: Animation)
	if AnimationTracks[Animation] then
		AnimationTracks[Animation]:Stop()
	end
end

-- Tween for smooth FOV transitions
local FOVTween 
local function SetFOV(FOV: number)
	if FOVTween then 
		FOVTween:Cancel()
	end
	
	FOVTween = TweenService:Create(Camera, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {FieldOfView = FOV} )
	FOVTween:Play()
end

-- Highlight visuals
local function SetHighlight(Highlight: Highlight)
	Highlight.Parent = Character
	
	TweenService:Create(Highlight, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {FillTransparency = 1} ):Play()
	Debris:AddItem(Highlight, 0.25)
end

-- Ensures only one exclusive state can be active at a given time
local ExclusiveStates = { "Sprinting", "Crouching", "Dashing" }
local function SetExclusiveStates(StateName)
	for i = 1, #ExclusiveStates do
		local name = ExclusiveStates[i]
		States[name] = (name == StateName)
	end
end

-- Updates humanoid properties, states and visual effects
local function SetState(StateName: string)
	local StateConfig = Config[StateName] 
	if not StateConfig then return end 
	
	Humanoid.WalkSpeed = StateConfig.WalkSpeed 
	Humanoid.JumpHeight = StateConfig.JumpHeight 
	
	SetFOV(StateConfig.FOV) 
	
	local Highlight = StateConfig.Highlight 
	if Highlight then 
		SetHighlight(Highlight:Clone()) 
	end
	
	SetExclusiveStates(StateName)
end

-- Sprinting function
function Sprint(IsSprinting: boolean)
	local SprintConfig = Config.Sprinting 
	
	local function Start()
		if States.Dashing or States.Crouching then return end
		
		SetState("Sprinting") 
		PlayAnimation(SprintConfig.Animation)
		SprintConfig.Sounds.Start:Play()
		
		-- Stops if the player stops moving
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
		if States.Sprinting then 
			SetState("Base")
			SprintConfig.Sounds.Stop:Play()
		end
		
		StopAnimation(SprintConfig.Animation)
	end
	
	(IsSprinting and Start or Stop)()
end

-- Crouching function
function Crouch(IsCrouching: boolean)
	local CrouchConfig = Config.Crouching
	
	local function Start()
		if States.Dashing then return end
		if States.Sprinting then Sprint(false) end
		
		SetState("Crouching")
		CrouchConfig.Sounds.Start:Play()
		
		-- Switches between idle / walk crouching anims
		task.spawn(function()
			while States.Crouching do
				if Humanoid.MoveDirection.Magnitude > 0 then
					PlayAnimation(CrouchConfig.Animations.Walk)
					StopAnimation(CrouchConfig.Animations.Idle)
				else
					StopAnimation(CrouchConfig.Animations.Walk)
					PlayAnimation(CrouchConfig.Animations.Idle)
				end
				task.wait(0.1)
			end
		end)
	end

	local function Stop()
		if States.Crouching then
			SetState("Base")
			CrouchConfig.Sounds.Stop:Play()
		end
		
		StopAnimation(CrouchConfig.Animations.Walk)
		StopAnimation(CrouchConfig.Animations.Idle)
	end

	(IsCrouching and Start or Stop)()
end

-- Dashing function
function Dash()
	local DashConfig = Config.Dashing 
	
	if States.Dashing then return end
	
	if States.Sprinting then Sprint(false) end 
	if States.Crouching then Crouch(false) end 
	
	SetState("Dashing") 
	DashConfig.Sound:Play()
	PlayAnimation(DashConfig.Animation)
	
	local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
	if not HumanoidRootPart then return end 
	
	-- Physics for forward movement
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
	
	-- Resets the state to Base after the velocity duration
 	task.delay(DashConfig.Velocity.Duration, function() 
		LinearVelocity:Destroy()
		Attachment:Destroy()
		SetState("Base")
   end)
end

-- Input handling
UserInputService.InputBegan:Connect(function(input, Processed)
	if Processed then return end
	
	if input.KeyCode == Config.Sprinting.Bind then
		Sprint(true)
	end
	
	if input.KeyCode == Config.Crouching.Bind then
		Crouch(true)
	end
	
	if input.KeyCode == Config.Dashing.Bind then
		Dash()
	end
end)

UserInputService.InputEnded:Connect(function(input, Processed)
	if Processed then return end
	
	if input.KeyCode == Config.Sprinting.Bind then
		Sprint(false)
	end
	
	if input.KeyCode == Config.Crouching.Bind then
		Crouch(false)
	end
end)
