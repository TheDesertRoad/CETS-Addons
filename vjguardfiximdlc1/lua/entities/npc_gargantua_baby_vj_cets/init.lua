AddCSLuaFile("shared.lua")
include("shared.lua")
/*-----------------------------------------------
	*** Copyright (c) 2012-2025 by DrVrej, All rights reserved. ***
	No parts of this code or any of its contents may be reproduced, copied, modified or adapted,
	without the prior written consent of the author, unless otherwise indicated for stand-alone materials.
-----------------------------------------------*/
ENT.Model = "models/hl2_gargantua.mdl"
ENT.StartHealth = GetConVar("sk_cets_gargantua_baby_health"):GetInt()
ENT.SightAngle = 90
ENT.SightDistance = 20000
ENT.TimeUntilEnemyLost = 50000
ENT.HullType = HULL_TINY
ENT.InvestigateSoundDistance = 80000
ENT.CallForHelpDistance = 20000 -- -- How far away the SNPC's call for help goes | Counted in World Units 
ENT.VJ_ID_Boss = false
ENT.VJ_NPC_Class = {"CLASS_XVORTIGAUNT","CLASS_XEN"}
ENT.HasWorldShakeOnMove = false
ENT.ConstantlyFacingEnemy = true
ENT.CanChatMessage = false
ENT.CanTurnWhileMoving = true
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.Immune_Physics = FALSE -- Immune to Physics
ENT.Immune_Bullet = false -- Immune to Bullets
ENT.Immune_Toxic = false
ENT.Immune_Fire = true
ENT.Immune_Melee = false
ENT.AllowIgnition = false
ENT.ImmuneDamagesTable = {DMG_BURN}
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.BloodColor = "Yellow"
ENT.BloodDecalUseGMod = true
ENT.HasBloodParticle = true
ENT.HasBloodPool = false

ENT.DeathCorpseCollisionType = COLLISION_GROUP_DEBRIS
ENT.DeathCorpseApplyForce = true
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.HasMeleeAttack = true
ENT.AnimTbl_MeleeAttack = {"attack", "smash", "kickcar"} -- Melee Attack Animations
ENT.TimeUntilMeleeAttackDamage = 0.3 -- This counted in seconds | This calculates the time until it hits something
ENT.MeleeAttackDamage = GetConVar("sk_cets_gargantua_baby_dmg"):GetInt()
ENT.HasMeleeAttackKnockBack = true -- If true, it will cause a knockback to its enemy
ENT.MeleeAttackKnockBack_Forward1 = 270 -- How far it will push you forward | First in math.random
ENT.MeleeAttackKnockBack_Forward2 = 420 -- How far it will push you forward | Second in math.random
ENT.MeleeAttackDistance = 92
ENT.MeleeAttackDamageDistance = 97
ENT.MeleeAttackDamageType = DMG_CRUSH
ENT.HasExtraMeleeAttackSounds = true

ENT.HasRangeAttack = false

ENT.CanFlinch = "DamageTypes"
ENT.FlinchDamageTypes = {DMG_BLAST}
ENT.FlinchChance = 2
ENT.AnimTbl_Flinch = {"flinchheavy"}

ENT.GibOnDeathFilter = false

ENT.HasDeathAnimation = true
ENT.AnimTbl_Death = {"die"}
ENT.DeathAnimationTime = 5

ENT.Garg_Type = 0
ENT.Garg_CanFlame = false
ENT.Garg_FlameLevel = 0 -- 0 = Not started | 1 = Preparing | 2 = Flame active
ENT.Garg_NextFlameT = 0
ENT.Garg_MeleeLargeKnockback = false

ENT.FootStepSoundLevel = 80
ENT.FootStepTimeRun = 0.4 -- Next foot step sound when it is running
ENT.FootStepTimeWalk = 0.8 -- Next foot step sound when it is walking

ENT.AlertSoundLevel = 90
ENT.PainSoundLevel = 90
ENT.DeathSoundLevel = 90
ENT.FlinchSoundLevel = 90
ENT.MeleeAttackExtraSoundLevel = 80

