if (!file.Exists("autorun/vj_base_autorun.lua","LUA")) then return end
---------------------------------------------------------------------------------------------------------------------------------------------
SWEP.Base = "weapon_vj_cets_smg1"
SWEP.PrintName = "MP5SD"
SWEP.Author		= "VALVe"
SWEP.DrawWeaponInfoBox	= false
SWEP.BounceWeaponIcon = false 
SWEP.Spawnable= true
SWEP.AdminSpawnable= true
SWEP.AdminOnly = false
SWEP.Category = "Half-Life 2"
SWEP.HoldType = "ar2"
SWEP.Purpose = false

SWEP.MadeForNPCsOnly = false
SWEP.DrawWeaponInfoBox	= false
SWEP.BounceWeaponIcon = false 	
SWEP.ViewModel = "models/weapons/c_hl2_mp5.mdl"
SWEP.WorldModel = "models/weapons/w_hl2_mp5.mdl"
SWEP.ViewModelFlip = false
 
SWEP.AutoSwitchTo = true
SWEP.UseHands = true
SWEP.AutoSwitchFrom = false
SWEP.Weight = 7
SWEP.ReplacementWeapon = false
--------------------------------------------------------------------------------|
SWEP.VanillaStyleRecoil = {
	MaxVerticalKick = 1,
	MaxHorizontalKick = 1,
	HorizontalKickDivisor = 1,
	SlideLimit = 4,

	KickMinX = 0.5,
	KickMinY = 0.4,
	KickMinZ = 0.15,

	PunchScale = 0.5,
	Dampen = 1,
	Scale = 1,

	PitchLimit = 3,
	YawLimit = 1,
	RollLimit = 0.5,

	GapMultiplier = 1.75,
	MinResetGap = 0.15,

	RandomYaw = true,
	RandomRoll = true
}
--------------------------------------------------------------------------------|
SWEP.Primary.Damage				= GetConVar("sk_plr_cets_dmg_mp5sd"):GetInt() -- Damage
SWEP.Primary.ClipSize			= GetConVar("sk_max_cets_mp5sd"):GetInt() -- Max amount of bullets per clip
SWEP.Primary.Delay				= 0.09 -- Time until it can shoot again
SWEP.Primary.Sound				= "Cets_Weapon_MP5SD.Fire"
SWEP.Primary.TakeAmmo 			= 1
SWEP.Primary.Recoil				= .3
SWEP.Primary.Spread 			= .55   
SWEP.Primary.DefaultClip		= GetConVar("sk_max_cets_mp5sd_bullet"):GetInt()
SWEP.Primary.NumberofShots 		= 1  
SWEP.Primary.Force 				= 1.5
SWEP.Primary.Automatic   		= true
SWEP.Primary.BulletShot 		= true
--------------------------------------------------------------------------------|
SWEP.Secondary.Sound = "Cets_Weapon_MP5SD.S_Fire"
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = 0
SWEP.Secondary.MaxAmmo = 10
SWEP.Secondary.Automatic = true
SWEP.Secondary.Ammo = "MP5Gr_CETS"
SWEP.Secondary.TakeAmmo = 1
SWEP.Secondary.Delay = 1
SWEP.Secondary.Recoil				= 0
SWEP.Secondary.Force = 0
--------------------------------------------------------------------------------|
SWEP.NPC_NextPrimaryFire = 2.4
SWEP.NPC_TimeUntilFire = 0.1
SWEP.NPC_TimeUntilFireExtraTimers = {0.2, 0.3, 0.4, 0.7, 0.8, 0.9, 1, 1.1}
SWEP.NPC_HasSecondaryFire = true
SWEP.NPC_SecondaryFireSound = "Cets_Weapon_SMG1.Secondary"
SWEP.NPC_ReloadSound = "weapons/smg1/smg1_reload.wav"
---------------------------------------------------------------------------------------------------------------------------------------------
function SWEP:OnPrimaryAttack()
	if self.Owner:IsNPC() then
		local ef = EffectData()
			ef:SetEntity( self )
			ef:SetFlags( 1 )
			util.Effect( "MuzzleFlash", ef )
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function SWEP:PrimaryAttack(UseAlt)
	//if self:GetOwner():KeyDown(IN_RELOAD) then return end
	//self:GetOwner():SetFOV(45, 0.3)
	//if !IsFirstTimePredicted() then return end
	local curTime = CurTime()
	self:SetNextPrimaryFire(curTime + self.Primary.Delay)
	local owner = self:GetOwner()
	local isNPC = owner:IsNPC()
	local isPly = owner:IsPlayer()

	if isNPC then

	local spawnPos = self:GetBulletPos()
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
		local fireSd = VJ.PICK("Cets_Weapon_MP5SD.Fire")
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

	local bullet = {} 
		bullet.Num = self.Primary.NumberofShots //The number of shots fired
		bullet.Src = self.Owner:GetShootPos() //Gets where the bullet comes from
		bullet.Dir = (aimPos - spawnPos):GetNormal() //Gets where you're aiming
		local spread = 0.15 or self.NPC_CustomSpread
		bullet.Spread = Vector(spread, spread, 0)
				//The above, sets how far the bullets spread from each other. 
		bullet.Tracer = self.Primary.Tracer
		bullet.TracerName	   = self.Primary.TracerType
		bullet.Force = self.Primary.Force 
		local damage = self.Primary.Damage

		if owner.ScaleByDifficulty then
			damage = owner:ScaleByDifficulty(damage)
		end

		bullet.Damage = damage
		bullet.AmmoType = self.Primary.Ammo 
		bullet.Callback = function(attacker, tracer, tr, dmginfo)
				local dmginfo = DamageInfo()
				local effectdata = EffectData()
				local ef = EffectData()
				ef:SetEntity( self )
				ef:SetFlags( 1 ) -- Sets the Combine AR2 Muzzle flash
				util.Effect( "MuzzleFlash", ef )

				dmginfo:SetWeapon(self)
				dmginfo:SetInflictor(self)
				return self:OnPrimaryAttack_BulletCallback(attacker, tracer, tr, dmginfo)
		end
		owner:FireBullets(bullet);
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

	if ( self.Primary.BulletShot ) then
	local bullet = {} 
		bullet.Num = self.Primary.NumberofShots //The number of shots fired
		bullet.Src = self.Owner:GetShootPos() //Gets where the bullet comes from
		bullet.Dir = self.Owner:GetAimVector() //Gets where you're aiming
		bullet.Spread = Vector( 0.2 * 0.2 , 0.2 * 0.2, 0)
				//The above, sets how far the bullets spread from each other. 
		bullet.Tracer = 1
		bullet.Force = self.Primary.Force 
		bullet.Damage = self.Primary.Damage 
		bullet.AmmoType = self.Primary.Ammo 
		bullet.Callback = function(attacker, tracer)

		end
		self.Owner:FireBullets( bullet );
	end
		self:TakePrimaryAmmo(1) 

		self:ShootEffects()	
		self.Weapon:MuzzleFlash()	
		self:EmitSound(Sound(self.Primary.Sound)) 
		self.Weapon:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
		self.Owner:SetAnimation( PLAYER_ATTACK1 );
		self:SetNextPrimaryFire( CurTime() + self.Primary.Delay )

		if SERVER then
			CETS.VanillaStyleRecoil.Apply(self, owner)
		end
	end

	local ang = self:GetOwner():EyeAngles()
	ang:RotateAroundAxis(ang:Up(), -90)
	local effect = EffectData()

	if isPly then
		effect:SetOrigin(self:GetOwner():GetShootPos() - self:GetUp() * 10 + self:GetForward() * 22 + self:GetRight() * 10)
	elseif isNPC then
		effect:SetOrigin(self:GetOwner():GetShootPos())
	end

	effect:SetAngles(ang)
	effect:SetEntity(self)
	util.Effect("RifleShellEject", effect)
