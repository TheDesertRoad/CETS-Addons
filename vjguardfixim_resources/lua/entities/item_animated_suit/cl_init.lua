include("shared.lua")
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
if not CLIENT then
	return
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local MODEL = "models/weapons/addon/v_hands_anim.mdl"
local ANIMATION = "admire"
local FADE_START = 11
local FADE_IN_TIME = 0.5
local FADE_OUT_TIME = 0.2
local HUD_RETURN_TIME = 11.3
local GIVE_HEV_COMMAND = "cets_give_hev"
local HEV = false
local HEVModel = nil
local HEV_START = 0
local HEV_END = 0
local FadeStarted = false
local HUDReturned = false
local GiveHEVExecuted = false
local PlayedSounds = {}
local HEVSoundSequenceActive = false
local HEVSoundStart = 0
local WasAlive = true
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local SOUNDS = {
	{
		time = 1.0,
		sound = "player/cets_hev_hand_admire.wav"
	},

	{
		time = 3.6,
		sound = "player/cets_hev_helmet_handling.wav"
	},

	{
		time = 11.2,
		sound = "hl1/fvox/fuzz.wav"
	},

	{
		time = 11.3,
		sound = "hl1/fvox/fuzz.wav"
	},

	{
		time = 11.4,
		sound = "items/suitchargeok1.wav"
	},

	{
		time = 11.45,
		sound = "hl1/fvox/hev_logon_hl2.wav",
		cvar = "cl_cets_custom_hev_voice"
	},

	{
		time = 22,
		sound = "hl1/fvox/powerarmor_on.wav",
		cvar = "cl_cets_custom_hev_voice"
	},

	{
		time = 26,
		sound = "hl1/fvox/atmospherics_on.wav",
		cvar = "cl_cets_custom_hev_voice"
	},

	{
		time = 30.5,
		sound = "hl1/fvox/vitalsigns_on.wav",
		cvar = "cl_cets_custom_hev_voice"
	},

	{
		time = 33.5,
		sound = "hl1/fvox/weaponselect_on.wav",
		cvar = "cl_cets_custom_hev_voice"
	},

	{
		time = 37.5,
		sound = "hl1/fvox/munitionview_on.wav",
		cvar = "cl_cets_custom_hev_voice"
	},

	{
		time = 41,
		sound = "hl1/fvox/communications_on.wav",
		cvar = "cl_cets_custom_hev_voice"
	},

	{
		time = 44.5,
		sound = "hl1/fvox/safe_day.wav",
		cvar = "cl_cets_custom_hev_voice"
	}
}
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function HEVEnabled()
	local cvar = GetConVar("cl_cets_custom_hev_wear")

	if not cvar then
		return true
	end

	return cvar:GetBool()
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function IsSoundAllowed(soundData)
	if not soundData.cvar then
		return true
	end

	local cvar = GetConVar(soundData.cvar)

	if not cvar then
		return false
	end

	return cvar:GetBool()
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function RestoreViewModel()
	local ply = LocalPlayer()

	if not IsValid(ply) then
		return
	end

	local vm = ply:GetViewModel()

	if IsValid(vm) then
		vm:SetNoDraw(false)
	end
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function StopHEV()
	HEV = false

	FadeStarted = false
	HUDReturned = false
	GiveHEVExecuted = false

	HEV_START = 0
	HEV_END = 0

	PlayedSounds = {}

	HEVSoundSequenceActive = false
	HEVSoundStart = 0

	if IsValid(HEVModel) then
		HEVModel:Remove()
		HEVModel = nil
	end

	RestoreViewModel()
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function StartHEVSoundSequence()
	HEVSoundSequenceActive = true
	HEVSoundStart = CurTime()

	PlayedSounds = {}
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function UpdateHEVSounds(ply)
	if not HEVSoundSequenceActive then
		return
	end

	if not HEVEnabled() then
		HEVSoundSequenceActive = false
		return
	end

	if not IsValid(ply) then
		HEVSoundSequenceActive = false
		return
	end

	if not ply:Alive() then
		HEVSoundSequenceActive = false
		return
	end

	local elapsed = CurTime() - HEVSoundStart

	for id, soundData in ipairs(SOUNDS) do
		if not PlayedSounds[id] and elapsed >= soundData.time then
			PlayedSounds[id] = true

			if IsSoundAllowed(soundData) then
				ply:EmitSound(soundData.sound)
			end
		end
	end

	if #SOUNDS > 0 and PlayedSounds[#SOUNDS] then
		HEVSoundSequenceActive = false
	end
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function GiveHEV()
	if GiveHEVExecuted then
		return
	end

	GiveHEVExecuted = true

	RunConsoleCommand(GIVE_HEV_COMMAND)
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function StartHEV()
	local ply = LocalPlayer()

	if not IsValid(ply) then
		return
	end

	if not HEVEnabled() then
		return
	end

	if not ply:Alive() then
		return
	end

	if HEV then
		return
	end

	HEV = true

	FadeStarted = false
	HUDReturned = false
	GiveHEVExecuted = false

	StartHEVSoundSequence()

	local vm = ply:GetViewModel()

	if IsValid(vm) then
		vm:SetNoDraw(true)
	end

	if IsValid(HEVModel) then
		HEVModel:Remove()
		HEVModel = nil
	end

	HEVModel = ClientsideModel(MODEL, RENDERGROUP_VIEWMODEL)

	if not IsValid(HEVModel) then
		StopHEV()
		return
	end

	HEVModel:SetNoDraw(true)

	local sequence = HEVModel:LookupSequence(ANIMATION)

	if sequence < 0 then
		StopHEV()
		return
	end

	HEVModel:ResetSequence(sequence)
	HEVModel:SetCycle(0)
	HEVModel:SetPlaybackRate(1)

	local duration = HEVModel:SequenceDuration(sequence)

	if duration <= 0 then
		StopHEV()
		return
	end

	HEV_START = CurTime()
	HEV_END = HEV_START + duration
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
net.Receive("CETS_AnimatedSuit_Start", function()
	StartHEV()
end)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("CreateMove", "CETS_AnimatedSuit_FreezeMovement", function(cmd)
	if not HEV then
		return
	end

	local cvar = GetConVar("cl_cets_custom_hev_freeze")

	if not cvar or not cvar:GetBool() then
		return
	end

	if IsValid(HEVModel) and CurTime() < HEV_END then
		cmd:SetForwardMove(0)
		cmd:SetSideMove(0)
		cmd:SetUpMove(0)
		cmd:ClearButtons()
	end
end)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("Think", "CETS_AnimatedSuit_Think", function()
	local ply = LocalPlayer()

	if not IsValid(ply) then
		return
	end

	if not HEVEnabled() then
		if HEV or HEVSoundSequenceActive then
			StopHEV()
		end

		WasAlive = ply:Alive()
		return
	end

	local alive = ply:Alive()

	if WasAlive and not alive then
		StopHEV()
		WasAlive = false
		return
	end

	if not alive then
		StopHEV()
		WasAlive = false
		return
	end

	WasAlive = true

	UpdateHEVSounds(ply)

	if HEV and IsValid(HEVModel) then
		if not ply:Alive() then
			StopHEV()
			return
		end

		HEVModel:FrameAdvance(FrameTime())

		local elapsed = CurTime() - HEV_START

		if elapsed >= FADE_START and not FadeStarted then
			FadeStarted = true

			ply:ScreenFade(SCREENFADE.IN, Color(0, 0, 0, 255), FADE_IN_TIME, FADE_OUT_TIME)
		end

		if elapsed >= HUD_RETURN_TIME and not HUDReturned then
			HUDReturned = true

			if CETS_AuxPower then
				CETS_AuxPower.HUDActive = true
			end
		end

		if CurTime() >= HEV_END then

			-- Execute cets_give_hev exactly once.
			GiveHEV()

			HEV = false

			if IsValid(HEVModel) then
				HEVModel:Remove()
				HEVModel = nil
			end

			RestoreViewModel()
		end
	end
end)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("HUDShouldDraw", "CETS_AnimatedSuit_HideHUD", function(name)
	if not HEV then
		return
	end

	if HUDReturned then
		return
	end

	return false
end)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("PostDrawOpaqueRenderables", "CETS_AnimatedSuit_DrawModel", function()
	if not HEV then
		return
	end

	if not IsValid(HEVModel) then
		return
	end

	local ply = LocalPlayer()

	if not IsValid(ply) then
		return
	end

	if not ply:Alive() then
		return
	end

	local pos = ply:EyePos()
	local ang = ply:EyeAngles()

	pos = pos + ang:Forward() * -14
	pos = pos + ang:Up() * 2

	HEVModel:SetPos(pos)
	HEVModel:SetAngles(ang)

	HEVModel:SetupBones()
	HEVModel:DrawModel()
end)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
cvars.AddChangeCallback("cl_cets_custom_hev_wear", function(name, oldValue, newValue)
	if tonumber(newValue) == 0 then
		StopHEV()
	end
end, "CETS_AnimatedSuit_MasterSwitch")
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("ShutDown", "CETS_AnimatedSuit_Shutdown", function()
	HEV = false
	HEVSoundSequenceActive = false

	PlayedSounds = {}

	if IsValid(HEVModel) then
		HEVModel:Remove()
		HEVModel = nil
	end

	RestoreViewModel()
end)