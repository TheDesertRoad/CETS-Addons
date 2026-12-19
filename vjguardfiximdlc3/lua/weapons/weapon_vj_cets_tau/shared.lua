if not file.Exists("autorun/vj_base_autorun.lua", "LUA") then return end
--------------------------------------------------------------------------------|
if SERVER then
	util.AddNetworkString("CETS_TauPrimaryBeam")
	util.AddNetworkString("CETS_TauExplosion")
end
--------------------------------------------------------------------------------|
SWEP.Base = "weapon_vj_base"
SWEP.PrintName = "Tau Cannon"
SWEP.Category = "Half-Life 2"
SWEP.Author = "VALVe"
SWEP.DrawWeaponInfoBox = false
SWEP.BounceWeaponIcon = false
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.AdminOnly = false
SWEP.FiresUnderwater = false

SWEP.HoldType = "ar2"

SWEP.ViewModelFOV = 60
SWEP.ViewModel = "models/weapons/c_hl2_taucannon.mdl"
SWEP.WorldModel = "models/weapons/w_hl2_taucannon.mdl"
SWEP.ViewModelFlip = false

SWEP.Purpose = false

SWEP.AutoSwitchTo = true
SWEP.UseHands = true
SWEP.AutoSwitchFrom = false
SWEP.Weight = 2
SWEP.Slot = 3
SWEP.SlotPos = 4
--------------------------------------------------------------------------------|
SWEP.Spin = 0
SWEP.SpinTimer = 0
SWEP.SpinAmmoDrainTime = 0
SWEP.SpinAmmoDrainRate = 0.4

SWEP.GaussChargeDuration = 7
SWEP.GaussAmmoDrainRate = 0.4
SWEP.GaussNextAmmoDrain = 0
SWEP.GaussRecoilStart = 0
SWEP.GaussRecoilDuration = 0
SWEP.GaussRecoilForce = 0
SWEP.GaussRecoilDirection = vector_origin

SWEP.FanRollIdleSpeed = 2
SWEP.FanRollAttackSpeed = 4
SWEP.FanRollAttackDuration = 0.5
SWEP.FanRollChargeSpeed = 18
SWEP.FanRollFireSpeed = 18
SWEP.FanRollFireDuration = 1

SWEP.SpinDegenChargeSpeed = 32
SWEP.SpinDegenFireSpeed = 6
SWEP.SpinDegenFireDuration = 0.5
SWEP.SpinDegenAttackSpeed = 2.5
SWEP.SpinDegenAcceleration = 12
SWEP.SpinDegenDeceleration = 3
SWEP.SpinDegenReturnSpeed = 3

SWEP.GaussPenetrationEnabled = true
SWEP.GaussMaxPenetrations = 1
SWEP.GaussPenetrationDamageMultiplier = 0.5
SWEP.GaussPenetrationDistance = 48
--------------------------------------------------------------------------------|
SWEP.Primary.Sound = "Cets_Weapon_Tau.Fire"
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = 20
SWEP.Primary.MaxAmmo = 8192
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "GaussEnergy"
SWEP.Primary.TracerType = "cets_taubeam_tracer"
SWEP.Primary.Damage = 25
SWEP.Primary.Spread = 0.025
SWEP.Primary.NumberofShots = 1
SWEP.Primary.Delay = 0.2
SWEP.Primary.Force = 1
SWEP.Primary.TakeAmmo = 1
--------------------------------------------------------------------------------|
SWEP.Secondary.Sound = "Cets_Weapon_Tau.Charge"
SWEP.Secondary.ClipSize = 0
SWEP.Secondary.DefaultClip = 0
SWEP.Secondary.Automatic = true
SWEP.Secondary.Ammo = "none"
SWEP.Secondary.TakeAmmo = 5
--------------------------------------------------------------------------------|
SWEP.NPC_NextPrimaryFire = 0.8
SWEP.NPC_TimeUntilFire = 0.1
SWEP.NPC_CustomSpread = 0.4
SWEP.NPC_ReloadSound = "hl1/weapons/aug_boltslap.wav"
SWEP.NPC_HasSecondaryFire = false
--------------------------------------------------------------------------------|
function SWEP:SetupDataTables()
	if self.BaseClass && self.BaseClass.SetupDataTables then
		self.BaseClass.SetupDataTables(self)
	end

	self:NetworkVar("Bool", 0, "GaussCharging")
	self:NetworkVar("Float", 0, "GaussChargeStart")
end
--------------------------------------------------------------------------------|
function SWEP:DrawWorldModel()
	if not IsValid(self) then
		return
	end

	self:DrawModel()
end
--------------------------------------------------------------------------------|
function SWEP:CustomOnInitialize()
	local owner = self:GetOwner()

	if not IsValid(owner) then
		return
	end

	if owner:IsPlayer() then
		self:SetWeaponHoldType(self.HoldType)
		self.Idle = 0
		self.IdleTimer = CurTime() + 1

	elseif owner:IsNPC() then
		self.Primary.ClipSize = 999999999
		self.Primary.DefaultClip = 999999999
		self.Primary.MaxAmmo = 999999999
		self:SetClip1(999999999)

		self.Reloading = false

		self:SetNextPrimaryFire(0)
		self:SetNextSecondaryFire(0)
	end
end
--------------------------------------------------------------------------------|
function SWEP:CustomOnDeploy()
	local owner = self:GetOwner()

	if not IsValid(owner) then
		return
	end

	self:SetGaussCharging(false)
	self:SetGaussChargeStart(0)

	self.Spin = 0
	self.SpinTimer = 0
	self.GaussNextAmmoDrain = 0
	self.GaussRecoilStart = 0
	self.GaussRecoilDuration = 0
	self.GaussRecoilForce = 0
	self.GaussRecoilDirection = vector_origin

	self:StopChargeSound()

	if owner:IsPlayer() then
		self:SetWeaponHoldType(self.HoldType)

		self.Idle = 0
		self.Recoil = 0
		self.IdleTimer = CurTime() + 1

		self:SetNextPrimaryFire(CurTime() + 0.5)
		self:SetNextSecondaryFire(CurTime() + 0.5)

		self:SendWeaponAnim(ACT_VM_DRAW)

		if IsValid(owner:GetViewModel()) then
			local vm = owner:GetViewModel()

			vm:SetPoseParameter("fan_roll", 0)
			vm:SetPoseParameter("spindlegen_roll", 0)

			self.IdleTimer = CurTime() + owner:GetViewModel():SequenceDuration()
		end
	end

	return true
