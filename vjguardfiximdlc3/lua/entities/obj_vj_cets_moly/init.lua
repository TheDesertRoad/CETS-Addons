AddCSLuaFile("shared.lua")
/*--------------------------------------------------
	*** Copyright (c) 2012-2025 by DrVrej, All rights reserved. ***
	No parts of this code or any of its contents may be reproduced, copied, modified or adapted,
	without the prior written consent of the author, unless otherwise indicated for stand-alone materials.
--------------------------------------------------*/
ENT.Type 			= "anim"
ENT.Base 			= "obj_vj_projectile_base"
ENT.PrintName		= "Acid Spit"
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.Model = {"models/weapons/w_molotov.mdl"} -- The models it should spawn with | Picks a random one from the table
ENT.DoesRadiusDamage = true
ENT.RadiusDamageRadius = 80
ENT.RadiusDamage = 60
ENT.RadiusDamageUseRealisticRadius = true
ENT.RadiusDamageType = DMG_BURN
ENT.ProjectileType = VJ.PROJ_TYPE_GRAVITY
ENT.CollisionDecal = {"Scorch"}

ENT.MainSoundLevel = 90

ENT.IdleSoundPitch = VJ.SET(90,110)
ENT.OnCollideSoundPitch = VJ.SET(95,105)

ENT.SoundTbl_Idle = false
ENT.SoundTbl_OnCollide = {"ambient/fire/mtov_break1.wav", "ambient/fire/mtov_break2.wav"}
ENT.FireCount = 6
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnInitialize()
	self:SetAngles(self:GetVelocity():GetNormal():Angle())
	ParticleEffectAttach("fire_small_02",PATTACH_ABSORIGIN_FOLLOW,self,0)
end
---------------------------------------------------------------------------------------------------------------------------------------------
local defAngle = Angle(0, 0, 0)
local vecZ4 = Vector(0, 0, 4)
local vezZ100 = Vector(0, 0, 100)
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:DeathEffects(data,phys)
	local myPos = self:GetPos()

	if self:WaterLevel() > 1 then 
		local surface = myPos
		local ed = EffectData()
		ed:SetOrigin(myPos)
		util.Effect("WaterSurfaceExplosion", ed, true, true)

		local tr = util.TraceLine({
			start = myPos,
			endpos = myPos + Vector(0,0,32768),
			mask = MASK_WATER
		})

		if tr.Hit then
			local effect = EffectData()
			effect:SetOrigin(tr.HitPos - tr.HitNormal)
			effect:SetNormal(tr.HitNormal)
			util.Effect("WaterSurfaceExplosion", effect)
		end

		VJ.EmitSound(self, "weapons/underwater_explode" .. math.random(3, 4) .. ".wav", 80, 100)
		util.ScreenShake(myPos, 5, 35, 1, 313)
		
VJ_CETS_CreateBubbles(self, {
    Offset = Vector(0, 0, 0),
    BoxSize = Vector(64, -64, 2),

    Amount = 64,

    SpeedMin = 35,
    SpeedMax = 65,

    SizeMin = 2,
    SizeMax = 8,

    LifeMin = 2,
    LifeMax = 6,

    AlphaMin = 4,
    AlphaMax = 128,

    Color = Color(255, 255, 255),

    Texture = "effects/bubble"
})
	else
		ParticleEffect("nigga_fire", myPos, defAngle)
		VJ.EmitSound(self, "ambient/fire/mtov_flame" .. math.random(1, 3) .. ".wav", 90)
		util.ScreenShake(myPos, 100, 100, 1, 1000)

		local expLight = ents.Create("light_dynamic")
		expLight:SetKeyValue("brightness", "3")
		expLight:SetKeyValue("distance", "150")
		expLight:SetLocalPos(myPos)
		expLight:SetLocalAngles(self:GetAngles())
		expLight:Fire("Color", "255 80 0")
		expLight:SetParent(self)
		expLight:Spawn()
		expLight:Activate()
		expLight:Fire("TurnOn", "", 0)
		self:DeleteOnRemove(expLight)

		for i = 1,self.FireCount do
			self.FireThrows = ents.Create("npc_fire_throw_vj_cets")
			self.FireThrows:SetPos(self:GetPos() + Vector(math.random(-86, 86), math.random(-86, 86), 0))
			self.FireThrows:Spawn()
			self.FireThrows:Activate() 
		end
	end
end