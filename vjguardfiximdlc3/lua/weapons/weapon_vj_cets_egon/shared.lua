if not file.Exists("autorun/vj_base_autorun.lua", "LUA") then return end
--------------------------------------------------------------------------------|
SWEP.Base = "weapon_vj_base"
SWEP.PrintName = "Gluon Gun"
SWEP.Category = "Half-Life 2"
SWEP.Author = "VALVe"
SWEP.DrawWeaponInfoBox = false
SWEP.BounceWeaponIcon = false
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.AdminOnly = false
SWEP.FiresUnderwater = false
SWEP.ViewModelFOV = 86
SWEP.ViewModel = "models/weapons/c_hl2_egon.mdl"
SWEP.WorldModel = "models/weapons/w_hl2_egon.mdl"
SWEP.ViewModelFlip = false
SWEP.UseHands = true
--------------------------------------------------------------------------------|
SWEP.Purpose = false
SWEP.AutoSwitchTo = true
SWEP.AutoSwitchFrom = false
SWEP.Weight = 2
SWEP.Slot = 3
SWEP.SlotPos = 4
--------------------------------------------------------------------------------|
SWEP.Spin = 0
SWEP.SpinTimer = CurTime()
SWEP.Idle = 0
SWEP.IdleTimer = CurTime()
SWEP.Recoil = 0
SWEP.RecoilTimer = CurTime()
--------------------------------------------------------------------------------|
SWEP.Temp = 0
SWEP.HasFiredGauss = false
SWEP.GluonNextAmmoUseTime = nil

SWEP.Firing = false
SWEP.LoopStartTime = 0

SWEP.Mode = 1
SWEP.ModeC = 0
SWEP.StopS = 0

SWEP.DroppedW = 1
--------------------------------------------------------------------------------|
SWEP.Primary.Sound = ""
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = 24
SWEP.Primary.MaxAmmo = 8192
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "GaussEnergy"
SWEP.Primary.TracerType = "cets_taubeam_tracer"
SWEP.Primary.Damage = 14
SWEP.Primary.Spread = 0
SWEP.Primary.NumberofShots = 1
SWEP.Primary.Delay = 0.1
SWEP.Primary.Force = false
SWEP.Primary.TakeAmmo = 1
--------------------------------------------------------------------------------|
SWEP.Secondary.Sound = "Cets_Weapon_Tau.Charge"
SWEP.Secondary.ClipSize = 0
SWEP.Secondary.DefaultClip = 0
SWEP.Secondary.Delay = 2
SWEP.Secondary.Automatic = true
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.Damage = 100
SWEP.Secondary.TakeAmmo = 1
--------------------------------------------------------------------------------|
SWEP.NPC_NextPrimaryFire = 4
SWEP.NPC_TimeUntilFireExtraTimers = {0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1, 1.1, 1.2, 1.3, 1.4, 1.5}
SWEP.NPC_TimeUntilFire = 0.1
SWEP.NPC_CustomSpread = 0.4
SWEP.NPC_ReloadSound = "hl1/weapons/aug_boltslap.wav"
SWEP.NPC_HasSecondaryFire = false
--------------------------------------------------------------------------------|
function SWEP:StartGluonBeam(endPos)
	if not SERVER then return end

	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	if self.GluonBeamActive && self.GluonBeamMode == self.Mode then
		if endPos then
			self:UpdateGluonBeam(endPos)
		end

		return
	end

	if self.GluonBeamActive then
		self:StopGluonBeam()
	end

	local startPos = owner:GetShootPos()

	if not endPos then
		endPos = startPos + owner:GetAimVector() * 2048
	end

	self.GluonBeamActive = true
	self.GluonBeamMode = self.Mode
	self.GluonBeamEnd = endPos

	self:SetNW2Bool("CETS_GluonBeamActive", true)
	self:SetNW2Vector("CETS_GluonBeamEnd", endPos)
	self:SetNW2Int("CETS_GluonBeamMode", self.Mode)

	local effectdata = EffectData()
	effectdata:SetStart(startPos)
	effectdata:SetOrigin(endPos)
	effectdata:SetAttachment(1)
	effectdata:SetEntity(self)

	local effectName = self.Mode == 0 && "effect_cets_egonbeam" or "effect_cets_egonbeam_weak"

	util.Effect(effectName, effectdata, true, true)
end
--------------------------------------------------------------------------------|
function SWEP:UpdateGluonBeam(endPos)
	if not SERVER or not self.GluonBeamActive then return end
	if not endPos then return end

	self.GluonBeamEnd = endPos
	self:SetNW2Vector("CETS_GluonBeamEnd", endPos)