ENT.MainSoundPitch = 150
ENT.MeleeAttackMissSoundPitch = 100

ENT.SoundTbl_FootStep = {"npc/gargantua/gar_step3.wav", "npc/gargantua/gar_step4.wav"}

ENT.SoundTbl_Breath = {
	"npc/gargantua/gar_breathe1.wav",
	"npc/gargantua/gar_breathe2.wav",
	"npc/gargantua/gar_breathe3.wav",
}

ENT.SoundTbl_Idle = {
	"npc/gargantua/gar_idle1.wav",
	"npc/gargantua/gar_idle2.wav",
	"npc/gargantua/gar_idle3.wav",
	"npc/gargantua/gar_idle4.wav",
	"npc/gargantua/gar_idle5.wav",
}

ENT.SoundTbl_Alert = {
	"npc/gargantua/gar_alert1.wav",
	"npc/gargantua/gar_alert2.wav",
	"npc/gargantua/gar_alert3.wav",
}

ENT.SoundTbl_BeforeMeleeAttack = {
	"npc/gargantua/gar_attack1.wav",
	"npc/gargantua/gar_attack2.wav",
	"npc/gargantua/gar_attack3.wav",
}


ENT.SoundTbl_MeleeAttackMiss = "hl1/weapons/ax1.wav"

ENT.SoundTbl_Pain = {
	"npc/gargantua/gar_pain1.wav",
	"npc/gargantua/gar_pain2.wav",
	"npc/gargantua/gar_pain3.wav",
}

ENT.SoundTbl_Death = {
	"npc/gargantua/gar_die1.wav",
	"npc/gargantua/gar_die2.wav"
}

ENT.SoundTbl_Flinch = {
	"npc/gargantua/gar_alert1.wav",
	"npc/gargantua/gar_alert2.wav",
	"npc/gargantua/gar_alert3.wav"
}

ENT.SoundTbl_MeleeAttackExtra = "npc/gargantua/gar_shove2.wav"

