AddCSLuaFile("shared.lua")
include("shared.lua")
/*-----------------------------------------------
	*** Copyright (c) 2012-2025 by DrVrej, All rights reserved. ***
	No parts of this code or any of its contents may be reproduced, copied,
	modified or adapted, without the prior written consent of the author,
	unless otherwise indicated for stand-alone materials.
-----------------------------------------------*/
ENT.VJ_NPC_Class = {"CLASS_PLAYER_ALLY"}
ENT.EntitiesToNoCollide = {"npc_rengi_vj_cets"}

ENT.Turret_RandomSkin = true
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Init()
	self:SetCollisionBounds(Vector(13, 13, 63), Vector(-13, -13, 0))

	if self.Turret_RandomSkin == true then
		self:SetSkin(math.random(1, 2))
	end
	
	local spr = ents.Create("env_sprite")
	spr:SetKeyValue("model", "sprites/glow1.vmt")
	spr:SetKeyValue("scale", "0.4")
	spr:SetKeyValue("rendermode", "9") -- kRenderWorldGlow
	spr:SetKeyValue("renderfx", "14") -- kRenderFxNoDissipation
	spr:SetKeyValue("rendercolor", "128 0 0")
	spr:SetKeyValue("renderamt", "200")
	spr:SetParent(self)
	spr:Fire("SetParentAttachment", "light")
	spr:Spawn()
	spr:Activate()
	spr:Fire("HideSprite")
	self:DeleteOnRemove(spr)
	self.Turret_Sprite = spr

	self:PhysicsInit(SOLID_VPHYSICS) // SOLID_BBOX

	local phys = self:GetPhysicsObject()

	if IsValid(phys) then
		phys:Wake()
		phys:SetMass(30000)
	end

	timer.Simple(2, function()
		if IsValid(phys) then	
			phys:SetMass(30)
		end
	end)
	
	self.Turret_IdleAnim = self:GetSequenceActivity(self:LookupSequence("idle"))
	self.Turret_IdleAngryAnim = self:GetSequenceActivity(self:LookupSequence("idlealert"))
	self.TurretSD_Turning = CreateSound(self, "npc/turret_wall/turret_loop1.wav")
	self.TurretSD_Turning:SetSoundLevel(60)
	self.TurretSD_Alarm = CreateSound(self, "npc/turret_floor/alarm.wav")
	self.TurretSD_Alarm:SetSoundLevel(75)
	self:SetTurretStatus(TURRET_STATUS_IDLE)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnKilled()
	local angles = self:GetAngles()
	local mypos = self:GetPos()

	local corpseVelocity = self:GetVelocity()
	local corpseAngularVelocity = Vector(0, 0, 0)

	local phys = self:GetPhysicsObject()

	if IsValid(phys) then
		corpseVelocity = phys:GetVelocity()
		corpseAngularVelocity = phys:GetAngleVelocity()
	end

	if self.Turret_Down == 1 then
		self.Turret_Sprite:Fire("Color", "255 0 0")
		self.Turret_Sprite:Fire("ShowSprite")

		self:VJ_ACT_PLAYACTIVITY("deploy", true, true, true)

		self:SetState(VJ_STATE_ONLY_ANIMATION_NOATTACK, self:SequenceDuration(self:LookupSequence("deploy")))

		self.NextDance = CurTime() + self:SequenceDuration(self:LookupSequence("deploy"))

		local corpse = ents.Create("ent_cets_sentry_corpse")

		if not IsValid(corpse) then
			return
		end

		corpse:SetPos(mypos)
		corpse:SetAngles(angles)
		corpse.Pulse_Enabled = true
		corpse.Sentry_Class = "npc_rengi_sentry_vj_cets"
		corpse:Spawn()
		corpse:Activate()
		corpse:SetupFromTurret(self, corpseVelocity, corpseAngularVelocity)

		self.TurretCorpse = corpse
	end
end