end
--------------------------------------------------------------------------------|
function SWEP:StopGluonBeam()
	if SERVER then
		self:SetNW2Bool("CETS_GluonBeamActive", false)
	end

	self.GluonBeamActive = false
	self.GluonBeamMode = nil
end
--------------------------------------------------------------------------------|
function SWEP:StopGluonFiring()
	self.Firing = false
	self.GluonNextAmmoUseTime = nil

	self:StopGluonBeam()

	if self.FireLoop then
		self.FireLoop:Stop()
	end

	self:StopSound("weapons/egon/egon_windup2.wav")
	self:StopSound("weapons/egon/egon_run3.wav")

	local owner = self:GetOwner()

	if IsValid(owner) then
		owner:StopSound("weapons/egon/egon_windup2.wav")
		owner:StopSound("weapons/egon/egon_run3.wav")

		if owner:IsPlayer() && owner:GetActiveWeapon() == self then
			self:SendWeaponAnim(ACT_VM_IDLE)
		end
	end

	self.NextStopFireLoop = 0
end
--------------------------------------------------------------------------------|
function SWEP:RestartGluonBeam()
	if not SERVER or not self.Firing then return end

	local endPos = self.GluonBeamEnd

	self:StopGluonBeam()
	self:StartGluonBeam(endPos)
end
--------------------------------------------------------------------------------|
function SWEP:GetGluonAmmoUseInterval()
	if self.Mode == 0 then
		return 0.1
	end

	return 0.24
end
--------------------------------------------------------------------------------|
function SWEP:ConsumeGluonAmmo()
	if not SERVER then return true end

	local owner = self:GetOwner()
	if not IsValid(owner) or not owner:IsPlayer() then return true end
	if not self.Firing then return true end

	if self:Ammo1() <= 0 then return false end

	local now = CurTime()
	local nextUse = self.GluonNextAmmoUseTime

	if nextUse ~= nil && now < nextUse then
		return true
	end

	self:TakePrimaryAmmo(1)
	self.GluonNextAmmoUseTime = now + self:GetGluonAmmoUseInterval()

	return self:Ammo1() > 0
end
--------------------------------------------------------------------------------|
function SWEP:CustomOnInitialize()
	local owner = self:GetOwner()

	if IsValid(owner) && owner:IsPlayer() then
		self:SetWeaponHoldType("physgun")
		self.Idle = 0
		self.IdleTimer = CurTime() + 1
	elseif IsValid(owner) && owner:IsNPC() then
		self:SetWeaponHoldType("ar2")
		self.Primary.ClipSize = 999999
		self.Primary.DefaultClip = 999999
		self.Primary.MaxAmmo = 999999
	end

	self.Firing = false
	self.GluonNextAmmoUseTime = nil
	self.GluonBeamActive = false
	self.GluonBeamMode = nil
	self.GluonBeamEnd = nil
	self.LoopStartTime = 0

	self.FireLoop = CreateSound(self, "weapons/egon/egon_run3.wav")

	if self.FireLoop then
		self.FireLoop:SetSoundLevel(80)
		self.FireLoop:ChangePitch(self.Mode == 0 && 120 or 100)
	end
end
--------------------------------------------------------------------------------|
function SWEP:CustomOnDeploy()
	local owner = self:GetOwner()

	if self.FireLoop then
		self.FireLoop:Stop()
	end

	self:StopGluonBeam()
	self:StopSound("weapons/egon/egon_off1.wav")

	if IsValid(owner) then
		owner:StopSound("weapons/egon/egon_off1.wav")
	end

	if IsValid(owner) && owner:IsPlayer() then
		self:SetWeaponHoldType("physgun")
		self:SendWeaponAnim(ACT_VM_DRAW)

		self:SetNextPrimaryFire(CurTime() + 0.5)
		self:SetNextSecondaryFire(CurTime() + 0.5)

		self.Spin = 0
		self.SpinTimer = CurTime()

		self.Idle = 0
		self.IdleTimer = CurTime() + owner:GetViewModel():SequenceDuration()

		self.Recoil = 0
		self.RecoilTimer = CurTime()

		return true

	elseif IsValid(owner) && owner:IsNPC() then
		self:SetWeaponHoldType("ar2")
		self.Primary.ClipSize = 999999
		self.Primary.DefaultClip = 999999
		self.Primary.MaxAmmo = 999999
	end