end
--------------------------------------------------------------------------------|
function SWEP:CustomOnHolster()
	local owner = self:GetOwner()

	self:SetGaussCharging(false)
	self:SetGaussChargeStart(0)

	self.Spin = 0
	self.SpinTimer = 0
	self.GaussNextAmmoDrain = 0
	self.GaussRecoilStart = 0
	self.GaussRecoilDuration = 0
	self.GaussRecoilForce = 0
	self.GaussRecoilDirection = vector_origin

	self:StopChargeSound()

	if IsValid(owner) && owner:IsPlayer() then
		self.Idle = 0
		self.IdleTimer = CurTime()
		self.Recoil = 0
		self.RecoilTimer = CurTime()

		local vm = owner:GetViewModel()

		vm:SetPoseParameter("fan_roll", 0)
		vm:SetPoseParameter("spindlegen_roll", 0)

		self:SendWeaponAnim(ACT_VM_IDLE)
	end

	return true
end
--------------------------------------------------------------------------------|
function SWEP:GetWorldModelAttachment(name)
	local owner = self:GetOwner()

	if not IsValid(owner) then
		return
	end

	for _, ent in ipairs(owner:GetChildren()) do
		if ent:GetModel() == self.WorldModel then
			local id = ent:LookupAttachment(name)

			if id > 0 then
				return ent:GetAttachment(id)
			end
		end
	end
end
--------------------------------------------------------------------------------|
function SWEP:StopChargeSound()
	self:StopSound(self.Secondary.Sound)

	local owner = self:GetOwner()

	if IsValid(owner) then
		owner:StopSound(self.Secondary.Sound)
	end
end
--------------------------------------------------------------------------------|
function SWEP:PrimaryAttack(UseAlt)
	local curTime = CurTime()
	local owner = self:GetOwner()

	if not IsValid(owner) then
		return
	end

	if owner:IsNPC() then
		local curTime = CurTime()

		self.Reloading = false

		if self:GetNextPrimaryFire() > curTime then
			return
		end

		local enemy = owner:GetEnemy()


		if not IsValid(enemy) then
			return
		end

		local shootPos = owner:GetShootPos()
		local aimPos

		if owner.GetAimPosition then
			aimPos = owner:GetAimPosition(enemy, shootPos, 0)
		else
			aimPos = enemy:WorldSpaceCenter()
		end

		if not aimPos then
			aimPos = enemy:WorldSpaceCenter()
		end

		local shootDir = (aimPos - shootPos):GetNormalized()
		local bullet = {}

		bullet.Num = 1
		bullet.Src = shootPos
		bullet.Dir = shootDir
		bullet.Spread = Vector(0.01, 0.01, 0)
		bullet.Tracer = 1
		bullet.TracerName = self.Primary.TracerType
		bullet.Force = self.Primary.Force or 1
		bullet.Damage = self.Primary.Damage
		bullet.AmmoType = self.Primary.Ammo
		bullet.Callback = function(attacker, tracer, tr, dmginfo)
			if not SERVER then
				return
			end

			local hitPos = tracer.HitPos
			local hitNormal = tracer.HitNormal

			self:SparksHuge(attacker, tracer, tr, dmginfo)
			self:CreateGaussBeam(hitPos, hitNormal, shootPos)
			util.Decal("redglowfade", hitPos, hitPos - hitNormal)

			local Beffectdata = EffectData()

			Beffectdata:SetOrigin(hitPos)
			Beffectdata:SetNormal(hitNormal)
			Beffectdata:SetStart(shootPos)
			Beffectdata:SetSurfaceProp(tr.SurfaceProps or 0)
			Beffectdata:SetDamageType(DMG_BULLET)

			util.Effect("Impact", Beffectdata, true, true)

			for _, ent in ipairs(ents.FindInSphere(hitPos, 8)) do
				if not IsValid(ent) then
					continue
				end

				if ent == owner then
					continue
				end

				if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then
					local info = DamageInfo()

					info:SetAttacker(owner)
					info:SetInflictor(self)
					info:SetDamage(self.Primary.Damage)
					info:SetDamageType(bit.bor(DMG_ENERGYBEAM, DMG_SHOCK, DMG_ALWAYSGIB))
					info:SetDamagePosition(hitPos)

					ent:TakeDamageInfo(info)
				end
			end

			for _, ent in ipairs(ents.FindInSphere(hitPos, 64)) do
				if not IsValid(ent) then
					continue
				end

				if ent == owner then
					continue
				end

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
					blast:SetDamageType(bit.bor(DMG_BLAST, DMG_AIRBOAT, DMG_ENERGYBEAM, DMG_SHOCK, DMG_GENERIC, DMG_ALWAYSGIB))
					blast:SetDamagePosition(hitPos)

					ent:TakeDamageInfo(blast)
				end
			end
		end

		owner:FireBullets(bullet)

		if SERVER then
			local sound = VJ.PICK(self.Primary.Sound)

			if sound ~= false then
				owner:EmitSound("Cets_Weapon_Tau.FireAlt", self.Primary.SoundLevel or 75, math.random(self.Primary.SoundPitch.a, self.Primary.SoundPitch.b), self.Primary.SoundVolume or 1, CHAN_WEAPON)
			end
		end

		if owner.IsVJBaseSNPC_Human && owner.AnimTbl_WeaponAttackGesture then
			owner:PlayAnim(owner.AnimTbl_WeaponAttackGesture, false, false, false, 0, {AlwaysUseGesture = true})
		end

		self:SetClip1(999999)
		self:SetNextPrimaryFire(curTime + self.Primary.Delay)

		return
	end

	if self:GetGaussCharging() then
		return
	end

	if self.Spin == 1 then
		return
	end

	if self:Ammo1() <= 0 then
		if SERVER then
			owner:EmitSound("Cets_Weapon_Tau.FireNOO")
		end

		self:SetNextPrimaryFire(curTime + 0.2)
		self:SetNextSecondaryFire(curTime + 0.2)

		return
	end

	if self.FiresUnderwater == false && owner:WaterLevel() == 3 then
		if SERVER then
			owner:EmitSound("Cets_Weapon_Tau.FireNOO")
		end

		self:SetNextPrimaryFire(curTime + 0.2)
		self:SetNextSecondaryFire(curTime + 0.2)

		return
	end

	local shootPos = owner:GetShootPos()
	local aimVector = owner:GetAimVector()
	local bullet = {}

	bullet.Num = self.Primary.NumberofShots
	bullet.Src = owner:GetShootPos()
	bullet.Dir = owner:GetAimVector()
	bullet.Ang = owner:GetAngles()
	bullet.Spread = Vector(self.Primary.Spread, self.Primary.Spread,0)
	bullet.Tracer = 1
	bullet.TracerName = "cets_taubeam_tracer"
	bullet.Force = self.Primary.Force
	bullet.Damage = self.Primary.Damage
	bullet.AmmoType = self.Primary.Ammo
	bullet.Callback = function(attacker, tracer, tr, dmginfo)
		local hitPos = tracer.HitPos
		local hitNormal = tracer.HitNormal

		self:SparksSmall(attacker, tracer, tr, dmginfo)
		self:CreatePrimaryBeam(hitPos, hitNormal, shootPos)
		util.Decal("redglowfade", hitPos, hitPos - hitNormal)

		for _, ent in ipairs(ents.FindInSphere(hitPos, 8)) do
			if not IsValid(ent) then
				continue
			end

			if ent == owner then
				continue
			end

			if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then
				local damageInfo = DamageInfo()

				damageInfo:SetAttacker(owner)
				damageInfo:SetInflictor(self)
				damageInfo:SetDamage(self.Primary.Damage)
				damageInfo:SetDamageType(bit.bor(DMG_ENERGYBEAM, DMG_SHOCK, DMG_ALWAYSGIB))
				damageInfo:SetDamagePosition(hitPos)

				if SERVER then
					ent:TakeDamageInfo(damageInfo)
				end
			end
		end

		for _, ent in ipairs(ents.FindInSphere(hitPos, 64)) do
			if not IsValid(ent) then
				continue
			end

			if ent == owner then
				continue
			end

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
				blast:SetDamageType(bit.bor(DMG_BLAST, DMG_AIRBOAT, DMG_ENERGYBEAM, DMG_SHOCK, DMG_GENERIC, DMG_ALWAYSGIB))
				blast:SetDamagePosition(hitPos)

				ent:TakeDamageInfo(blast)
				ent:SetHealth(ent:Health() - self.Primary.Damage)
			end
		end
	end

	owner:FireBullets(bullet)

	if SERVER then
		owner:EmitSound(self.Primary.Sound, 75, 100, 1, CHAN_WEAPON)
		self:TakePrimaryAmmo(1)
	end

	self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)

	owner:SetAnimation(PLAYER_ATTACK1)
	owner:MuzzleFlash()

	self:SetNextPrimaryFire(curTime + self.Primary.Delay)
	self:SetNextSecondaryFire(curTime + self.Primary.Delay)

	self.Idle = 0

	if IsValid(owner:GetViewModel()) then
		self.IdleTimer = CurTime() + owner:GetViewModel():SequenceDuration()
	end

	if IsFirstTimePredicted() then
		self.Recoil = 1
		self.RecoilTimer = CurTime() + self.Primary.Delay
		owner:ViewPunch(Angle(-2, 0, 0))
	end 
