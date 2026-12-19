AddCSLuaFile("shared.lua")
include("shared.lua")
/*-----------------------------------------------
	*** Copyright (c) 2012-2025 by DrVrej, All rights reserved. ***
	No parts of this code or any of its contents may be reproduced, copied, modified or adapted,
	without the prior written consent of the author, unless otherwise indicated for stand-alone materials.
-----------------------------------------------*/
ENT.Model = "models/hl2_stampeder.mdl"
ENT.StartHealth = GetConVar("sk_cets_stampeder_health"):GetInt()
ENT.HullType = HULL_WIDE
ENT.CanChatMessage = false
ENT.VJ_NPC_Class = {"CLASS_FUNGUS"}
ENT.ControllerParams = {
	FirstP_Bone = "bip01 head",
	FirstP_Offset = Vector(12, 0, 5),
	FirstP_ShrinkBone = false,
}

ENT.JumpParams = {
	Enabled = false, -- Can it do movement jumps?
}
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.Immune_Toxic = true
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.BloodColor = "Yellow"
ENT.BloodDecalUseGMod = true
ENT.HasBloodParticle = true
ENT.HasBloodPool = false

ENT.DeathCorpseCollisionType = COLLISION_GROUP_DEBRIS
ENT.DeathCorpseApplyForce = true
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.TimeUntilMeleeAttackDamage = 0.3 -- This counted in seconds | This calculates the time until it hits something
ENT.MeleeAttackDamage = 24
ENT.HasMeleeAttackKnockBack = true -- If true, it will cause a knockback to its enemy
ENT.MeleeAttackKnockBack_Forward1 = 60 -- How far it will push you forward | First in math.random
ENT.MeleeAttackKnockBack_Forward2 = 80 -- How far it will push you forward | Second in math.random
ENT.MeleeAttackKnockBack_Up1 = 70 -- How far it will push you forward | First in math.random
ENT.MeleeAttackKnockBack_Up2 = 90 -- How far it will push you forward | Second in math.random
ENT.MeleeAttackDistance = 70 -- How close does it have to be until it attacks?
ENT.MeleeAttackDamageDistance = 70 -- How far does the damage go?
ENT.AnimTbl_MeleeAttack = "attack"

ENT.HasRangeAttack = false

ENT.ChargeDuration = math.random(6, 18)
ENT.ChargeCooldown = math.random(4, 8)
ENT.ChargeDamage = GetConVar("sk_cets_stampeder_dmg_charge"):GetInt()

ENT.FootstepSoundTimerRun = 0.4
ENT.FootstepSoundTimerWalk = 0.6

ENT.LimitChaseDistance = false
ENT.CanFlinch = true
ENT.FlinchChance = 24 -- Chance of flinching from 1 to x | 1 = Always flinch
ENT.FlinchCooldown = 6 -- How much time until it can flinch again? | false = Base auto calculates the duration
ENT.AnimTbl_Flinch = "chargeend"

ENT.FootStepSoundLevel = 70
ENT.FootStepSoundPitch = 70

ENT.SoundTbl_FootStep = {"npc/vort/vort_foot1.wav", "npc/vort/vort_foot2.wav", "npc/vort/vort_foot3.wav", "npc/vort/vort_foot4.wav"}

ENT.SoundTbl_Idle = {
	"npc/stampeder/idle1.wav",
	"npc/stampeder/idle2.wav",
	"npc/stampeder/idle3.wav",
	"npc/stampeder/idle4.wav",
}

ENT.SoundTbl_CombatIdle = ENT.SoundTbl_Idle

ENT.SoundTbl_Alert = {
	"npc/stampeder/grumble1.wav",
	"npc/stampeder/grumble2.wav",
	"npc/stampeder/grumble3.wav",
}

ENT.SoundTbl_MeleeAttackMiss = {
	"npc/vort/claw_swing1.wav",
	"npc/vort/claw_swing2.wav",
}

ENT.SoundTbl_MeleeAttack = {
	"npc/fast_zombie/claw_strike1.wav",
	"npc/fast_zombie/claw_strike2.wav",
	"npc/fast_zombie/claw_strike3.wav",
}

ENT.SoundTbl_BeforeMeleeAttack = ENT.SoundTbl_Alert

ENT.SoundTbl_Pain = ENT.SoundTbl_Alert

