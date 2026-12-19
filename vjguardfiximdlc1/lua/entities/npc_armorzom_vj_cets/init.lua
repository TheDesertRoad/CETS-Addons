AddCSLuaFile("shared.lua")
include("shared.lua")
/*-----------------------------------------------
	*** Copyright (c) 2012-2026 by DrVrej, All rights reserved. ***
	No parts of this code or any of its contents may be reproduced, copied, modified or adapted,
	without the prior written consent of the author, unless otherwise indicated for stand-alone materials.
-----------------------------------------------*/
ENT.Model = {"models/Zombie/classic_armored.mdl"}
ENT.VJ_NPC_Class = {"CLASS_ZOMBIE"}
ENT.StartHealth = 75
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.SightDistance = 10000
ENT.Sightangle = 80
ENT.TurningSpeed = 20
ENT.HullType = HULL_HUMAN
ENT.TimeUntilEnemyLost = 5000
ENT.LastSeenEnemyTimeUntilReset = 1000
ENT.InvestigateSoundDistance = 100
ENT.CanChatMessage = false
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.AttackProps = true
ENT.PushProps = true
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.BloodColor = "Yellow"
ENT.BloodParticle = "blood_impact_zombie_01"
ENT.BloodDecalUseGMod = true
ENT.HasBloodParticle = true
ENT.HasBloodPool = false

ENT.DeathCorpseCollisionType = COLLISION_GROUP_DEBRIS
ENT.DeathCorpseApplyForce = true
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.MeleeAttackDistance = 35
ENT.MeleeAttackDamageDistance = 65
ENT.TimeUntilNextMeleeAttack = 1.3
ENT.HasMeleeAttackKnockBack = true
ENT.MeleeAttackKnockBack_Forward1 = 200
ENT.MeleeAttackKnockBack_Forward2 = 230

ENT.CanFlinch = true
ENT.FlinchChance = 8
ENT.FlinchCooldown = 3
ENT.AnimTbl_Flinch = ACT_FLINCH_PHYSICS

ENT.FlinchHitGroupMap = {
	{HitGroup = HITGROUP_HEAD, Animation = "vjges_flinch_head"},
	{HitGroup = HITGROUP_CHEST, Animation = "vjges_flinch_chest"},
	{HitGroup = HITGROUP_LEFTARM, Animation = "vjges_flinch_leftArm"},
	{HitGroup = HITGROUP_RIGHTARM, Animation = "vjges_flinch_rightArm"},
	{HitGroup = HITGROUP_LEFTLEG, Animation = ACT_FLINCH_LEFTLEG},
	{HitGroup = HITGROUP_RIGHTLEG, Animation = ACT_FLINCH_RIGHTLEG}
}

ENT.FootStepTimeWalk = 0.5

ENT.SoundTbl_FootStep = {
	"npc/zombie/foot1.wav",
	"npc/zombie/foot2.wav",
	"npc/zombie/foot3.wav",
	"npc/zombie/foot_slide1.wav",
	"npc/zombie/foot_slide2.wav",
	"npc/zombie/foot_slide3.wav"
}

ENT.SoundTbl_Idle = {
	"npc/zombie/zombie_voice_idle1.wav",
	"npc/zombie/zombie_voice_idle2.wav",
	"npc/zombie/zombie_voice_idle3.wav",
	"npc/zombie/zombie_voice_idle4.wav",
	"npc/zombie/zombie_voice_idle5.wav",
	"npc/zombie/zombie_voice_idle6.wav",
	"npc/zombie/zombie_voice_idle7.wav",
	"npc/zombie/zombie_voice_idle8.wav",
	"npc/zombie/zombie_voice_idle9.wav",
	"npc/zombie/zombie_voice_idle10.wav",
	"npc/zombie/zombie_voice_idle11.wav",
	"npc/zombie/zombie_voice_idle12.wav",
	"npc/zombie/zombie_voice_idle13.wav",
	"npc/zombie/zombie_voice_idle14.wav"
}

ENT.SoundTbl_Alert = {
	"npc/zombie/zombie_alert1.wav",
	"npc/zombie/zombie_alert2.wav",
	"npc/zombie/zombie_alert3.wav"
}

ENT.SoundTbl_MeleeAttack = {
	"npc/zombie/claw_strike1.wav",
	"npc/zombie/claw_strike2.wav",
	"npc/zombie/claw_strike3.wav"
}

ENT.SoundTbl_MeleeAttackMiss = {
	"npc/zombie/claw_miss1.wav",
	"npc/zombie/claw_miss2.wav"
}