end
--------------------------------------------------------------------------------|
function SWEP:CustomOnHolster()
	local owner = self:GetOwner()

	self:StopGluonBeam()
	self.Firing = false
	self.GluonNextAmmoUseTime = nil

	if IsValid(owner) && owner:IsPlayer() then
		self:SetWeaponHoldType("physgun")
		self:StopSound("weapons/egon/egon_off1.wav")

		self.Spin = 0
		self.SpinTimer = CurTime()

		self.Idle = 0
		self.IdleTimer = CurTime()

		self.Recoil = 0
		self.RecoilTimer = CurTime()

	elseif IsValid(owner) && owner:IsNPC() then
		self:SetWeaponHoldType("ar2")
		self:StopSound("weapons/egon/egon_off1.wav")

		self.Primary.ClipSize = 999999
		self.Primary.DefaultClip = 999999
		self.Primary.MaxAmmo = 999999
	end

	if self.FireLoop then
		self.FireLoop:Stop()
	end

	return true
end
--------------------------------------------------------------------------------|
function SWEP:ApplyGluonDamage(ent, owner, hitPos, damageAmount, normalDamageType)
	if not SERVER then return end
	if not IsValid(ent) or not IsValid(owner) then return end

	local dmg = DamageInfo()

	dmg:SetAttacker(owner)
	dmg:SetInflictor(self)
	dmg:SetDamagePosition(hitPos)
	
	if IsValid(ent) && ent != self && ent != self:GetOwner() && self.Mode == 0 then
		if ent:GetClass() == "npc_voltigore_baby_vj_cets" then return end
		local owner = self:GetOwner()

		if !IsValid(ent) || ent == self || ent == owner || self.Mode != 0 then return end

		local mins = ent:OBBMins()
		local maxs = ent:OBBMaxs()
		local size = maxs - mins

		local maxDimension = math.max(size.x, size.y, size.z)
		local isSmallMedium = maxDimension <= 80

		local isPhysicsProp = ent:GetMoveType() == MOVETYPE_VPHYSICS && IsValid(ent:GetPhysicsObject())

		local isNPC = ent:IsNPC()
		local shouldDissolve = false

		if isPhysicsProp && isSmallMedium then
			shouldDissolve = true
		end

		if isNPC && isSmallMedium then
			local health = ent:Health()
			local maxHealth = ent:GetMaxHealth()

			if maxHealth > 0 && health > 0 && health <= maxHealth * 0.5 then
				shouldDissolve = true
			end
		end

		if shouldDissolve then
			CETS_DissolveEntity(ent, CETS_DISSOLVE_NORMAL, {
				sparkAmount = 64,
				glowAmount = 32,

				coreSparkAmount = 128,
				coreGlowAmount = 64,

				sparkMaterial = "effects/energysplash",
				glowMaterial = "effects/combinemuzzle2_dark",
				teslaGlowMaterial = "effects/blueflare1",
				teslaBeamMaterial = "sprites/tp_beam001",

				magnitude = 122,
				remove = true,

				sound = "weapons/egon/egon_dissolve.wav",
				soundLevel = 85,
				soundPitch = 100,
				soundVolume = 1
			})
		end

	elseif ent:GetClass() == "npc_zombie" or ent:GetClass() == "npc_fastzombie" or ent:GetClass() == "npc_voltigore_baby_vj_cets" or ent:GetClass() == "npc_armorzom_vj_cets" && self.Mode == 1 then
		local maxHealth = math.max(ent:GetMaxHealth(), ent:Health(), 1)

		local splitDamage = math.max(ent:Health() + 1, maxHealth * 0.51)

		dmg:SetDamage(splitDamage)
		dmg:SetDamageType(bit.bor(DMG_SLASH, DMG_CRUSH, DMG_ENERGYBEAM, DMG_SONIC))

		local forceDirection = (hitPos - owner:WorldSpaceCenter()):GetNormalized()
		dmg:SetDamageForce(forceDirection * 8000)
	else
		dmg:SetDamage(damageAmount)
		dmg:SetDamageType(normalDamageType)
	end

	if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then
		ent:TakeDamageInfo(dmg)
	end
