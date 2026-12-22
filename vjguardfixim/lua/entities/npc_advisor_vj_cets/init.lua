AddCSLuaFile("shared.lua")
include("shared.lua")
/*-----------------------------------------------
	*** Copyright (c) 2012-2026 by DrVrej, All rights reserved. ***
	No parts of this code or any of its contents may be reproduced, copied, modified or adapted,
	without the prior written consent of the author, unless otherwise indicated for stand-alone materials.
-----------------------------------------------*/
ENT.Model = "models/hl2_advisor.mdl"
ENT.StartHealth = GetConVar("sk_cets_advisor_health"):GetInt()
ENT.HullType = HULL_TINY
ENT.MovementType = VJ_MOVETYPE_AERIAL
ENT.CanChatMessage = false
ENT.TurningSpeed = 16
ENT.EntitiesToNoCollide = {"obj_vj_gib"}
ENT.VJ_NPC_Class = {"CLASS_COMBINE"}
ENT.ConstantlyFaceEnemy = true
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.Aerial_FlyingSpeed_Calm = 100
ENT.Aerial_FlyingSpeed_Alerted = 400
ENT.Aerial_AnimTbl_Calm = ACT_IDLE
ENT.AA_GroundLimit = 16
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.BloodColor = "Oil"
ENT.BloodParticle = "blood_advisor_puncture"
ENT.BloodDecalUseGMod = true
ENT.HasBloodParticle = true
ENT.HasBloodDecal = false
ENT.HasBloodPool = false
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.HasMeleeAttack = true
ENT.AnimTbl_MeleeAttack = "melee"
ENT.MeleeAttackDistance = 60
ENT.MeleeAttackDamageDistance = 67
ENT.TimeUntilMeleeAttackDamage = 0.5
ENT.NextAnyAttackTime_Melee = 1.3
ENT.MeleeAttackDamage = GetConVar("sk_cets_advisor_dmg"):GetInt()
 
ENT.HasDeathCorpse = true
ENT.HasExtraMeleeAttackSounds = true

ENT.HasRangeAttack = false
ENT.AnimTbl_RangeAttack = ACT_RANGE_ATTACK1
ENT.RangeAttackProjectiles = "obj_vj_advisorspit"

ENT.RangeAttackAnimationFaceEnemy = true
ENT.RangeAttackMinDistance = 1
ENT.RangeAttackMaxDistance = 2500

ENT.TimeUntilRangeAttackProjectileRelease = 0.1
ENT.NextRangeAttackTime = 5
ENT.RangeAttackReps = 2
ENT.RangeAttackExtraTimers = {0.1, 0.2}
 
ENT.CanFlinch = false
 
ENT.LimitChaseDistance = true
ENT.LimitChaseDistance_Max = "UseRangeDistance"
ENT.LimitChaseDistance_Min = "UseRangeDistance"
 
ENT.HasItemDropsOnDeath = false
ENT.BreathSoundLevel = 75
ENT.AlertSoundLevel = 90
 
ENT.SoundTbl_Idle = {
	"npc/advisor/advisor_speak_idle.wav",
	"npc/advisor/aadvisor_idle.wav",
}
 
ENT.SoundTbl_CombatIdle = {
	"npc/advisor/advisor_speak1.wav",
	"npc/advisor/advisor_speak2.wav",
	"npc/advisor/advisor_speak3.wav",
	"npc/advisor/advisor_speak4.wav",
	"npc/advisor/advisor_speak5.wav",
	"npc/advisor/advisor_speak6.wav",
	"npc/advisor/advisor_speak7.wav",
}
 
ENT.SoundTbl_Alert = "npc/advisor/aadvisor_enemydetect.wav"
 
ENT.SoundTbl_Pain = {"npc/advisor/aadvisor_noenemy.wav", "npc/advisor/aadvisor_grab2.wav"}
 
ENT.SoundTbl_Death = {
	"npc/advisor/advisor_death1.wav",
	"npc/advisor/advisor_death2.wav",
	"npc/advisor/advisor_death3.wav",
}

ENT.HasBlackHoleAttack = true
ENT.BlackHoleParticle = "Advisor_Psychic_Shield_Idle"

ENT.BlackHolePropSearchRadius = 1024
ENT.BlackHoleMaxLevitationProps = 8
ENT.BlackHolePropMinMass = 0
ENT.BlackHolePropMaxMass = 250
ENT.BlackHolePropOrbitRadiusMin = 105
ENT.BlackHolePropOrbitRadiusMax = 185
ENT.BlackHolePropOrbitHeightMin = -32
ENT.BlackHolePropOrbitHeightMax = 32
ENT.BlackHolePropLiftScanInterval = 0.01
ENT.BlackHolePropThrowSpeed = 1024
ENT.BlackHolePropThrowInterval = 0.12
ENT.BlackHolePropThrowCooldown = 0.8
ENT.BlackHolePropTetherInterval = 0.10