end
--------------------------------------------------------------------------------|
function SWEP:StartGaussCharge()
	local owner = self:GetOwner()

	if not IsValid(owner) or not owner:IsPlayer() then
		return
	end

	if not owner:Alive() then
		return
	end

	if owner:GetActiveWeapon() ~= self then
		return
	end

	if self:GetGaussCharging() then
		return
	end

	if self.FiresUnderwater == false && owner:WaterLevel() >= 3 then
		if SERVER then
			owner:EmitSound("Cets_Weapon_Tau.FireNOO", 75, 100, 1, CHAN_WEAPON)
		end

		self:SetNextPrimaryFire(CurTime() + 0.2)
		self:SetNextSecondaryFire(CurTime() + 0.2)

		return
	end

	if self:Ammo1() < 6 then
		if SERVER then
			owner:EmitSound("Cets_Weapon_Tau.FireNOO", 75, 100, 1, CHAN_WEAPON)
		end

		self:SetNextPrimaryFire(CurTime() + 0.2)
		self:SetNextSecondaryFire(CurTime() + 0.2)

		return
	end

	local chargeStart = CurTime()

	self:SetGaussCharging(true)
	self:SetGaussChargeStart(chargeStart)

	self.Spin = 1
	self.SpinTimer = chargeStart + self.GaussChargeDuration
	self.GaussNextAmmoDrain = chargeStart + self.GaussAmmoDrainRate

	self:SetNextPrimaryFire(chargeStart + 0.2)
	self:SetNextSecondaryFire(chargeStart + 0.2)

	self.Idle = 0

	self:SendWeaponAnim(ACT_GAUSS_SPINUP)

	if IsValid(owner:GetViewModel()) then
		self.IdleTimer = CurTime() + owner:GetViewModel():SequenceDuration()
	end

	if SERVER then
		owner:EmitSound(self.Secondary.Sound, 75, 100, 1, CHAN_WEAPON)
		self:TakePrimaryAmmo(5)
	end
end
--------------------------------------------------------------------------------|
function SWEP:StopGaussCharge()
	self.Spin = 0
	self.SpinTimer = 0
	self.GaussNextAmmoDrain = 0

	self:StopChargeSound()

	self:SendWeaponAnim(ACT_VM_IDLE)

	self.Idle = 0
	self.IdleTimer = CurTime()