ENT.GargSquadrant_FollowOffsetPos = 0
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:PreInit()
	self:SetLocalVelocity(self:GetMoveVelocity() * 6)
	self.TimersToRemove[#self.TimersToRemove + 1] = "garg_flame_reset"
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Init()
	self:SetSpawnEffect(true)
	self:SetSkin(1)
	self:SetModelScale(0.5)

	local glow1 = ents.Create("env_sprite")
	glow1:SetKeyValue("model", "sprites/gargantua/gargeye1.vmt")
	glow1:SetKeyValue("GlowProxySize", "2.0") -- Size of the glow to be rendered for visibility testing.
	glow1:SetKeyValue("renderfx", "14")
	glow1:SetKeyValue("scale", "0.5")
	glow1:SetKeyValue("rendermode", "3") -- Set the render mode to "3" (Glow)
	glow1:SetKeyValue("disablereceiveshadows", "0") -- Disable receiving shadows
	glow1:SetKeyValue("spawnflags", "0")
	glow1:SetParent(self)
	glow1:Fire("SetParentAttachment", "0")
	glow1:Spawn()
	glow1:Activate()
	self:DeleteOnRemove(glow1)

	self.DynamicLight = ents.Create("light_dynamic")
	self.DynamicLight:SetKeyValue("brightness", "2")
	self.DynamicLight:SetKeyValue("distance", "60")
	self.DynamicLight:SetLocalPos(self:GetPos())
	self.DynamicLight:SetLocalAngles(self:GetAngles())
	self.DynamicLight:Fire("Color", "255 0 0")
	self.DynamicLight:SetParent(self)
	self.DynamicLight:Spawn()
	self.DynamicLight:Activate()
	self.DynamicLight:SetParent(self)
	self.DynamicLight:Fire("SetParentAttachment", "0")
	self.DynamicLight:Fire("TurnOn", "", 0)
	self:DeleteOnRemove(self.DynamicLight)

	self:SetCollisionBounds(Vector(35, 35, 320),  Vector(-35, -35, 0))
	self:SetLocalVelocity(self:GetMoveVelocity() * 2)

	self.GargSquadrant_FollowOffsetPos = Vector(math.random(-50, 50), math.random(-120, 120), math.random(-150, 150))

	if not IsValid(VJ.GargSquadC_Leader) then
		for _, ent in ipairs(ents.GetAll()) do
			if ent:IsNPC() and string.lower(ent:GetClass()) == "npc_gargantua_vj_cets" then
					VJ.GargSquadC_Leader = ent
				break
			end
		end
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:TranslateActivity(act)
	if act == ACT_IDLE && self.Garg_FlameLevel >= 1 then
		return ACT_MELEE_ATTACK2
	end
	return self.BaseClass.TranslateActivity(self, act)
end
---------------------------------------------------------------------------------------------------------------------------------------------
local schedule_yield_leader = vj_ai_schedule.New("SCHEDULE_YIELD_LEADER")
schedule_yield_leader:EngTask("TASK_MOVE_AWAY_PATH", 120)
schedule_yield_leader:EngTask("TASK_WALK_PATH", 0)
schedule_yield_leader:EngTask("TASK_WAIT_FOR_MOVEMENT", 0)
schedule_yield_leader.TurnData = {Type = VJ.FACE_ENTITY_VISIBLE, Target = nil}
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnThinkActive()
	if self:IsMoving() then
		self:SetLocalVelocity(self:GetMoveVelocity() * 1)
	end

	if self:IsOnFire() then
		self.Bleeds = false
		self:TakeDamage(1)
	end

	if self.Garg_CanFlame && self.Garg_NextFlameT < CurTime() && self.AttackType == VJ.ATTACK_TYPE_NONE then
		self.DisableChasingEnemy = true
		self:StopMoving()
		
		if GetConVar("npc_cets_gargantua_preparation"):GetInt() == 1 then
			if self.Garg_FlameLevel == 0 then
				self:PlayAnim("shootflames1", "LetAttacks", false)
				self.Garg_FlameLevel = 1
				self.Garg_NextFlameT = CurTime() + 0.4 -- Don't use anim duration because we want it to start playing the flame animation mid way
				timer.Simple(0.5, function() -- Play flame start sound
					if IsValid(self) && self.Garg_CanFlame then
						VJ.EmitSound(self, "npc/gargantua/gar_flameon1.wav", 80, 120)
					end
				end)
				return
			end
		
			self.Garg_FlameLevel = 2
			self.Garg_NextFlameT = CurTime() + 0.2

		else

			if self.Garg_FlameLevel == 0 then
				VJ.EmitSound(self, "npc/gargantua/gar_flameon1.wav", 80, 120)
			end
		
			self.Garg_FlameLevel = 2
			self:PlayAnim("shootflames2", "LetAttacks", false)
		end
		
		local range = 250
		VJ.ApplyRadiusDamage(self, self, self:GetPos() + self:OBBCenter() + self:GetForward()*15, range, GetConVar("sk_gargantua_dmg_fire"):GetInt() - 4, DMG_BURN, true, true, {UseConeDegree = 20}, function(ent) if !ent:IsOnFire() && (ent:IsPlayer() or ent:IsNPC()) then ent:Ignite(1) end end)
		
		self.Garg_FlameSd = VJ.CreateSound(self, "npc/gargantua/gar_flamerun1.wav", 80, 120)
		self:StopParticles()
		ParticleEffectAttach("ta_cremator_flamethrower_b", PATTACH_POINT_FOLLOW, self, 2)
		ParticleEffectAttach("ta_cremator_flamethrower_b", PATTACH_POINT_FOLLOW, self, 3)
		local startPos1 = self:GetAttachment(2).Pos
		local startPos2 = self:GetAttachment(3).Pos
		local tr1 = util.TraceLine({start = startPos1, endpos = startPos1 + self:GetForward()*range, filter = self})
		local tr2 = util.TraceLine({start = startPos2, endpos = startPos2 + self:GetForward()*range, filter = self})
		local hitPos1 = tr1.HitPos
		local hitPos2 = tr2.HitPos
		sound.EmitHint(SOUND_DANGER, (hitPos1 + startPos1) / 2, 300, 1, self) -- Pos: Midpoint of start and hit pos, same as Vector((hitPos1.x + startPos1.x ) / 2, (hitPos1.y + startPos1.y ) / 2, (hitPos1.z + startPos1.z ) / 2)
		sound.EmitHint(SOUND_DANGER, (hitPos2 + startPos2) / 2, 300, 1, self)
		util.Decal("VJ_CETS_Garg_Burnt1", hitPos1 + tr1.HitNormal, hitPos1 - tr1.HitNormal)
		util.Decal("VJ_CETS_Garg_Burnt1", hitPos2 + tr2.HitNormal, hitPos2 - tr2.HitNormal)
	end

	local leader = VJ.GargSquadC_Leader

	if IsValid(leader) then
		if leader ~= self then
			self.DisableWandering = true
			if IsValid(self:GetEnemy()) or self:IsBusy() then return end

			local targetPos = leader:GetPos() + self.GargSquadrant_FollowOffsetPos
			local leaderSpeed = leader:GetVelocity():Length()

			local pos = leader:GetPos() + self.GargSquadrant_FollowOffsetPos
			local dist = self:GetPos():Distance(leader:GetPos())

			if dist < 75 and not self:IsBusy() then
				schedule_yield_leader.TurnData.Target = leader
				self:StartSchedule(schedule_yield_leader)
				return
			end

			self.DisableWandering = true

			if leaderSpeed < 5 and dist < 100 then
				self:StopMoving()
				return
			end

			if not self.NextLeaderMove or CurTime() > self.NextLeaderMove then
				self.NextLeaderMove = CurTime() + 0.5
				self:SetLastPosition(leader:GetPos() + self.GargSquadrant_FollowOffsetPos)

				if leader.Alerted then
					self:VJ_TASK_GOTO_LASTPOS("TASK_RUN_PATH")
				else
					self:VJ_TASK_GOTO_LASTPOS("TASK_WALK_PATH")
				end
			end
		end
	else
		self.DisableWandering = false
		for _, ent in ipairs(ents.GetAll()) do
			if ent:IsNPC() and string.lower(ent:GetClass()) == "npc_gargantua_vj_cets" then
					VJ.GargSquadC_Leader = ent
				break
			end
		end
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnThinkAttack(isAttacking, enemy)
	local eneData = self.EnemyData
	local eneVisible = eneData.Visible
	local range = 160
	if self.VJ_IsBeingControlled then
		range = 9999999
		eneVisible = true -- Skip enemy visibility check when being controlled!
		if !self.VJ_TheController:KeyDown(IN_ATTACK2) then -- Do flame attack only when player is holding down right click
			self:Garg_ResetFlame()
			return
		end
	end
	if eneVisible && self.AttackType == VJ.ATTACK_TYPE_NONE && eneData.DistanceNearest <= range && eneData.DistanceNearest > self.MeleeAttackDistance then
		self.Garg_CanFlame = true
		self:SetTurnTarget(enemy, -1)
		-- Make it constantly delay the range attack timer by 1 second (Which will also successfully play the flame-end sound)
		timer.Create("garg_flame_reset" .. self:EntIndex(), 1, 0, function()
			self:Garg_ResetFlame()
		end)
	else
		self:Garg_ResetFlame()
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Garg_ResetFlame()
	if self.Garg_CanFlame then
		self:ResetTurnTarget()
	end
	if self.Garg_FlameLevel == 2 then
		VJ.EmitSound(self, "npc/gargantua/gar_flameoff1.wav", 80, 120)
	end

	self.Garg_CanFlame = false
	self.Garg_FlameLevel = 0
	self.DisableChasingEnemy = false
	VJ.STOPSOUND(self.Garg_FlameSd)
	self:StopParticles()
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:HandleGibOnDeath(dmginfo, hitgroup)
	self.Garg_FlameLevel = 0
	self.Garg_CanFlame = false
	self.Garg_NextFlameT = 0
	self:StopParticles()

	VJ.STOPSOUND(self.Garg_FlameSd)
	VJ.EmitSound(self, "weapons/explode" .. math.random(3, 5) .. ".wav", 150, 130)
	VJ.EmitSound(self, "npc/gargantua/gar_die" .. math.random(1, 2) .. ".wav", 150, 150)
    	ParticleEffect("striderbuster_explode_goop", self:GetPos(), self:GetAngles() )
	for i = 0.1, 3.5, 0.5 do
		timer.Simple(i, function()
			if IsValid(self) then
					local effectdata = EffectData()
					effectdata:SetScale( 500 )
					effectdata:SetOrigin(self:GetPos() + self:GetUp() * 48)
					effectdata:SetAttachment(1)
					util.Effect("Explosion", effectdata)
					util.ScreenShake(self:GetPos(), 44, 1000, 1, 256)

					util.BlastDamage(self,self,self:GetPos() + self:GetUp() * 48, 128, 40, DMG_BLAST, true,true)

					VJ.EmitSound(self, "weapons/explode" .. math.random(3, 5) .. ".wav", 100, 100)
			end
		end)
	end

	timer.Simple(4, function()
		if IsValid(self) then
			local effectdata = EffectData()
			effectdata:SetScale( 500 )
			effectdata:SetOrigin(self:GetPos())
			effectdata:SetAttachment(0)
			util.Effect("ThumperDust", effectdata)
			util.ScreenShake(self:GetPos(), 44, 1000, 0.4, 512)

			VJ.EmitSound(self, "physics/concrete/boulder_impact_hard" .. math.random(1, 4) .. ".wav", 80, math.random(120, 125))
		end
	end)

    	return true, {AllowAnim = true, AllowSound = false}
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Garg_LaunchGib(className, modelPath, localPos, minSpeed, maxSpeed, decalName)
	if !IsValid(self) then return end

	local floorDecal = "YellowBlood"

	local gib = self:CreateGibEntity(className, modelPath, {
		Pos = self:LocalToWorld(localPos),
		BloodType = "Yellow",
		CollisionDecal = floorDecal
	})

	if IsValid(gib) then
		local dir = Vector(math.Rand(-1, 1), math.Rand(-1, 1), math.Rand(0.35, 1.15)):GetNormalized()
		local speed = math.Rand(minSpeed or 450, maxSpeed or 950)
		local vel = dir * speed

		gib:SetVelocity(vel)

		local phys = gib:GetPhysicsObject()
		if IsValid(phys) then
			phys:Wake()
			phys:SetVelocity(vel)
			phys:AddAngleVelocity(Vector(math.Rand(-400, 400), math.Rand(-400, 400), math.Rand(-400, 400)))
		end

		if gib:GetClass() == "prop_ragdoll" then
			for i = 0, gib:GetPhysicsObjectCount() - 1 do
				local bonePhys = gib:GetPhysicsObjectNum(i)
				if IsValid(bonePhys) then
					bonePhys:Wake()
					bonePhys:SetVelocity(vel)
					bonePhys:AddAngleVelocity(Vector(math.Rand(-350, 350), math.Rand(-350, 350), math.Rand(-350, 350)))
				end
			end
		end

		local timerName = "GargGibDecal_" .. gib:EntIndex() .. "_" .. math.random(1000, 9999)
		local decalsLeft = 32
		local wasAirborne = true

		timer.Create(timerName, 0.05, 80, function()
			if !IsValid(gib) or decalsLeft <= 0 then
				timer.Remove(timerName)
				return
			end

			local pos = gib:WorldSpaceCenter()
			local tr = util.TraceLine({
				start = pos,
				endpos = pos - Vector(0, 0, 22),
				filter = gib,
				mask = MASK_SOLID_BRUSHONLY
			})

			if tr.Hit and tr.HitNormal.z > 0.5 then
				if wasAirborne then
					util.Decal(floorDecal, tr.HitPos + tr.HitNormal * 4, tr.HitPos - tr.HitNormal * 4)
					decalsLeft = decalsLeft - 1
					wasAirborne = false
				end
			else
				wasAirborne = true
			end
		end)

		ParticleEffectAttach("gib_trails_alien_1", PATTACH_ABSORIGIN_FOLLOW, gib, 0)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Garg_SpawnFlyingGibs()
	if !IsValid(self) then return end

	self:Garg_LaunchGib("prop_physics", "models/gibs/antlion_gib_small_1.mdl", Vector(0, 1, 40), 256, 512)
	self:Garg_LaunchGib("prop_physics", "models/props_c17/canisterchunk01h.mdl", Vector(0, 1, 40), 256, 512)
	self:Garg_LaunchGib("prop_physics", "models/props_c17/oildrumchunk01d.mdl", Vector(0, 1, 40), 256, 512)
	self:Garg_LaunchGib("prop_ragdoll", "models/props_cets_aliens/gargantua_brain.mdl", Vector(0, 1, 150), 256, 512)
	self:Garg_LaunchGib("prop_ragdoll", "models/props_cets_aliens/gargantua_brain.mdl", Vector(0, 1, 150), 256, 512)
	self:Garg_LaunchGib("prop_physics", "models/gibs/manhack_gib01.mdl", Vector(0, 1, 40), 256, 1000)
	self:Garg_LaunchGib("prop_physics", "models/props_c17/oildrumchunk01b.mdl", Vector(0, 1, 35), 256, 512)
	self:Garg_LaunchGib("prop_physics", "models/props_c17/oildrumchunk01c.mdl", Vector(0, 1, 35), 256, 512)
	self:Garg_LaunchGib("prop_physics", "models/props_c17/oildrumchunk01d.mdl", Vector(0, 1, 35), 256, 512)
	self:Garg_LaunchGib("prop_physics", "models/props_c17/oildrumchunk01e.mdl", Vector(0, 1, 35), 256, 512)
	self:Garg_LaunchGib("prop_physics", "models/gibs/antlion_gib_small_2.mdl", Vector(0, 1, 5), 256, 512)
	self:Garg_LaunchGib("prop_physics", "models/gibs/antlion_gib_small_3.mdl", Vector(0, 1, 5), 256, 512)
	self:Garg_LaunchGib("prop_physics", "models/vj_base/gibs/alien/gib2.mdl", Vector(0, 1, 5), 256, 512)
	self:Garg_LaunchGib("prop_physics", "models/vj_base/gibs/alien/gib3.mdl", Vector(0, 1, 5), 256, 512)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnKilled(dmginfo,hitgroup)
	VJ_EmitSound(self,"phx/explode00.wav",100,100)
	self:StopSound("npc/gargantua/gar_flamerun1.wav")

	util.BlastDamage(self,self,self:GetPos(),400,100,DMG_BLAST,true,true)
	util.ScreenShake(self:GetPos(),22,500,1,500)

	local effectdata = EffectData()
		effectdata:SetScale( 500 )
		effectdata:SetOrigin(self:GetPos())
	util.Effect("Explosion", effectdata)

	ParticleEffect("cguard_fire", self:GetPos(), Angle(0,0,0), nil)
	ParticleEffect("gonarch_explode_g", self:GetPos(), Angle(0,0,0), nil)
	ParticleEffect("gonarch_explode_i_b", self:GetPos(), Angle(0,0,0), nil)
	ParticleEffect("gonarch_explode_l", self:GetPos(), Angle(0,0,0), nil)

	self:Garg_SpawnFlyingGibs()
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnRemove()
	self:StopSound("npc/gargantua/gar_flamerun1.wav")
end