ENT.SoundTbl_Pain = {
	"npc/zombie/zombie_pain1.wav",
	"npc/zombie/zombie_pain2.wav",
	"npc/zombie/zombie_pain3.wav",
	"npc/zombie/zombie_pain4.wav",
	"npc/zombie/zombie_pain5.wav",
	"npc/zombie/zombie_pain6.wav"
}

ENT.SoundTbl_Death = {
	"npc/zombie/zombie_die1.wav",
	"npc/zombie/zombie_die2.wav",
	"npc/zombie/zombie_die3.wav"
}

ENT.ImOnFire = 0
ENT.ReleaseHead = false

ENT.CanGib = true
ENT.CanGibOnDeath = true
ENT.GibOnDeathFilter = false
ENT.HasGibOnDeathSounds = false
ENT.HasGibOnDeathEffects = false

ENT.HeadcrabZombie_HeadcrabBodygroup = 1
ENT.HeadcrabZombie_TorsoHeadcrabBodygroup = 1

ENT.HeadcrabZombie_EnableChoppedDeath = true
ENT.HeadcrabZombie_LegsModel = "models/zombie/classic_legs.mdl"
ENT.HeadcrabZombie_TorsoModel = "models/Zombie/classic_torso_armored.mdl"
ENT.HeadcrabZombie_HeadcrabClass = "npc_armorhead_vj_cets"
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Init()
	self:SetSpawnEffect(true)

	if self:GetNumBodyGroups() > self.HeadcrabZombie_HeadcrabBodygroup then
		self:SetBodygroup(self.HeadcrabZombie_HeadcrabBodygroup, 1)
	end

	self.BlackAmount = 0
	self.ImOnFire = 0
	self.ReleaseHead = false

	self.HeadcrabZombie_Chopped = false
	self.HeadcrabZombie_ChoppedGibsCreated = false
	self.HeadcrabZombie_DeathHandled = false

	self.HeadcrabZombie_BurnStartTime = nil
	self.HeadcrabZombie_BurnDamageDone = false

	self.HeadcrabZombie_OriginalPainSounds = self.SoundTbl_Pain
	self.HeadcrabZombie_OriginalCanFlinch = self.CanFlinch
	self.HeadcrabZombie_OriginalBleeds = self.Bleeds
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:TranslateActivity(act)
	if act == ACT_IDLE then
		if self:IsOnFire() then
			return ACT_IDLE_ON_FIRE
		end
	elseif (act == ACT_RUN or act == ACT_WALK) && self:IsOnFire() then
		return ACT_WALK_ON_FIRE
	end

	return act
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnMeleeAttack(status, enemy)
	self:StopFireSound()
	self.HasIdleSounds = true

	if status == "Init" then
		local randRange = math.random(1, 2)

		if randRange == 1 then
			self.MeleeAttackDamage = 10
			self.AnimTbl_MeleeAttack = {"attacka", "attackb", "attackc", "attackd"}
			self.TimeUntilMeleeAttackDamage = 0.8
			self.SoundTbl_BeforeMeleeAttack = {"npc/zombie/zo_attack2.wav"}
		else
			self.MeleeAttackDamage = 25
			self.AnimTbl_MeleeAttack = {"attacke", "attackf"}
			self.TimeUntilMeleeAttackDamage = 0.9
			self.SoundTbl_BeforeMeleeAttack = {"npc/zombie/zo_attack1.wav"}
		end
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:StartFireSound()
	if self.ImOnFire == 0 then
		self:EmitSound("npc/zombie/moan_loop" .. math.random(1, 3) .. ".wav", 90, math.random(100, 120))
		self.ImOnFire = 1
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:StopFireSound()
	if not IsValid(self) then return end

	self:StopSound("npc/zombie/moan_loop1.wav")
	self:StopSound("npc/zombie/moan_loop2.wav")
	self:StopSound("npc/zombie/moan_loop3.wav")
	self.ImOnFire = 0
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnThink()
	if self:IsOnFire() then
		if not self.HeadcrabZombie_BurnStartTime then
			self.HeadcrabZombie_BurnStartTime = CurTime()
			self.HeadcrabZombie_BurnDamageDone = false
		end

		self.SoundTbl_Pain = false
		self.CanFlinch = false
		self.Bleeds = false
		self.HasIdleSounds = false

		self:StartFireSound()
		self.BlackAmount = math.min((self.BlackAmount or 0) + FrameTime() * 0.6, 1)

		if not self.HeadcrabZombie_BurnDamageDone && CurTime() >= self.HeadcrabZombie_BurnStartTime + 6 then
			self.HeadcrabZombie_BurnDamageDone = true
			self:TakeDamage(math.max(self:Health(), self:GetMaxHealth()), self, self)
		end
	else
		if self.HeadcrabZombie_BurnStartTime then
			self.HeadcrabZombie_BurnStartTime = nil
			self.HeadcrabZombie_BurnDamageDone = false

			self.SoundTbl_Pain = self.HeadcrabZombie_OriginalPainSounds
			self.CanFlinch = self.HeadcrabZombie_OriginalCanFlinch
			if self.HeadcrabZombie_OriginalBleeds ~= nil then
				self.Bleeds = self.HeadcrabZombie_OriginalBleeds
			end
		end

		self:StopFireSound()
		self.HasIdleSounds = true
	end

	local value = math.Round(Lerp(self.BlackAmount or 0, 255, 90))
	self:SetColor(Color(value, value, value, 255))
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnAlert(ent)
	if math.random(1, 5) == 1 then
		if self.VJ_ACT_PLAYACTIVITY then
			self:VJ_ACT_PLAYACTIVITY("Tantrum", true, 1, false)
		elseif self.PlayAnim then
			self:PlayAnim("Tantrum", true, 1, false)
		end
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:HeadcrabZombie_IsSquashed(dmginfo)
	if not dmginfo then return false end
	if bit.band(dmginfo:GetDamageType(), DMG_CRUSH) == 0 then return false end

	local inflictor = dmginfo:GetInflictor()
	if not IsValid(inflictor) then return false end

	local phys = inflictor:GetPhysicsObject()
	if not IsValid(phys) or phys:GetMass() < 300 then return false end

	return inflictor:WorldSpaceCenter().z > self:EyePos().z
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:HeadcrabZombie_CalcDeathForceVector(dmginfo)
	local force = dmginfo:GetDamageForce()
	if force:LengthSqr() > 0 then
		return Vector(force.x * 0.1, force.y * 0.1, force.z * 0.1)
	end

	local source = dmginfo:GetInflictor()
	if not IsValid(source) then
		source = dmginfo:GetAttacker()
	end

	if IsValid(source) then
		local direction = self:WorldSpaceCenter() - source:WorldSpaceCenter()
		if direction:LengthSqr() > 0 then
			direction:Normalize()
			return direction * dmginfo:GetDamage() * 100
		end
	end

	return Vector(0, 0, 0)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:HeadcrabZombie_CreateRagGib(model, pos, ang, velocity, fadeTime, isTorso, headcrabWasReleased)
	if not SERVER then return nil end
	if not isstring(model) or not util.IsValidModel(model) then
		return nil
	end

	local gib = ents.Create("prop_ragdoll")
	if not IsValid(gib) then return nil end

	gib:SetModel(model)
	gib:SetPos(pos)
	gib:SetAngles(ang)
	gib:SetSkin(math.min(self:GetSkin(), math.max(gib:SkinCount() - 1, 0)))
	gib:SetColor(self:GetColor())
	gib:SetMaterial(self:GetMaterial())
	gib:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
	gib:Spawn()
	gib:Activate()

	for i = 0, gib:GetPhysicsObjectCount() - 1 do
		local phys = gib:GetPhysicsObjectNum(i)

		if IsValid(phys) then
			phys:Wake()
			phys:AddVelocity(VectorRand() * math.Rand(512, 2048))
			phys:AddAngleVelocity(VectorRand() * math.Rand(512, 2048))
		end
	end

	if not IsValid(gib) then return nil end

	if isTorso && self.HeadcrabZombie_TorsoHeadcrabBodygroup ~= nil then
		local torsoBG = self.HeadcrabZombie_TorsoHeadcrabBodygroup
		if gib:GetNumBodyGroups() > torsoBG then
			gib:SetBodygroup(torsoBG, headcrabWasReleased && 0 or 1)
		end
	end

	gib:SetOwner(self)

	local physCount = gib:GetPhysicsObjectCount()
	for i = 0, physCount - 1 do
		local phys = gib:GetPhysicsObjectNum(i)
		if IsValid(phys) then
			phys:Wake()
			phys:SetVelocity(velocity)
		end
	end

	if fadeTime && fadeTime > 0 then
		SafeRemoveEntityDelayed(gib, fadeTime)
	end

	return gib
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:HeadcrabZombie_SpawnChoppedBlood()
	if not SERVER then return end

	local center = self:WorldSpaceCenter()

	for i = 1, 4 do
		local effect = EffectData()
		effect:SetOrigin(center + Vector(math.Rand(-12, 12), math.Rand(-12, 12), math.Rand(-4, 16)))
		effect:SetNormal(Vector(0, 0, -1))
		effect:SetColor(BLOOD_COLOR_YELLOW)
		effect:SetScale(1)
		effect:SetMagnitude(50)
		util.Effect("bloodspray", effect, true, true)
	end

	for i = 1, 4 do
		local direction = Vector(math.Rand(-1, 1), math.Rand(-1, 1), 0)
		if direction:LengthSqr() > 0 then
			direction:Normalize()
		else
			direction = Vector(0, 1, 0)
		end

		local effect = EffectData()
		effect:SetOrigin(center + Vector(math.Rand(-12, 12), math.Rand(-12, 12), math.Rand(-4, 16)))
		effect:SetNormal(direction)
		effect:SetColor(BLOOD_COLOR_YELLOW)
		effect:SetScale(1)
		effect:SetMagnitude(1)
		util.Effect("BloodImpact", effect, true, true)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:HeadcrabZombie_ReleaseChoppedHeadcrab(forceVector)
	if not SERVER then return false end

	local bodygroup = self.HeadcrabZombie_HeadcrabBodygroup or 1
	local hasHeadcrab = self:GetNumBodyGroups() > bodygroup && self:GetBodygroup(bodygroup) ~= 0
	if not hasHeadcrab then
		self.ReleaseHead = false
		return false
	end

	self:SetBodygroup(bodygroup, 0)

	self.ReleaseHead = false
	if math.random(1, 2) ~= 1 then return false end

	local crabClass = self.HeadcrabZombie_HeadcrabClass
	if not isstring(crabClass) or crabClass == "" then return false end

	local crab = ents.Create(crabClass)
	if not IsValid(crab) then
		return false
	end

	crab:SetPos(self:EyePos())
	crab:SetAngles(self:GetAngles())
	crab:SetOwner(self)
	crab:Spawn()
	crab:Activate()

	if not IsValid(crab) then return false end

	local launchVelocity = forceVector * 0.005
	if crab:GetMoveType() == MOVETYPE_VPHYSICS then
		local phys = crab:GetPhysicsObject()
		if IsValid(phys) then
			phys:Wake()
			phys:SetVelocity(launchVelocity)
		end
	else
		crab:SetVelocity(launchVelocity)
	end

	self.Headcrab = crab
	self.ReleaseHead = true
	return true
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:HeadcrabZombie_DieChopped(dmginfo)
	if not SERVER or not IsValid(self) then return false end
	if self.HeadcrabZombie_ChoppedGibsCreated then return true end

	self.HeadcrabZombie_ChoppedGibsCreated = true
	self:EmitSound("ambient/machines/slicer" .. math.random(1, 4) .. ".wav", 90)

	local squashed = self:HeadcrabZombie_IsSquashed(dmginfo)
	local forceVector = self:HeadcrabZombie_CalcDeathForceVector(dmginfo)
	local headcrabWasReleased = self:HeadcrabZombie_ReleaseChoppedHeadcrab(forceVector)
	local fadeTime = 0

	self:SetSolid(SOLID_NONE)
	self:SetMoveType(MOVETYPE_NONE)
	self:AddEffects(EF_NODRAW)

	local legsForce = Vector(math.Rand(-6, 6), math.Rand(-6, 6), math.Rand(0, -5))

	if squashed && legsForce.z > 0 then
		legsForce.z = -legsForce.z
	end

	self.HeadcrabZombie_LegsGib = self:HeadcrabZombie_CreateRagGib(self.HeadcrabZombie_LegsModel, self:GetPos(), self:GetAngles(), legsForce, fadeTime, false)

	forceVector = forceVector * math.Rand(0.04, 0.06)
	forceVector.z = 128

	if squashed && forceVector.z > 0 then
		forceVector.z = -forceVector.z
	end

	local angles = self:GetAngles()
	local torsoAngles = Angle(angles.p, angles.y, angles.r)

	self.HeadcrabZombie_TorsoGib = self:HeadcrabZombie_CreateRagGib(self.HeadcrabZombie_TorsoModel, self:GetPos() + Vector(0, 0, 12), torsoAngles, forceVector, fadeTime, true, headcrabWasReleased)

	if self.BloodColor ~= DONT_BLEED then
		self:HeadcrabZombie_SpawnChoppedBlood()
	end

	return true
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnTakeDamage_BeforeDamage(dmginfo, hitgroup)
	if not dmginfo or self.HeadcrabZombie_Chopped then return end

	if hitgroup == HITGROUP_HEAD then
		self.HeadcrabZombie_LastDamageWasHead = true
	else
		self.HeadcrabZombie_LastDamageWasHead = false
	end

	if hitgroup == HITGROUP_HEAD && dmginfo:GetDamage() > 0 then
		dmginfo:ScaleDamage(0.33)

		local effectdata = EffectData()
		effectdata:SetOrigin(dmginfo:GetDamagePosition())
		util.Effect("inflator_magic", effectdata)
		VJ_EmitSound("npc/antlion/shell_impact1.wav")
	end

	if dmginfo:GetDamage() >= self:GetMaxHealth() then
		self.HeadcrabZombie_WasBodyDamage = false
	else
		self.HeadcrabZombie_WasBodyDamage = true
	end

	if not self.HeadcrabZombie_EnableChoppedDeath then return end

	local damageType = dmginfo:GetDamageType()
	local requiredTypes = bit.bor(DMG_SLASH, DMG_CRUSH)

	if bit.band(damageType, requiredTypes) ~= requiredTypes then return end
	if bit.band(damageType, DMG_REMOVENORAGDOLL) ~= 0 then return end

	local currentHealth = self:Health()
	local maxHealth = math.max(self:GetMaxHealth(), 1)
	local incomingDamage = dmginfo:GetDamage()

	if incomingDamage < currentHealth then return end
	if math.min(1, incomingDamage / maxHealth) <= 0.5 then return end

	self.HeadcrabZombie_Chopped = true
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:HandleGibOnDeath(dmginfo, hitgroup)
	if not self.HeadcrabZombie_Chopped then
		return false
	end

	if self:HeadcrabZombie_DieChopped(dmginfo) then
		return true, {AllowSound = false}
	end

	self.HeadcrabZombie_Chopped = false
	return false
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnKilled(dmginfo, hitgroup)
	if self.HeadcrabZombie_DeathHandled then return end
	self.HeadcrabZombie_DeathHandled = true

	if self.HeadcrabZombie_LastDamageWasHead then
		local bodygroup = self.HeadcrabZombie_HeadcrabBodygroup or 1

		if self:GetNumBodyGroups() > bodygroup then
			self:SetBodygroup(bodygroup, 0)
		end

		local crabRag = ents.Create("prop_ragdoll")
		if IsValid(crabRag) then
			crabRag:SetPos(self:GetPos() + self:GetForward() * -5 + self:GetUp() * 50)
			crabRag:SetAngles(self:GetAngles())
			crabRag:SetOwner(self)
			crabRag:SetModel("models/Zombie/headcrabarmored.mdl")
			crabRag:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
			crabRag:Spawn()
			crabRag:Activate()
			self.Headcrab = crabRag

			local impactDirection = dmginfo:GetDamageForce()

			if impactDirection:LengthSqr() > 0 then
				impactDirection:Normalize()
			else
				impactDirection = self:GetForward()
			end

			for i = 0, crabRag:GetPhysicsObjectCount() - 1 do
				local phys = crabRag:GetPhysicsObjectNum(i)

				if IsValid(phys) then
					phys:Wake()

					local velocity = impactDirection * math.Rand(128, 256)
					velocity.z = velocity.z + math.Rand(128, 256)

					phys:AddVelocity(velocity)
					phys:AddAngleVelocity(VectorRand() * math.Rand(128, 256))
				end
			end
		end
	end

	self:StopFireSound()

	if self.HeadcrabZombie_Chopped then return end
	if not dmginfo then return end

	local damageType = dmginfo:GetDamageType()
	if hitgroup == HITGROUP_HEAD then return end

	local bodygroup = self.HeadcrabZombie_HeadcrabBodygroup or 1

	if self.HeadcrabZombie_WasBodyDamage == false then return end

	if self:GetNumBodyGroups() > bodygroup then
		self:SetBodygroup(bodygroup, 0)
	end

	local crabClass = self.HeadcrabZombie_HeadcrabClass
	local crab = ents.Create(crabClass)
	if IsValid(crab) then
		crab:SetPos(self:GetPos() + self:GetForward() * -5 + self:GetUp() * 50)
		crab:SetAngles(self:GetAngles())
		crab:SetOwner(self)
		crab:Spawn()
		crab:Activate()
		self.Headcrab = crab
	end

	self:SetGroundEntity(NULL)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnRemove()
	self:StopFireSound()
end