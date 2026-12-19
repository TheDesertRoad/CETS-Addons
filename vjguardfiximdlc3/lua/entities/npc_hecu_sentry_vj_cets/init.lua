AddCSLuaFile("shared.lua")
include("shared.lua")
/*-----------------------------------------------
	*** Copyright (c) 2012-2025 by DrVrej, All rights reserved. ***
	No parts of this code or any of its contents may be reproduced, copied, modified or adapted,
	without the prior written consent of the author, unless otherwise indicated for stand-alone materials.
-----------------------------------------------*/
ENT.Model = "models/npcs/sentry_ground.mdl"
ENT.HullType = HULL_HUMAN
ENT.VJ_NPC_Class = {"CLASS_UNITED_STATES"}
ENT.EntitiesToNoCollide = {"npc_engi_vj_cets"}
ENT.MovementType = VJ_MOVETYPE_PHYSICS
ENT.CanTurnWhileStationary = false
ENT.HasDeathCorpse = true
ENT.SightAngle = 240

ENT.ControllerParams = {
    FirstP_Bone = "barrel",
    FirstP_Offset = Vector(0, 6, 6),
	FirstP_ShrinkBone = false,
}
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.AllowIgnition = false  -- Can it be set on fire?
ENT.Immune_Bullet = false  -- Immune to bullet damages
ENT.Immune_Melee = false  -- Immune to melee damages (Ex: Slashes, stabs, punches, claws, crowbar, blunt attacks)
ENT.Immune_Explosive = false  -- Immune to explosive damages (Ex: Grenades, rockets, bombs, missiles)
ENT.Immune_Dissolve = true   -- Immune to dissolving damage (Ex: Combine ball)
ENT.Immune_Toxic = true  -- Immune to toxic effect damages (Ex: Acid, poison, radiation, gas)
ENT.Immune_Fire = true  -- Immune to fire / flame damages
ENT.Immune_Electricity = false -- Immune to electrical damages (Ex: Shocks, lasers, gravity gun)
ENT.Immune_Sonic = true
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.HasMeleeAttack = false
ENT.CanChatMessage = false

ENT.HasRangeAttack = true
ENT.AnimTbl_RangeAttack = false
ENT.RangeAttackMaxDistance = 2000
ENT.RangeAttackMinDistance = 1
ENT.RangeAttackAngleRadius = 240
ENT.TimeUntilRangeAttackProjectileRelease = 0.04
ENT.NextRangeAttackTime = 0.04
ENT.NextAnyAttackTime_Range = 0.04
ENT.RangeAttackAttachment = "eject"

ENT.CanReceiveOrders = false
ENT.VJ_ID_Healable = false
ENT.EnemyTimeout = 5

ENT.SoundTbl_Impact = {
	"ambient/energy/spark1.wav",
	"ambient/energy/spark2.wav",
	"ambient/energy/spark3.wav",
	"ambient/energy/spark4.wav"
}

ENT.SoundTbl_Death = {
	"npc/hturret/tu_die2.wav",
	"npc/hturret/tu_die3.wav"
}

local sdFiring = {
	"npc/hturret/tu_fire1.wav"
}

ENT.SoundTbl_Retract = "npc/hturret/tu_spindown.wav"
ENT.SoundTbl_Activate = "npc/hturret/tu_spinup.wav"
ENT.SoundTbl_PingSearch = "npc/hturret/tu_ping.wav"

local TURRET_STATUS_UNKNOWN   = -1
local TURRET_STATUS_IDLE      = 0
local TURRET_STATUS_DEPLOYING = 1
local TURRET_STATUS_SEEKING   = 2
local TURRET_STATUS_TARGETING = 3

ENT.YawSearchMax = 90
ENT.YawSearchMin = -90
ENT.PitchSearchMax = 8
ENT.PitchSearchMin = -8