end
--------------------------------------------------------------------------------|
function SWEP:PrimaryAttack(UseAlt)
	local curTime = CurTime()

	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	if owner:IsPlayer() && self.FiresUnderwater == false && owner:WaterLevel() == 3 then
		self:StopGluonFiring()

		self:SetNextPrimaryFire(curTime + 0.2)
		self:SetNextSecondaryFire(curTime + 0.2)

		return
	end

	self:SetNextPrimaryFire(curTime + self.Primary.Delay)

	local isNPC = owner:IsNPC()
	local isPly = owner:IsPlayer()
	local spawnPos = self:GetBulletPos()


	if self:Ammo1() > 0 then
		if SERVER then
			local muzzleLight = ents.Create("light_dynamic")
			muzzleLight:SetKeyValue("brightness", 4)

			if self.Mode == 0 then
				muzzleLight:SetKeyValue("distance", 128)
			else
				muzzleLight:SetKeyValue("distance", 64)
			end

			if owner:IsPlayer() then
				muzzleLight:SetPos(owner:GetShootPos() + owner:GetForward(self) * 40 + owner:GetUp(self) * -10)
			else
				muzzleLight:SetPos(spawnPos)
			end

			if self.Mode == 0 then
				muzzleLight:SetColor(Color(64, 32, 255, 255))
			else
				muzzleLight:SetColor(Color(64, 128, 255, 255))
			end
			
			muzzleLight:Spawn()
			muzzleLight:Activate()
			muzzleLight:Fire("TurnOn")
			muzzleLight:Fire("Kill", nil, 0.07)
			self:DeleteOnRemove(muzzleLight)
		end
	end

	if isNPC then
		if not self.Firing then
			self.Firing = true
			self:EmitSound("weapons/egon/egon_windup2.wav")
			self.LoopStartTime = CurTime() + SoundDuration("weapons/egon/egon_windup2.wav", 80, 120) - 0.8
		end

		local ene = owner:GetEnemy()
		local aimPos

		if owner.GetAimPosition then
			aimPos = owner:GetAimPosition(ene, spawnPos, 0)
		elseif IsValid(ene) then
			aimPos = ene:WorldSpaceCenter()
		else
			aimPos = spawnPos + owner:GetAimVector() * 2048
		end

		local spread = owner.GetAimSpread && owner:GetAimSpread(ene, aimPos, self.NPC_CustomSpread or 1) or (self.NPC_CustomSpread or 1)

		if self.Reloading or self:GetNextSecondaryFire() > curTime then return end
		if not owner.VJ_IsBeingControlled && not IsValid(ene) then return end

		if self:Clip1() <= 0 then return end
		if not self:CanPrimaryAttack() then return end
		if self:OnPrimaryAttack("Init") == true then return end

		if owner.IsVJBaseSNPC then
			timer.Simple(self.NPC_ExtraFireSoundTime or 0, function()
				if IsValid(self) && IsValid(owner) then
					VJ.EmitSound(owner, self.NPC_ExtraFireSound, self.NPC_ExtraFireSoundLevel, math.Rand(self.NPC_ExtraFireSoundPitch.a, self.NPC_ExtraFireSoundPitch.b))
				end
			end)
		end

		if SERVER then
			local fireSd = VJ.PICK(self.Primary.Sound)

			if fireSd ~= false then
				self:EmitSound(fireSd, self.Primary.SoundLevel, math.random(self.Primary.SoundPitch.a, self.Primary.SoundPitch.b), self.Primary.SoundVolume, CHAN_WEAPON, 0, 0, VJ_RecipientFilter)
			end

			if self.Primary.HasDistantSound then
				local fireFarSd = VJ.PICK(self.Primary.DistantSound)

				if fireFarSd ~= false then
					self:EmitSound(fireFarSd, self.Primary.DistantSoundLevel, math.random(self.Primary.DistantSoundPitch.a, self.Primary.DistantSoundPitch.b), self.Primary.DistantSoundVolume, CHAN_AUTO, 0, 0, VJ_RecipientFilter)
				end
			end
		end

		if owner.IsVJBaseSNPC_Human && owner.AnimTbl_WeaponAttackGesture then
			owner:PlayAnim(owner.AnimTbl_WeaponAttackGesture, false, false, false, 0, {AlwaysUseGesture = true})
		end

		local targetPos = aimPos

		if IsValid(ene) then
			targetPos = ene:GetPos() + ene:OBBCenter()
		end

		util.ParticleTracerEx("gluon_beam_startup_thirdperson_weak", spawnPos, targetPos, false, self:EntIndex(), 1)

		self:StartGluonBeam(targetPos)

		local bullet = {}
		bullet.Num = self.Primary.NumberofShots
		bullet.Src = owner:GetShootPos()
		bullet.Dir = (aimPos - spawnPos):GetNormal()

		local npcSpread = 0.001
		bullet.Spread = Vector(npcSpread, npcSpread, 0)

		bullet.Tracer = 0
		bullet.TracerName = self.Primary.TracerType
		bullet.Force = self.Primary.Force
		bullet.Damage = 0
		bullet.AmmoType = self.Primary.Ammo
		bullet.Angles = self:GetAngles()

		bullet.Callback = function(attacker, tracer, tr, dmginfo)
			if not IsValid(self) or not IsValid(owner) then return end

			local hitPos = tr && tr.HitPos or (tracer && tracer.HitPos) or targetPos

			if SERVER then
				util.ScreenShake(hitPos, 4, 256, 1, 64)
				self:UpdateGluonBeam(hitPos)
			end

			local radius = 64

			for _, ent in ipairs(ents.FindInSphere(hitPos, radius)) do
				if not IsValid(ent) or ent == owner or ent == self then continue end

				if SERVER && (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot()) then
					self:ApplyGluonDamage(ent, owner, hitPos, self.Primary.Damage / 2, bit.bor(DMG_ALWAYSGIB, DMG_ENERGYBEAM))
				end
			end

			local radius1 = 128

			for _, ent in ipairs(ents.FindInSphere(hitPos, radius1)) do
				if not IsValid(ent) or ent == owner then continue end
				if not SERVER then continue end

				local class = ent:GetClass()

				if class == "npc_turret_floor" then
					ent:Fire("SelfDestruct")
				elseif class == "npc_rollermine" then
					ent:Fire("RespondToExplodeChirp")
				elseif class == "npc_helicopter" or class == "npc_combinegunship" then
					local blast = DamageInfo()
					blast:SetAttacker(owner)
					blast:SetInflictor(self)
					blast:SetDamage(self.Primary.Damage)
					blast:SetDamageType(bit.bor(DMG_BLAST, DMG_AIRBOAT, DMG_ENERGYBEAM, DMG_SHOCK, DMG_GENERIC))
					blast:SetDamagePosition(hitPos)

					ent:TakeDamageInfo(blast)
					ent:SetHealth(ent:Health() - self.Primary.Damage)
				end
			end

			ParticleEffect("egon_beam_cloud1b_weak", hitPos, Angle(0, 0, 0), nil)

			local cloudLight = ents.Create("light_dynamic")
			cloudLight:SetKeyValue("brightness", 1)

			if self.Mode == 0 then
				cloudLight:SetKeyValue("distance", 128)
			else
				cloudLight:SetKeyValue("distance", 64)
			end

			cloudLight:SetPos(hitPos)

			if self.Mode == 0 then
				cloudLight:SetColor(Color(64, 32, 255, 255))
			else
				cloudLight:SetColor(Color(64, 128, 255, 255))
			end
			
			cloudLight:Spawn()
			cloudLight:Activate()
			cloudLight:Fire("TurnOn")
			cloudLight:Fire("Kill", nil, 0.08)
			self:DeleteOnRemove(cloudLight)

			return {effects = false}
		end

		owner:FireBullets(bullet)

		self.NextStopFireLoop = CurTime() + 0.2

		if self.Firing && CurTime() >= self.LoopStartTime then
			if self.FireLoop && not self.FireLoop:IsPlaying() then
				self.FireLoop:PlayEx(1, 100)
			end
		end

		return
	end

	if isPly then
		if not self.Firing then
			if self:Ammo1() <= 0 then return end

			self.Firing = true
			self.GluonNextAmmoUseTime = nil

			if self.Mode == 0 then
				if SERVER then
					if IsValid(owner) && owner:IsPlayer() && owner:Alive() then
						local pushForce = 256

						if pushForce > 0 && not owner:InVehicle() then
							local pushDirection = owner:GetAimVector()
							pushDirection.z = 0

							if pushDirection:LengthSqr() > 0.001 then
								pushDirection:Normalize()
	
								local airMultiplier = owner:OnGround() && 1 or (0.5)
								owner:SetVelocity(-pushDirection * pushForce * airMultiplier)
							end
						end
					end
				end

				self:EmitSound("hl1/weapons/electro" .. math.random(4, 6) .. ".wav", 80, 100, 1, CHAN_AUTO)
				self:EmitSound("weapons/egon/egon_windup2.wav", 80, 120)

				self.LoopStartTime = CurTime() + SoundDuration("weapons/egon/egon_windup2.wav") - 0.8
			else
				self:EmitSound("weapons/egon/egon_windup2.wav", 80, 100)
				self.LoopStartTime = CurTime() + SoundDuration("weapons/egon/egon_windup2.wav") - 0.2
			end
		end

		if self:Ammo1() <= 0 then return end
		if not owner:Alive() then return end
		if owner:GetActiveWeapon() ~= self then return end
		if self.Spin == 1 then return end

		local tr = owner:GetEyeTrace()
		local hitPos = tr.HitPos

		self:StartGluonBeam(hitPos)
		self:UpdateGluonBeam(hitPos)

		if self.Mode == 0 then
			ParticleEffect("egon_beam_cloud1b", hitPos, Angle(0, 0, 0), nil)
		else
			ParticleEffect("egon_beam_cloud1b_weak", hitPos, Angle(0, 0, 0), nil)
		end


		if self.Mode == 0 then
			local radius = 32

			for _, ent in ipairs(ents.FindInSphere(hitPos, radius)) do
				if not IsValid(ent) then continue end
				if not SERVER then continue end

				if ent ~= self then
					//if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then
						local damageAmount = self.Primary.Damage

						self:ApplyGluonDamage(ent, owner, hitPos, damageAmount, bit.bor(DMG_ALWAYSGIB, DMG_SLASH, DMG_ENERGYBEAM, DMG_SHOCK))
					//end
				end
			end

			local radius1 = 64

			for _, ent in ipairs(ents.FindInSphere(hitPos, radius1)) do
				if not IsValid(ent) or ent == owner then continue end
				if not SERVER then continue end

				local class = ent:GetClass()

				if class == "npc_turret_floor" then
					ent:Fire("SelfDestruct")
				elseif class == "npc_rollermine" then
					ent:Fire("RespondToExplodeChirp")
				elseif class == "npc_helicopter" or class == "npc_strider" or class == "npc_combinegunship" or class == "npc_crabsynth_vj_cets" then
					local blast = DamageInfo()
					blast:SetAttacker(owner)
					blast:SetInflictor(self)
					blast:SetDamage(self.Primary.Damage)
					blast:SetDamageType(bit.bor(DMG_BLAST, DMG_AIRBOAT, DMG_ENERGYBEAM, DMG_SHOCK, DMG_GENERIC))
					blast:SetDamagePosition(hitPos)

					ent:TakeDamageInfo(blast)
					ent:SetHealth(ent:Health() - self.Primary.Damage)
				end
			end

			if SERVER then
				util.ScreenShake(hitPos, 4, 256, 1, 64)
			end
		else
			local radius = 16

			for _, ent in ipairs(ents.FindInSphere(hitPos, radius)) do
				if not IsValid(ent) then continue end
				if not SERVER then continue end

				if ent ~= self then
					//if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then
						local damageAmount = self.Primary.Damage / 2

						self:ApplyGluonDamage(ent, owner, hitPos, damageAmount, bit.bor(DMG_ALWAYSGIB, DMG_SLASH, DMG_ENERGYBEAM, DMG_SHOCK))
					//end
				end
			end

			local radius1 = 128

			for _, ent in ipairs(ents.FindInSphere(hitPos, radius1)) do
				if not IsValid(ent) or ent == owner then continue end
				if not SERVER then continue end

				local class = ent:GetClass()

				if class == "npc_turret_floor" then
					ent:Fire("SelfDestruct")
				elseif class == "npc_rollermine" then
					ent:Fire("RespondToExplodeChirp")
				elseif class == "npc_helicopter" then
					local blast = DamageInfo()
					blast:SetAttacker(owner)
					blast:SetInflictor(self)
					blast:SetDamage(self.Primary.Damage)
					blast:SetDamageType(bit.bor(DMG_BLAST, DMG_AIRBOAT, DMG_ENERGYBEAM, DMG_SHOCK, DMG_GENERIC))
					blast:SetDamagePosition(hitPos)

					ent:TakeDamageInfo(blast)
					ent:SetHealth(ent:Health() - self.Primary.Damage)
				end
			end

			if SERVER then
				util.ScreenShake(hitPos, 2, 128, 1, 64)
			end
		end

		local bullet = {}
		bullet.Num = self.Primary.NumberofShots
		bullet.Src = owner:GetShootPos()
		bullet.Dir = owner:GetAimVector()
		bullet.Ang = owner:GetAngles()
		bullet.Spread = Vector(self.Primary.Spread, self.Primary.Spread, 0)
		bullet.Tracer = 0
		bullet.TracerName = self.Primary.TracerType
		bullet.Force = self.Primary.Force
		bullet.Damage = 0
		bullet.AmmoType = self.Primary.Ammo

		bullet.Callback = function(attacker, tracer, trace, dmginfo)
			if SERVER then
				local cloudLight = ents.Create("light_dynamic")
				cloudLight:SetKeyValue("brightness", 1)

				if self.Mode == 0 then
					cloudLight:SetKeyValue("distance", 128)
				else
					cloudLight:SetKeyValue("distance", 64)
				end

				cloudLight:SetPos(hitPos)

				if self.Mode == 0 then
					cloudLight:SetColor(Color(64, 32, 255, 255))
				else
					cloudLight:SetColor(Color(64, 128, 255, 255))
				end
			
				cloudLight:Spawn()
				cloudLight:Activate()
				cloudLight:Fire("TurnOn")
				cloudLight:Fire("Kill", nil, 0.08)
				self:DeleteOnRemove(cloudLight)
			end

			return {effects = false}
		end

		owner:FireBullets(bullet)

		self.NextStopFireLoop = CurTime() + 0.2

		if self.Firing && CurTime() >= self.LoopStartTime then
			if self.FireLoop && not self.FireLoop:IsPlaying() then
				self.FireLoop:PlayEx(1, 100)
			end
		end

		self:ConsumeGluonAmmo()

		if self:Ammo1() <= 0 then
			self:EmitSound("Cets_Weapon_Tau.FireNOO")
			self:SetNextPrimaryFire(CurTime() + 0.2)
			self:SetNextSecondaryFire(CurTime() + 0.2)
		end

		if CurTime() >= (self.NextVMAnim or 0) then
			self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)

			local vm = owner:GetViewModel()

			if IsValid(vm) then
				self.NextVMAnim = CurTime() + vm:SequenceDuration()
			end
		end

		if self.Mode == 0 then
			util.ParticleTracerEx("gluon_beam_startup_thirdperson", self.Owner:GetShootPos(), hitPos, false, self:EntIndex(), 1)
		else
			util.ParticleTracerEx("gluon_beam_startup_thirdperson_weak", self.Owner:GetShootPos(), hitPos, false, self:EntIndex(), 1)
		end

		owner:SetAnimation(PLAYER_ATTACK1)

		self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
		self:SetNextSecondaryFire(CurTime() + self.Primary.Delay)
	end