end
--------------------------------------------------------------------------------|
function SWEP:SecondaryAttack()
	local owner = self:GetOwner()

	if not IsValid(owner) then
		return
	end

	if not owner:IsPlayer() then
		return
	end

	if not owner:Alive() then
		return
	end

	if owner:GetActiveWeapon() ~= self then
		return
	end

	if self.Reloading then
		return
	end

	if self:GetGaussCharging() then
		return
	end

	local curTime = CurTime()

	if self:GetNextSecondaryFire() > curTime then
		return
	end

	if self:GetNextPrimaryFire() > curTime then
		return
	end

	if self.FiresUnderwater == false && owner:WaterLevel() >= 3 then
		if SERVER then
			owner:EmitSound("Cets_Weapon_Tau.FireNOO")
		end

		self:SetNextPrimaryFire(curTime + 0.2)
		self:SetNextSecondaryFire(curTime + 0.2)

		return
	end

	if self:Ammo1() < 6 then
		if SERVER then
			owner:EmitSound("Cets_Weapon_Tau.FireNOO")
		end

		self:SetNextPrimaryFire(curTime + 0.2)
		self:SetNextSecondaryFire(curTime + 0.2)

		return
	end

	self:StartGaussCharge()
end
--------------------------------------------------------------------------------|
function SWEP:GetGaussChargeProgress()
	if not self:GetGaussCharging() then
		return 0
	end

	local elapsed = CurTime() - self:GetGaussChargeStart()

	return math.Clamp(elapsed / self.GaussChargeDuration, 0, 1)
end
--------------------------------------------------------------------------------|
function SWEP:GetGaussDamage()
	local progress = self:GetGaussChargeProgress()
	local minDamage = self.Primary.Damage * 3
	local maxDamage = self.Primary.Damage * 28
	local charge = progress * progress

	return minDamage + (maxDamage - minDamage) * charge
end
--------------------------------------------------------------------------------|
function SWEP:GetGaussPush()
	local progress = math.Clamp(self:GetGaussChargeProgress(), 0, 1)
	local minPush = 128
	local maxPush = 1024

	return minPush + (maxPush - minPush) * progress
end
--------------------------------------------------------------------------------|
function SWEP:CreateGaussBeam(pos, normal, startPos)
	local effectdata = EffectData()

	effectdata:SetOrigin(pos)
	effectdata:SetNormal(normal)
	effectdata:SetStart(startPos)
	effectdata:SetAttachment(1)
	effectdata:SetEntity(self)

	util.Effect("effect_cets_taubeam_b", effectdata, true, true)
end
--------------------------------------------------------------------------------|
function SWEP:CreatePrimaryBeam(pos, normal, startPos)
	local effectdata = EffectData()

	effectdata:SetOrigin(pos)
	effectdata:SetNormal(normal)
	effectdata:SetStart(startPos)
	effectdata:SetAttachment(1)
	effectdata:SetEntity(self)

	util.Effect("effect_cets_taubeam", effectdata, true, true)
