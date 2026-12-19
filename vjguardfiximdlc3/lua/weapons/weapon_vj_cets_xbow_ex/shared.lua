if (!file.Exists("autorun/vj_base_autorun.lua","LUA")) then return end
---------------------------------------------------------------------------------------------------------------------------------------------
SWEP.Base = "weapon_vj_cets_ar2"
SWEP.PrintName = "Explosive Crossbow"
SWEP.Author = "VALVe"
SWEP.Category = "Half-Life 2"
SWEP.HoldType = "crossbow"
SWEP.Spawnable = true
SWEP.Purpose = false
SWEP.Slot = 4

SWEP.MadeForNPCsOnly = false
SWEP.DrawWeaponInfoBox	= false
SWEP.BounceWeaponIcon = false 	
SWEP.ViewModel		= "models/weapons/c_hl1_crossbow.mdl"	
SWEP.WorldModel		= "models/weapons/w_hl1_crossbow.mdl"
SWEP.ReplacementWeapon = false
SWEP.ViewModelFOV			= 96
SWEP.DrawCrosshair = true
SWEP.FiresUnderwater = true
--------------------------------------------------------------------------------|
SWEP.VanillaStyleRecoil = {
	MaxVerticalKick = 6,
	MaxHorizontalKick = 30,
	HorizontalKickDivisor = 6,
	SlideLimit = 8,

	KickMinX = 0.1,
	KickMinY = 0.2,
	KickMinZ = 0.1,

	PunchScale = 0.5,
	Dampen = 1,
	Scale = 1,

	PitchLimit = 2,
	YawLimit = 10,
	RollLimit = 1,

	GapMultiplier = 1.15,
	MinResetGap = 0.5,

	RandomYaw = true,
	RandomRoll = true
}
--------------------------------------------------------------------------------|
SWEP.VanillaStyleRecoil_Scoped = {
	MaxVerticalKick = 6,
	MaxHorizontalKick = 30,
	HorizontalKickDivisor = 6,
	SlideLimit = 5,

	KickMinX = 0.1,
	KickMinY = 0.1,
	KickMinZ = 0.1,

	PunchScale = 0.1,
	Dampen = 1,
	Scale = 1,

	PitchLimit = 2,
	YawLimit = 10,
	RollLimit = 1,

	GapMultiplier = 0.15,
	MinResetGap = 0.5,

	RandomYaw = true,
	RandomRoll = true
}
--------------------------------------------------------------------------------|
local function ResetVanillaStyle_Recoil(weapon)
	if SERVER and CETS && CETS.VanillaStyleRecoil && CETS.VanillaStyleRecoil.Reset then
		CETS.VanillaStyleRecoil.Reset(weapon)
	end
end
--------------------------------------------------------------------------------|
SWEP.Primary.Sound				= "Cets_Weapon_XBow.Single"
SWEP.Primary.Damage		= 1
SWEP.Primary.NumShots		= 1						
SWEP.Primary.Delay			= 1
SWEP.Primary.ClipSize		=  5	
SWEP.Primary.DefaultClip	                  = 35	
SWEP.Primary.Force			= 3
SWEP.Primary.Automatic		= 0	
SWEP.Primary.Ammo		= "ExBow_Arrow_CETS"	
SWEP.Primary.Recoil			= 1
SWEP.Primary.BulletShot 		= true;
--------------------------------------------------------------------------------|
SWEP.Secondary.ClipSize = 0
SWEP.Secondary.DefaultClip = 0
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"
--------------------------------------------------------------------------------|
SWEP.UseScope				= true	
SWEP.Zoom = 0
SWEP.ArrowEntity = "obj_vj_exbow_explosive_arrow"
--------------------------------------------------------------------------------|
SWEP.NPC_NextPrimaryFire = 1.6
SWEP.NPC_TimeUntilFire = 0.1
SWEP.NPC_HasSecondaryFire = false -- Can the weapon have a secondary fire?
--------------------------------------------------------------------------------|
function SWEP:Init()
	if GetConVar("sk_cets_ar2scrotums_enable"):GetInt() == 1 then
		self.NPC_HasSecondaryFire = false
	else
		self.NPC_HasSecondaryFire = false
	end
end
--------------------------------------------------------------------------------|
function SWEP:DrawHUD()
	if not self:GetNWBool("Scoped", false) then return end

	surface.SetDrawColor(255, 0, 0, 12)
	surface.DrawRect(0, 0, ScrW(), ScrH())