end
--------------------------------------------------------------------------------|
function SWEP:SecondaryAttack()
	if CurTime() < self:GetNextSecondaryFire() then return end

	self:StopGluonFiring()

	self:SetNextSecondaryFire(CurTime() + 2)
	self:SetNextPrimaryFire(CurTime() + 1)

	self:StopSound("weapons/egon/egon_run3.wav")

	local owner = self:GetOwner()

	if IsValid(owner) then
		owner:StopSound("weapons/egon/egon_run3.wav")
	end

	timer.Simple(0.1, function()
		if not IsValid(self) or self.ModeC == 1 then return end

		local owner = self:GetOwner()
		if not IsValid(owner) then return end

		local vm = owner:GetViewModel()

		if IsValid(vm) then
			local seq = vm:LookupSequence("fidget1")

			if seq >= 0 then
				vm:SendViewModelMatchingSequence(seq)
			end
		end

		self.ModeC = 1
		self:EmitSound("weapons/egon/fidget.wav")

		timer.Simple(0.1, function()
			if not IsValid(self) then return end

			if self.Mode == 0 then
				self.Mode = 1
			else
				self.Mode = 0
			end

			if self.Firing then
				local endPos = self.GluonBeamEnd

				if not endPos && IsValid(owner) then
					endPos = owner:GetShootPos() + owner:GetAimVector() * 2048
				end

				self:StopGluonBeam()
				self:StartGluonBeam(endPos)
			end

			timer.Simple(0.1, function()
				if not IsValid(self) then return end
				self.ModeC = 0
			end)
		end)
	end)