end
--------------------------------------------------------------------------------|
function SWEP:FireGaussBeam()
	if not SERVER then return end

	self.FanRollBurstUntil = CurTime() + (self.FanRollFireDuration or 0.5)

	local owner = self:GetOwner()

	if not IsValid(owner) or not owner:Alive() then return end

	local damage = self:GetGaussDamage()
	local push = self:GetGaussPush()
	local shootPos = owner:GetShootPos()
	local aimVector = owner:GetAimVector()

	local function FindExitPoint(entryTrace, direction)
		local entryPos = entryTrace.HitPos
		local hitEntity = entryTrace.Entity

		for distance = penetrationStep, maxPenetrationThickness, penetrationStep do
			local testPos = entryPos + direction * distance

			local testTrace = util.TraceLine({
				start = testPos,
				endpos = testPos + direction * 1,
				mask = MASK_SHOT,
				filter = owner
			})

			if not testTrace.StartSolid then
				local exitTrace = util.TraceLine({
					start = testPos + direction,
					endpos = entryPos - direction,
					mask = MASK_SHOT,
					filter = owner
				})

				if exitTrace.Hit && not exitTrace.StartSolid then
					if IsValid(hitEntity) && exitTrace.Entity ~= hitEntity then
						return nil
					end

					return exitTrace.HitPos, exitTrace.HitNormal
				end
			end
		end

		return nil
	end

	local function DamagePenetratedTarget(hitPos, hitEntity, currentDamage)
		if not IsValid(hitEntity) or hitEntity == owner then return end

		if hitEntity:IsPlayer() or hitEntity:IsNPC() or hitEntity:IsNextBot() then
			local damageInfo = DamageInfo()

			damageInfo:SetAttacker(owner)
			damageInfo:SetInflictor(self)
			damageInfo:SetDamage(currentDamage)
			damageInfo:SetDamageType(bit.bor(DMG_ENERGYBEAM, DMG_SHOCK, DMG_ALWAYSGIB))
			damageInfo:SetDamagePosition(hitPos)

			hitEntity:TakeDamageInfo(damageInfo)
		end

		local class = hitEntity:GetClass()

		if class == "npc_turret_floor" then
			hitEntity:Fire("SelfDestruct")
		elseif class == "npc_rollermine" then
			hitEntity:Fire("RespondToExplodeChirp")
		elseif class == "npc_helicopter" or class == "npc_strider" then
			local blast = DamageInfo()

			blast:SetAttacker(owner)
			blast:SetInflictor(self)
			blast:SetDamage(currentDamage)
			blast:SetDamageType(bit.bor(DMG_BLAST, DMG_AIRBOAT, DMG_ENERGYBEAM, DMG_SHOCK, DMG_ALWAYSGIB))
			blast:SetDamagePosition(hitPos)

			hitEntity:TakeDamageInfo(blast)
		end
	end

	local bullet = {}

	bullet.Num = 1
	bullet.Src = shootPos
	bullet.Dir = aimVector
	bullet.Spread = Vector(0, 0, 0)
	bullet.Tracer = 1
	bullet.TracerName = "cets_taubeam_tracer_b"
	bullet.Damage = self.Primary.Damage
	bullet.Force = push
	bullet.AmmoType = self.Primary.Ammo

	bullet.Callback = function(attacker, tr, dmginfo)
		if not tr.Hit then return end

		local hitPos = tr.HitPos
		local hitNormal = tr.HitNormal

		self:SparksHuge(attacker, tr, tr, dmginfo)
		self:CreateGaussBeam(hitPos, hitNormal, shootPos)

		util.Decal("redglowfade", hitPos, hitPos - hitNormal)

		for _, ent in ipairs(ents.FindInSphere(hitPos, 12)) do
			if not IsValid(ent) or ent == owner then continue end

			if ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot() then
				local info = DamageInfo()
				info:SetAttacker(owner)
				info:SetInflictor(self)
				info:SetDamage(damage)
				info:SetDamageType(bit.bor(DMG_ENERGYBEAM, DMG_SHOCK, DMG_ALWAYSGIB))
				info:SetDamagePosition(hitPos)
				ent:TakeDamageInfo(info)
			end
		end

		for _, ent in ipairs(ents.FindInSphere(hitPos, 64)) do
			if not IsValid(ent) or ent == owner then continue end

			local class = ent:GetClass()

			if class == "npc_turret_floor" then
				ent:Fire("SelfDestruct")
			elseif class == "npc_rollermine" then
				ent:Fire("RespondToExplodeChirp")
			elseif class == "npc_helicopter" or class == "npc_strider" then
				local blast = DamageInfo()
				blast:SetAttacker(owner)
				blast:SetInflictor(self)
				blast:SetDamage(damage)
				blast:SetDamageType(bit.bor(DMG_BLAST, DMG_AIRBOAT, DMG_ENERGYBEAM, DMG_SHOCK, DMG_ALWAYSGIB))
				blast:SetDamagePosition(hitPos)
				ent:TakeDamageInfo(blast)
			end
		end

		local maxPenetrations = 1
		local maxThickness = 48
		local stepSize = 4
		local penetrationDamage = damage * 0.5
		local maxDistance = 8192
		local filter = {owner}

		local impactDecals = {
			[MAT_ANTLION]	  = "Impact.Antlion",
			[MAT_BLOODYFLESH]  = "Impact.BloodyFlesh",
			[MAT_CONCRETE]	 = "Impact.Concrete",
			[MAT_DIRT]		 = "Impact.Sand",
			[MAT_EGGSHELL]	 = "Impact.Antlion",
			[MAT_FLESH]		= "Impact.Flesh",
			[MAT_GRATE]		= "Impact.Metal",
			[MAT_ALIENFLESH]   = "Impact.AlienFlesh",
			[MAT_CLIP]		 = false,
			[MAT_SNOW]		 = "Impact.Sand",
			[MAT_PLASTIC]	  = "Impact.Concrete",
			[MAT_METAL]		= "Impact.Metal",
			[MAT_SAND]		 = "Impact.Sand",
			[MAT_FOLIAGE]	  = "Impact.Wood",
			[MAT_COMPUTER]	 = "Impact.Metal",
			[MAT_SLOSH]		= false,
			[MAT_TILE]		 = "Impact.Concrete",
			[MAT_GRASS]		= "Impact.Sand",
			[MAT_VENT]		 = "Impact.Metal",
			[MAT_WOOD]		 = "Impact.Wood",
			[MAT_DEFAULT]	  = "Impact.Concrete",
			[MAT_GLASS]		= "Impact.Glass",
			[MAT_WARPSHIELD]   = false,
		}

		local surfacePropDecals = {
			["concrete"]			 = "Impact.Concrete",
			["concrete_block"]	   = "Impact.Concrete",
			["brick"]				= "Impact.Concrete",
			["rock"]				 = "Impact.Concrete",
			["baserock"]			 = "Impact.Concrete",
			["boulder"]			  = "Impact.Concrete",
			["gravel"]			   = "Impact.Concrete",
			["plaster"]			  = "Impact.Concrete",
			["tile"]				 = "Impact.Concrete",
			["ceiling_tile"]		 = "Impact.Concrete",
			["dirt"]				 = "Impact.Sand",
			["mud"]				  = "Impact.Sand",
			["grass"]				= "Impact.Sand",
			["sand"]				 = "Impact.Sand",
			["antlionsand"]		  = "Impact.Sand",
			["quicksand"]			= "Impact.Sand",
			["snow"]				 = "Impact.Sand",
			["ice"]				  = "Impact.Glass",

			["metal"]				= "Impact.Metal",
			["metal_box"]			= "Impact.Metal",
			["metal_bouncy"]		 = "Impact.Metal",
			["slipperymetal"]		= "Impact.Metal",
			["solidmetal"]		   = "Impact.Metal",
			["metalgrate"]		   = "Impact.Metal",
			["metalvent"]			= "Impact.Metal",
			["metalpanel"]		   = "Impact.Metal",
			["metal_barrel"]		 = "Impact.Metal",
			["floating_metal_barrel"]= "Impact.Metal",
			["metalvehicle"]		 = "Impact.Metal",
			["metal_seafloorcar"]	= "Impact.Metal",
			["combine_metal"]		= "Impact.Metal",
			["canister"]			 = "Impact.Metal",
			["chain"]				= "Impact.Metal",
			["chainlink"]			= "Impact.Metal",
			["crowbar"]			  = "Impact.Metal",
			["grenade"]			  = "Impact.Metal",
			["popcan"]			   = "Impact.Metal",
			["paintcan"]			 = "Impact.Metal",
			["roller"]			   = "Impact.Metal",
			["weapon"]			   = "Impact.Metal",
			["computer"]			 = "Impact.Metal",

			["wood"]				 = "Impact.Wood",
			["wood_lowdensity"]	  = "Impact.Wood",
			["wood_box"]			 = "Impact.Wood",
			["wood_crate"]		   = "Impact.Wood",
			["wood_plank"]		   = "Impact.Wood",
			["wood_solid"]		   = "Impact.Wood",
			["wood_furniture"]	   = "Impact.Wood",
			["wood_panel"]		   = "Impact.Wood",
			["foliage"]			  = "Impact.Wood",

			["glass"]				= "Impact.Glass",
			["glassbottle"]		  = "Impact.Glass",
			["combine_glass"]		= "Impact.Glass",
			["pottery"]			  = "Impact.Glass",
		
			["plastic"]			  = "Impact.Concrete",
			["plastic_box"]		  = "Impact.Concrete",
			["plastic_barrel"]	   = "Impact.Concrete",
			["plastic_barrel_buoyant"]= "Impact.Concrete",
			["paper"]				= "Impact.Wood",
			["papercup"]			 = "Impact.Wood",
			["cardboard"]			= "Impact.Wood",
			["item"]				 = "Impact.Concrete",
			["floatingstandable"]	= "Impact.Concrete",

		
			["flesh"]				= "Impact.Flesh",
			["bloodyflesh"]		  = "Impact.BloodyFlesh",
			["armorflesh"]		   = "Impact.BloodyFlesh",
			["alienflesh"]		   = "Impact.AlienFlesh",
			["zombieflesh"]		  = "Impact.BloodyFlesh",
			["antlion"]			  = "Impact.Antlion",
			["watermelon"]		   = "Impact.BloodyFlesh",
			["player"]			   = "Impact.Flesh",
			["strider"]			  = "Impact.Metal",
			["gunship"]			  = "Impact.Metal",

	
			["water"]				= false,
			["slime"]				= false,
			["slipperyslime"]		= false,
			["wade"]				 = false,
			["rubber"]			   = false,
			["jeeptire"]			 = false,
			["slidingrubbertire"]	  = false,
			["slidingrubbertire_front"]= false,
			["slidingrubbertire_rear"] = false,
			["ladder"]			   = false,
			["no_decal"]			 = false,
			["player_control_clip"]  = false,
			["default_silent"]	   = false,
			["default"]			  = "Impact.Concrete",
		}

		local function ResolveImpactDecal(matType, surfaceProps)
			if surfaceProps && surfaceProps > 0 then
				local propName = util.GetSurfacePropName(surfaceProps)

				if propName && surfacePropDecals[propName] ~= nil then
					return surfacePropDecals[propName]
				end
			end

			local matDecal = impactDecals[matType]

			if matDecal == nil then
				return "Impact.Concrete"
			end

			return matDecal
		end

		local function PlaceResolvedDecal(decalName, startPos, endPos, entity)
			if not decalName or decalName == "" then return end

			if IsValid(entity) then
				util.Decal(decalName, startPos, endPos, entity)
			else
				util.Decal(decalName, startPos, endPos)
			end
		end

		local function FindExit(entryTrace)
			local entryPos = entryTrace.HitPos

			for distance = stepSize, maxThickness, stepSize do
				local testPos = entryPos + aimVector * distance

				local testTrace = util.TraceLine({
					start = testPos,
					endpos = testPos + aimVector,
					mask = MASK_SHOT,
					filter = filter
				})

				if not testTrace.StartSolid then
					local reverseTrace = util.TraceLine({
						start = testPos + aimVector,
						endpos = entryPos - aimVector,
						mask = MASK_SHOT,
						filter = filter
					})

					if reverseTrace.Hit && not reverseTrace.StartSolid then
						return reverseTrace.HitPos, reverseTrace.HitNormal, reverseTrace.MatType, reverseTrace.SurfaceProps
					end
				end
			end

			return nil
		end

		local currentTrace = tr

		for i = 1, maxPenetrations do
			if not currentTrace.Hit or currentTrace.HitSky then break end
	
			local exitPos, exitNormal, exitMatType, exitSurfaceProps = FindExit(currentTrace)
			if not exitPos then break end

			if exitNormal:Dot(aimVector) < 0 then
				exitNormal = -exitNormal
			end

			local decalStart = exitPos + exitNormal * 8
			local decalEnd = exitPos - exitNormal * 8

			util.Decal("redglowfade", decalStart, decalEnd)

			local exitDecal = ResolveImpactDecal(exitMatType, exitSurfaceProps)
			PlaceResolvedDecal(exitDecal, decalStart, decalEnd, currentTrace.Entity)

			local hitEntity = currentTrace.Entity

			if IsValid(hitEntity) && not hitEntity:IsWorld() then
				filter[#filter + 1] = hitEntity
			end

			local nextTrace = util.TraceLine({
				start = exitPos + aimVector * 2,
				endpos = shootPos + aimVector * maxDistance,
				mask = MASK_SHOT,
				filter = filter
			})

			if not nextTrace.Hit or nextTrace.HitSky then break end

			self:CreateGaussBeam(nextTrace.HitPos, nextTrace.HitNormal, shootPos)
			self:SparksHuge(owner, nextTrace, nextTrace, nil)

			local nextDecalStart = nextTrace.HitPos + nextTrace.HitNormal * 4
			local nextDecalEnd = nextTrace.HitPos - nextTrace.HitNormal * 4

			util.Decal("redglowfade", nextDecalStart, nextDecalEnd)

			local impactDecal = ResolveImpactDecal(nextTrace.MatType, nextTrace.SurfaceProps)
			PlaceResolvedDecal(impactDecal, nextDecalStart, nextDecalEnd, nextTrace.Entity)

			local target = nextTrace.Entity

			if IsValid(target) && target ~= owner && not target:IsWorld() then
				local info = DamageInfo()

				info:SetAttacker(owner)
				info:SetInflictor(self)
				info:SetDamage(penetrationDamage)
				info:SetDamageType(bit.bor(DMG_ENERGYBEAM, DMG_SHOCK, DMG_ALWAYSGIB))
				info:SetDamagePosition(nextTrace.HitPos)
				info:SetDamageForce(aimVector * push)

				target:TakeDamageInfo(info)

				local class = target:GetClass()

				if class == "npc_turret_floor" then
					target:Fire("SelfDestruct")
				elseif class == "npc_rollermine" then
					target:Fire("RespondToExplodeChirp")
				end
			end

			currentTrace = nextTrace
		end

		return {damage = dmginfo}
	end

	owner:FireBullets(bullet)

	self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)

	owner:SetAnimation(PLAYER_ATTACK1)
	owner:MuzzleFlash()

	self:StopChargeSound()

	owner:EmitSound("Cets_Weapon_Tau.FireAlt", 75, 100, 1, CHAN_WEAPON)
	owner:ViewPunch(Angle(-3, 0, 0))
	owner:SetVelocity(-aimVector * push)

	self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
	self:SetNextSecondaryFire(CurTime() + self.Primary.Delay)
	self.Idle = 0

	if IsValid(owner:GetViewModel()) then
		self.IdleTimer = CurTime() + owner:GetViewModel():SequenceDuration()
	end
