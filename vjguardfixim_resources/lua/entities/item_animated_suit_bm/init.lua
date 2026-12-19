AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")

include("shared.lua")
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
util.AddNetworkString("BM_CETS_AnimatedSuit_Start")
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Initialize()
	self:SetModel("models/items/cets_bm_hevsuit.mdl")
	self:SetBodygroup(1, 1)

	self:PhysicsInitBox(Vector(-16, -16, 0), Vector(16, 16, 64))

	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetCollisionGroup(COLLISION_GROUP_NONE)

	self.PickedUp = false
end
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Touch(ent)
	if self.PickedUp then
		return
	end

	if not IsValid(ent) or not ent:IsPlayer() then
		return
	end

	if not ent:Alive() then
		return
	end

	ent:ConCommand("cets_remove_hev")

	self.PickedUp = true
	self:EmitSound("hl1/fvox/bell.wav", 80, 100)
	self:Remove()

	net.Start("BM_CETS_AnimatedSuit_Start")
	net.Send(ent)
end