end
--------------------------------------------------------------------------------|
function SWEP:CustomOnThink()
	local owner = self:GetOwner()

	if not IsValid(owner) then
		self:StopGluonFiring()
		return
	end

	if owner:IsPlayer() && self.FiresUnderwater == false && owner:WaterLevel() == 3 then
		if self.Firing or self.GluonBeamActive then
			self:StopGluonFiring()
		end

		return
	end

	if self.Firing then
		local stop = false

		if owner:IsPlayer() then
			stop = not owner:KeyDown(IN_ATTACK)

			if not stop then
				self:ConsumeGluonAmmo()
				stop = self:Ammo1() <= 0
			end

		elseif owner:IsNPC() then
			stop = CurTime() > (self.NextStopFireLoop or 0)
		end

		if stop then
			self.Firing = false
			self.GluonNextAmmoUseTime = nil
			self:StopGluonBeam()

			self:SendWeaponAnim(ACT_VM_IDLE)

			if self.FireLoop && self.FireLoop:IsPlaying() then
				self.FireLoop:Stop()
			end

			self:StopSound("weapons/egon/egon_windup2.wav")
			owner:StopSound("weapons/egon/egon_windup2.wav")

			self:StopSound("weapons/egon/egon_run3.wav")
			owner:StopSound("weapons/egon/egon_run3.wav")

			self:EmitSound("weapons/egon/egon_off1.wav")
		end
	end

	if self.FireLoop && self.FireLoop:IsPlaying() then
		local targetPitch = self.Mode == 0 && 120 or 100

		self.CurrentPitch = self.CurrentPitch or targetPitch
		self.CurrentPitch = Lerp(FrameTime() * 8, self.CurrentPitch, targetPitch)

		self.FireLoop:ChangePitch(self.CurrentPitch, 0)
	end

	if owner:IsPlayer() && self:Ammo1() > self.Primary.MaxAmmo then
		owner:SetAmmo(self.Primary.MaxAmmo, self.Primary.Ammo)
	end