local TURRET_STATUS_SKINS = {
	[TURRET_STATUS_UNKNOWN]   = 0,
	[TURRET_STATUS_IDLE]      = 0,
	[TURRET_STATUS_DEPLOYING] = 1,
	[TURRET_STATUS_SEEKING]   = 2,
	[TURRET_STATUS_TARGETING] = 3
}
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Init()
	self:SetCollisionBounds(Vector(13, 13, 63), Vector(-13, -13, -3))

	self:SetMaxHealth(GetConVar("sk_cets_hecu_sentry_health"):GetInt())
	self:SetHealth(GetConVar("sk_cets_hecu_sentry_health"):GetInt())

	local spr = ents.Create("env_sprite")
	spr:SetKeyValue("model", "sprites/glow1.vmt")
	spr:SetKeyValue("scale", "0.4")
	spr:SetKeyValue("rendermode", "9")
	spr:SetKeyValue("renderfx", "14")
	spr:SetKeyValue("rendercolor", "128 128 128")
	spr:SetKeyValue("renderamt", "255")
	spr:SetParent(self)
	spr:Fire("SetParentAttachment", "alarm")
	spr:Spawn()
	spr:Activate()
	spr:Fire("HideSprite")
	self:DeleteOnRemove(spr)
	self.Turret_Sprite = spr

	local spr1 = ents.Create("env_sprite")

	spr1:SetKeyValue("model", "sprites/glow1.vmt")
	spr1:SetKeyValue("scale", "0.2")
	spr1:SetKeyValue("rendermode", "9")
	spr1:SetKeyValue("renderfx", "14")
	spr1:SetKeyValue("rendercolor", "128 0 0")
	spr1:SetKeyValue("renderamt", "200")
	spr1:SetParent(self)
	spr1:Fire("SetParentAttachment", "laser")
	spr1:Spawn()
	spr1:Activate()
	self:DeleteOnRemove(spr1)

	self:PhysicsInit(SOLID_VPHYSICS) // SOLID_BBOX

	local phys = self:GetPhysicsObject()

	if IsValid(phys) then
		phys:Wake()
		phys:SetMass(2048)
	end

	timer.Simple(1, function()
		if IsValid(phys) then	
			phys:SetMass(30)
		end
	end)
	
	self.Turret_IdleAnim = self:GetSequenceActivity(self:LookupSequence("idle_closed"))
	self.Turret_IdleAngryAnim = self:GetSequenceActivity(self:LookupSequence("idle"))
	self.TurretSD_Turning = CreateSound(self, "npc/hturret/tu_active2.wav")
	self.TurretSD_Turning:SetSoundLevel(60)
	self.TurretSD_Alarm = CreateSound(self, "npc/hturret/tu_alert.wav")
	self.TurretSD_Alarm:SetSoundLevel(75)
	self:SetTurretStatus(TURRET_STATUS_IDLE)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:SetTurretStatus(status)
	if not TURRET_STATUS_SKINS[status] then
		status = TURRET_STATUS_UNKNOWN
	end

	if self.Turret_Status == status then
		return
	end

	self.Turret_Status = status

	local skin = TURRET_STATUS_SKINS[status]

	if self:GetSkin() != skin then
		self:SetSkin(skin)
	end

	if not IsValid(self.Turret_Sprite) then
		return
	end

	if status == TURRET_STATUS_UNKNOWN then
		self.Turret_Sprite:Fire("HideSprite")
	elseif status == TURRET_STATUS_IDLE then
		self.Turret_Sprite:Fire("HideSprite")
	elseif status == TURRET_STATUS_DEPLOYING then
		self.Turret_Sprite:Fire("Color", "0 128 0")
		self.Turret_Sprite:Fire("ShowSprite")
	elseif status == TURRET_STATUS_SEEKING then
		self.Turret_Sprite:Fire("Color", "128 90 0")
		self.Turret_Sprite:Fire("ShowSprite")
	elseif status == TURRET_STATUS_TARGETING then
		self.Turret_Sprite:Fire("Color", "128 0 0")
		self.Turret_Sprite:Fire("ShowSprite")
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:TranslateActivity(act)
	if act == ACT_IDLE then
		if not self.Turret_StandDown then
			return self.Turret_IdleAngryAnim
		end

		return self.Turret_IdleAnim
	end

	return self.BaseClass.TranslateActivity(self, act)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnThink()
	local skin = TURRET_STATUS_SKINS[self.Turret_Status]

	if skin != nil and self:GetSkin() != skin then
		self:SetSkin(skin)
	end

	local parameter = self:GetPoseParameter("aim_yaw")

	if parameter != self.Turret_CurrentParameter then
		self.TurretSD_Turning:PlayEx(1, 100)
	else
		VJ.STOPSOUND(self.TurretSD_Turning)
	end

	self.Turret_CurrentParameter = parameter

	if self.Turret_StandDown && self.Turret_Status == 0 && not self.Turret_SelfDestructing then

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
function ENT:EnterIdleState()
	self.Turret_StandDown = true
	self.HasPoseParameterLooking = false

	self:SetPoseParameter("aim_yaw", 0)
	self:SetPoseParameter("aim_pitch", 0)

	local seq = self:LookupSequence("retract")

	if seq >= 0 then
		self:ResetSequence(seq)
		self:SetPlaybackRate(1)
		self:SetCycle(0)

		timer.Simple(self:SequenceDuration(seq), function()
			if not IsValid(self) then return end
			if self.Turret_Status != TURRET_STATUS_IDLE then return end

			self:SetCycle(1)
			self:SetPlaybackRate(0)
		end)
	end

	if IsValid(self.Turret_Sprite) then
		self.Turret_Sprite:Fire("HideSprite")
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:UpdatePoseParamTracking(resetPoses)
	if self.Turret_IsFiring then
		return
	end

	if self:GetNPCState() == NPC_STATE_ALERT then
		return
	end

	return self.BaseClass.UpdatePoseParamTracking(self, resetPoses)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnUpdatePoseParamTracking(pitch, yaw, roll)
	if self.Turret_IsFiring then
		self.Turret_HasLOS = false
		return

	end

	if not self.HasPoseParameterLooking or self:GetNPCState() != NPC_STATE_COMBAT then
		self.Turret_HasLOS = false
		return
	end

	local currentYaw = self:GetPoseParameter("aim_yaw")
	local currentPitch = self:GetPoseParameter("aim_pitch")
	local targetYaw = math.ApproachAngle(currentYaw, yaw, self.PoseParameterLooking_TurningSpeed)
	local targetPitch = math.ApproachAngle(currentPitch, pitch, self.PoseParameterLooking_TurningSpeed)

	if math.abs(math.AngleDifference(currentYaw,targetYaw)) >= 10 or math.abs(math.AngleDifference(currentPitch,targetPitch)) >= 10
	then
		self.Turret_HasLOS = false
	else
		self.Turret_HasLOS = true
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnAlert(ent)
	if self.VJ_IsBeingControlled then
		return
	end

	self:Turret_Activate()
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Turret_Activate()
	if not IsValid(self) then
		return
	end

	self:SetTurretStatus(TURRET_STATUS_DEPLOYING)

	self.HasPoseParameterLooking = false
	self.Turret_HasLOS = false
	self.Turret_StandDown = false

	self:PlayAnim("deploy", true, false)

	VJ.EmitSound(self,"npc/hturret/tu_deploy.wav", 70, 100)

	self.TurretSD_Alarm:PlayEx(1, 100)

	timer.Simple(0.8, function()
		if IsValid(self) then
			VJ.STOPSOUND(self.TurretSD_Alarm)
		end
	end)

	timer.Simple(0.6, function()
		if not IsValid(self) then
			return
		end

		if self.Turret_Status ==
			TURRET_STATUS_DEPLOYING
		then

			if IsValid(self:GetEnemy()) then
				self:SetTurretStatus(TURRET_STATUS_TARGETING)

			else
				self:SetTurretStatus(TURRET_STATUS_SEEKING)
			end
		end
	end)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnRangeAttack(status, enemy)
	if status == "PreInit" then
		if self.Turret_StandDown then
			return true
		end

		if not self.Turret_HasLOS then
			return true
		end

		if self.Turret_IsFiring then
			return true
		end
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnRangeAttackExecute(status, enemy, projectile)
	if status == "Init" then
		local attachId = self:LookupAttachment("muzzle")
		local attach = attachId and attachId > 0 and self:GetAttachment(attachId) or nil
		local startPos = attach and attach.Pos or (self:GetPos() + self:GetForward() * 24 + self:GetUp() * 20)
		local startAng = attach and attach.Ang or self:GetAngles()
		local flags = self:GetSpawnFlags()

		if bit.band(flags, 256) ~= 0 or self:HasSpawnFlags(256) then
			self:Turret_DryFire()
			self:PlayAnim("idlealert", true, false)
			return true
		else
			self:PlayAnim("vjseq_fire", false)
		end

		local aimTarget = IsValid(enemy) and self:GetAimPosition(enemy, startPos) or (startPos + startAng:Forward() * 256)
		local bullet = {}

		bullet.Num = 1
		bullet.Src = startPos
		bullet.Dir = (aimTarget - startPos):GetNormal()
		bullet.Spread = bulletSpread
		bullet.Tracer = 1
		bullet.TracerName = "Tracer"
		bullet.Force = 5
		bullet.Damage = 2
		bullet.AmmoType = "Pistol"