ENT.HasBlackHoleShield = false	
ENT.ShieldEnrageHealth = 400
ENT.ShieldMaxHealth = 250	
ENT.ShieldDamageReduction = 1		   
ENT.ShieldBrokenDuration = 24		  
ENT.ShieldImpactParticle = "Advisor_Psychic_Shield_Impact"
ENT.ShieldIdleParticle = "Advisor_Psychic_Shield_Idle"
ENT.ShieldImpactEffectCooldown = 0.15   
ENT.ShieldActivateSensitivity = 175
ENT.ShieldHealPerSecond = 24
ENT.ShieldDamageScale = 0 

ENT.HasHealAllies = true
ENT.HealAlliesRadius = 1024			  
ENT.HealAlliesAmount = 10			  
ENT.HealAlliesInterval = 1
		
ENT.HasBlindAttack = true
ENT.BlindAttackRadius = 2048			
ENT.BlindAttackRequireLOS = true		
ENT.BlindAttackCooldownMin = 16
ENT.BlindAttackCooldownMax = 65
ENT.BlindDuration = 4				  
ENT.SlowDuration = 8					
ENT.SlowAmount = 0.5	
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Init()
	self:SetSpawnEffect(true)
	self:SetCollisionBounds(Vector(33, 33, 26), Vector(-33, -33, -30))
 
	self.BlackHoleActive = false
	self.BlackHoleEndTime = 0
	self.NextBlackHoleAttack = CurTime() + math.Rand(4, 6)
 
	self.NextHealAlliesTick = 0
	self.NextBlindAttack = CurTime() + math.Rand(4, 12)

	self.NextDestroyCombineBallTime = 0
 
	self.ShieldHealth = self.ShieldMaxHealth
	self.ShieldActive = false

	self.CurrentDamageReceivedAmount = 0
	self.NextDamageReceivedUpdate = CurTime()

	self.NextShieldHeal = CurTime()
	self.NextShieldImpactEffect = 0
 
	self.GravityAffectedPlayers = {}
	self.BlackHoleLevitationProps = {}
	self.NextBlackHolePropScan = 0
	self.BlackHolePropThrowing = false
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:TryActivateShield()
	if self.ShieldActive then return end
	if self.ShieldHealth < self.ShieldMaxHealth then return end
	if !self.HasBlackHoleShield then return end

	self.ShieldActive = true
	self:AddEFlags(EFL_NO_DISSOLVE)
	self.CanBleed = false

	ParticleEffectAttach(self.ShieldIdleParticle, PATTACH_ABSORIGIN_FOLLOW, self, 0)
	self:EmitSound("npc/advisor/advisor_blast6.wav", 90, math.random(90,110))
	self:SetRenderMode(RENDERMODE_TRANSALPHA)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:DeactivateShield()
	if not self.ShieldActive then return end

	self.ShieldActive = false
	self:RemoveEFlags(EFL_NO_DISSOLVE)
	self.CanBleed = true
	self:StopParticles()
	self:SetRenderMode(RENDERMODE_NORMAL)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:DestroyVisibleCombineBalls()
	for _, projectile in ipairs(ents.FindInSphere(self:GetPos(), 360)) do
		if not IsValid(projectile) or projectile.WillBeAdvisorThrown then continue end

		local class = string.lower(projectile:GetClass())

		if class == "rpg_missile" then
			if projectile.WillBeAdvisorThrown then continue end

			util.ParticleTracerEx("Advisor_Psychic_Beam_CETS_distort", self:GetPos(), projectile:GetPos(), false, self:EntIndex(), 0)

			projectile.WillBeAdvisorThrown = true

			local dmg = DamageInfo()
			dmg:SetDamage(25)
			dmg:SetDamageType(DMG_AIRBOAT)
			dmg:SetAttacker(self)
			dmg:SetInflictor(self)
		
			projectile:TakeDamageInfo(dmg)

			continue
		end

		local isCombineBall = class == "prop_combine_ball" or class == "obj_vj_cets_combineball"
		local isProjectile = string.find(class, "rocket", 1, true) or string.find(class, "missile", 1, true) or string.find(class, "rpg", 1, true) or string.find(class, "orb", 1, true)

		if not isCombineBall and not isProjectile then continue end

		local phys = projectile:GetPhysicsObject()
		if not IsValid(phys) or not phys:IsMotionEnabled() then continue end

		local target = projectile:GetOwner()

		if not IsValid(target) or not target:IsPlayer() then
			target = self:GetEnemy()
		end

		if not IsValid(target) or not target:IsPlayer() then continue end
		if not self:HasEnemyMemory(target) then continue end

		self:ClearGoal()

		projectile.WillBeAdvisorThrown = true
		self.IsDestroyingCombineBall = true

		phys:SetVelocity(vector_origin)
		phys:SetAngleVelocity(vector_origin)
		phys:Wake()

		util.ParticleTracerEx("Advisor_Psychic_Attack_CETS", self:GetPos(), projectile:GetPos(), false, self:EntIndex(), 0)
		ParticleEffect("Advisor_Psychic_Beam_CETS_balls", self:GetPos(), angle_zero)

		projectile:EmitSound("npc/advisor/advisor_blast6.wav", 100, math.random(90, 110))

		local capturedProjectile = projectile
		local capturedTarget = target

		timer.Simple(2, function()
			if not IsValid(self) then return end

			self.IsDestroyingCombineBall = nil

			if not IsValid(capturedProjectile) then return end
			if not IsValid(capturedTarget) then
				capturedTarget = self:GetEnemy()
			end

			if not IsValid(capturedTarget) or not capturedTarget:IsPlayer() then
				capturedProjectile.WillBeAdvisorThrown = nil
				return
			end

			local phys = capturedProjectile:GetPhysicsObject()
			if not IsValid(phys) then return end

			capturedProjectile:EmitSound("npc/advisor/advisor_blast1.wav", 100, math.random(90, 110))

			util.ParticleTracerEx("Advisor_Psychic_Beam_CETS_distort", self:GetPos(), capturedProjectile:GetPos(), false, self:EntIndex(), 0)

			local direction = (capturedTarget:WorldSpaceCenter() - capturedProjectile:WorldSpaceCenter()):GetNormalized()

			capturedProjectile:SetOwner(self)

			phys:EnableMotion(true)
			phys:Wake()
			phys:SetVelocity(direction * 4096)

			capturedProjectile:SetAngles(direction:Angle())
		end)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:RangeAttackProjPos(projectile)
	local attachmentID = self:LookupAttachment("mouth")

	if not attachmentID or attachmentID <= 0 then
		attachmentID = self:LookupAttachment("attach_mouth")
	end

	if attachmentID and attachmentID > 0 then
		local attachment = self:GetAttachment(attachmentID)

		if attachment then
			return attachment.Pos
		end
	end

	return self:WorldSpaceCenter() + self:GetForward() * 20 + self:GetUp() * 15
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnRangeAttack(status, enemy)
	if status == "Init" then
		ParticleEffectAttach("blood_advisor_shrapnel_impact", PATTACH_POINT_FOLLOW, self, 10)
		VJ_EmitSound(self,"ambient/water/water_spray" .. math.random(1, 3) .. ".wav",100, 40)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:RangeAttackProjVel(projectile)
	local enemy = self:GetEnemy()

	if not IsValid(enemy) then
		return self:GetForward() * 2048
	end

	local targetPos = enemy:WorldSpaceCenter() + enemy:GetVelocity() * 0.15
	local direction = (targetPos - projectile:GetPos()):GetNormalized()

	return direction * 2048
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnThink()
	if self:IsOnFire() then
		self.Bleeds = false
		self:TakeDamage(1)
	end
 
	if self.HasBlackHoleAttack then
		self:BlackHole_Think()
	end
 
	if self.HasHealAllies then
		self:HealAllies_Think()
	end
 
	if self.HasBlindAttack then
		self:BlindAttack_Think()
	end
 
	if not self.HasBlackHoleShield and self:Health() <= self.ShieldEnrageHealth then
		self.HasBlackHoleShield = true
	end

	if self.NextDestroyCombineBallTime < CurTime() then
		self:DestroyVisibleCombineBalls()
		self.NextDestroyCombineBallTime = CurTime() + 0.2
	end

	local enemy = self:GetEnemy()

	if self.HasBlackHoleShield && not self.ShieldActive && self:Health() <= (self:GetMaxHealth() * 0.5) && IsValid(enemy) then
		self:TryActivateShield()
	end

	if self.HasBlackHoleShield && not self.ShieldActive && self:Health() <= self.ShieldEnrageHealth then
		self.HasRangeAttack = true
	end

	if self.NextDamageReceivedUpdate < CurTime() then
		self.CurrentDamageReceivedAmount = 0
		self.NextDamageReceivedUpdate = CurTime() + 2
	end

	if !self.ShieldActive && self.NextShieldHeal < CurTime() && self.ShieldHealth < self.ShieldMaxHealth then
		self.ShieldHealth = math.min(self.ShieldHealth + self.ShieldHealPerSecond, self.ShieldMaxHealth)
		self.NextShieldHeal = CurTime() + 1
	end

	if self.ShieldActive && !IsValid(enemy) then
		self:DeactivateShield()
	end
