AddCSLuaFile("shared.lua")
include('shared.lua')
/*-----------------------------------------------
	*** Copyright (c) 2012-2025 by DrVrej, All rights reserved. ***
	No parts of this code or any of its contents may be reproduced, copied, modified or adapted,
	without the prior written consent of the author, unless otherwise indicated for stand-alone materials.
-----------------------------------------------*/
ENT.Model = {"models/Zombie/zombie_hl2_combine_grunt.mdl"}
ENT.StartHealth = 50
ENT.HullType = HULL_WIDE_HUMAN 
ENT.VJ_NPC_Class = {"CLASS_ZOMBIE"}

ENT.CanChatMessage = false
ENT.Passive_RunOnTouch = true
ENT.Passive_RunOnDamage = true
ENT.WaitForEnemyToComeOut = true
ENT.Medic_CanBeHealed = false 
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.BloodColor = "Yellow"
ENT.BloodParticle = "blood_impact_zombie_01" -- Particles to spawn when it's damaged
ENT.BloodDecalUseGMod = true
ENT.HasBloodParticle = true
ENT.HasBloodPool = false

ENT.DeathCorpseCollisionType = COLLISION_GROUP_DEBRIS
ENT.DeathCorpseApplyForce = true
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.Weapon_Accuracy = 9

ENT.NoWeapon_UseScaredBehavior = false
ENT.HasWeaponBackAway = true
ENT.WeaponReload_FindCover = false

ENT.CanCrouchOnWeaponAttack = false -- Can it crouch while shooting?

ENT.AnimTbl_WeaponReload = {"reload_ar2"}
ENT.AnimTbl_WeaponReloadBehindCover = {"reload_ar2_low"}
ENT.AnimTbl_WeaponAttackGesture = "gesture_shoot_annabelle"   -- Animation played when the SNPC does weapon attack
ENT.DisableWeaponFiringGesture = false
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.HasMeleeAttack = true -- Should the SNPC have a melee attack?
ENT.AnimTbl_MeleeAttack = {"melee_swing"} -- Melee Attack Animations
ENT.MeleeAttackDistance = 16 -- How close does it have to be until it attacks?
ENT.MeleeAttackDamageDistance = 30 -- How far does the damage go?
ENT.TimeUntilMeleeAttackDamage = 0.2 -- This counted in seconds | This calculates the time until it hits something
ENT.NextAnyAttackTime_Melee = 0.5 -- How much time until it can use any attack again? | Counted in Seconds
ENT.MeleeAttackDamage = 30
ENT.MeleeAttackDamageType = DMG_SLASH
ENT.HasMeleeAttackKnockBack = true
ENT.MeleeAttackKnockBack_Forward1 = 150
ENT.MeleeAttackKnockBack_Forward2 = 200

ENT.HasGrenadeAttack = false

ENT.SoundTbl_FootStep = {"npc/zombine/gear1.wav", "npc/zombine/gear2.wav", "npc/zombine/gear3.wav"}

ENT.SoundTbl_Idle = {
	"npc/zombine/zombine_idle1.wav",
	"npc/zombine/zombine_idle2.wav",
	"npc/zombine/zombine_idle3.wav",
}

ENT.SoundTbl_CombatIdle = {
	"npc/zombine/zombine_idle1.wav",
	"npc/zombine/zombine_idle2.wav",
	"npc/zombine/zombine_idle3.wav",
}

ENT.SoundTbl_OnPlayerSight = {
	"npc/zombine/zombine_alert1.wav",
	"npc/zombine/zombine_alert2.wav",
	"npc/zombine/zombine_alert3.wav",
	"npc/zombine/zombine_alert4.wav",
	"npc/zombine/zombine_alert5.wav",
	"npc/zombine/zombine_alert5.wav",
	"npc/zombine/zombine_alert7.wav",
}

ENT.SoundTbl_Alert = {
	"npc/zombine/zombine_alert1.wav",
	"npc/zombine/zombine_alert2.wav",
	"npc/zombine/zombine_alert3.wav",
	"npc/zombine/zombine_alert4.wav",
	"npc/zombine/zombine_alert5.wav",
	"npc/zombine/zombine_alert5.wav",
	"npc/zombine/zombine_alert7.wav",
}

ENT.SoundTbl_Suppressing = {
	"npc/zombine/zombine_alert1.wav",
	"npc/zombine/zombine_alert2.wav",
	"npc/zombine/zombine_alert3.wav",
	"npc/zombine/zombine_alert4.wav",
	"npc/zombine/zombine_alert5.wav",
	"npc/zombine/zombine_alert5.wav",
	"npc/zombine/zombine_alert7.wav",
}