bullet.Callback = function(attacker, tr, dmginfo)

if attachId and attachId > 0 then
    ParticleEffectAttach(
        "apc001_muzzleflash_cets",
        PATTACH_POINT_FOLLOW,
        self,
        attachId
    )
end
end
		self:FireBullets(bullet)

		VJ.EmitSound(self, sdFiring, 90, math.random(100, 110))

		local fireLight = ents.Create("light_dynamic")

		fireLight:SetKeyValue("brightness", "1")
		fireLight:SetKeyValue("distance", "60")
		fireLight:SetPos(startPos)
		fireLight:SetLocalAngles(self:GetAngles())
		fireLight:Fire("Color", "255 128 100")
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
local downbulletSpread = Vector(2, 2, 2)
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Turret_DownLookRandom()
	if not IsValid(self) then return end

	if self.Turret_DownLookNextT <= CurTime() then
		self.Turret_DownLookYaw = math.Rand(-60, 60)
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

	if self.Turret_PhysDownActive then
		return
	end

	self.Turret_PhysDownActive = true
	self.IsGoingDown = 1

	self.TurretSD_Alarm:PlayEx(1, 100)

	self.HasRangeAttack = false
	self.Turret_IsFiring = false
	self.HasPoseParameterLooking = false
	self.Turret_HasLOS = false

	self:SetTurretStatus(TURRET_STATUS_SEEKING)

	self.Turret_DownLookNextT = CurTime()
	self.Turret_DownLookYaw = self:GetPoseParameter("aim_yaw")
	self.Turret_DownLookPitch = self:GetPoseParameter("aim_pitch")

	local ejectID = self:LookupAttachment("eject")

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
	bullet.TracerName = "Tracer"
	bullet.Force = 5
	bullet.Damage = 2
	bullet.AmmoType = "Pistol"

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

			if not IsValid(fireLight) then
				return
			end

			local attachId = self:LookupAttachment("muzzle")
			local attach = attachId and attachId > 0 and self:GetAttachment(attachId) or nil
			local startPos = attach and attach.Pos or (self:GetPos() + self:GetForward() * 24 + self:GetUp() * 20)
			local startAng = attach and attach.Ang or self:GetAngles()
			local flags = self:GetSpawnFlags()

			fireLight:SetKeyValue("brightness", "1")
			fireLight:SetKeyValue("distance", "60")
			fireLight:SetPos(startPos)
			fireLight:SetLocalAngles(self:GetAngles())
			fireLight:Fire("Color", "255 128 100")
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
function ENT:Controller_Initialize(ply, controlEnt)
	ply:ChatPrint("SPACE: Activate / Deactivate")

	self.Turret_ControllerStatus = 0
	self.HasPoseParameterLooking = false
	self.NextAlertSoundT = CurTime() + 1

	function controlEnt:OnKeyPressed(key)
		local npc = self.VJCE_NPC

		if not IsValid(npc) then
			return
		end

		if key == KEY_SPACE then
			if npc.Turret_ControllerStatus == 0 then
				npc.Turret_ControllerStatus = 1
				npc.HasPoseParameterLooking = true
				npc:PlaySoundSystem("Alert")
				npc:Turret_Activate()
			else
				npc.Turret_ControllerStatus = 0
				npc.HasPoseParameterLooking = false
				npc:SetTurretStatus(TURRET_STATUS_IDLE)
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
function ENT:Use(plyUse)
	plyUse:PickupObject(self)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:DoSpark(pos,intensity)
	intensity = intensity or 1
	local spark = ents.Create("env_spark")
		spark:SetKeyValue("Magnitude",tostring(intensity))
		spark:SetKeyValue("Spark Trail Length",tostring(intensity))
		spark:SetPos(pos)
		spark:Spawn()
		spark:Fire("StartSpark", "", 0)
	timer.Simple(0.1, function() if IsValid(spark) then spark:Remove() end end)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnTakeDamage_BeforeDamage(dmginfo, hitgroup)
	self.HasPainSounds = true -- If set to false, it won't play the pain sounds
	if !dmginfo:IsExplosionDamage() then
		if math.random(1, 1) == 1 then
			self:EmitSound("physics/metal/metal_sheet_impact_bullet1.wav", 92, math.random(70, 90))
			self.Spark1 = ents.Create("env_spark")
			self.Spark1:SetPos(dmginfo:GetDamagePosition())
			self.Spark1:Spawn()
			self.Spark1:Fire("StartSpark", "", 0)
			self.Spark1:Fire("StopSpark", "", 0.001)
			self:DeleteOnRemove(self.Spark1)
		end
		self.HasPainSounds = false
	else
		self:DoSpark(dmginfo:GetDamagePosition(),5)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnRemove()
	VJ.STOPSOUND(self.TurretSD_Turning)
	VJ.STOPSOUND(self.TurretSD_Alarm)
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function CleanupGib(ent)
	if not IsValid(ent) then return end

	local lifetime = math.Rand(10, 30)

	timer.Simple(lifetime - 1, function()
		if IsValid(ent) then
			ent:SetRenderMode(RENDERMODE_TRANSALPHA)
			ent:SetRenderFX(kRenderFxFadeFast) -- or kRenderFxFadeSlow
		end
	end)

	timer.Simple(lifetime, function()
		if IsValid(ent) then
			ent:Remove()
		end
	end)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnKilled()
	local angles = self:GetAngles()
	local mypos = self:GetPos()

	local corpseVelocity = self:GetVelocity()
	local corpseAngularVelocity = Vector(0, 0, 0)

	local phys = self:GetPhysicsObject()

	if IsValid(phys) then
		corpseVelocity = phys:GetVelocity()
		corpseAngularVelocity = phys:GetAngleVelocity()
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
local sdGibCollide = {"physics/metal/metal_box_impact_hard1.wav", "physics/metal/metal_box_impact_hard2.wav", "physics/metal/metal_box_impact_hard3.wav"}
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:HandleGibOnDeath(dmginfo, hitgroup)
	self.HasDeathSounds = false
	self.Turret_Down = 0

	VJ.EmitSound(self, "npc/turret_floor/detonate.wav", 70, 100)
	ParticleEffect("explosion_turret_break", self:WorldSpaceCenter() + self:GetUp()*12, Angle(0, 0, 0), NULL)
	util.BlastDamage(self, self, self:WorldSpaceCenter() + self:GetUp()*12, 120, 15)

	local decalStart = self:GetPos() + Vector(0, 0, 32)
	local decalEnd = self:GetPos() - Vector(0, 0, 256)

	util.Decal("Scorch", decalStart, decalEnd, self)

	for i = 1, 6 do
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

	self:CreateGibEntity("prop_physics", "models/gibs/metal_gib" .. math.random(1, 5) .. ".mdl",  {BloodType="", Pos=self:LocalToWorld(Vector(0, 0, 37)),  CollisionSound=sdGibCollide})

	return true, {AllowSound = false}
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnCreateDeathCorpse(dmginfo, hitgroup, corpse)
	if not IsValid(corpse) then return end

	corpse:SetSkin(3)

	local myPos = corpse:WorldSpaceCenter()
	local myUp = corpse:GetUp()

	ParticleEffectAttach("smoke_exhaust_01a", PATTACH_POINT_FOLLOW, corpse, 4)

	self.StartTime = CurTime()
	self.NextBlip = CurTime()

	local pos = myPos
	local pitch = 100
	local function beepSound(time, snd)
		timer.Simple(time, function()
			sound.Play(snd, pos, 80, pitch)
		end)
	end

	beepSound(0, self.SoundTbl_PingSearch)
	beepSound(1, self.SoundTbl_PingSearch)
	beepSound(2, self.SoundTbl_PingSearch)
	beepSound(3, self.SoundTbl_PingSearch)
	beepSound(3.2, self.SoundTbl_PingSearch)
	beepSound(3.4, self.SoundTbl_PingSearch)
	beepSound(3.6, self.SoundTbl_PingSearch)
	beepSound(3.8, self.SoundTbl_PingSearch)
	beepSound(4, self.SoundTbl_PingSearch)
	beepSound(4.1, self.SoundTbl_PingSearch)
	beepSound(4.2, self.SoundTbl_PingSearch)
	beepSound(4.3, self.SoundTbl_PingSearch)
	beepSound(4.4, self.SoundTbl_PingSearch)
	beepSound(4.5, self.SoundTbl_PingSearch)
	beepSound(4.55, self.SoundTbl_PingSearch)
	beepSound(4.6, self.SoundTbl_PingSearch)
	beepSound(4.65, self.SoundTbl_PingSearch)
	beepSound(4.7, self.SoundTbl_PingSearch)
	beepSound(4.75, self.SoundTbl_PingSearch)
	beepSound(4.8, self.SoundTbl_PingSearch)
	beepSound(4.85, self.SoundTbl_PingSearch)
	beepSound(4.9, self.SoundTbl_PingSearch)
	beepSound(4.95, self.SoundTbl_PingSearch)
	beepSound(5, self.SoundTbl_PingSearch)

	timer.Simple(3, function()
		if not IsValid(corpse) then return end

		ParticleEffectAttach("burning_engine_01", PATTACH_POINT_FOLLOW, corpse, 4)
	end)

	timer.Simple(5, function()
		if not IsValid(corpse) then return end
		local explosionPos = corpse:WorldSpaceCenter() + corpse:GetUp() * 8

		ParticleEffect("explosion_turret_break", explosionPos, Angle(0, 0, 0), nil)
		util.BlastDamage(corpse, corpse, explosionPos, 80, 12)

		local decalStart = explosionPos + Vector(0, 0, 32)
		local decalEnd = explosionPos - Vector(0, 0, 256)

		util.Decal("Scorch", decalStart, decalEnd, corpse)

		VJ.EmitSound(corpse, "npc/turret_floor/detonate.wav", 90, math.random(95, 105))

		for i = 1, 6 do
			local gib = ents.Create("prop_physics")

			if IsValid(gib) then
				gib:SetModel("models/gibs/metal_gib" .. math.random(1, 5) .. ".mdl")
				gib:SetPos(explosionPos)
				gib:SetAngles(AngleRand())
				gib:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
				gib:Spawn()
				gib:Activate()

				gib:Ignite(math.random(4, 16))

				CleanupGib(gib)

				local phys = gib:GetPhysicsObject()

				if IsValid(phys) then
					phys:Wake()
					local dir = VectorRand():GetNormalized()

					dir.z = math.abs(dir.z) + 0.5
					dir:Normalize()

					local force = math.random(80, 140)

					phys:SetVelocity(dir * force)
					phys:AddAngleVelocity(VectorRand() * 2000)
				end
			end
		end

		corpse:Remove()
	end)
end