end
--------------------------------------------------------------------------------|
function SWEP:ExplodeGauss()
	if not SERVER then
		return
	end

	local owner = self:GetOwner()

	if not IsValid(owner) or owner:HasGodMode() then
		return
	end

	local pos = owner:GetShootPos()

	util.BlastDamage(self, owner, pos, 180, 300)
	util.ScreenShake(pos, 8, 100, 0.5, 500)

	owner:EmitSound("hl1/shatter.wav")
	owner:EmitSound("hl1/discreturn.wav")
	owner:EmitSound("Cets_HL2.Electric", 75, 100, 1, CHAN_WEAPON)
	owner:EmitSound("Cets_Weapon_Tau.FireAlt", 75, 100, 1, CHAN_WEAPON)

	local effectdata = EffectData()

	effectdata:SetOrigin(pos)
	effectdata:SetScale(2)

	util.Effect("cball_explode", effectdata, true, true)

	net.Start("CETS_TauExplosion")
	net.WriteVector(pos)
	net.Broadcast()
end
--------------------------------------------------------------------------------|
function SWEP:UpdateFanRoll()
	if not CLIENT then return end

	local charging = self:GetGaussCharging()

	if self.FanRollWasCharging && not charging then
		self.FanRollBurstUntil = CurTime() + (self.FanRollFireDuration or 0.5)
	end

	self.FanRollWasCharging = charging

	local owner = self:GetOwner()
	if not IsValid(owner) or not owner:IsPlayer() then return end
	if owner:GetActiveWeapon() ~= self then return end

	local vm = owner:GetViewModel()
	if not IsValid(vm) then return end

	local poseID = vm:LookupPoseParameter("fan_roll")
	if poseID < 0 then return end

	local minValue, maxValue = vm:GetPoseParameterRange(poseID)
	local range = maxValue - minValue

	if range <= 0 then return end

	self.FanRoll = self.FanRoll or minValue


	if owner:KeyDown(IN_ATTACK) && self:Ammo1() > 0 && owner:WaterLevel() < 3 then
		self.FanRollAttackUntil = CurTime() + 0.15
	end

	local speed = self.FanRollIdleSpeed or 0.5

	if self:GetGaussCharging() then
		local progress = self:GetGaussChargeProgress()

		speed = Lerp(progress * progress, self.FanRollIdleSpeed or 0.5, self.FanRollChargeSpeed or 5)
	end

	if (self.FanRollBurstUntil or 0) > CurTime() then
		local progress = math.Clamp((self.FanRollBurstUntil - CurTime()) / (self.FanRollFireDuration or 0.5), 0, 1)

		speed = Lerp(progress, speed, self.FanRollFireSpeed or 18)
	end

	if (self.FanRollAttackUntil or 0) > CurTime() then
		speed = self.FanRollAttackSpeed or 2.5
	end

	if self:Ammo1() > 0 && owner:WaterLevel() < 3 then
		self.FanRoll = self.FanRoll + range * speed * FrameTime()
		self.FanRoll = minValue + ((self.FanRoll - minValue) % range)
	end

	vm:SetPoseParameter("fan_roll", self.FanRoll)
	vm:InvalidateBoneCache()