end
--------------------------------------------------------------------------------|
function SWEP:OwnerDeath()
	self:StopGluonBeam()
	self.Firing = false
	self.GluonNextAmmoUseTime = nil

	if self.FireLoop then
		self.FireLoop:Stop()
	end

	self:StopSound("weapons/egon/egon_run3.wav")
	self:StopSound("weapons/egon/egon_windup2.wav")

	local owner = self:GetOwner()

	if IsValid(owner) then
		owner:StopSound("weapons/egon/egon_run3.wav")
		owner:StopSound("weapons/egon/egon_windup2.wav")
	end
end
--------------------------------------------------------------------------------|
function SWEP:Reload()

end
--------------------------------------------------------------------------------|
function SWEP:OnRemove()
	self:OwnerDeath()
end
--------------------------------------------------------------------------------|
SWEP.ViewModelOffset = Vector(4, 2, 0)
--------------------------------------------------------------------------------|
if CLIENT then
	function SWEP:GetViewModelPosition(EyePos, EyeAng)
		local offset = self.ViewModelOffset

		EyePos = EyePos + EyeAng:Right() * offset.x + EyeAng:Forward() * offset.y + EyeAng:Up() * offset.z

		return EyePos, EyeAng
	end

	local scale = (ScrH() * 0.8) / 480
	local fontSize = math.Clamp(128 * scale, 4, 150)

	surface.CreateFont("CETS_EGONfont_Glow", {
		font = "CETS",
		size = fontSize,
		weight = 500,
		antialias = true,
		additive = true,
		blursize = 5 * scale,
		scanlines = 2 * scale
	})

	surface.CreateFont("CETS_EGONfont", {
		font = "CETS",
		size = fontSize,
		weight = 500,
		antialias = true,
		additive = true
	})

	local function GetHUDColor()
		local path = "resource/ClientScheme.res"

		if not file.Exists(path, "GAME") then
			return Color(255, 220, 0, 220)
		end

		local contents = file.Read(path, "GAME")

		if not contents then
			return Color(255, 220, 0, 220)
		end

		local r, g, b, a = contents:match([["FgColorHud"%s*"(%d+)%s+(%d+)%s+(%d+)%s+(%d+)"]])

		if not r then
			return Color(255, 220, 0, 220)
		end

		return Color(tonumber(r), tonumber(g), tonumber(b), tonumber(a))
	end

	local hudColor = GetHUDColor()
	local glowColor = Color(hudColor.r, hudColor.g, hudColor.b, 255)
	local normalColor = Color(hudColor.r, hudColor.g, hudColor.b, hudColor.a)

	function SWEP:DrawWeaponSelection(x, y, w, h, alpha)
		self.PrintName = "GLUON GUN"

		local icon = "p"
		local cx = x + w / 2
		local cy = y + h / 2

		normalColor.a = alpha or 255

		draw.SimpleText(icon, "CETS_EGONfont_Glow", cx, cy, glowColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(icon, "CETS_EGONfont", cx, cy, normalColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end