end
--------------------------------------------------------------------------------|
function SWEP:FireCrossbowProjectile(owner, position, direction, damage)
	if !SERVER then return end
	if !IsValid(owner) then return end

	local projectile = ents.Create(self.ArrowEntity)
	if !IsValid(projectile) then return end

	direction = direction:GetNormalized()

	local spawnPos = position + direction * 12

	projectile:SetPos(spawnPos)
	projectile:SetAngles(direction:Angle())
	projectile:SetOwner(owner)

	projectile.LaunchDirection = direction
	projectile.Speed = 2048

	projectile:Spawn()
	projectile:Activate()

	local phys = projectile:GetPhysicsObject()

	if IsValid(phys) then
		phys:Wake()
		phys:EnableGravity(false)
		phys:EnableDrag(false)
		phys:SetDamping(0, 0)
		phys:SetAngleVelocityInstantaneous(vector_origin)

		local velocity = direction * projectile.Speed

		phys:SetVelocityInstantaneous(velocity)
		projectile.InitialVelocity = velocity
	end

	return projectile
end
--------------------------------------------------------------------------------|
function SWEP:PrimaryAttack(UseAlt)
	//if self:GetOwner():KeyDown(IN_RELOAD) then return end
	//self:GetOwner():SetFOV(45, 0.3)
	//if !IsFirstTimePredicted() then return end
	local curTime = CurTime()
	self:SetNextPrimaryFire(curTime + self.Primary.Delay)
	local owner = self:GetOwner()
	local isNPC = owner:IsNPC()
	local isPly = owner:IsPlayer()
	local spawnPos = self:GetBulletPos()

	if self:Clip1() > 0 then 
		self:EmitSound("Cets_Weapon_XBow.Reload")
	end

	if isNPC then

	local ene = owner:GetEnemy()
	local aimPos

	if owner.GetAimPosition then
		aimPos = owner:GetAimPosition(ene, spawnPos, 0)
	else
		aimPos = ene:WorldSpaceCenter()
	end

	local spread = owner.GetAimSpread and owner:GetAimSpread(ene, aimPos, self.NPC_CustomSpread or 1) or (self.NPC_CustomSpread or 1)

	if self.Reloading or self:GetNextSecondaryFire() > curTime then return end
	if isNPC && !owner.VJ_IsBeingControlled && !IsValid(owner:GetEnemy()) then return end -- If the NPC owner isn't being controlled and doesn't have an enemy, then return end
	if !self.IsMeleeWeapon && ((isPly && !self.Primary.AllowInWater && owner:WaterLevel() == 3) or (self:Clip1() <= 0)) then
		if SERVER then
			owner:EmitSound(VJ.PICK(self.DryFireSound), self.DryFireSoundLevel, math.random(self.DryFireSoundPitch.a, self.DryFireSoundPitch.b))
		end
		return
	end
	if !self:CanPrimaryAttack() then return end
	if self:OnPrimaryAttack("Init") == true then return end
	
	if isNPC && owner.IsVJBaseSNPC then
		timer.Simple(self.NPC_ExtraFireSoundTime, function()
			if IsValid(self) && IsValid(owner) then
				VJ.EmitSound(owner, self.NPC_ExtraFireSound, self.NPC_ExtraFireSoundLevel, math.Rand(self.NPC_ExtraFireSoundPitch.a, self.NPC_ExtraFireSoundPitch.b))
			end
		end)
	end
	
	-- Firing Sounds
	if SERVER then
		local fireSd = VJ.PICK("Cets_Weapon_EXBOW.NPC_Fire")
		if fireSd != false then
			self:EmitSound(fireSd, self.Primary.SoundLevel, math.random(self.Primary.SoundPitch.a, self.Primary.SoundPitch.b), self.Primary.SoundVolume, CHAN_WEAPON, 0, 0, VJ_RecipientFilter)
			//EmitSound(fireSd, owner:GetPos(), owner:EntIndex(), CHAN_WEAPON, 1, 140, 0, 100, 0, filter)
			//sound.Play(fireSd, owner:GetPos(), self.Primary.SoundLevel, math.random(self.Primary.SoundPitch.a, self.Primary.SoundPitch.b), self.Primary.SoundVolume)
		end
		if self.Primary.HasDistantSound then
			local fireFarSd = VJ.PICK(self.Primary.DistantSound)
			if fireFarSd != false then
				-- Use "CHAN_AUTO" instead of "CHAN_WEAPON" otherwise it will override primary firing sound because it's also "CHAN_WEAPON"
				self:EmitSound(fireFarSd, self.Primary.DistantSoundLevel, math.random(self.Primary.DistantSoundPitch.a, self.Primary.DistantSoundPitch.b), self.Primary.DistantSoundVolume, CHAN_AUTO, 0, 0, VJ_RecipientFilter)
			end
		end
	end
	
	-- Firing Gesture
	if owner.IsVJBaseSNPC_Human && owner.AnimTbl_WeaponAttackGesture then
		owner:PlayAnim(owner.AnimTbl_WeaponAttackGesture, false, false, false, 0, {AlwaysUseGesture = true})
	end

        local direction = (aimPos - spawnPos):GetNormalized()
        local damage = self.Primary.Damage

        if owner.ScaleByDifficulty then
            damage = owner:ScaleByDifficulty(damage)
        end

        self:FireCrossbowProjectile(owner, spawnPos, direction, damage)
        self:TakePrimaryAmmo(1)

	elseif isPly then

	if self:Clip1() <= 0 && self:Ammo1() > 0 then
		self:Reload()
	end

	if self:Clip1() <= 0 then
		self.Weapon:EmitSound("weapons/ar2/ar2_empty.wav")
			self:SetNextPrimaryFire(CurTime() + 0.2)
			self:SetNextSecondaryFire(CurTime() + 0.2)
		return
	end

	if self.FiresUnderwater == false and self.Owner:WaterLevel() == 3 then
		self.Weapon:EmitSound("weapons/ar2/ar2_empty.wav")
		self:SetNextPrimaryFire(CurTime() + 0.2)
		self:SetNextSecondaryFire(CurTime() + 0.2)
		return
	end

	local tr = self.Owner:GetEyeTrace();

	if self.Primary.BulletShot then
		local shootPos = owner:GetShootPos()
		local direction = owner:GetAimVector()

		self:FireCrossbowProjectile(owner, shootPos, direction, self.Primary.Damage)

		self:TakePrimaryAmmo(1)
	end

	self:ShootEffects()
	self.Weapon:MuzzleFlash()
	self:EmitSound(Sound(self.Primary.Sound))

	if SERVER then
		local recoilSettings

		if self.Zoom == 1 then
			recoilSettings = self.VanillaStyleRecoil_Scoped
		else
			recoilSettings = self.VanillaStyleRecoil
		end

		CETS.VanillaStyleRecoil.Apply(self, owner, recoilSettings)
	end

	self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)

	end
