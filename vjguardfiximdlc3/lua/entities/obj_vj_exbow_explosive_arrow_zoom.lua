AddCSLuaFile()
/*-----------------------------------------------
	*** Copyright (c) 2012-2025 by DrVrej, All rights reserved. ***
	No parts of this code or any of its contents may be reproduced, copied, modified or adapted,
	without the prior written consent of the author, unless otherwise indicated for stand-alone materials.
-----------------------------------------------*/
ENT.Type 			= "anim"
ENT.Base 			= "obj_vj_projectile_base"
ENT.PrintName		= "Arrow"
ENT.Spawnable = false

ENT.DoesDirectDamage = true
ENT.DirectDamage = 90
ENT.SoundTbl_OnCollide = {"hl1/weapons/xbow_hit1.wav", "hl1/weapons/xbow_hit2.wav"}

ENT.Model = "models/items/hl1_exp_bolt.mdl"
ENT.SoundTbl_Idle = "hl1/weapons/xbow_fly1.wav"
ENT.CollisionDecal = "Impact"
---------------------------------------------------------------------------------------------------------------------------------------------
local sdHitEnt = {"weapons/crossbow/hitbod1.wav", "weapons/crossbow/hitbod2.wav"} // weapons/crossbow/bolt_skewer1.wav
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:InitPhys()
	self:PhysicsInitSphere(1, "metal_bouncy")
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:OnCollision(data, phys)
	local hitEnt = data.HitEntity
	if IsValid(hitEnt) then
		self.SoundTbl_OnCollide = sdHitEnt
	else
		local bolt = ents.Create("prop_dynamic")
		bolt:SetModel("models/items/hl1_exp_bolt.mdl")
		bolt:SetPos(data.HitPos + data.HitNormal + self:GetForward() * -2)
		bolt:SetAngles(self:GetAngles())
		bolt:Activate()
		bolt:Spawn()
		timer.Simple(15, function() if IsValid(bolt) then bolt:Remove() end end)
	end
end