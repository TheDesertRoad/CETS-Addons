
include("shared.lua")
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
if not CLIENT then
	return
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local BM_MODEL = "models/weapons/addon/BM_v_hands.mdl"
local BM_ANIMATION = "admire1"
local BM_FADE_START = 12.500
local BM_FADE_IN_TIME = 0.5
local BM_FADE_OUT_TIME = 1
local BM_HUD_RETURN_TIME = 14.300
local BM_GIVE_HEV_COMMAND = "cets_give_hev"

local BM_HEV = false
local BM_HEVModel = nil
local BM_HEV_START = 0
local BM_HEV_END = 0

local BM_FadeStarted = false
local BM_HUDReturned = false
local BM_GiveHEVExecuted = false

local BM_PlayedSounds = {}

local BM_HEVSoundSequenceActive = false
local BM_HEVSoundStart = 0

local BM_WasAlive = true

local BM_MODEL_POSITION_TIME = 6
local BM_MODEL_POSITION = Vector(-20, 0, 0)

local BM_SCREEN_EFFECT_TIME = 4
local BM_SCREEN_EFFECT_DURATION = 9.300

local BM_ModelPositionChanged = false
local BM_ScreenEffectStarted = false
local BM_ScreenEffectEnd = 0

local BM_ScreenBlurStarted = false
local BM_ScreenBlurEnd = 0
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local BM_SOUNDS = {
	{
		time = 0,
		sound = "player/bm/hands_adjust_suit.wav"
	},

	{
		time = 3.667,
		sound = "player/bm/hands_glasses.wav"
	},

	{
		time = 6.433,
		sound = "player/bm/hands_helmet1.wav"
	},

	{
		time = 8.467,
		sound = "player/bm/hands_helmet2.wav"
	},

	{
		time = 11.867,
		sound = "player/bm/hands_helmet3.wav"
	},

	{
		time = 13.300,
		sound = "player/bm/hands_helmeton.wav",
	},
}
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function BM_HEVEnabled()
	local cvar = GetConVar("cl_cets_custom_hev_wear")

	if not cvar then
		return true
	end

	return cvar:GetBool()
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function BM_IsSoundAllowed(BM_soundData)
	if not BM_soundData.cvar then
		return true
	end

	local cvar = GetConVar(BM_soundData.cvar)

	if not cvar then
		return false
	end

	return cvar:GetBool()
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function BM_RestoreViewModel()
	local BM_ply = LocalPlayer()

	if not IsValid(BM_ply) then
		return
	end

	local BM_vm = BM_ply:GetViewModel()

	if IsValid(BM_vm) then
		BM_vm:SetNoDraw(false)
	end
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function BM_StopHEV()
	BM_HEV = false

	BM_FadeStarted = false
	BM_HUDReturned = false
	BM_GiveHEVExecuted = false

	BM_HEV_START = 0
	BM_HEV_END = 0

	BM_PlayedSounds = {}

	BM_HEVSoundSequenceActive = false
	BM_HEVSoundStart = 0

	BM_ModelPositionChanged = false
	BM_ScreenEffectStarted = false
	BM_ScreenEffectEnd = 0

	BM_ScreenBlurStarted = false
	BM_ScreenBlurEnd = 0

	if IsValid(BM_HEVModel) then
		BM_HEVModel:Remove()
		BM_HEVModel = nil
	end

	BM_RestoreViewModel()
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function BM_StartHEVSoundSequence()
	BM_HEVSoundSequenceActive = true
	BM_HEVSoundStart = CurTime()

	BM_PlayedSounds = {}
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function BM_UpdateHEVSounds(BM_ply)
	if not BM_HEVSoundSequenceActive then
		return
	end

	if not BM_HEVEnabled() then
		BM_HEVSoundSequenceActive = false
		return
	end

	if not IsValid(BM_ply) then
		BM_HEVSoundSequenceActive = false
		return
	end

	if not BM_ply:Alive() then
		BM_HEVSoundSequenceActive = false
		return
	end

	local BM_elapsed = CurTime() - BM_HEVSoundStart

	for BM_id, BM_soundData in ipairs(BM_SOUNDS) do
		if not BM_PlayedSounds[BM_id] and BM_elapsed >= BM_soundData.time then
			BM_PlayedSounds[BM_id] = true

			if BM_IsSoundAllowed(BM_soundData) then
				BM_ply:EmitSound(BM_soundData.sound)
			end
		end
	end

	if #BM_SOUNDS > 0 and BM_PlayedSounds[#BM_SOUNDS] then
		BM_HEVSoundSequenceActive = false
	end
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function BM_GiveHEV()
	if BM_GiveHEVExecuted then
		return
	end

	BM_GiveHEVExecuted = true

	RunConsoleCommand(BM_GIVE_HEV_COMMAND)
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function BM_StartHEV()
	local BM_ply = LocalPlayer()

	if not IsValid(BM_ply) then
		return
	end

	if not BM_HEVEnabled() then
		return
	end

	if not BM_ply:Alive() then
		return
	end

	if BM_HEV then
		return
	end

	BM_HEV = true

	BM_FadeStarted = false
	BM_HUDReturned = false
	BM_GiveHEVExecuted = false

	BM_ModelPositionChanged = false
	BM_ScreenEffectStarted = false
	BM_ScreenEffectEnd = 0

	BM_ScreenBlurStarted = false
	BM_ScreenBlurEnd = 0

	BM_StartHEVSoundSequence()

	local BM_vm = BM_ply:GetViewModel()

	if IsValid(BM_vm) then
		BM_vm:SetNoDraw(true)
	end

	if IsValid(BM_HEVModel) then
		BM_HEVModel:Remove()
		BM_HEVModel = nil
	end

	BM_HEVModel = ClientsideModel(BM_MODEL, RENDERGROUP_VIEWMODEL)

	if not IsValid(BM_HEVModel) then
		BM_StopHEV()
		return
	end

	BM_HEVModel:SetNoDraw(true)

	local BM_sequence = BM_HEVModel:LookupSequence(BM_ANIMATION)

	if BM_sequence < 0 then
		BM_StopHEV()
		return
	end

	BM_HEVModel:ResetSequence(BM_sequence)
	BM_HEVModel:SetCycle(0)
	BM_HEVModel:SetPlaybackRate(1)

	local BM_duration = BM_HEVModel:SequenceDuration(BM_sequence)

	if BM_duration <= 0 then
		BM_StopHEV()
		return
	end

	BM_HEV_START = CurTime()
	BM_HEV_END = BM_HEV_START + BM_duration
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
net.Receive("BM_CETS_AnimatedSuit_Start", function()
	BM_StartHEV()
end)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("CreateMove", "BMCETS_AnimatedSuit_FreezeMovement", function(BM_cmd)
	if not BM_HEV then
		return
	end

	local BM_cvar = GetConVar("cl_cets_custom_hev_freeze")

	if not BM_cvar or not BM_cvar:GetBool() then
		return
	end

	if IsValid(BM_HEVModel) and CurTime() < BM_HEV_END then
		BM_cmd:SetForwardMove(0)
		BM_cmd:SetSideMove(0)
		BM_cmd:SetUpMove(0)
		BM_cmd:ClearButtons()
	end
end)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function BM_UpdateTimedEffects(BM_elapsed)
	if not BM_ModelPositionChanged and BM_elapsed >= BM_MODEL_POSITION_TIME then
		BM_ModelPositionChanged = true
	end

	if not BM_ScreenEffectStarted and BM_elapsed >= BM_SCREEN_EFFECT_TIME then
		BM_ScreenEffectStarted = true
		BM_ScreenEffectEnd = CurTime() + BM_SCREEN_EFFECT_DURATION
	end
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("Think", "BMCETS_AnimatedSuit_Think", function()
	local BM_ply = LocalPlayer()

	if not IsValid(BM_ply) then
		return
	end

	if not BM_HEVEnabled() then
		if BM_HEV or BM_HEVSoundSequenceActive then
			BM_StopHEV()
		end

		BM_WasAlive = BM_ply:Alive()
		return
	end

	local BM_alive = BM_ply:Alive()

	if BM_WasAlive and not BM_alive then
		BM_StopHEV()
		BM_WasAlive = false
		return
	end

	if not BM_alive then
		BM_StopHEV()
		BM_WasAlive = false
		return
	end

	BM_WasAlive = true

	BM_UpdateHEVSounds(BM_ply)

	if BM_HEV and IsValid(BM_HEVModel) then

		if not BM_ply:Alive() then
			BM_StopHEV()
			return
		end

		BM_HEVModel:FrameAdvance(FrameTime())

		local BM_elapsed = CurTime() - BM_HEV_START

		BM_UpdateTimedEffects(BM_elapsed)

		if BM_elapsed >= BM_FADE_START and not BM_FadeStarted then
			BM_FadeStarted = true

			BM_ply:ScreenFade(SCREENFADE.IN, Color(0, 0, 0, 255), BM_FADE_IN_TIME, BM_FADE_OUT_TIME)
		end

		if BM_elapsed >= BM_HUD_RETURN_TIME and not BM_HUDReturned then
			BM_HUDReturned = true

			if BMCETS_AuxPower then
				BMCETS_AuxPower.HUDActive = true
			end
		end

		if CurTime() >= BM_HEV_END then

			BM_GiveHEV()

			BM_HEV = false

			if IsValid(BM_HEVModel) then
				BM_HEVModel:Remove()
				BM_HEVModel = nil
			end

			BM_RestoreViewModel()
		end
	end
end)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("RenderScreenspaceEffects", "BMCETS_AnimatedSuit_ScreenEffect", function()
	if not BM_HEV then
		return
	end

	local BM_remaining = BM_ScreenEffectEnd - CurTime()

	if BM_remaining <= 0 then
		return
	end

	local BM_elapsed = BM_SCREEN_EFFECT_DURATION - BM_remaining
	local BM_strength = math.Clamp(BM_elapsed / BM_SCREEN_EFFECT_DURATION, 0, 1)

	DrawBokehDOF(128, 0.65, 12, 24 * BM_strength)
end)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("HUDShouldDraw", "BMCETS_AnimatedSuit_HideHUD", function(BM_name)
	if not BM_HEV then
		return
	end

	if BM_HUDReturned then
		return
	end

	return false
end)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("PostDrawOpaqueRenderables", "BMCETS_AnimatedSuit_DrawModel", function()
	if not BM_HEV then
		return
	end

	if not IsValid(BM_HEVModel) then
		return
	end

	local BM_ply = LocalPlayer()

	if not IsValid(BM_ply) then
		return
	end

	if not BM_ply:Alive() then
		return
	end

	local BM_pos = BM_ply:EyePos()
	local BM_ang = BM_ply:EyeAngles()

	if BM_ModelPositionChanged then
		BM_pos = BM_pos + BM_ang:Forward() * BM_MODEL_POSITION.x
		BM_pos = BM_pos + BM_ang:Right() * BM_MODEL_POSITION.y
		BM_pos = BM_pos + BM_ang:Up() * BM_MODEL_POSITION.z
	else
		BM_pos = BM_pos + BM_ang:Forward() * -8
		BM_pos = BM_pos + BM_ang:Up() * -5
	end

	BM_HEVModel:SetPos(BM_pos)
	BM_HEVModel:SetAngles(BM_ang)

	BM_HEVModel:SetupBones()
	BM_HEVModel:DrawModel()
end)
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
cvars.AddChangeCallback("cl_cets_custom_hev_wear", function(BM_name, BM_oldValue, BM_newValue)
	if tonumber(BM_newValue) == 0 then
		BM_StopHEV()
	end
end, "BMCETS_AnimatedSuit_MasterSwitch")
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("ShutDown", "BMCETS_AnimatedSuit_Shutdown", function()
	BM_HEV = false
	BM_HEVSoundSequenceActive = false

	BM_PlayedSounds = {}

	if IsValid(BM_HEVModel) then
		BM_HEVModel:Remove()
		BM_HEVModel = nil
	end

	BM_RestoreViewModel()
end)