end
--------------------------------------------------------------------------------|
function SWEP:UpdateSpinDegenRoll()
	if not CLIENT then return end

	local owner = self:GetOwner()
	if not IsValid(owner) or not owner:IsPlayer() then return end
	if owner:GetActiveWeapon() ~= self then return end

	local vm = owner:GetViewModel()
	if not IsValid(vm) then return end

	local poseID = vm:LookupPoseParameter("spindlegen_roll")
	if poseID < 0 then return end

	local minValue, maxValue = vm:GetPoseParameterRange(poseID)
	local range = maxValue - minValue

	if range <= 0 then return end

	local curTime = CurTime()
	local frameTime = FrameTime()

	local charging = self:GetGaussCharging()

	if self.SpinDegenWasCharging && not charging then
		self.SpinDegenBurstUntil = curTime + (self.SpinDegenFireDuration or 0.5)
	end

	self.SpinDegenWasCharging = charging

	if owner:KeyDown(IN_ATTACK) && self:Ammo1() > 0 && owner:WaterLevel() < 3 then
		self.SpinDegenAttackUntil = curTime + 0.15
	end

	local attacking = (self.SpinDegenAttackUntil or 0) > curTime
	local firing = (self.SpinDegenBurstUntil or 0) > curTime

	local active = charging or firing or attacking

	local targetSpeed = 0

	if charging then
		local progress = self:GetGaussChargeProgress()

		targetSpeed = Lerp(progress * progress, 0, self.SpinDegenChargeSpeed or 5)
	end

	if firing then
		local duration = math.max(self.SpinDegenFireDuration or 0.5, 0.001)

		local progress = math.Clamp(((self.SpinDegenBurstUntil or curTime) - curTime) / duration, 0, 1)

		targetSpeed = Lerp(progress, targetSpeed, self.SpinDegenFireSpeed or 18)
	end

	if attacking then
		targetSpeed = self.SpinDegenAttackSpeed or 2.5
	end

	self.SpinDegenCurrentSpeed = self.SpinDegenCurrentSpeed or 0
	self.SpinDegenRoll = self.SpinDegenRoll or 0

	local acceleration = self.SpinDegenAcceleration or 12
	local deceleration = self.SpinDegenDeceleration or 1.5

	local current = minValue + ((self.SpinDegenRoll - minValue) % range)

	if active then
		self.SpinDegenReturning = false
		self.SpinDegenReturnRemaining = nil

		local rate = targetSpeed > self.SpinDegenCurrentSpeed && acceleration or deceleration

		self.SpinDegenCurrentSpeed = math.Approach(self.SpinDegenCurrentSpeed, targetSpeed, rate * frameTime)

		local movement = range * self.SpinDegenCurrentSpeed * frameTime

		self.SpinDegenRoll = current + movement
		self.SpinDegenRoll = minValue + ((self.SpinDegenRoll - minValue) % range)
	else
		if not self.SpinDegenReturning then
			local target = math.Clamp(0, minValue, maxValue)
			local distance = (target - current) % range
			local stoppingDistance = range * self.SpinDegenCurrentSpeed * self.SpinDegenCurrentSpeed / (2 * math.max(deceleration, 0.001))

			if distance > 0.0001 && distance < stoppingDistance then
				distance = distance + range
			end

			self.SpinDegenReturnRemaining = distance
			self.SpinDegenReturning = true
		end

		local remaining = self.SpinDegenReturnRemaining or 0
		local returnAcceleration = math.max(deceleration, 0.001)

		if remaining <= 0.0001 then
			self.SpinDegenRoll = math.Clamp(0, minValue, maxValue)
			self.SpinDegenCurrentSpeed = 0
			self.SpinDegenReturnRemaining = 0
		else
			local stoppingSpeed = math.sqrt(2 * returnAcceleration * remaining / range)
			local desiredSpeed = math.min(self.SpinDegenCurrentSpeed, stoppingSpeed)

			if self.SpinDegenCurrentSpeed <= 0 then
				desiredSpeed = math.min(self.SpinDegenReturnSpeed or 3, stoppingSpeed)
			end

			local oldSpeed = self.SpinDegenCurrentSpeed

			self.SpinDegenCurrentSpeed = math.Approach(oldSpeed, desiredSpeed, returnAcceleration * frameTime)

			local averageSpeed = (oldSpeed + self.SpinDegenCurrentSpeed) * 0.5

			local movement = range * averageSpeed * frameTime
			movement = math.min(movement, remaining)

			self.SpinDegenRoll = current + movement
			self.SpinDegenRoll = minValue + ((self.SpinDegenRoll - minValue) % range)
			self.SpinDegenReturnRemaining = remaining - movement

			if self.SpinDegenReturnRemaining <= 0.0001 then
				self.SpinDegenRoll = math.Clamp(0, minValue, maxValue)
				self.SpinDegenCurrentSpeed = 0
				self.SpinDegenReturnRemaining = 0
			end
		end
	end

	vm:SetPoseParameter("spindlegen_roll", self.SpinDegenRoll)
	vm:InvalidateBoneCache()