end
----------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlackHole_Think()
	local enemy = self:GetEnemy()

	if self.BlackHoleActive then
		self:BlackHole_Pull()

		if CurTime() >= self.BlackHoleEndTime then
			self:BlackHole_Release()
		end

		return
	end

	if IsValid(enemy) and self:GetNPCState() == NPC_STATE_COMBAT and CurTime() >= self.NextBlackHoleAttack and self:GetPos():DistToSqr(enemy:GetPos()) > (512 * 512) then
		self:BlackHole_Start()
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlackHole_Start()
	if self.BlackHoleActive then return end

	self:BlackHole_DropLevitationProps()

	self.BlackHoleActive = true
	self.BlackHoleEndTime = CurTime() + 5
	self.NextBlackHolePropScan = 0

	local tr = util.TraceLine({
		start = self:GetPos(),
		endpos = self:GetPos() - Vector(0, 0, 2048),
		filter = self,
		mask = MASK_SOLID
	})

	self.BlackHoleEffectPos = tr.Hit and (tr.HitPos + Vector(0, 0, 2)) or self:GetPos()

	ParticleEffect("derbis_particle_c1", self.BlackHoleEffectPos, angle_zero)

	self:EmitSound("npc/advisor/advisorheadvx0" .. math.random(1, 6) .. ".wav", 90, 100)
	self.BlackHoleAnchor = ents.Create("info_target")

	if IsValid(self.BlackHoleAnchor) then
		self.BlackHoleAnchor:SetPos(self.BlackHoleEffectPos)
		self.BlackHoleAnchor:Spawn()
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlackHole_CanSee(ent)
	if not IsValid(ent) then return false end

	local points = {ent:GetPos(), ent:WorldSpaceCenter(), ent:GetPos() + Vector(0, 0, ent:OBBMaxs().z)}
	local startPos = self:WorldSpaceCenter()

	for _, pos in ipairs(points) do
		local tr = util.TraceLine({
			start = startPos,
			endpos = pos,
			filter = {self, ent},
			mask = MASK_SOLID
		})

		if not tr.Hit then return true end
	end

	return false
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlackHole_IsLevitatableProp(ent)
	if not IsValid(ent) or ent == self or ent:IsWorld() then return false end
	if ent:IsPlayer() or ent:IsNPC() or ent:IsVehicle() or ent:IsWeapon() then return false end
	if IsValid(ent:GetParent()) then return false end

	local class = string.lower(ent:GetClass())
	if class == "prop_combine_ball" then return false end
	if class == "prop_dynamic" then return false end
	if class == "prop_dynamic_ornament" then return false end
	if class == "prop_dynamic_override" then return false end

	local isProp = string.sub(class, 1, 5) == "prop_"
	local isProjectile = string.find(class, "grenade", 1, true) or string.find(class, "projectile", 1, true) or string.find(class, "extractor", 1, true) or string.find(class, "bionade", 1, true) or string.find(class, "moly", 1, true) or string.find(class, "hecxtrac", 1, true)

	if not isProp and not isProjectile then return false end

	local totalMass = 0

	if ent:GetClass() == "prop_ragdoll" then
		for i = 0, ent:GetPhysicsObjectCount() - 1 do
			local phys = ent:GetPhysicsObjectNum(i)

			if IsValid(phys) and phys:IsMotionEnabled() then
				totalMass = totalMass + phys:GetMass()
			end
		end
	else
		local phys = ent:GetPhysicsObject()
		if not IsValid(phys) or not phys:IsMotionEnabled() then return false end
		totalMass = phys:GetMass()
	end

	local isRagdoll = ent:IsRagdoll() or ent:GetPhysicsObjectCount() > 1

	if not isRagdoll then
		if totalMass < self.BlackHolePropMinMass or totalMass > self.BlackHolePropMaxMass then
			return false
		end
	end

	return true
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlackHole_GetPropOrbitPosition(data)
	local now = CurTime()
	local angle = math.rad(now * 42 + data.Phase)

	local radius = data.Radius + math.sin(now * 1.7 + data.Phase) * 8
	local bob = math.sin(now * 2.4 + data.Phase) * 12
	local orbitCenter = self:WorldSpaceCenter() + Vector(0, 0, 0)

	return orbitCenter + Vector(math.cos(angle) * radius, math.sin(angle) * radius, data.Height + bob)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlackHole_AddLevitationProp(ent)
	if not self:BlackHole_IsLevitatableProp(ent) then return false end
	if self.BlackHoleLevitationProps[ent] then return true end

	local count = table.Count(self.BlackHoleLevitationProps)
	if count >= self.BlackHoleMaxLevitationProps then return false end

	local phys = ent:GetPhysicsObject()
	if not IsValid(phys) then return false end

	local data = {
		Phys = phys,
		Phase = (count * (360 / math.max(self.BlackHoleMaxLevitationProps, 1))) + math.Rand(-12, 12),

		Radius = math.Rand( self.BlackHolePropOrbitRadiusMin, self.BlackHolePropOrbitRadiusMax),
		Height = math.Rand(self.BlackHolePropOrbitHeightMin, self.BlackHolePropOrbitHeightMax),

		NextControl = 0,
		NextTether = 0,

		RotationSpeed = Angle(math.Rand(-190, 190), math.Rand(-190, 190), math.Rand(-190, 190)),
		RotationAngle = ent:GetAngles()
	}

	self.BlackHoleLevitationProps[ent] = data
	ent.BlackHoleLevitationAdvisor = self

	phys:Wake()
	phys:SetDamping(0.8, 1.5)

	return true
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlackHole_RestorePropPhysics(ent, data)
	if not IsValid(ent) then return end

	local phys = data and IsValid(data.Phys) and data.Phys or ent:GetPhysicsObject()

	if IsValid(phys) then
		if data and data.OriginalMotion ~= nil then
			phys:EnableMotion(data.OriginalMotion)
		else
			phys:EnableMotion(true)
		end

		if data and data.OriginalGravity ~= nil then
			phys:EnableGravity(data.OriginalGravity)
		else
			phys:EnableGravity(true)
		end

		phys:SetDamping(data and data.OriginalLinearDamping or 0, data and data.OriginalAngularDamping or 0)
		phys:Wake()
	end

	if ent.BlackHoleLevitationAdvisor == self then
		ent.BlackHoleLevitationAdvisor = nil
	end

	ent:StopParticles()
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlackHole_UpdateLevitationProps()
	local now = CurTime()
	local delta = math.max(FrameTime(), 0.01)

	for ent, data in pairs(self.BlackHoleLevitationProps) do
		local phys = data.Phys

		if not IsValid(ent) or not IsValid(phys) or ent.BlackHoleLevitationAdvisor ~= self then
			self.BlackHoleLevitationProps[ent] = nil
			continue
		end

		if not phys:IsMotionEnabled() then
			phys:EnableMotion(true)
		end

		phys:Wake()

		local targetCenter = self:BlackHole_GetPropOrbitPosition(data)
		local rotationSpeed = data.RotationSpeed

		data.RotationAngle = data.RotationAngle + Angle(rotationSpeed.p * delta, rotationSpeed.y * delta, rotationSpeed.r * delta)

		local targetAng = data.RotationAngle
		local localCenter = ent:WorldToLocal(ent:WorldSpaceCenter())
		local targetPos = targetCenter - targetAng:Forward() * localCenter.x - targetAng:Right() * localCenter.y - targetAng:Up() * localCenter.z

		phys:ComputeShadowControl({
			secondstoarrive = 0.22,
			pos = targetPos,
			angle = targetAng,

			maxangular = 1800,
			maxangulardamp = 10000,
			maxspeed = 1400,
			maxspeeddamp = 10000,

			dampfactor = 0.8,
			teleportdistance = 0,
			deltatime = delta
		})

		if now >= (data.NextTether or 0) then
			data.NextTether = now + math.max(self.BlackHolePropTetherInterval or 0.1, 0.05)
			util.ParticleTracerEx("Advisor_Psychic_Beam_CETS", self:WorldSpaceCenter(), ent:WorldSpaceCenter(), false, self:EntIndex(), 0)
		end
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlackHole_Pull()
	local center = self:GetPos()

	self.BlackHoleGrabbedEntities = self.BlackHoleGrabbedEntities or {}

	if CurTime() >= self.NextBlackHolePropScan then
		self.NextBlackHolePropScan = CurTime() + self.BlackHolePropLiftScanInterval

		local grabbedThisScan = {}

		for _, ent in ipairs(ents.FindInSphere(center, self.BlackHolePropSearchRadius)) do
			if not IsValid(ent) or ent == self or ent:IsWorld() then continue end
			if IsValid(ent:GetParent()) then continue end
			if not self:BlackHole_CanSee(ent) then continue end

			if ent:IsNPC() then

				if ent:Health() <= 0 then continue end

			elseif ent:IsPlayer() then
				if not ent:Alive() then continue end

				if not self.GravityAffectedPlayers[ent] then
					self.GravityAffectedPlayers[ent] = ent:GetGravity()
				end

				ent:SetGravity(0)
			else
				self:BlackHole_AddLevitationProp(ent)
				continue
			end

			grabbedThisScan[ent] = true

			if not self.BlackHoleGrabbedEntities[ent] then
				util.ParticleTracerEx("Advisor_Psychic_Beam_CETS_entities", self:WorldSpaceCenter(), ent:GetPos(), false, self:EntIndex(), 0)

				self.BlackHoleGrabbedEntities[ent] = true
			end

			local targetPos = self:WorldSpaceCenter() + self:GetForward() * (self.MeleeAttackDistance - 10) + self:GetUp() * 16
			local delta = targetPos - ent:WorldSpaceCenter()
			local distance = delta:Length()

			if distance > 5 then
				delta:Normalize()

				ent:SetGroundEntity(NULL)

				local pullStrength = math.Clamp(distance * 0.4, 50, 180)
				local velocity = delta * pullStrength

				velocity = velocity - ent:GetVelocity() * 0.5

				ent:SetVelocity(velocity)
			end
		end

		for ent in pairs(self.BlackHoleGrabbedEntities) do
			if not grabbedThisScan[ent] then
				self.BlackHoleGrabbedEntities[ent] = nil
			end
		end
	end

	self:BlackHole_UpdateLevitationProps()
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlackHole_RestoreGravity()
	for ply, oldGravity in pairs(self.GravityAffectedPlayers or {}) do
		if IsValid(ply) then
			ply:SetGravity(oldGravity)
		end
	end

	self.GravityAffectedPlayers = {}
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlackHole_DropLevitationProps()
	local held = self.BlackHoleLevitationProps or {}
	self.BlackHoleLevitationProps = {}

	for ent, data in pairs(held) do
		if IsValid(ent) then
			self:BlackHole_RestorePropPhysics(ent, data)
		end
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlackHole_ThrowLevitationProps()
	local held = self.BlackHoleLevitationProps or {}
	self.BlackHoleLevitationProps = {}
	local throwIndex = 0

	for ent, data in pairs(held) do
		if not IsValid(ent) then continue end

	ParticleEffect("Advisor_Psychic_Blast_CETS", self:GetPos(), Angle( 0, 0, 0 ))

		local phys = IsValid(data.Phys) and data.Phys or ent:GetPhysicsObject()
		if ent.BlackHoleLevitationAdvisor == self then ent.BlackHoleLevitationAdvisor = nil end
		ent:StopParticles()
		if not IsValid(phys) then continue end

		throwIndex = throwIndex + 1
		local delay = (throwIndex - 1) * math.max(self.BlackHolePropThrowInterval or 0.12, 0)
		local throwSpeed = self.BlackHolePropThrowSpeed or 1250
		local token = (ent.BlackHoleThrowToken or 0) + 1
		ent.BlackHoleThrowToken = token

		if data.OriginalMotion ~= false then phys:EnableMotion(true) end
		if data.OriginalGravity ~= nil then phys:EnableGravity(data.OriginalGravity) end
		phys:SetDamping(data.OriginalLinearDamping or 0, data.OriginalAngularDamping or 0)
		phys:Wake()

		timer.Simple(delay, function()
			if not IsValid(ent) or not IsValid(phys) then return end
			if ent.BlackHoleThrowToken ~= token then return end
			if IsValid(ent.BlackHoleLevitationAdvisor) then return end

			local targetPos

			if IsValid(self) and IsValid(self:GetEnemy()) then
				local target = self:GetEnemy()
				targetPos = target:WorldSpaceCenter() + target:GetVelocity() * 0.25 + Vector(0, 0, 90)

			elseif IsValid(self) then
				targetPos = self:WorldSpaceCenter() + self:GetForward() * 1200
			else
				targetPos = ent:WorldSpaceCenter() + Vector(0, 0, 256)
			end

			local direction = targetPos - ent:WorldSpaceCenter()

			if direction:LengthSqr() < 1 then direction = Vector(0, 0, 1) end
			direction:Normalize()

			if not phys:IsMotionEnabled() then phys:EnableMotion(true) end

			phys:Wake()
			phys:SetVelocity(direction * throwSpeed)
			phys:AddAngleVelocity(VectorRand() * 180)

			ent:EmitSound("npc/advisor/advisor_blast1.wav", 75, math.random(95, 110))
		end)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlackHole_Release()
	if not self.BlackHoleActive then return end

	local center = self:GetPos()
	local heldProps = self.BlackHoleLevitationProps or {}
	local heldLookup = {}

	for ent in pairs(heldProps) do
		heldLookup[ent] = true
	end

	if IsValid(self.BlackHoleAnchor) then
		self.BlackHoleAnchor:StopParticles()
		self.BlackHoleAnchor:Remove()
		self.BlackHoleAnchor = nil
	end

	if IsValid(self.BlackHoleAnchor1) then
		self.BlackHoleAnchor1:StopParticles()
		self.BlackHoleAnchor1:Remove()
		self.BlackHoleAnchor1 = nil
	end

	self.BlackHoleEffectPos = nil
	self:BlackHole_ThrowLevitationProps()

	for _, ent in ipairs(ents.FindInSphere(center, 512)) do
		if not IsValid(ent) or ent == self or ent:IsWorld() then continue end
		if heldLookup[ent] then continue end

		if ent:IsNPC() and self:Disposition(ent) == D_LI then
			continue
		end

		local diff = ent:WorldSpaceCenter() - self:WorldSpaceCenter()
		local distance = diff:Length()

		local direction

		if distance > 1 then
			direction = diff / distance
		else
			direction = VectorRand()
		end

		if ent:IsPlayer() or ent:IsNPC() then
			if ent:IsPlayer() and not ent:Alive() then continue end
			if ent:IsNPC() and ent:Health() <= 0 then continue end

			ent:SetGroundEntity(NULL)
			ent:SetVelocity(direction * 500 + Vector(0, 0, 150))

			local dmg = DamageInfo()
			dmg:SetDamage(5)
			dmg:SetAttacker(self)
			dmg:SetInflictor(self)
			dmg:SetDamageType(DMG_GENERIC)
			dmg:SetDamageCustom(657416)
			dmg:SetDamagePosition(ent:WorldSpaceCenter())

			ent:TakeDamageInfo(dmg)
			ent:EmitSound("hl1/items/inv1.wav", 70, 60)
		else
			local phys = ent:GetPhysicsObject()

			if IsValid(phys) and phys:IsMotionEnabled() then
				phys:Wake()
				phys:ApplyForceCenter(direction * 4096 * phys:GetMass())
			end
		end
	end

	self:BlackHole_RestoreGravity()

	self:EmitSound("npc/advisor/advisor_pushback.wav", 90, 100)

	self.BlackHoleActive = false
	self.NextBlackHoleAttack = CurTime() + math.Rand(4, 6)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:HealAllies_Think()
	if CurTime() < self.NextHealAlliesTick then return end
	self.NextHealAlliesTick = CurTime() + self.HealAlliesInterval
 
	local center = self:GetPos()
 
	for _, ent in ipairs(ents.FindInSphere(center, self.HealAlliesRadius)) do
		if ent == self then continue end
		if not ent:IsNPC() then continue end
		if self:Disposition(ent) ~= D_LI then continue end -- only heal allies
		if not ent:Health() or ent:Health() >= ent:GetMaxHealth() then continue end
 
		util.ParticleTracerEx("Advisor_Psychic_Beam_CETS_Heal", self:WorldSpaceCenter(), ent:WorldSpaceCenter(), false, self:EntIndex(), 0)

		self:EmitSound("npc/advisor/aadvisor_grab.wav", 60, 100)

		ent:EmitSound("player/paint/player_enter_jump_paint_01.wav", 100, 70)
		ent:SetHealth(math.min(ent:GetMaxHealth(), ent:Health() + self.HealAlliesAmount))
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlindAttack_Think()
	if self.BlackHoleActive then return end -- don't overlap with the black hole attack
	if CurTime() < self.NextBlindAttack then return end
 
	local enemy = self:GetEnemy()
	if not (IsValid(enemy) and self:GetNPCState() == NPC_STATE_COMBAT) then return end
 
	self:BlindAttack_Start()
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:BlindAttack_Start()
	self.NextBlindAttack = CurTime() + math.Rand(self.BlindAttackCooldownMin, self.BlindAttackCooldownMax)
 
	for _, ply in ipairs(player.GetAll()) do
		if not IsValid(ply) or not ply:Alive() then continue end
		if ply:GetPos():Distance(self:GetPos()) > self.BlindAttackRadius then continue end

		ply:EmitSound("hl1/discreturn.wav", 90, 100)
 		util.ParticleTracerEx("Advisor_Psychic_Attack_CETS", self:GetPos(), ply:GetPos(), false, self:EntIndex(), 0)

		if self.BlindAttackRequireLOS then
			local tr = util.TraceLine({
				start = self:EyePos(),
				endpos = ply:EyePos(),
				filter = {self, ply},
				mask = MASK_OPAQUE,
			})

			if tr.Hit then continue end
		end

		util.ParticleTracerEx("Advisor_Psychic_Attack_CETS", self:WorldSpaceCenter(), ply:WorldSpaceCenter(), false, self:EntIndex(), 0)
 		ply:ScreenFade(SCREENFADE.IN, Color(255, 255, 255, 255), self.BlindDuration, 0)

		timer.Simple(self.BlindDuration, function() 
			if IsValid(self) && IsValid(ply) then

			local dmg = DamageInfo()
			dmg:SetDamage(0)
			dmg:SetAttacker(self)
			dmg:SetInflictor(self)
			dmg:SetDamageType(DMG_GENERIC)
			dmg:SetDamageCustom(657416)
			dmg:SetDamagePosition(ply:GetPos())

			ply:TakeDamageInfo(dmg)
			ply:EmitSound("hl1/items/inv1.wav", 70, 60)

			end
		end)

 
		ply:SetLaggedMovementValue(self.SlowAmount)
 
		local timerName = "AdvisorNPC_UnSlow_" .. self:EntIndex() .. "_" .. ply:EntIndex()

		timer.Create(timerName, self.SlowDuration, 1, function()
			if IsValid(ply) then
				ply:SetLaggedMovementValue(1)
			end
		end)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnTakeDamage_BeforeDamage(dmginfo, hitgroup)
	if dmginfo:IsDamageType(DMG_CRUSH) then
		dmginfo:SetDamage(0)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnTakeDamage(dmginfo)
	local attacker = dmginfo:GetAttacker()

	if IsValid(attacker) then
		if attacker:IsPlayer() then
			self.CurrentDamageReceivedAmount =
				self.CurrentDamageReceivedAmount + dmginfo:GetDamage() * 0.5
		else
			self.CurrentDamageReceivedAmount =
				self.CurrentDamageReceivedAmount + dmginfo:GetDamage()
		end
	end

	if self.ShieldActive then
		self:EmitSound("npc/mortar/laser_fire.wav", 90, math.random(80,160))
		ParticleEffectAttach("Advisor_Psychic_Shield_hit_center_CETS", PATTACH_ABSORIGIN_FOLLOW, self, 0)

		if CurTime() >= self.NextShieldImpactEffect then
			self.NextShieldImpactEffect = CurTime() + self.ShieldImpactEffectCooldown

			local hitPos = dmginfo:GetDamagePosition()
			if hitPos == vector_origin then
				hitPos = self:GetPos()
			end
		end

		self.ShieldHealth = math.Clamp(self.ShieldHealth - dmginfo:GetDamage(), 0, self.ShieldMaxHealth)

		if self.ShieldHealth <= 0 then
			self:DeactivateShield()
			self:EmitSound("npc/advisor/advisor_blast1.wav", 90, math.random(110,130))
		end

		if self.ShieldActive then
			dmginfo:ScaleDamage(self.ShieldDamageScale)
		end

	end

	self.BaseClass.OnTakeDamage(self, dmginfo)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnRemove()
	self:EmitSound( "NPC_Vortigaunt.ZapPowerup", 100, 150, 1, CHAN_AUTO, SND_STOP )
	self:BlackHole_RestoreGravity()
	self:BlackHole_DropLevitationProps()
	if IsValid(self.BlackHoleAnchor) then self.BlackHoleAnchor:Remove() end
	if IsValid(self.BlackHoleAnchor1) then self.BlackHoleAnchor1:Remove() end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnCreateDeathCorpse(dmginfo, hitgroup, corpse)
	if not IsValid(corpse) then return end

	local timerName = "CETS_AdvisorCorpseSeizure_" .. corpse:EntIndex()

	timer.Create(timerName, 0.1, 20, function()
		if not IsValid(corpse) then
		timer.Remove(timerName)
		return
	end

	for i = 0, corpse:GetPhysicsObjectCount() - 1 do
		local phys = corpse:GetPhysicsObjectNum(i)
			if IsValid(phys) then
				phys:Wake()
				phys:AddVelocity(VectorRand() * math.Rand(64, 128))
				phys:AddAngleVelocity(VectorRand() * math.Rand(60, 140))
			end
		end
	end)
end
