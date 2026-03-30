local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Player = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Character = Player.Character
local Humanoid = Character:WaitForChild("Humanoid")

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
			Duration = 0.4
		},
		Bind = Enum.KeyCode.Q
	},
	Base = {
		WalkSpeed = 16,
		JumpHeight = 7.2,
		FOV = 70,
	}
}

local States = {
	Sprinting = false,
	Crouching = false,
	Dashing = false,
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

local FOVTween

local function SetFOV(FOV: number)
	if FOVTween then
		FOVTween:Cancel()
	end
	
	FOVTween = TweenService:Create(Camera, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {FieldOfView = FOV} )
	FOVTween:Play()
end

local function SetHighlight(Highlight: Highlight)
	Highlight.Parent = Character
	
	TweenService:Create(Highlight, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {FillTransparency = 1} ):Play()
	Debris:AddItem(Highlight, 0.25)
end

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
	
	for name in pairs(States) do
		States[name] = (name == StateName)
	end
end

function Sprint(IsSprinting: boolean)
	local SprintConfig = Config.Sprinting
	
	local function Start()
		if States.Dashing or States.Crouching then return end
		
		SetState("Sprinting")
		
		PlayAnimation(SprintConfig.Animation)
		SprintConfig.Sounds.Start:Play()
		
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

function Crouch(IsCrouching: boolean)
	local CrouchConfig = Config.Crouching
	
	local function Start()
		if States.Dashing then return end
		if States.Sprinting then Sprint(false) end
		
		SetState("Crouching")
		CrouchConfig.Sounds.Start:Play()
		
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
	
	local BodyVelocity = Instance.new("BodyVelocity")
	BodyVelocity.Velocity = HumanoidRootPart.CFrame.LookVector * DashConfig.Velocity.Force
	BodyVelocity.MaxForce = Vector3.new(1e6, 0, 1e6) 
	BodyVelocity.Parent = HumanoidRootPart

 	task.delay(DashConfig.Velocity.Duration, function()
		BodyVelocity:Destroy()
		SetState("Base")
   end)
end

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