end
--------------------------------------------------------------------------------|
function SWEP:CustomOnThink()
	if CLIENT then
		self:UpdateFanRoll()
		self:UpdateSpinDegenRoll()
	end

	local owner = self:GetOwner()

	if not IsValid(owner) then
		return
	end

	if owner:IsPlayer() then
		if self.GaussRecoilStart > 0 then
			local elapsed = CurTime() - self.GaussRecoilStart

			if elapsed >= self.GaussRecoilDuration then
				self.GaussRecoilStart = 0
				self.GaussRecoilDuration = 0
				self.GaussRecoilForce = 0
			elseif SERVER then
				local progress = elapsed / self.GaussRecoilDuration
				local scale = 1 - (progress * progress)

				owner:SetVelocity(self.GaussRecoilDirection * self.GaussRecoilForce * FrameTime() * 60 * scale)
			end
		end

		if not self:GetGaussCharging() then
			return
		end

		if not owner:Alive() or owner:GetActiveWeapon() ~= self or self.Reloading then
			if SERVER then
				self:SetGaussCharging(false)
			end

			self:StopGaussCharge()

			return
		end

		if self.FiresUnderwater == false && owner:WaterLevel() >= 3 then
			if SERVER then
				self:SetGaussCharging(false)
			end

			self:StopGaussCharge()

			return
		end

		if self.Idle == 1 then
			self:SendWeaponAnim(ACT_GAUSS_SPINCYCLE)

			self.Idle = 0

			if IsValid(owner:GetViewModel()) then
				self.IdleTimer = CurTime() + owner:GetViewModel():SequenceDuration()
			end
		end

		if not SERVER then
			return
		end

		if CurTime() >= self.GaussNextAmmoDrain then
			self.GaussNextAmmoDrain = CurTime() + self.GaussAmmoDrainRate

			if self:Ammo1() > 0 then
				self:TakePrimaryAmmo(1)
			else
				self:SetGaussCharging(false)
				self:StopGaussCharge()

				return
			end
		end

		if not owner:KeyDown(IN_ATTACK2) then
			self:FireGaussBeam()
			self:SetGaussCharging(false)
			self:StopGaussCharge()

			return
		end

		if CurTime() >= self:GetGaussChargeStart() + self.GaussChargeDuration then
			self:SetGaussCharging(false)
			self:StopGaussCharge()
			self:ExplodeGauss()

			self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
			self:SetNextSecondaryFire(CurTime() + self.Primary.Delay)

			return
		end
	end
end
--------------------------------------------------------------------------------|
function SWEP:SparksSmall(attacker, tracer, tr, dmginfo)
	if not SERVER then
		return
	end

	local ent = ents.Create("env_spark")

	if not IsValid(ent) then
		return
	end

	ent:SetPos(tracer.HitPos)
	ent:SetKeyValue("Magnitude", 4)
	ent:SetKeyValue("Spark Trail Length", 1.5)

	ent:Spawn()
	ent:Activate()

	ent:Fire("StartSpark", "", 0)
	ent:Fire("StopSpark", "", 0.1)

	SafeRemoveEntityDelayed(ent, 0.2)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function SWEP:SparksHuge(attacker, tracer, tr, dmginfo)
	if not SERVER then
		return
	end

	local ent = ents.Create("env_spark")

	if not IsValid(ent) then
		return
	end

	ent:SetPos(tracer.HitPos)
	ent:SetKeyValue("Magnitude", 8)
	ent:SetKeyValue("Spark Trail Length", 3)

	ent:Spawn()
	ent:Activate()

	ent:Fire("StartSpark", "", 0)
	ent:Fire("StopSpark", "", 0.1)

	SafeRemoveEntityDelayed(ent, 0.2)
end
---------------------------------------------------------------------------------------------------------------------------------------------
if CLIENT then
	net.Receive("CETS_TauExplosion", function()
		local pos = net.ReadVector()

		ParticleEffect("grenade_explosion_01", pos, Angle(0, 0, 0), nil)
	end)

	local scale = (ScrH() * 0.8) / 480
	local fontSize = math.Clamp(44 * scale, 4, 150)

	surface.CreateFont("CETS_GAUSSGUNfont_Glow", {
		font = "CETS",
		size = fontSize,
		weight = 500,
		antialias = true,
		additive = true,
		blursize = 5 * scale,
		scanlines = 2 * scale
	})

	surface.CreateFont("CETS_GAUSSGUNfont", {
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
		self.PrintName = "TAU CANNON"

		local icon = "o"
		local cx = x + w / 2
		local cy = y + h / 2

		normalColor.a = alpha or 255

		draw.SimpleText(icon, "CETS_GAUSSGUNfont_Glow", cx, cy, glowColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(icon, "CETS_GAUSSGUNfont", cx, cy, normalColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end