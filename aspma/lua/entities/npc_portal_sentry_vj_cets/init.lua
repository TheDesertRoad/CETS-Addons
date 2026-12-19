AddCSLuaFile("shared.lua")
include("shared.lua")
/*-----------------------------------------------
	*** Copyright (c) 2012-2025 by DrVrej, All rights reserved. ***
	No parts of this code or any of its contents may be reproduced, copied, modified or adapted,
	without the prior written consent of the author, unless otherwise indicated for stand-alone materials.
-----------------------------------------------*/
ENT.Model = "models/props/turret_01.mdl"
ENT.StartHealth = GetConVar("sk_cets_engi_sentry_health"):GetInt()
ENT.HullType = HULL_HUMAN
ENT.SightDistance = 1200
ENT.SightAngle = 60
ENT.VJ_NPC_Class = {"CLASS_COMBINE"}
ENT.EntitiesToNoCollide = {"npc_engi_vj_cets"}
ENT.MovementType = VJ_MOVETYPE_PHYSICS
ENT.CanTurnWhileStationary = false
ENT.HasDeathCorpse = false
local VJBaseClass = baseclass.Get("npc_vj_creature_base")

---------------------------------------------------------------------------------------------------------------------------------------------
ENT.ControllerParams = {
    FirstP_Bone = "barrel",
    FirstP_Offset = Vector(0, 6, 6),
	FirstP_ShrinkBone = false,
}
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.AllowIgnition = true -- Can it be set on fire?
ENT.Immune_Bullet = true  -- Immune to bullet damages
ENT.Immune_Melee = true  -- Immune to melee damages (Ex: Slashes, stabs, punches, claws, crowbar, blunt attacks)
ENT.Immune_Explosive = false  -- Immune to explosive damages (Ex: Grenades, rockets, bombs, missiles)
ENT.Immune_Dissolve = true  -- Immune to dissolving damage (Ex: Combine ball)
ENT.Immune_Toxic = true  -- Immune to toxic effect damages (Ex: Acid, poison, radiation, gas)
ENT.Immune_Fire = true  -- Immune to fire / flame damages
ENT.Immune_Electricity = false -- Immune to electrical damages (Ex: Shocks, lasers, gravity gun)
ENT.Immune_Sonic = true 
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.HasMeleeAttack = false

ENT.CanChatMessage = false

ENT.HasRangeAttack = true
ENT.AnimTbl_RangeAttack = false
ENT.RangeAttackMaxDistance = 1200
ENT.RangeAttackAngleRadius = 60
ENT.RangeAttackMinDistance = 1
ENT.TimeUntilRangeAttackProjectileRelease = 0.02
ENT.NextRangeAttackTime = 0
ENT.NextAnyAttackTime_Range = 0.04

ENT.CanReceiveOrders = false
ENT.VJ_ID_Healable = false
ENT.EnemyTimeout = 5

ENT.SoundTbl_Impact = {"ambient/energy/spark1.wav", "ambient/energy/spark2.wav", "ambient/energy/spark3.wav", "ambient/energy/spark4.wav"}
ENT.SoundTbl_Death = "npc/turret_floor/die.wav"

local sdFiring = {"npc/turret_floor/shoot1.wav", "npc/turret_floor/shoot2.wav", "npc/turret_floor/shoot3.wav"} 

local TURRET_STATUS_UNKNOWN = -1 -- Usually for transitioning from deploying to another status
local TURRET_STATUS_IDLE = 0 -- Was last detected as idle
local TURRET_STATUS_DEPLOYING = 1 -- Was last detected attempting to deploy the gun
local TURRET_STATUS_SEEKING = 2 -- Was last detected seeking / scanning a target
local TURRET_STATUS_TARGETING = 3 -- Was last detected targeting an active enemy
local SELF_DESTRUCT_DURATION = 4
local SELF_DESTRUCT_BEEP_MIN_DELAY = 0.1
local SELF_DESTRUCT_BEEP_MAX_DELAY = 0.75
local SELF_DESTRUCT_BEEP_MIN_PITCH = 100
local SELF_DESTRUCT_BEEP_MAX_PITCH = 225

ENT.Turret_HasLOS = false -- Has line of sight
ENT.Turret_Status = TURRET_STATUS_UNKNOWN
ENT.Turret_StandDown = true
ENT.Turret_CurrentParameter = 0
ENT.Turret_ScanDirSide = 0
ENT.Turret_ScanDirUp = 0
ENT.Turret_NextScanBeepT = 0
ENT.Turret_ControllerStatus = 0 -- Current status of the controller | 0 = Idle | 1 = Alerted
ENT.Turret_IdleAnim = ACT_IDLE -- Will be replaced on initialize
ENT.Turret_IdleAngryAnim = ACT_IDLE -- Will be replaced on initialize