ENT.SoundTbl_Death = {"npc/stampeder/misc1.wav", "npc/stampeder/misc2.wav"}
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Init()
	self:SetSpawnEffect(true)
	self:SetCollisionBounds(Vector(60, 20, 85), Vector(-60, -20, 0))

	self.NextChargeTime = CurTime()

	self.Bullseye = ents.Create("base_anim")
	self.Bullseye:SetModel("models/hunter/blocks/cube1x1x025.mdl")
	self.Bullseye:SetParent(self)
	self.Bullseye:SetPos(self:GetPos() + self:GetForward()*100 + Vector(0,0,15))
	self.Bullseye:Spawn()
	self.Bullseye:SetNoDraw(true)
	self.Bullseye:DrawShadow(false)
	self.Bullseye:SetSolid(SOLID_NONE)
	self.Bullseye.VJ_NPC_Class = self.VJ_NPC_Class

	self.BlackAmount = 0
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:StopChargeTrail()
	if IsValid(self.ChargeTrailDummy) then
		self.ChargeTrailDummy:Remove()
		self.ChargeTrailDummy = nil
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
local schedule_yield_leader = vj_ai_schedule.New("SCHEDULE_YIELD_LEADER")
schedule_yield_leader:EngTask("TASK_MOVE_AWAY_PATH", 120)
schedule_yield_leader:EngTask("TASK_WALK_PATH", 0)
schedule_yield_leader:EngTask("TASK_WAIT_FOR_MOVEMENT", 0)
schedule_yield_leader.TurnData = {Type = VJ.FACE_ENTITY_VISIBLE, Target = nil}
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnThink()
	if self:IsOnFire() then
		self.Bleeds = false
		self.HasIdleSounds = false
		self.BlackAmount = math.min(self.BlackAmount + FrameTime() * 0.2, 1)
		timer.Simple(24, function() if self:IsValid() && self:IsOnFire() then self:TakeDamage(self:GetMaxHealth(), self, self) end end)
	else
		self.HasIdleSounds = true
	end

	local value = math.Round(Lerp(self.BlackAmount, 255, 90))
	self:SetColor(Color(value, value, value, 255))

	self.Bullseye.VJ_NPC_Class = self.VJ_NPC_Class

	if self.DeathAnimationCodeRan then return end
	local enemy = self:GetEnemy()

	if IsValid(enemy) then

	if self.VJ_IsBeingControlled then
		local controller = self.VJ_TheController
			if !self:Attacking() then
				if controller:KeyDown(IN_JUMP) && self.NextChargeTime < CurTime() then
					self:ChargeAtEnemy(5)
				end
			end
	else
			if !self:Attacking() && self.NextChargeTime < CurTime() && self:CanChargeEnemy() && self.EnemyData.DistanceNearest > 64 then
					self:ChargeAtEnemy(self.ChargeDuration)
				end
			end
		end

		if self.Charging then self:ChargeThink() end

		if !IsValid(enemy) then
			if self.Charging then
				self:StopCharging(true,self.ChargeCooldown*0.5)
			end
		self.ShootPos = nil
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnHandleAnimEvent(ev, evTime, evCycle, evType, evOptions)
	if ev == 1004 then self:FootStepSoundCode() end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnMeleeAttack_AfterStartTimer(seed)
	timer.Simple(0.2, function() if IsValid(self) && !self.DeathAnimationCodeRan then self:CustomMeleeDamage(self.MeleeDamage) end end)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomMeleeDamage(damage,damagetype)
	damagetype = damagetype or DMG_SLASH
	local realisticRadius = false
	local damaged_ents = util.VJ_SphereDamage(self, self, self:GetPos() + self:GetForward() * 50, 50, damage, damagetype, true, realisticRadius)
	local NPCWasHit = false

	if self.Charging then
		for _, ent in pairs(damaged_ents) do
			local dir = self:GetVelocity():GetNormalized()

			if dir == vector_origin then
				dir = self:GetForward()
			end

			local speed = math.max(self:GetVelocity():Length(), 400)
			local knockback = dir * (speed * 0.65)
			knockback.z = math.Clamp(speed * 0.55, 180, 300)

			local center = self:GetPos() + self:GetForward() * 60

			for _, ent in ipairs(ents.FindInSphere(center, 48)) do
				if ent == self then continue end

				local class = ent:GetClass()

				if class == "func_breakable" then
					local dmg = DamageInfo()
					dmg:SetAttacker(self)
					dmg:SetInflictor(self)
					dmg:SetDamage(500)
					dmg:SetDamageType(bit.bor(DMG_CLUB, DMG_CRUSH))
					ent:TakeDamageInfo(dmg)

				return

				elseif class == "func_breakable_surf" then
					ent:Fire("Shatter")
					return
				end
			end

			if ent:IsNPC() or ent:IsPlayer() then
				if ent:IsPlayer() then
					ent:SetVelocity(knockback)
				elseif !ent.VJ_IsHugeMonster then
					ent:SetVelocity(knockback / 2)
				end

				NPCWasHit = true
			end
		end

		if NPCWasHit then
			self:PlaySoundSystem("MeleeAttack", SoundTbl_MeleeAttack)
			return true
		end
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Attacking() if self.Charging or self.MeleeAttacking then return true end end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CanChargeEnemy()
	local forward = self:GetForward()
	local right = self:GetRight()

	local tr = util.TraceHull({
		start = self:GetPos(),
		endpos = self:GetEnemy():GetPos(),
		mask = MASK_NPCWORLDSTATIC,
		mins = self:OBBMins(),
		maxs = self:OBBMaxs(),
	})

	if self:Visible(self:GetEnemy()) && self:GetEnemy():IsOnGround() && !tr.Hit then
		return true
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:ChargeThink()
	if IsValid(self:GetEnemy()) && self:Visible(self:GetEnemy()) then
		self:SetIdealYawAndUpdate( (self:GetEnemy():GetPos() - self:GetPos() ):Angle().y )
	end

	local propCheckInterval = 0.08

	if !self.Charge_NextPropCheck then
		self.Charge_NextPropCheck = 0
	end

	if CurTime() >= self.Charge_NextPropCheck then
		self.Charge_NextPropCheck = CurTime() + propCheckInterval

		local pos = self:GetPos()
		local forward = self:GetForward()

		local tr = util.TraceHull({
			start = pos,
			endpos = pos + forward * 100,
			mins = Vector(-45, -45, 0),
			maxs = Vector(45, 45, 100),
			filter = self,
			mask = MASK_SOLID
		})

		local prop = tr.Entity

		if IsValid(prop) && prop:GetMoveType() == MOVETYPE_VPHYSICS then
			local wasHeld = prop:IsPlayerHolding()

			if wasHeld then
				prop:ForcePlayerDrop()
			end

			local phys = prop:GetPhysicsObject()

			if IsValid(phys) then
				if wasHeld then
					phys:EnableMotion(true)
				end

				phys:Wake()

				local mass = math.max(phys:GetMass(), 1)
				local pushDirection = (forward + Vector(0, 0, 0.15)):GetNormalized()
				local pushStrength = math.Clamp(300000 / mass, 150, 2500)

				phys:ApplyForceCenter(pushDirection * pushStrength * mass)

				local damage = DamageInfo()
				damage:SetAttacker(self)
				damage:SetInflictor(self)
				damage:SetDamage(math.Clamp(30000 / mass, 10, 250))
				damage:SetDamageType(DMG_CRUSH)
				damage:SetDamagePosition(tr.HitPos)
				damage:SetDamageForce(pushDirection * pushStrength * mass)

				prop:TakeDamageInfo(damage)
			end
		end
	end

	if !self.Charge_ApplyForceCountdownStarted && self:GetActivity() == ACT_SPECIAL_ATTACK1 then
		self.Charge_ApplyForceCountdownStarted = true
		timer.Simple(0.6, function() if IsValid(self) then
				self.Charge_ShouldApplyForce = true
			end
		end)
	end

	local speed = 1024

	if self.Charge_ShouldApplyForce && self:IsOnGround() then
		local vel = self:GetVelocity()
		local forwardVel = vel:Dot(self:GetForward())

		if forwardVel < speed then
			self:SetVelocity(self:GetForward() * (speed - forwardVel))
			util.ScreenShake(self:GetPos(), 8, 1, 0.15, 650)
		end
	end

	if self:CustomMeleeDamage(self.ChargeDamage, bit.bor(DMG_CLUB,DMG_CRUSH,DMG_SLASH)) == true then -- Player or NPC was hit.
		self:EmitSound("npc/alien_grunt/ag_charger_smash_0" .. math.random(1, 3) .. ".wav", 90, math.random(70,80))
		ParticleEffect("gonarch_footstep_4", self:GetPos() + self:GetUp()*30, Angle(0,0,0))
		self:StopCharging(false, self.ChargeCooldown)

		local seq = self:LookupSequence("attack")
		local duration = seq > 0 and self:SequenceDuration(seq) or 0.5

		self:VJ_ACT_PLAYACTIVITY("attack", true, duration, true)
	end

	local stepCheckInterval = 0.01

	local maxStepHeight = 48
	local scanDistance = 140
	local sampleSpacing = 8

	local stepVelocity = 110
	local maxStepVelocity = 190
	local maxVelocityChange = 190

	local slopeNormalThreshold = 0.92
	local displacementNormalThreshold = 0.94

	local minStepHeight = 3
	local minDisplacementStepHeight = 4

	if CurTime() >= (self.Charge_NextStepCheck or 0) then
		self.Charge_NextStepCheck = CurTime() + stepCheckInterval

		local pos = self:GetPos()
		local forward = self:GetForward()
		local right = self:GetRight()

		local obbMins = self:OBBMins()
		local obbMaxs = self:OBBMaxs()

		local halfWidth = math.Clamp(math.max(math.abs(obbMins.y), math.abs(obbMaxs.y)) * 0.55, 12, 48)
		local laneOffsets = {-halfWidth, 0, halfWidth}

		local function GetMedian(values)
			if #values == 0 then return nil end

			table.sort(values)

			local count = #values
	
			if count % 2 == 1 then
				return values[math.ceil(count * 0.5)]
			end

			return (values[count / 2] + values[count / 2 + 1]) * 0.5
		end

		local samples = {}
		local displacementDetected = false
		local slopeDetected = false

		for distance = 0, scanDistance, sampleSpacing do
			local heights = {}
			local normalValues = {}
			local displacementHits = 0

			for _, lateral in ipairs(laneOffsets) do
				local samplePos = pos + forward * distance + right * lateral

				local tr = util.TraceLine({
					start = samplePos + Vector(0, 0, obbMaxs.z + maxStepHeight + 24),
					endpos = samplePos + Vector(0, 0, obbMins.z - maxStepHeight - 32),
					filter = self,
					mask = MASK_SOLID_BRUSHONLY
				})

				if tr.Hit && tr.HitNormal.z > 0.35 then
					heights[#heights + 1] = tr.HitPos.z
					normalValues[#normalValues + 1] = tr.HitNormal.z

					if tr.HitTexture == "**displacement**" then
						displacementHits = displacementHits + 1
						displacementDetected = true
					end
				end
			end

			if #heights > 0 then
				samples[#samples + 1] = {distance = distance, height = GetMedian(heights), normalZ = GetMedian(normalValues), displacement = displacementHits >= math.min(2, #heights), valid = true}
			else
				samples[#samples + 1] = {distance = distance, valid = false}
			end
		end

		local detectedSteps = 0
		local previousSample = nil

		for i = 1, #samples do
			local current = samples[i]

			if !current.valid then
				previousSample = nil
			else
				if previousSample then
					local distanceDifference = current.distance - previousSample.distance
					local heightDifference = current.height - previousSample.height

					if heightDifference > 1 && distanceDifference > 0 then
						local gradient = heightDifference / distanceDifference

						local isDisplacement = current.displacement || previousSample.displacement
						local normalThreshold = isDisplacement && displacementNormalThreshold or slopeNormalThreshold
						local gradientThreshold = isDisplacement and 0.45 or 0.40
						local minimumRise = isDisplacement && minDisplacementStepHeight or minStepHeight

						local lowestNormal = math.min(current.normalZ, previousSample.normalZ)
						local isSlope = lowestNormal < normalThreshold || gradient < gradientThreshold

						if isSlope then
							slopeDetected = true
						end

						if !isSlope && heightDifference >= minimumRise && heightDifference <= maxStepHeight then
							local nextSample = samples[i + 1]
							local treadContinues = nextSample && nextSample.valid && math.abs(nextSample.height - current.height) <= 5 && nextSample.normalZ >= 0.85
							local largeStep = heightDifference >= 10

							if treadContinues || largeStep then
								detectedSteps = detectedSteps + 1
							end
						end
					end
				end

				previousSample = current
			end
		end

		self.Charge_StepDetected = detectedSteps > 0
		self.Charge_SlopeDetected = slopeDetected
		self.Charge_DisplacementDetected = displacementDetected
		self.Charge_DetectedSteps = detectedSteps

		if detectedSteps > 0 then
			local velocity = self:GetVelocity()
			local multiplier = 1.34 ^ math.min(detectedSteps - 1, 3)

			local targetVelocity = math.min(stepVelocity * multiplier, maxStepVelocity)
			local velocityDifference = targetVelocity - velocity.z

			if velocityDifference > 0 then
				local velocityIncrease = math.min(velocityDifference, maxVelocityChange)

				self:SetVelocity(Vector(0, 0, velocityIncrease))
			end
		end
	end

	local wallHullMins, wallHullMaxs = self:OBBMins(), self:OBBMaxs()

	local wallTrace = util.TraceHull({
		start = self:GetPos(),
		endpos = self:GetPos() + self:GetForward() * 60,
		mins = Vector(wallHullMins.x, wallHullMins.y, 32),
		maxs = self:OBBMaxs(),
		filter = self,
		mask = MASK_SOLID_BRUSHONLY
	})

	if wallTrace.Hit then
		local normal = wallTrace.HitNormal

		if normal.z > 0.25 then
			return
		end

		util.ScreenShake(self:GetPos(), 16, 400, 2, 1024)

		self:EmitSound("npc/alien_grunt/ag_charger_smash_0" .. math.random(1, 3) .. ".wav", 90, math.random(70, 80))
		ParticleEffect("gonarch_footstep_4", self:GetPos() + self:GetUp() * 30, Angle(0,0,0))

		self:StopCharging(true, self.ChargeCooldown * 0.5)
		self:TakeDamage(5)
		return
	end

	local sidePositions = {
		self:GetPos() + self:GetForward() * 60,
		self:GetPos() + self:GetForward() * 60 + self:GetRight() * 30,
		self:GetPos() + self:GetForward() * 60 - self:GetRight() * 30,
	}

	for _, sidePos in ipairs(sidePositions) do
		local tr = util.TraceHull({
			start = self:GetPos(),
			endpos = sidePos,
			mins = Vector(-18, -18, 32),
			maxs = Vector(18, 18, 72),
			filter = self,
			mask = MASK_SOLID
		})
 
		if tr.Hit then
			self:StopCharging(true, self.ChargeCooldown * 0.5)
			return
		end
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:ChargeAtEnemy(duration)
	if self.Charging then return end

	self.Charging = true
	self.Charge_ApplyForceCountdownStarted = false
	self.Charge_ShouldApplyForce = false

	self:VJ_ACT_PLAYACTIVITY("chargestart", true, false, true)

	local seq = self:LookupSequence("chargestart")
	local animDuration = 0
	
	self:EmitSound("npc/stampeder/grumble" .. math.random(1, 3) .. ".wav", 90, math.random(90, 110))

	if seq and seq > 0 then
		animDuration = self:SequenceDuration(seq)
	end

	if animDuration <= 0 then
		animDuration = 0.5
	end

	timer.Simple(animDuration, function()
		if not IsValid(self) then return end
		if not self.Charging then return end
		if self.DeathAnimationCodeRan then return end

		local enemy = self:GetEnemy()
		if not IsValid(enemy) then
			self:StopCharging(true, self.ChargeCooldown * 0.5)
			return
		end

		self:VJ_ACT_PLAYACTIVITY(ACT_SPECIAL_ATTACK1, true, duration, false)

		VJ.EmitSound(self, "npc/stampeder/misc" .. math.random(1, 2) .. ".wav", 70)
		VJ.EmitSound(self, "npc/alien_grunt/ag_charging1.wav", 70)

		timer.Simple(duration, function()
			if IsValid(self) && self.Charging then
				self:StopCharging(true, self.ChargeCooldown)
			end
		end)
	end)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:StopCharging(UseAnimation,nextcharge)
	if self.DeathAnimationCodeRan then return end
	self:StopSound("npc/alien_grunt/ag_charging1.wav")

	self.MovementType = VJ_MOVETYPE_STATIONARY
	self.CanTurnWhileStationary = false
	self.HasMeleeAttack = false
	self.HasRangeAttack = false
	self.IsGuard = true
	self.CallForHelp = false

	if UseAnimation then self:VJ_ACT_PLAYACTIVITY("chargeend", true, self:SequenceDuration(self:LookupSequence( "chargeend" )), true) end

	timer.Simple(self:SequenceDuration(self:LookupSequence( "chargeend" )), function() if IsValid(self) then
		self.MovementType = VJ_MOVETYPE_GROUND
		self.CanTurnWhileStationary = true
		self.HasMeleeAttack = true
		self.HasRangeAttack = false
		self.IsGuard = false
		self.CallForHelp = true
	end end)

	self.Charging = false
	self.Charge_ShouldApplyForce = false

	self:StopChargeTrail()

	self.NextChargeTime = CurTime() + nextcharge
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnKilled(dmginfo,hitgroup)
	VJ_EmitSound(self,"npc/antlion/antlion_shoot3.wav",100,60)
	util.VJ_SphereDamage(self,self,self:GetPos(),150,64,DMG_NERVEGAS,true,true)
	util.ScreenShake(self:GetPos(),44,1000,2,1000)
	ParticleEffect("antlion_gib_02",self:GetPos() + self:GetUp()* 10,Angle(0,0,0),nil)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnRemove()
	self:StopSound("npc/alien_grunt/ag_charging1.wav")
	self:StopChargeTrail()
end