end
--------------------------------------------------------------------------------|
function SWEP:SecondaryAttack()
	local owner = self:GetOwner()
	local isNPC = owner:IsNPC()
	local isPly = owner:IsPlayer()

	if not IsValid(owner) or not owner:IsPlayer() then return end

	if self.Zoom == 0 then
		owner:SetFOV(25, 0.2)
		owner:DrawViewModel(false)

		self.Zoom = 1
		self:SetNWBool("Scoped", true)
		self.ArrowEntity = "obj_vj_exbow_explosive_arrow_zoom"

		owner:SetCanZoom(false)
	else
		owner:SetFOV(0, 0.2)
		owner:DrawViewModel(true)

		self.Zoom = 0
		self:SetNWBool("Scoped", false)

		self.ArrowEntity = "obj_vj_exbow_explosive_arrow"

		owner:SetCanZoom(true)
	end

	self:SetNextSecondaryFire(CurTime() + 0.3)
end
--------------------------------------------------------------------------------|
function SWEP:Reload()
	if !IsValid(self) then return end

	local owner = self:GetOwner()
	local isNPC = owner:IsNPC()
	local isPly = owner:IsPlayer()

	if self:Ammo1() <= 0 && isPly then return end
	if self:Clip1() == self.Primary.ClipSize && isPly then return end
	self:EmitSound("Cets_Weapon_XBow.Reload")
	self:EmitSound("Cets_Weapon_XBow.Reload_Second")

	if isNPC then
	if !IsValid(owner) or !owner:IsPlayer() or !owner:Alive() or owner:GetAmmoCount(self.Primary.Ammo) == 0 or self.Reloading or CurTime() < self.PLY_NextReloadT then return end
	if self:Clip1() < self.Primary.ClipSize then
		self.Reloading = true
		self:OnReload("Start")
		if SERVER && self.HasReloadSound then
			local reloadSD = VJ.PICK(self.ReloadSound)
			if reloadSD then
				owner:EmitSound(reloadSD, 50, math.random(90, 100))
			end
		end
		-- Handle clip
		timer.Simple(self.Reload_TimeUntilAmmoIsSet, function()
			if IsValid(self) && self:OnReload("Finish") != true then
				local ammoUsed = math.Clamp(self.Primary.ClipSize - self:Clip1(), 0, owner:GetAmmoCount(self:GetPrimaryAmmoType())) -- Amount of ammo that it will use (Take from the reserve)
				owner:RemoveAmmo(ammoUsed, self.Primary.Ammo)
				self:SetClip1(self:Clip1() + ammoUsed)
			end
		end)
		-- Handle animation
		owner:SetAnimation(PLAYER_RELOAD)
		local anim = VJ.PICK(self.AnimTbl_Reload)
		local animTime = VJ.AnimDuration(owner:GetViewModel(), anim)
		self:SendWeaponAnim(anim)
		self.PLY_NextIdleAnimT = CurTime() + animTime
		timer.Simple(animTime, function()
			if IsValid(self) then
				self.Reloading = false
			end
		end)
		return true
	end

	elseif isPly then
		if (self.Zoom == 1) && isPly then
			self.Owner:SetFOV( 0, .2 )
			self.Owner:DrawViewModel(true)
			self.Owner:GetCanZoom( 0 )
			self.Owner:SetCanZoom( 1 )
			self:SetNWBool("Scoped", false)
			self.ArrowEntity = "obj_vj_exbow_explosive_arrow"
		end

		self.Owner:SetFOV( 0, .2 )
		self.Owner:DrawViewModel(true)
		self.Zoom = 0
		self.Owner:GetCanZoom( 0 )
		self.Owner:SetCanZoom( 1 )

		self:DefaultReload( ACT_VM_RELOAD )

		return true
	end