ENT.SoundTbl_WeaponReload = {
	"npc/zombine/zombine_alert1.wav",
	"npc/zombine/zombine_alert2.wav",
	"npc/zombine/zombine_alert3.wav",
	"npc/zombine/zombine_alert4.wav",
	"npc/zombine/zombine_alert5.wav",
	"npc/zombine/zombine_alert5.wav",
	"npc/zombine/zombine_alert7.wav",
}

ENT.SoundTbl_GrenadeAttack = {
	"npc/zombine/zombine_readygrenade1.wav",
	"npc/zombine/zombine_readygrenade2.wav",
}

ENT.SoundTbl_AllyDeath = {
	"npc/zombine/zombine_pain1.wav",
	"npc/zombine/zombine_pain2.wav",
	"npc/zombine/zombine_pain3.wav",
	"npc/zombine/zombine_pain4.wav",
}

ENT.SoundTbl_Pain = {
	"npc/zombine/zombine_pain1.wav",
	"npc/zombine/zombine_pain2.wav",
	"npc/zombine/zombine_pain3.wav",
	"npc/zombine/zombine_pain4.wav",
}

ENT.SoundTbl_Death = {
	"npc/zombine/zombine_die1.wav",
	"npc/zombine/zombine_die2.wav",
}

ENT.ReleaseHead = false

ENT.HeadcrabZombie_HeadcrabBodygroup = 1
ENT.HeadcrabZombie_TorsoHeadcrabBodygroup = 1

ENT.HeadcrabZombie_HeadcrabClass = "npc_headcrab"
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnInitialize()
	self:SetSpawnEffect(true)
	self:SetBodygroup(1,1)
	self:Give("weapon_vj_cets_psmg")

	self.gascan = ents.Create("obj_vj_cets_gascan_nd")
	self.gascan:SetPos( self:GetPos() + self:GetForward() * -8 + self:GetUp() * 68 + self:GetRight() * 0 )
	self.gascan:SetAngles( self:GetAngles() + Angle(0,0,0) )
	self.gascan:SetOwner(self)
	self.gascan:SetParent(self, self:LookupAttachment( "zipline" ))
	self.gascan:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	self.gascan:Spawn()
	self.gascan:Activate()

	self.BlackAmount = 0
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnThink()
	if self:IsOnFire() then
		self.Bleeds = false
		self.HasIdleSounds = false
		self.BlackAmount = math.min(self.BlackAmount + FrameTime() * 0.6, 1)
		timer.Simple(6, function() if self:IsValid() && self:IsOnFire() then self:TakeDamage(self:GetMaxHealth(), self, self) end end)
	else
		self.HasIdleSounds = true
	end

	local value = math.Round(Lerp(self.BlackAmount, 255, 90))
	self:SetColor(Color(value, value, value, 255))
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnTakeDamage_BeforeDamage(dmginfo, hitgroup)
	if not dmginfo then return end

	if hitgroup == HITGROUP_HEAD then
		self.HeadcrabZombie_LastDamageWasHead = true
	else
		self.HeadcrabZombie_LastDamageWasHead = false
	end

	if dmginfo:GetDamage() >= self:GetMaxHealth() then
		self.HeadcrabZombie_WasBodyDamage = false
	else
		self.HeadcrabZombie_WasBodyDamage = true
	end

	local damageType = dmginfo:GetDamageType()
	local requiredTypes = bit.bor(DMG_SLASH, DMG_CRUSH)

	if bit.band(damageType, requiredTypes) ~= requiredTypes then return end
	if bit.band(damageType, DMG_REMOVENORAGDOLL) ~= 0 then return end

	local currentHealth = self:Health()
	local maxHealth = math.max(self:GetMaxHealth(), 1)
	local incomingDamage = dmginfo:GetDamage()

	if incomingDamage < currentHealth then return end
	if math.min(1, incomingDamage / maxHealth) <= 0.5 then return end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnKilled(dmginfo,hitgroup,corpseEnt)
	self:StopSound("npc/zombie/moan_loop1.wav")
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
function ENT:OnDeathWeaponDrop(dmginfo, hitgroup, wepEnt)
	wepEnt:Remove()
	self:CreateGibEntity("physics_prop", "models/weapons/w_hl2psmg.mdl", {CollisionDecal=false, Pos=self:LocalToWorld(Vector(0, 0, 20))})
	for i = 1, 1 do
		local att = self:GetAttachment(1 +i)
		local psmg = ents.Create("item_ammo_ar2")
		psmg:SetPos(att.Pos)
		psmg:SetAngles(att.Ang)
		psmg:Spawn()
	end
end