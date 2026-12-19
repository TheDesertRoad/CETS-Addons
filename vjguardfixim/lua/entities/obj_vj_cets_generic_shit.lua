/*--------------------------------------------------
	*** Copyright (c) 2012-2025 by DrVrej, All rights reserved. ***
	No parts of this code or any of its contents may be reproduced, copied, modified or adapted,
	without the prior written consent of the author, unless otherwise indicated for stand-alone materials.
--------------------------------------------------*/
AddCSLuaFile()

ENT.Type 			= "anim"
ENT.Base 			= "base_anim"
ENT.PrintName		= "Do not read this!"
ENT.Author 			= "DrVrej"

ENT.Spawnable		= false
ENT.AdminOnly		= false
ENT.Active		= false

ENT.SetModel		= "models/misc/cube025x075x025.mdl"
---------------------------------------------------------------------------------------------------------------------------------------------
if SERVER then
function ENT:Initialize()
	self:SetSolid( SOLID_VPHYSICS )
	self:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
	self:SetNoDraw( true )
	self:DrawShadow( false )
	self.PhysgunDisabled = true
		
	local phys = self:GetPhysicsObject()	
		if (phys:IsValid()) then
			phys:Wake()
		end	
	end
end