end
--------------------------------------------------------------------------------|
function SWEP:SecondaryAttack()
	local owner = self:GetOwner()
	local isNPC = owner:IsNPC()
	local isPly = owner:IsPlayer()

	if isPly then
	if self.Weapon:Ammo2() <= 0 then
		self.Weapon:EmitSound("hl1/weapons/dryfire1.wav")
		self:SetNextPrimaryFire( CurTime() + 0.2 )
		self:SetNextSecondaryFire( CurTime() + 0.2 )
	end
	if self.FiresUnderwater == false and self.Owner:WaterLevel() == 3 then
		self.Weapon:EmitSound("hl1/weapons/dryfire1.wav")
		self:SetNextPrimaryFire( CurTime() + 0.2 )
		self:SetNextSecondaryFire( CurTime() + 0.2 )
	end
	if self.Weapon:Ammo2() <= 0 then return end
	if self.FiresUnderwater == false and self.Owner:WaterLevel() == 3 then return end

	if SERVER then
		local entity = ents.Create( "obj_vj_cets_grenade_mp5" )
			entity:SetOwner( self.Owner )
		if IsValid( entity ) then
		local Forward = self.Owner:EyeAngles():Forward()
			entity:SetPos( self.Owner:GetShootPos() + Forward * 8 )
			entity:SetAngles( self.Owner:EyeAngles() )
			entity:Spawn()
		local phys = entity:GetPhysicsObject()
			phys:SetVelocity( self.Owner:GetAimVector() * 1250 )
			phys:AddAngleVelocity( Vector( 0, math.Rand( 125, 250 ), 0 ) )
		end
	end

	self:EmitSound( self.Secondary.Sound )
	self.Weapon:SendWeaponAnim( ACT_VM_SECONDARYATTACK )
	self:TakeSecondaryAmmo( self.Secondary.TakeAmmo )
	self:SetNextPrimaryFire( CurTime() + self.Secondary.Delay )
	self:SetNextSecondaryFire( CurTime() + self.Secondary.Delay )
	self.Idle = 0
	self.IdleTimer = CurTime() + self.Owner:GetViewModel():SequenceDuration()

	if IsFirstTimePredicted() then
			self.Recoil = 1
			self.RecoilTimer = CurTime() + self.Primary.Delay
			owner:ViewPunch(Angle(-8, 0, 0))
		end
	end 