end
--------------------------------------------------------------------------------|
function SWEP:Holster()
	if self == newWep or self.Reloading then return end

	local owner = self:GetOwner()
	local isNPC = owner:IsNPC()
	local isPly = owner:IsPlayer()

	if isPly then

	self.Owner:SetFOV( 0, .5 )
	self.Owner:DrawViewModel(true)
	self.Zoom = 0
	self:SetNWBool("Scoped", false)
	self.Owner:GetCanZoom( 0 )
	self.Owner:SetCanZoom( 1 )
	self.ArrowEntity = "obj_vj_exbow_explosive_arrow"

	end

	hook.Remove("Think", self) -- Otherwise "NPC_Think" will just keep running!
	self.PLY_NextIdleAnimT = CurTime() + 2
	//self:SendWeaponAnim(ACT_VM_HOLSTER)
	return self:OnHolster(newWep) != true
end
--------------------------------------------------------------------------------|
SWEP.ViewModelOffset = Vector(-1, -5, 2)
--------------------------------------------------------------------------------|
if CLIENT then
	function SWEP:GetViewModelPosition(EyePos, EyeAng)
		local offset = self.ViewModelOffset

		EyePos = EyePos + EyeAng:Right() * offset.x + EyeAng:Forward() * offset.y + EyeAng:Up() * offset.z
		EyeAng = EyeAng
		return EyePos, EyeAng
	end

	local scale = (ScrH() * 0.8) / 480
	local fontSize = math.Clamp(70 * scale, 4, 150)

	surface.CreateFont("CETS_EXBOWfont_Glow", {
		font = "CETS",
		size = fontSize,
		weight = 500,
		antialias = true,
		additive = true,
		blursize = 5 * scale,
		scanlines = 2 * scale
	})

	surface.CreateFont("CETS_EXBOWfont", {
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
		self.PrintName = "EX-BOW"

		local icon = "s"
		local cx = x + w / 2
		local cy = y + h / 2

		normalColor.a = alpha or 255

		draw.SimpleText(icon, "CETS_EXBOWfont_Glow", cx, cy, glowColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(icon, "CETS_EXBOWfont", cx, cy, normalColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end
