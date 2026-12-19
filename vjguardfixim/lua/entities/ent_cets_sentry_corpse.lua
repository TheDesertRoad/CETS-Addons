AddCSLuaFile()
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.Type = "anim"
ENT.Base = "prop_vj_animatable"
ENT.PrintName = "Turret Corpse"
ENT.SubCategory = "Ammo && Items"
ENT.Author = "VALVe"
ENT.Spawnable = false
ENT.Category = "Half-Life 2"
ENT.AutomaticFrameAdvance = true
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.Sentry_Class = "npc_engi_sentry_vj_cets"
ENT.Hold_Time = 0.3
ENT.Upright_Dot = 0.95
ENT.Carry_Angles = Angle(0, 0, 0)

ENT.Pulse_Enabled = false
ENT.Pulse_Interval = 0.5
ENT.Pulse_Duration = 0.5
ENT.Pulse_Sound = "npc/roller/code2.wav"
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Initialize()
	self:SetModel("models/combine_turrets/floor_turret.mdl")
	self:SetSolid(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
	self:PhysicsInit(SOLID_VPHYSICS)

	local phys = self:GetPhysicsObject()

	if IsValid(phys) then
		phys:SetMass(30)
		phys:Wake()
	end

	if SERVER then
		self:SetTrigger(true)
		self:SetUseType(SIMPLE_USE)

		if self.Pulse_Enabled then
			self.NextAlertPulse = CurTime() + self.Pulse_Interval
			self:CreateAlertSprite()
		end
	end

	self.CorpseRetractEndTime = 0
	self.CorpseHoldingPlayer = nil
	self.CorpseUprightStart = 0
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CreateAlertSprite()
	if CLIENT then return end

	local spr = ents.Create("env_sprite")
	if not IsValid(spr) then return end

	spr:SetKeyValue("model", "sprites/glow1.vmt")
	spr:SetKeyValue("scale", "0.4")
	spr:SetKeyValue("rendermode", "9")
	spr:SetKeyValue("renderfx", "14")
	spr:SetKeyValue("rendercolor", "255 0 0")
	spr:SetKeyValue("renderamt", "200")
	spr:SetParent(self)
	spr:Fire("SetParentAttachment", "light")
	spr:Spawn()
	spr:Activate()
	spr:SetMoveType(MOVETYPE_NONE)
	spr:Fire("HideSprite")

	self.AlertSprite = spr
	self:DeleteOnRemove(spr)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:AlertPulseThink()
	if not self.Pulse_Enabled then return end

	local now = CurTime()

	if now >= (self.NextAlertPulse or 0) then
		self.NextAlertPulse = now + self.Pulse_Interval
		self.AlertPulseEnd = now + self.Pulse_Duration

		self:EmitSound(self.Pulse_Sound, 65, 150)

		if IsValid(self.AlertSprite) then
			self.AlertSprite:Fire("SetScale", "0.12")
			self.AlertSprite:Fire("Alpha", "255")
			self.AlertSprite:Fire("ShowSprite")
		end
	end

	if not IsValid(self.AlertSprite) or not self.AlertPulseEnd then return end

	if now >= self.AlertPulseEnd then
		self.AlertSprite:Fire("HideSprite")
		self.AlertPulseEnd = nil
	else
		local fade = (self.AlertPulseEnd - now) / self.Pulse_Duration

		self.AlertSprite:Fire("Alpha", tostring(math.floor(255 * fade)))
		self.AlertSprite:Fire("SetScale", tostring(Lerp(1 - fade, 0.12, 0.18)))
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:SetupFromTurret(turret, velocity, angularVelocity)
	if not IsValid(turret) then return end

	self:SetModel(turret:GetModel())
	self:SetSkin(turret:GetSkin())

	self:SetPoseParameter("aim_yaw", turret:GetPoseParameter("aim_yaw"))
	self:SetPoseParameter("aim_pitch", turret:GetPoseParameter("aim_pitch"))

	local seq = self:LookupSequence("retract")

	if isnumber(seq) and seq >= 0 then
		self:ResetSequence(seq)
		self:SetCycle(0)
		self:SetPlaybackRate(1)

		local duration = self:SequenceDuration(seq)

		if isnumber(duration) and duration > 0 then
			self.CorpseRetractEndTime = CurTime() + duration
		else
			self:SetCycle(1)
			self:SetPlaybackRate(0)
		end
	end

	local phys = self:GetPhysicsObject()

	if IsValid(phys) then
		phys:Wake()
		phys:SetVelocity(velocity or vector_origin)
		phys:SetAngleVelocity(angularVelocity or vector_origin)
	end

	self:EmitSound("npc/turret_floor/retract.wav", 70, 100)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:GetPreferredCarryAngles(ply)
	return self.Carry_Angles
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Corpse_IsUpright()
	return self:GetUp():Dot(vector_up) >= self.Upright_Dot
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Corpse_BecomeSentry()
	if CLIENT then return end

	local turret = ents.Create(self.Sentry_Class)
	if not IsValid(turret) then return false end

	local spawnAng = Angle(0, self:GetAngles().y, 0)
	local aimYaw = self:GetPoseParameter("aim_yaw")
	local aimPitch = self:GetPoseParameter("aim_pitch")
	local phys = self:GetPhysicsObject()
	local held = IsValid(phys) and phys:HasGameFlag(FVPHYSICS_PLAYER_HELD)
	local ply = self.CorpseHoldingPlayer

	turret:SetPos(self:GetPos())
	turret:SetAngles(spawnAng)
	turret:SetSkin(self:GetSkin())
	turret.Turret_RandomSkin = false
	turret:Spawn()
	turret:Activate()
	turret:SetPoseParameter("aim_yaw", aimYaw)
	turret:SetPoseParameter("aim_pitch", aimPitch)

	self:Remove()

	if held and IsValid(ply) and ply:IsPlayer() then
		timer.Simple(0, function()
			if not IsValid(turret) or not IsValid(ply) then return end

			ply:PickupObject(turret)

			if turret.Turret_StartPickupRandomLook then
				turret:Turret_StartPickupRandomLook(ply)
			end
		end)
	end

	return true
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Use(ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end

	local phys = self:GetPhysicsObject()

	if IsValid(phys) and phys:HasGameFlag(FVPHYSICS_PLAYER_HELD) then
		return
	end

	self.CorpseHoldingPlayer = ply

	if IsValid(phys) then
		phys:Wake()
	end

	ply:PickupObject(self)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:Think()
	if SERVER then
		self:AlertPulseThink()
	end

	if self.CorpseRetractEndTime > 0 and CurTime() >= self.CorpseRetractEndTime then
		self.CorpseRetractEndTime = 0
		self:SetCycle(1)
		self:SetPlaybackRate(0)
	end

	self:NextThink(CurTime())

	local phys = self:GetPhysicsObject()
	if not IsValid(phys) then return true end

	if self.CorpseHoldingPlayer and not phys:HasGameFlag(FVPHYSICS_PLAYER_HELD) then
		self.CorpseHoldingPlayer = nil
	end

	if not self:Corpse_IsUpright() then
		self.CorpseUprightStart = 0
		return true
	end

	if self.CorpseUprightStart == 0 then
		self.CorpseUprightStart = CurTime()
	end

	if CurTime() - self.CorpseUprightStart >= self.Hold_Time then
		if not self:Corpse_BecomeSentry() then
			self.CorpseUprightStart = 0
		end
	end

	return true
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:PhysicsCollide(data)
	if data.Speed >= 256 then
		self:EmitSound("physics/metal/metal_box_impact_hard" .. math.random(1, 3) .. ".wav", 65, math.random(95, 105))
	end
end