ENT.Turret_Down = 1
ENT.IsGoingDown = 0
ENT.Turret_Picked = 0
ENT.Turret_DownLookYaw = 0
ENT.Turret_DownLookPitch = 0
ENT.Turret_DownLookNextT = 0
ENT.Turret_DownLookSpeed = 8

ENT.Turret_SelfDestructing = false
ENT.Turret_SelfDestructStartT = 0
ENT.Turret_SelfDestructNextBeepT = 0
ENT.Turret_SelfDestructLastThinkT = 0
ENT.Turret_SelfDestructGoalYaw = 0
ENT.Turret_SelfDestructGoalPitch = 0

local PortalVO_Search = {
	"npc/turret_floor/turret_search_1.wav",
	"npc/turret_floor/turret_search_2.wav",
	"npc/turret_floor/turret_search_3.wav",
	"npc/turret_floor/turret_search_4.wav",
}

local PortalVO_AutoSearch = {
	"npc/turret_floor/turret_autosearch_1.wav",
	"npc/turret_floor/turret_autosearch_2.wav",
	"npc/turret_floor/turret_autosearch_3.wav",
	"npc/turret_floor/turret_autosearch_4.wav",
	"npc/turret_floor/turret_autosearch_5.wav",
	"npc/turret_floor/turret_autosearch_6.wav",
}

local PortalVO_Active = {
	"npc/turret_floor/turret_active_1.wav",
	"npc/turret_floor/turret_active_2.wav",
	"npc/turret_floor/turret_active_3.wav",
	"npc/turret_floor/turret_active_4.wav",
	"npc/turret_floor/turret_active_5.wav",
	"npc/turret_floor/turret_active_6.wav",
	"npc/turret_floor/turret_active_7.wav",
	"npc/turret_floor/turret_active_8.wav",
}

local PortalVO_Collide = {
	"npc/turret_floor/turret_collide_1.wav",
	"npc/turret_floor/turret_collide_2.wav",
	"npc/turret_floor/turret_collide_3.wav",
	"npc/turret_floor/turret_collide_4.wav",
	"npc/turret_floor/turret_collide_5.wav",
}

local PortalVO_Deploy = {
	"npc/turret_floor/turret_deploy_1.wav",
	"npc/turret_floor/turret_deploy_2.wav",
	"npc/turret_floor/turret_deploy_3.wav",
	"npc/turret_floor/turret_deploy_4.wav",
	"npc/turret_floor/turret_deploy_5.wav",
	"npc/turret_floor/turret_deploy_6.wav",
}

local PortalVO_Disabled = {
	"npc/turret_floor/turret_disabled_1.wav",
	"npc/turret_floor/turret_disabled_2.wav",
	"npc/turret_floor/turret_disabled_3.wav",
	"npc/turret_floor/turret_disabled_4.wav",
	"npc/turret_floor/turret_disabled_5.wav",
	"npc/turret_floor/turret_disabled_6.wav",
	"npc/turret_floor/turret_disabled_7.wav",
	"npc/turret_floor/turret_disabled_8.wav",
}

local PortalVO_Fizzler = {
	"npc/turret_floor/turret_fizzler_1.wav",
}

local PortalVO_Pickup = {
	"npc/turret_floor/turret_pickup_1.wav",
	"npc/turret_floor/turret_pickup_2.wav",
	"npc/turret_floor/turret_pickup_3.wav",
	"npc/turret_floor/turret_pickup_4.wav",
	"npc/turret_floor/turret_pickup_5.wav",
	"npc/turret_floor/turret_pickup_6.wav",
	"npc/turret_floor/turret_pickup_7.wav",
	"npc/turret_floor/turret_pickup_8.wav",
	"npc/turret_floor/turret_pickup_9.wav",
	"npc/turret_floor/turret_pickup_10.wav",
}

local PortalVO_Retire = {
	"npc/turret_floor/turret_retire_1.wav",
	"npc/turret_floor/turret_retire_2.wav",
	"npc/turret_floor/turret_retire_3.wav",
	"npc/turret_floor/turret_retire_4.wav",
	"npc/turret_floor/turret_retire_5.wav",
	"npc/turret_floor/turret_retire_6.wav",
	"npc/turret_floor/turret_retire_7.wav",
}

local PortalVO_ShotAt = {
	"npc/turret_floor/turret_shotat_1.wav",
	"npc/turret_floor/turret_shotat_2.wav",
	"npc/turret_floor/turret_shotat_3.wav",
}

local PortalVO_Tipped = {
	"npc/turret_floor/turret_tipped_1.wav",
	"npc/turret_floor/turret_tipped_2.wav",
	"npc/turret_floor/turret_tipped_3.wav",
	"npc/turret_floor/turret_tipped_4.wav",
	"npc/turret_floor/turret_tipped_5.wav",
	"npc/turret_floor/turret_tipped_6.wav",
}


ENT.PortalVO_NextTalk = 0
ENT.PortalVO_LastState = nil