end
---------------------------------------------------------------------------------------------------------------------------------------------
function SWEP:NPC_SecondaryFire()
	local owner = self:GetOwner()
	VJ.EmitSound(self, "weapons/ar2/ar2_altfire.wav", 85)
	local spawnPos = self:GetBulletPos()
	local projectile = ents.Create("obj_vj_cets_grenade_mp5")
	projectile:SetPos(spawnPos)
	projectile:SetAngles(owner:GetAngles())
	projectile:SetOwner(owner)
	projectile:Spawn()
	projectile:Activate()
	local phys = projectile:GetPhysicsObject()
	if IsValid(phys) then
		phys:Wake()
		if phys:IsGravityEnabled() then
			phys:SetVelocity(VJ.CalculateTrajectory(owner, owner:GetEnemy(), "Curve", projectile:GetPos(), 1, 1))
		else
			phys:SetVelocity(VJ.CalculateTrajectory(owner, owner:GetEnemy(), "Line", projectile:GetPos(), 1, 2000))
		end
		projectile:SetAngles(projectile:GetVelocity():GetNormal():Angle())
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function SWEP:Reload()
	if !IsValid(self) then return end

	local owner = self:GetOwner()
	local isNPC = owner:IsNPC()
	local isPly = owner:IsPlayer()

	if self:Ammo1() <= 0 && isPly then return end
	if self:Clip1() == self.Primary.ClipSize && isPly then return end

	if isNPC then
	local owner = funcGetOwner(self)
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
		self:DefaultReload( ACT_VM_RELOAD )

		return true
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
SWEP.ViewModelOffset = Vector(2, 2, 0)
---------------------------------------------------------------------------------------------------------------------------------------------
if CLIENT then
	function SWEP:GetViewModelPosition(EyePos, EyeAng)
		local offset = self.ViewModelOffset

		EyePos = EyePos + EyeAng:Right() * offset.x + EyeAng:Forward() * offset.y + EyeAng:Up() * offset.z

		return EyePos, EyeAng
	end

	local scale = (ScrH() * 0.8) / 480
	local fontSize = math.Clamp(50 * scale, 4, 150)

	surface.CreateFont("CETS_MP5SDfont_Glow", {
		font = "CETS",
		size = fontSize,
		weight = 500,
		antialias = true,
		additive = true,
		blursize = 5 * scale,
		scanlines = 2 * scale
	})

	surface.CreateFont("CETS_MP5SDfont", {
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
		self.PrintName = "MP5SD"

		local icon = "n"
		local cx = x + w / 2
		local cy = y + h / 2

		normalColor.a = alpha or 255

		draw.SimpleText(icon, "CETS_MP5SDfont_Glow", cx, cy, glowColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(icon, "CETS_MP5SDfont", cx, cy, normalColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end