function ENT:Portal_PlayVO(soundTable, cooldown, force)
	if not soundTable or #soundTable == 0 then
		return
	end

	if not force and CurTime() < self.PortalVO_NextTalk then
		return
	end

	VJ.EmitSound(
		self,
		soundTable[math.random(#soundTable)],
		75,
		math.random(98, 102)
	)

	self.PortalVO_NextTalk = CurTime() + (cooldown or 0)
end

function ENT:Portal_PlayStateVO(state)
	if self.PortalVO_LastState == state then
		return
	end

	if CurTime() < self.PortalVO_NextTalk then
		return
	end

	if state == "search" then
		self:Portal_PlayVO(
			PortalVO_Search,
			1.75,
			true
		)

	elseif state == "autosearch" then
		self:Portal_PlayVO(
			PortalVO_AutoSearch,
			1.75,
			true
		)

	elseif state == "active" then
		self:Portal_PlayVO(
			PortalVO_Active,
			2.5,
			true
		)

	elseif state == "deploy" then
		self:Portal_PlayVO(
			PortalVO_Deploy,
			1.75,
			true
		)

	elseif state == "retire" then
		self:Portal_PlayVO(
			PortalVO_Retire,
			3.5,
			true
		)

	elseif state == "tipped" then
		self:Portal_PlayVO(
			PortalVO_Tipped,
			1.15,
			true
		)

	elseif state == "disabled" then
		self:Portal_PlayVO(
			PortalVO_Disabled,
			10,
			true
		)

	elseif state == "dissolved" then
		self:Portal_PlayVO(
			PortalVO_Fizzler,
			10,
			true
		)

	elseif state == "pickup" then
		self:Portal_PlayVO(
			PortalVO_Pickup,
			2.25,
			true
		)

	elseif state == "shotat" then
		self:Portal_PlayVO(
			PortalVO_ShotAt,
			3,
			true
		)

	elseif state == "collide" then
		self:Portal_PlayVO(
			PortalVO_Collide,
			1.2,
			true
		)

	else
		return
	end

	self.PortalVO_LastState = state
end

---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Init()
	self:SetCollisionBounds(Vector(13, 13, 63), Vector(-13, -13, 0))
	
	local spr = ents.Create("env_sprite")
	spr:SetKeyValue("model", "sprites/glow1.vmt")
	spr:SetKeyValue("scale", "0.4")
	spr:SetKeyValue("rendermode", "9") -- kRenderWorldGlow
	spr:SetKeyValue("renderfx", "14") -- kRenderFxNoDissipation
	spr:SetKeyValue("rendercolor", "255 0 0")
	spr:SetKeyValue("renderamt", "200")
	spr:SetParent(self)
	spr:Fire("SetParentAttachment", "light")
	spr:Fire("ShowSprite")
	spr:Spawn()
	spr:Activate()
	self:DeleteOnRemove(spr)
	self.Turret_Sprite = spr

	self:PhysicsInit(SOLID_VPHYSICS) // SOLID_BBOX

	local phys = self:GetPhysicsObject()

	if IsValid(phys) then
		phys:Wake()
		phys:SetMass(30000)
	end

	timer.Simple(2, function()
		if IsValid(phys) then	
			phys:SetMass(30)
		end
	end)
	
	self.Turret_IdleAnim = self:GetSequenceActivity(self:LookupSequence("idle"))
	self.Turret_IdleAngryAnim = self:GetSequenceActivity(self:LookupSequence("idlealert"))
	self.TurretSD_Turning = CreateSound(self, "npc/turret_wall/turret_loop1.wav")
	self.TurretSD_Turning:SetSoundLevel(60)
	self.TurretSD_Alarm = CreateSound(self, "npc/turret_floor/alarm.wav")
	self.TurretSD_Alarm:SetSoundLevel(75)
	self:SetTurretStatus(TURRET_STATUS_IDLE)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Controller_Initialize(ply, controlEnt)
	ply:ChatPrint("SPACE: Activate / Deactivate")
	
	self.Turret_ControllerStatus = 0
	self.HasPoseParameterLooking = false
	self.NextAlertSoundT = CurTime() + 1
	
	function controlEnt:OnKeyPressed(key)
		local npc = self.VJCE_NPC
		if key == KEY_SPACE then
			if npc.Turret_ControllerStatus == 0 then
				npc.Turret_ControllerStatus = 1
				npc.HasPoseParameterLooking = true
				npc:PlaySoundSystem("Alert")
				npc:Turret_Activate()
			else
				npc.Turret_ControllerStatus = 0
				npc.HasPoseParameterLooking = false
			end
		end
	end
	
	function controlEnt:OnStopControlling(keyPressed)
		local npc = self.VJCE_NPC
		if IsValid(npc) then
			npc.HasPoseParameterLooking = true
			npc.Turret_ControllerStatus = 0
		end
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:SetTurretStatus(status)
	if self.Turret_Status == status then
		return
	end

	self.Turret_Status = status

	if not IsValid(self.Turret_Sprite) then
		return
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:TranslateActivity(act)
	if act == ACT_IDLE then
		if !self.Turret_StandDown then
			return self.Turret_IdleAngryAnim
		else
			return self.Turret_IdleAnim
		end
	end
	
	return VJBaseClass.TranslateActivity(self, act)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnThink()
	local parameter = self:GetPoseParameter("aim_yaw")

	if parameter != self.Turret_CurrentParameter then
		self.TurretSD_Turning:PlayEx(1, 100)
	else
		VJ.STOPSOUND(self.TurretSD_Turning)
	end

	self.Turret_CurrentParameter = parameter

	if self.Turret_StandDown
	and self.Turret_Status == 0
	and not self.Turret_SelfDestructing then

		local speed = 512 * FrameTime()

		local yaw = self:GetPoseParameter("aim_yaw")
		local pitch = self:GetPoseParameter("aim_pitch")

		yaw = math.Approach(yaw, 0, speed)
		pitch = math.Approach(pitch, 0, speed)

		if math.abs(yaw) < 0.01 then
			yaw = 0
		end

		if math.abs(pitch) < 0.01 then
			pitch = 0
		end

		self:SetPoseParameter("aim_yaw", yaw)
		self:SetPoseParameter("aim_pitch", pitch)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Turret_StartSelfDestruct()
	if not IsValid(self) then
		return
	end

	if self.Turret_SelfDestructing then
		return
	end

	self.Turret_SelfDestructing = true

	local now = CurTime()

	self.Turret_SelfDestructStartT = now
	self.Turret_SelfDestructNextBeepT = now + SELF_DESTRUCT_BEEP_MAX_DELAY
	self.Turret_SelfDestructLastThinkT = now

	self.Turret_SelfDestructGoalYaw = self:GetPoseParameter("aim_yaw")
	self.Turret_SelfDestructGoalPitch = self:GetPoseParameter("aim_pitch")

	self.HasRangeAttack = false
	self.Turret_IsFiring = false
	self.HasPoseParameterLooking = true
	self.Turret_StandDown = false
	self.Turret_HasLOS = false

	self:SetTurretStatus(TURRET_STATUS_TARGETING)

	if IsValid(self.Turret_Sprite) then
		self.Turret_Sprite:Fire("Color", "255 0 0")
		self.Turret_Sprite:Fire("ShowSprite")
	end

	local particle = ents.Create("info_particle_system")

	if IsValid(particle) then
		particle:SetKeyValue("effect_name", "explosion_turret_fizzle")
		particle:SetKeyValue("start_active", "1")

		particle:SetParent(self)
		particle:SetLocalPos(Vector(0, 0, 48))
		particle:SetLocalAngles(Angle(0, 0, 0))

		particle:Spawn()
		particle:Activate()
		particle:Fire("Start")

		hook.Add("Think", particle, function()
			if not IsValid(particle) or not IsValid(self) then
				return
			end

			local pos = self:GetPos() + self:GetUp() * 48

			particle:SetPos(pos)
			particle:SetAngles(self:GetAngles())
		end)

		self:DeleteOnRemove(particle)
		self.Turret_SelfDestructParticle = particle
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Turret_SelfDestructThink()
	if not IsValid(self) then
		return
	end

	if not self.Turret_SelfDestructing then
		return
	end

	local now = CurTime()
	local elapsed = now - self.Turret_SelfDestructStartT

	if elapsed >= SELF_DESTRUCT_DURATION then
		self:Turret_FinishSelfDestruct()
		return
	end

	local percent = math.Clamp(elapsed / SELF_DESTRUCT_DURATION, 0, 1)
	local beepDelay = Lerp(percent, SELF_DESTRUCT_BEEP_MAX_DELAY, SELF_DESTRUCT_BEEP_MIN_DELAY)

	if now >= self.Turret_SelfDestructNextBeepT then
		local beepPitch = Lerp(percent, SELF_DESTRUCT_BEEP_MIN_PITCH, SELF_DESTRUCT_BEEP_MAX_PITCH)

		VJ.EmitSound(self, "npc/roller/code2.wav", 75, beepPitch)

		if IsValid(self.Turret_Sprite) then
			self.Turret_Sprite:Fire("Color", "255 0 0")
			self.Turret_Sprite:Fire("ShowSprite")
		end

		self.Turret_SelfDestructNextBeepT = now + beepDelay
		self.Turret_SelfDestructGoalYaw = math.Clamp(math.Rand(-60, 60) * percent, -60, 60)
		self.Turret_SelfDestructGoalPitch = math.Clamp(math.Rand(-15, 15) * percent, -15, 15)
	end

	local dt = math.Clamp(now - self.Turret_SelfDestructLastThinkT, 0, 0.1)

	self.Turret_SelfDestructLastThinkT = now

	local yaw = self:GetPoseParameter("aim_yaw")
	local pitch = self:GetPoseParameter("aim_pitch")

	yaw = math.Approach(yaw, self.Turret_SelfDestructGoalYaw, 360 * dt)
	pitch = math.Approach(pitch, self.Turret_SelfDestructGoalPitch, 180 * dt)

	self:SetPoseParameter("aim_yaw", yaw)
	self:SetPoseParameter("aim_pitch", pitch)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Turret_FinishSelfDestruct()
	if not IsValid(self) then
		return
	end

	if not self.Turret_SelfDestructing then
		return
	end

	self.Turret_SelfDestructing = false

	self:StopParticles()

	if IsValid(self.Turret_Sprite) then
		self.Turret_Sprite:Fire("Color", "255 0 0")
		self.Turret_Sprite:Fire("ShowSprite")
	end

	self.Turret_Down = 0

	self:SetHealth(1)
	self:TakeDamage(20, self, self)

	self:HandleGibOnDeath(dmginfo, hitgroup)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnTakeDamage_BeforeDamage(dmginfo, hitgroup)
	if self.Turret_SelfDestructing then
		return
	end

	if not dmginfo:IsDamageType(DMG_BLAST) or dmginfo:IsDamageType(DMG_ENERGYBEAM) then
		return
	end

	local currentHealth = self:Health()
	local incomingDamage = dmginfo:GetDamage()
	local predictedHealth = currentHealth - incomingDamage

	if currentHealth < 25 or predictedHealth < 25 then
		self:Turret_StartSelfDestruct()

		if predictedHealth <= 0 then
			dmginfo:SetDamage(math.max(currentHealth - 1, 0))
		end
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnTakeDamage_AfterDamage(dmginfo, hitgroup)
	if self.Turret_SelfDestructing then
		return
	end

	if not dmginfo:IsDamageType(DMG_BLAST) then
		return
	end

if dmginfo:IsDamageType(DMG_BULLET) then
	local attacker = dmginfo:GetAttacker()

	if IsValid(attacker) and not attacker:IsPlayer() then
		self:Portal_PlayStateVO("shotat")
	end
end

	if self:Health() < 25 then
		self:Turret_StartSelfDestruct()
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnThinkActive()
	local phys = self:GetPhysicsObject()
	local angles = self:GetAngles()
	local fire_dir = ( self:GetPos() ):GetNormalized()
 	local localang = self:WorldToLocalAngles(fire_dir:Angle() + Angle(0,-90,0))

	if IsValid(phys) then
		phys:Wake()
	end

	if self.Turret_SelfDestructing then
		self:Turret_SelfDestructThink()
		return
	end

	local upright = self:GetUp():Dot(Vector(0,0,1))

	if upright < 0.7 then
		if self.IsGoingDown == 0 then
			self:Turret_PhysDown()
			self.IsGoingDown = 1
			self:Turret_DownLookRandom()
		end

		self:Turret_DownLookRandom()

		return
	else
		if self.IsGoingDown == 1 then
			self.IsGoingDown = 0
			self.HasRangeAttack = true
			self:Turret_Activate()
		end
	end
	
	local eneValid = IsValid(self:GetEnemy())
	if self.Turret_Status != TURRET_STATUS_DEPLOYING then
		if ((self.Turret_ControllerStatus == 1) or (!self.VJ_IsBeingControlled && (eneValid or (self.Alerted && !self.EnemyData.Reset)))) then
			self.Turret_StandDown = false
			
			local doScan = false
			
			if eneValid && !self.Turret_HasLOS && (math.abs(self.EnemyData.VisibleTime - CurTime()) >= 1) then
				doScan = true
self:Portal_PlayStateVO("autosearch")
				self.HasPoseParameterLooking = false
			else
				if self.Turret_Status != TURRET_STATUS_TARGETING then
					VJ.EmitSound(self, "npc/turret_floor/active.wav", 70, 100)
					self.NextDoAnyAttackT = CurTime() + 0.5
				end

				self.Turret_Status = TURRET_STATUS_TARGETING
self.TurretVO_LastIdleState = false
self:Portal_PlayStateVO("active")

				self.HasPoseParameterLooking = true
			end
			
			if !eneValid or doScan == true then
				self.Turret_Status = TURRET_STATUS_SEEKING
self:Portal_PlayStateVO("search")
				if self.Turret_NextScanBeepT < CurTime() then
					VJ.EmitSound(self, "npc/turret_floor/ping.wav", 75, 100)
					self.Turret_NextScanBeepT = CurTime() + 1
				end

				local yaw = self:GetPoseParameter("aim_yaw")

				if yaw >= 60 then
					self.Turret_ScanDirSide = 1
				elseif yaw <= -60 then
					self.Turret_ScanDirSide = 0
				end
				self:SetPoseParameter("aim_yaw", yaw + (self.Turret_ScanDirSide == 1 and -5 or 5))

				local pitch = self:GetPoseParameter("aim_pitch")

				if pitch >= 15 then
					self.Turret_ScanDirUp = 1
				elseif pitch <= -15 then
					self.Turret_ScanDirUp = 0
				end

				self:SetPoseParameter("aim_pitch", pitch + (self.Turret_ScanDirUp == 1 and -1 or 1))
			end
		else
			self.Turret_Status = TURRET_STATUS_IDLE

			if ((self.Turret_ControllerStatus == 0) or (!self.VJ_IsBeingControlled && !self.Alerted)) && !self.Turret_StandDown then
self:Portal_PlayStateVO("retire")
				self.Turret_StandDown = true
				self.HasPoseParameterLooking = true
				self:PlayAnim("retract", true, 1)
				VJ.EmitSound(self, "npc/turret_floor/retract.wav", 70, 100)
			end
		end
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:PropSpawn()
	self.turret = ents.Create("prop_physics")
	self.turret:SetModel("models/props/turret_01.mdl")
	self.turret:SetPos(self:GetPos())
	self.turret:SetAngles(self:GetAngles())
	self.turret:Spawn()
	self.turret:Activate()
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:UpdatePoseParamTracking(resetPoses)
	if self:GetNPCState() == NPC_STATE_ALERT then return end

	return VJBaseClass.UpdatePoseParamTracking(self, resetPoses)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnUpdatePoseParamTracking(pitch, yaw, roll)
	if !self.HasPoseParameterLooking or self:GetNPCState() != NPC_STATE_COMBAT then
		self.Turret_HasLOS = false
		return
	end

	if (math.abs(math.AngleDifference(self:GetPoseParameter("aim_yaw"), math.ApproachAngle(self:GetPoseParameter("aim_yaw"), yaw, self.PoseParameterLooking_TurningSpeed))) >= 10) or (math.abs(math.AngleDifference(self:GetPoseParameter("aim_pitch"), math.ApproachAngle(self:GetPoseParameter("aim_pitch"), pitch, self.PoseParameterLooking_TurningSpeed))) >= 10) then
		self.Turret_HasLOS = false
	else
		self.Turret_HasLOS = true
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnAlert(ent)
	if self.VJ_IsBeingControlled then return end
	self:Turret_Activate()
end
function ENT:PhysicsCollide(data, physobj)
	local hitEnt = data.HitEntity

	if not IsValid(hitEnt) then
		return
	end

	if hitEnt == self then
		return
	end

	local isTurret =
		hitEnt.VJ_ID_Turret
		or hitEnt:GetModel() == "models/props/turret_01.mdl"

	if not isTurret then
		return
	end

	if data.Speed < 20 then
		return
	end

	self:Portal_PlayVO(
		PortalVO_Collide,
		1.2
	)

	if hitEnt.Portal_PlayVO then
		hitEnt:Portal_PlayVO(
			PortalVO_Collide,
			1.2
		)
	end
end

---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Turret_Activate()
	if IsValid(self) then
		self.HasPoseParameterLooking = false

self:Portal_PlayStateVO("deploy")

		self.Turret_Status = TURRET_STATUS_DEPLOYING

		timer.Simple(0.6, function()
			if IsValid(self) then
				self.Turret_Status = TURRET_STATUS_UNKNOWN
			end
		end)

		self:PlayAnim("deploy", true, false)
		VJ.EmitSound(self, "npc/turret_floor/deploy.wav", 70, 100)
		self.TurretSD_Alarm:PlayEx(1, 100)
		timer.Simple(0.8, function() VJ.STOPSOUND(self.TurretSD_Alarm) end)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Use(plyUse)
	plyUse:PickupObject(self)
end
---------------------------------------------------------------------------------------------------------------------------------------------
local downbulletSpread = Vector(0.08716 * 2, 0.08716 * 2, 0.08716 * 2) * 1.25
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Turret_DownLookRandom()
	if not IsValid(self) then return end

	if self.Turret_DownLookNextT <= CurTime() then
		self.Turret_DownLookYaw = math.Rand(-40, 40)
		self.Turret_DownLookPitch = math.Rand(-15, 15)
		self.Turret_DownLookNextT = CurTime() + math.Rand(0.04, 0.08)
	end

	local yaw = self:GetPoseParameter("aim_yaw")
	local pitch = self:GetPoseParameter("aim_pitch")

	yaw = math.Approach(yaw, self.Turret_DownLookYaw, 30)
	pitch = math.Approach(pitch, self.Turret_DownLookPitch, 24)

	self:SetPoseParameter("aim_yaw", yaw)
	self:SetPoseParameter("aim_pitch", pitch)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Turret_PhysDown()
	if not IsValid(self) then
		return
	end

	self.TurretSD_Alarm:PlayEx(1, 100)
self:Portal_PlayStateVO("tipped")

	self.HasRangeAttack = false
	self.Turret_IsFiring = false
	self.HasPoseParameterLooking = false
	self.Turret_HasLOS = false
	self:SetTurretStatus(TURRET_STATUS_SEEKING)
	self.Turret_DownLookNextT = CurTime()
	self.Turret_DownLookYaw = self:GetPoseParameter("aim_yaw")
	self.Turret_DownLookPitch = self:GetPoseParameter("aim_pitch")
	local ejectID = self:LookupAttachment("eyes")

	if not ejectID or ejectID <= 0 then
		return
	end

	local eject = self:GetAttachment(ejectID)

	if not eject then
		return
	end

	local bullet = {}
	bullet.Num = 1
	bullet.Src = eject.Pos
	bullet.Dir = eject.Ang:Forward()
	bullet.Spread = downbulletSpread
	bullet.Tracer = 1
	bullet.TracerName = "AR2Tracer"
	bullet.Force = 5
	bullet.Damage = 2
	bullet.AmmoType = "SMG1"

	for i = 1, 25 do
		timer.Simple(i * 0.08, function()
			if not IsValid(self) then
				return
			end

			local flags = self:GetSpawnFlags()

			if bit.band(flags, 256) ~= 0 or self:HasSpawnFlags(256) then
				self:Turret_DryFire()
				self:PlayAnim("idlealert", true, false)
			else
				self:FireBullets(bullet)
				VJ.EmitSound(self, sdFiring, 70, 100)
				self:PlayAnim("fire", true, false)
			end

			local fireLight = ents.Create("light_dynamic")
			fireLight:SetKeyValue("brightness", "3")
			fireLight:SetKeyValue("distance", "60")
			fireLight:SetPos(eject.Pos)
			fireLight:SetLocalAngles(self:GetAngles())
			fireLight:Fire("Color", "0 64 225")
			fireLight:SetParent(self)
			fireLight:Spawn()
			fireLight:Activate()
			fireLight:Fire("TurnOn", "", 0)
			fireLight:Fire("Kill", "", 0.07)
			self:DeleteOnRemove(fireLight)
		end)
	end

	timer.Simple(2, function()
		if not IsValid(self) then
			return
		end

		self.Turret_Down = 1
		self:SetTurretStatus(TURRET_STATUS_UNKNOWN)
		self:SetHealth(1)
		self:TakeDamage(20)
	end)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnRangeAttack(status, enemy)
	if status == "PreInit" then
		-- Only fire if we have LOS and not in stand down mode!
		return self.Turret_StandDown or !self.Turret_HasLOS
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
local bulletSpread = Vector(0.08716, 0.08716, 0.08716) * 1.25 -- VECTOR_CONE_10DEGREES * WEAPON_PROFICIENCY_VERY_GOOD
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Turret_DryFire()
	VJ.EmitSound(self, "weapons/pistol/pistol_empty.wav", 70, 100)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnRangeAttackExecute(status, enemy, projectile)
	if status == "Init" then
		local startPos = self:GetAttachment(self:LookupAttachment("eyes")).Pos
		local flags = self:GetSpawnFlags()

		if bit.band(flags, 256) ~= 0 or self:HasSpawnFlags(256) then
			self:Turret_DryFire()
			self:PlayAnim("idlealert", true, false)
			return true
		else
			self:PlayAnim("vjseq_fire", false)
		end

		local bullet = {}

		bullet.Num = 1
		bullet.Src = startPos
		bullet.Dir = (self:GetAimPosition(enemy, startPos) - startPos):GetNormal()
		bullet.Spread = bulletSpread
		bullet.Tracer = 1
		bullet.TracerName = "AR2Tracer"
		bullet.Force = 5
		bullet.Damage = 2
		bullet.AmmoType = "AR2"

		self:FireBullets(bullet)

		VJ.EmitSound(self, sdFiring, 90, math.random(100, 110))


self:Portal_PlayVO(
	PortalVO_Active,
	2.5
)

		local fireLight = ents.Create("light_dynamic")

		fireLight:SetKeyValue("brightness", "3")
		fireLight:SetKeyValue("distance", "60")
		fireLight:SetPos(startPos)
		fireLight:SetLocalAngles(self:GetAngles())
		fireLight:Fire("Color", "0 64 225")
		fireLight:SetParent(self)
		fireLight:Spawn()
		fireLight:Activate()
		fireLight:Fire("TurnOn", "", 0)
		fireLight:Fire("Kill", "", 0.07)

		self:DeleteOnRemove(fireLight)

		return true
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
local defAng = Angle(0, 0, 0)
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnKilled()
	local angles = self:GetAngles()
	local mypos = self:GetPos()

	if self.Turret_Down == 1 then
		self.Turret_Sprite:Fire("Color", "255 0 0")
		self.Turret_Sprite:Fire("ShowSprite")

		self:VJ_ACT_PLAYACTIVITY("deploy", true, true, true)
		self:SetState(VJ_STATE_ONLY_ANIMATION_NOATTACK, self:SequenceDuration(self:LookupSequence("deploy")))
		self.NextDance = CurTime() + self:SequenceDuration(self:LookupSequence("deploy"))
self:Portal_PlayStateVO("disabled")
		self.bulletprop1 = ents.Create("prop_dynamic")

		if not IsValid(self.bulletprop1) then
			return
		end

		local corpse = self.bulletprop1

		corpse:SetModel("models/props/turret_01.mdl")
		corpse:SetPos(mypos)
		corpse:SetAngles(angles)

		corpse:SetSolid(SOLID_NONE)
		corpse:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
		corpse:AddEFlags(EFL_DONTBLOCKLOS)
		corpse:SetSkin(self:GetSkin())

		corpse:Spawn()
		corpse:Activate()
		corpse:PhysicsInit(SOLID_VPHYSICS)
		corpse:SetMoveType(MOVETYPE_VPHYSICS)
		corpse:SetSolid(SOLID_VPHYSICS)
		corpse:SetCollisionGroup(COLLISION_GROUP_DEBRIS)

		local corpsePhys = corpse:GetPhysicsObject()

		if IsValid(corpsePhys) then
			corpsePhys:SetMass(30)
			corpsePhys:Wake()
		end

		corpse:SetPoseParameter("aim_yaw", self:GetPoseParameter("aim_yaw"))
		corpse:SetPoseParameter("aim_pitch", self:GetPoseParameter("aim_pitch"))

		timer.Simple(0, function()
			if not IsValid(corpse) then
				return
			end

			local retractSeq = corpse:LookupSequence("retract")

			if retractSeq == nil or retractSeq < 0 then
				return
			end

			corpse:ResetSequence(retractSeq)
			corpse:SetCycle(0)
			corpse:SetPlaybackRate(1)

			corpse:SetPoseParameter("aim_yaw", 0)
			corpse:SetPoseParameter("aim_pitch", 0)

			VJ.EmitSound(self, "npc/turret_floor/retract.wav", 70, 100)

			local duration = corpse:SequenceDuration(retractSeq)

			if duration and duration > 0 then
				timer.Simple(duration, function()
					if not IsValid(corpse) then
						return
					end

					corpse:SetCycle(1)
					corpse:SetPlaybackRate(0)
				end)
			else
				corpse:SetPlaybackRate(0)
			end
		end)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function CleanupGib(ent)
	if not IsValid(ent) then return end

	local lifetime = math.Rand(4, 8)

	timer.Simple(lifetime - 1, function()
		if IsValid(ent) then
			ent:SetRenderMode(RENDERMODE_TRANSALPHA)
			ent:SetRenderFX(kRenderFxFadeSlow) -- or kRenderFxFadeFast
		end
	end)

	timer.Simple(lifetime, function()
		if IsValid(ent) then
			ent:Remove()
		end
	end)
end
---------------------------------------------------------------------------------------------------------------------------------------------
local sdGibCollide = {"physics/metal/metal_box_impact_hard1.wav", "physics/metal/metal_box_impact_hard2.wav", "physics/metal/metal_box_impact_hard3.wav"}
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:HandleGibOnDeath(dmginfo, hitgroup)
	self.HasDeathSounds = false
	self.Turret_Down = 0

	VJ.EmitSound(self, "npc/turret_floor/detonate.wav", 70, 100)
	ParticleEffect("explosion_turret_break", self:WorldSpaceCenter() + self:GetUp()*12, defAng, NULL)
	util.BlastDamage(self, self, self:WorldSpaceCenter() + self:GetUp()*12, 120, 15)

	for i = 1, 12 do
		local gib = ents.Create("prop_physics")

		if IsValid(gib) then
			gib:SetModel("models/gibs/metal_gib" .. math.random(1, 5) .. ".mdl")
			gib:SetPos(self:WorldSpaceCenter() + self:GetUp() * 12)
			gib:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
			gib:Spawn()
			gib:Activate()

			CleanupGib(gib)

			local phys = gib:GetPhysicsObject()

			if IsValid(phys) then
				phys:Wake()

				local explosionPos = myPos
				local dir = (gib:WorldSpaceCenter() - self:WorldSpaceCenter() + self:GetUp() * 12):GetNormalized()
				local force = math.Clamp(DMG_BLAST, 15, 24) * 12

				phys:SetVelocity(dir * force)
				phys:AddAngleVelocity(VectorRand() * 2000)
			end
		end
	end

	return true, {AllowSound = false}
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnCreateDeathCorpse(dmginfo, hitgroup, corpse)
	if not IsValid(corpse) then return end

	if self.Turret_Down == 0 then
		ParticleEffectAttach("smoke_exhaust_01a", PATTACH_POINT_FOLLOW, corpse, 2)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnRemove()
	VJ.STOPSOUND(self.TurretSD_Turning)
	VJ.STOPSOUND(self.TurretSD_Alarm)
end

hook.Add(
	"PhysgunPickup",
	"CETS_PortalTurret_PickupVO",
	function(ply, ent)
		if not IsValid(ent) then
			return
		end

		if not ent.Portal_PlayVO then
			return
		end

		ent:Portal_PlayStateVO("pickup")
	end
)
