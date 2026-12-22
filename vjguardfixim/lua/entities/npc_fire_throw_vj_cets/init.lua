AddCSLuaFile("shared.lua")
include("shared.lua")
/*-----------------------------------------------
	*** Copyright (c) 2012-2026 by DrVrej, All rights reserved. ***
	No parts of this code or any of its contents may be reproduced, copied, modified or adapted,
	without the prior written consent of the author, unless otherwise indicated for stand-alone materials.
-----------------------------------------------*/
ENT.Model = "models/misc/cets_water_sphere025x025.mdl"
ENT.VJ_NPC_Class = {"CLASS_NONE"}

ENT.StartHealth = 2000
ENT.SightDistance = 10000
ENT.Sightangle = 360
ENT.TurningSpeed = 0
ENT.HullType = HULL_LARGE

ENT.TimeUntilEnemyLost = 500000
ENT.LastSeenEnemyTimeUntilReset = 100000
ENT.InvestigateSoundDistance = 100000

ENT.CanChatMessage = false
ENT.EnemyXRayDetection = true
ENT.ConstantlyFaceEnemy = false
ENT.IdleAlwaysWander = false
ENT.VJ_ID_Boss = false
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.Bleeds = false
ENT.BloodColor = "Orange"
ENT.HasBloodParticle = false
ENT.HasBloodDecal = false
ENT.HasBloodPool = false

ENT.HasDeathCorpse = false
ENT.HasWorldShakeOnMove = false
ENT.CanGib = false

ENT.GodMode = false
ENT.AllowIgnition = false
---------------------------------------------------------------------------------------------------------------------------------------------
ENT.CanFlinch = 0
ENT.AttackProps = true
ENT.PushProps = false
ENT.CallForHelp = false
ENT.HasMeleeAttack = false

ENT.BreathSoundLevel = 80
ENT.SoundTbl_Breath = {"weapons/misc/fire_loop.wav"}
ENT.SoundTbl_Death = {"weapons/misc/fire_fadeout.wav"}

ENT.BurnTime = 6
ENT.AliveTimeMin = 6
ENT.AliveTimeMax = 16
ENT.FireSpread = true
ENT.FireSpreadRadius = 72
ENT.FireSpreadMinDistance = 12
ENT.FireSpreadCheckRadius = 32
ENT.FireSpreadInterval = 1.5
ENT.FireSpreadAttempts = 6
ENT.FireSpreadChance = 0.75
ENT.FireSpreadMaxChildren = 2
ENT.FireWoodSpreadMultiplier = 0.3
ENT.FireWoodLifetimeBoost = 2
ENT.FireSurfaceOffset = 2
ENT.FireSurfaceSearchDistance = 80
ENT.FireGroundSnapDistance = 24
ENT.FireAllowUnknownMaterials = false
---------------------------------------------------------------------------------------------------------------------------------------------
local vecUp = Vector(0, 0, 1)
local vecDown = Vector(0, 0, -1)
local vecZ4 = Vector(0, 0, 4)
---------------------------------------------------------------------------------------------------------------------------------------------
local WoodSurfaces = {
	wood = true, wood_lowdensity = true, wood_box = true, wood_crate = true, wood_plank = true,
	wood_solid = true, wood_furniture = true, wood_panel = true, woodladder = true, wood_ladder = true,
	carpet = true, cardboard = true, paper = true, papercup = true, grass = true, foliage = true,
}
---------------------------------------------------------------------------------------------------------------------------------------------
local FlammableSurfaces = {
	plastic = true, plastic_box = true, plastic_barrel = true, plastic_barrel_buoyant = true,
	rubber = true, rubbertire = true, jeeptire = true, slidingrubbertire = true,
	brakingrubbertire = true, slidingrubbertire_front = true, slidingrubbertire_rear = true,
}
---------------------------------------------------------------------------------------------------------------------------------------------
local NonFlammableSurfaces = {
	water = true, wade = true, slime = true, slipperyslime = true, ice = true, snow = true, quicksand = true,
	metal = true, solidmetal = true, metal_box = true, metalbox = true, metal_bouncy = true, slipperymetal = true,
	metalgrate = true, metalvent = true, metalpanel = true, metalvehicle = true, metal_seafloorcar = true,
	combine_metal = true, metal_barrel = true, floating_metal_barrel = true, chain = true, chainlink = true,
	canister = true, crowbar = true, grenade = true, gunship = true, paintcan = true, popcan = true,
	roller = true, strider = true, weapon = true, baserock = true, boulder = true, brick = true,
	concrete = true, concrete_block = true, rock = true, gravel = true, dirt = true, mud = true,
	sand = true, antlionsand = true, glass = true, glassbottle = true, combine_glass = true,
	porcelain = true, pottery = true, plaster = true, tile = true, ceiling_tile = true,
	flesh = true, bloodyflesh = true, alienflesh = true, zombieflesh = true, armorflesh = true,
	antlion = true, watermelon = true, default = true, default_silent = true, floatingstandable = true,
	item = true, ladder = true, computer = true, player = true, player_control_clip = true, no_decal = true,
}
---------------------------------------------------------------------------------------------------------------------------------------------
local SurfaceTraceDirections = {
	Vector(1, 0, 0), Vector(-1, 0, 0), Vector(0, 1, 0), Vector(0, -1, 0), Vector(0, 0, 1), Vector(0, 0, -1),
	Vector(1, 1, 1):GetNormalized(), Vector(1, 1, -1):GetNormalized(), Vector(1, -1, 1):GetNormalized(),
	Vector(1, -1, -1):GetNormalized(), Vector(-1, 1, 1):GetNormalized(), Vector(-1, 1, -1):GetNormalized(),
	Vector(-1, -1, 1):GetNormalized(), Vector(-1, -1, -1):GetNormalized(),
}
---------------------------------------------------------------------------------------------------------------------------------------------
local CeilingOffsets = {
	Vector(0, 0, 0), Vector(24, 0, 0), Vector(-24, 0, 0), Vector(0, 24, 0), Vector(0, -24, 0),
	Vector(24, 24, 0), Vector(-24, 24, 0), Vector(24, -24, 0), Vector(-24, -24, 0),
}
---------------------------------------------------------------------------------------------------------------------------------------------
local function ClassifySurfaceName(name)
	if not isstring(name) or name == "" then return nil end
	name = string.lower(name)

	if WoodSurfaces[name] then return "wood" end
	if FlammableSurfaces[name] then return "flammable" end
	if NonFlammableSurfaces[name] then return "nonflammable" end

	return nil
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function GetSurfaceFireType(tr)
	if not tr or not tr.Hit then return "unknown", "unknown" end

	local surfaceName = util.GetSurfacePropName && util.GetSurfacePropName(tr.SurfaceProps or 0) or nil
	local surfaceType = ClassifySurfaceName(surfaceName)

	if surfaceType then return surfaceType, surfaceName end

	local hitEnt = tr.Entity

	if IsValid(hitEnt) then
		local phys = hitEnt:GetPhysicsObjectNum(tr.PhysicsBone or 0)
		if IsValid(phys) then
			local physMat = phys:GetMaterial()
			if isstring(physMat) && physMat ~= "" then
				local physType = ClassifySurfaceName(physMat)
				if physType then return physType, physMat end
			end
		end
	end

	local matType = tr.MatType

	if matType ~= nil then
		if MAT_WOOD && matType == MAT_WOOD then return "wood", surfaceName or "MAT_WOOD" end
		if MAT_GRASS && matType == MAT_GRASS then return "flammable", surfaceName or "MAT_GRASS" end
		if MAT_FOLIAGE && matType == MAT_FOLIAGE then return "flammable", surfaceName or "MAT_FOLIAGE" end
		if MAT_PLASTIC && matType == MAT_PLASTIC then return "flammable", surfaceName or "MAT_PLASTIC" end
		return "nonflammable", surfaceName or tostring(matType)
	end

	return "unknown", surfaceName or "unknown"
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function IsWaterAt(pos)
	if not CONTENTS_WATER then return false end
	return bit.band(util.PointContents(pos), CONTENTS_WATER) ~= 0
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function TraceLine(startPos, endPos, filter)
	return util.TraceLine({start = startPos, endpos = endPos, filter = filter, mask = MASK_SOLID})
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function TraceNearestSurface(pos, filter, searchDistance)
	local bestTrace, bestDist = nil, math.huge

	for _, dir in ipairs(SurfaceTraceDirections) do
		local tr = TraceLine(pos + dir * searchDistance, pos - dir * searchDistance, filter)
		if tr.Hit && not tr.HitSky && not tr.StartSolid then
			local dist = pos:Distance(tr.HitPos)
			if dist < bestDist then
				bestDist, bestTrace = dist, tr
			end
		end
	end

	return bestTrace
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function FindSpreadSurface(pos, filter, searchDistance, allowUnknown)
	if IsWaterAt(pos) then return nil end

	local bestTrace, bestType, bestName, bestDist = nil, nil, nil, math.huge

	local function CheckSurface(tr, requireCeiling)
		if not tr.Hit or tr.HitSky or tr.StartSolid then return end
		if requireCeiling && tr.HitNormal.z > -0.65 then return end

		local dist = pos:Distance(tr.HitPos)
		if dist > searchDistance then return end

		local surfaceType, surfaceName = GetSurfaceFireType(tr)
		if surfaceType ~= "wood" && surfaceType ~= "flammable" && not (allowUnknown && surfaceType == "unknown") then return end
		if IsWaterAt(tr.HitPos + tr.HitNormal * 4) then return end

		if dist < bestDist then
			bestDist, bestTrace, bestType, bestName = dist, tr, surfaceType, surfaceName
		end
	end

	for _, dir in ipairs(SurfaceTraceDirections) do
		CheckSurface(TraceLine(pos + dir * searchDistance, pos - dir * searchDistance, filter), false)
	end

	for _, offset in ipairs(CeilingOffsets) do
		local sample = pos + offset
		CheckSurface(TraceLine(sample + Vector(0, 0, 2), sample + Vector(0, 0, searchDistance), filter), true)
	end

	return bestTrace, bestType, bestName
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function TraceFireSurface(pos, filter, preferredNormal, groundSnapDistance, searchDistance)
	groundSnapDistance = groundSnapDistance or 24
	searchDistance = searchDistance or 64

	local groundTrace = TraceLine(pos + vecUp * 8, pos - vecUp * (groundSnapDistance + 8), filter)
	if groundTrace.Hit && groundTrace.HitNormal.z > 0.65 && pos.z - groundTrace.HitPos.z <= groundSnapDistance then
		return groundTrace
	end

	if preferredNormal && preferredNormal:LengthSqr() > 0.01 then
		local normal = preferredNormal:GetNormalized()
		local tr = TraceLine(pos + normal * 12, pos - normal * searchDistance, filter)
		if tr.Hit && not tr.HitSky && not tr.StartSolid && tr.HitNormal:Dot(normal) > 0.35 then
			return tr
		end
	end

	local nearest = TraceNearestSurface(pos, filter, searchDistance)
	if nearest then return nearest end

	local fallback = TraceLine(pos, pos + vecDown * 100, filter)
	return (fallback.Hit && not fallback.HitSky) && fallback or nil
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function SurfaceToAngles(normal)
	return normal:Angle() + Angle(90, 0, 0)
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function RandomUnitVector()
	local z = math.Rand(-1, 1)
	local angle = math.Rand(0, math.pi * 2)
	local r = math.sqrt(1 - z * z)
	return Vector(r * math.cos(angle), r * math.sin(angle), z)
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function GetFireSpreadDirection(self)
	local normal = (self.FireSurfaceNormal or vecUp):GetNormalized()
	local tangentUp = vecUp - normal * normal:Dot(vecUp)
	if tangentUp:LengthSqr() < 0.001 then
		local axis = Vector(1, 0, 0)
		tangentUp = axis - normal * normal:Dot(axis)
	end
	tangentUp:Normalize()

	local tangentSide = normal:Cross(tangentUp)
	tangentSide:Normalize()

	local angle = math.Rand(0, math.pi * 2)
	local tangentDir = tangentUp * math.cos(angle) + tangentSide * math.sin(angle)
	local dir

	if normal.z > 0.65 then
		dir = math.Rand(0, 1) < 0.8 && (tangentDir + vecUp * math.Rand(0.5, 1.2)) or RandomUnitVector()
	elseif normal.z < -0.65 then
		dir = math.Rand(0, 1) < 0.9 && tangentDir or RandomUnitVector()
	else
		dir = math.Rand(0, 1) < 0.9 && tangentDir or RandomUnitVector()
	end

	dir:Normalize()
	return dir
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:GetFireSpreadDelay()
	return self.FireOnWood && (self.FireSpreadInterval * self.FireWoodSpreadMultiplier) or self.FireSpreadInterval
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnInitialize()
	self:SetSpawnEffect(true)
	self:SetNoDraw(true)
	self:SetNotSolid(true)
	self.MovementType = VJ_MOVETYPE_STATIONARY

	local originalPos = self:GetPos()
	local surfaceTrace = TraceFireSurface(originalPos, self, self.FireSurfaceNormal, self.FireGroundSnapDistance, self.FireSurfaceSearchDistance)

	local normal = vecUp
	if surfaceTrace then
		normal = surfaceTrace.HitNormal:GetNormalized()
		self:SetPos(surfaceTrace.HitPos + normal * self.FireSurfaceOffset)
		self.FireSurfaceType, self.FireSurfaceName = GetSurfaceFireType(surfaceTrace)
		util.Decal(VJ.PICK("VJ_CETS_BurntScorch1"), surfaceTrace.HitPos + normal, surfaceTrace.HitPos - normal)
	else
		self:SetPos(originalPos + vecZ4)
		self.FireSurfaceType, self.FireSurfaceName = "unknown", "unknown"
	end

	self.FireSurfaceNormal = normal
	self.FireSurfaceAngles = SurfaceToAngles(normal)
	self.FireOnWood = self.FireSurfaceType == "wood"
	self:SetAngles(self.FireSurfaceAngles)

	ParticleEffectAttach("asp_lemon_01", PATTACH_POINT_FOLLOW, self, 0)

	self.AliveTime = self.FireInitialLifetime or math.Rand(self.AliveTimeMin, self.AliveTimeMax)
	self.FireExpireTime = CurTime() + self.AliveTime
	self.FireChildren = 0
	self.NextFireSpread = CurTime() + self:GetFireSpreadDelay()

	timer.Simple(self.AliveTime, function()
		if IsValid(self) then self:Remove() end
	end)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:SpreadFire()
	if not self.FireSpread or self.FireChildren >= self.FireSpreadMaxChildren then return end
	if CurTime() >= self.FireExpireTime or self:WaterLevel() > 0 or IsWaterAt(self:GetPos()) then return end
	if math.Rand(0, 1) > self.FireSpreadChance then return end

	local origin = self:GetPos()

	for _ = 1, self.FireSpreadAttempts do
		if self.FireChildren >= self.FireSpreadMaxChildren then break end

		local dir = GetFireSpreadDirection(self)
		local target = origin + dir * math.Rand(self.FireSpreadMinDistance, self.FireSpreadRadius)
		if IsWaterAt(target) then continue end

		local tr, surfaceType = FindSpreadSurface(target, self, self.FireSurfaceSearchDistance, self.FireAllowUnknownMaterials)
		if not tr then continue end

		local normal = tr.HitNormal:GetNormalized()
		local hitPos = tr.HitPos
		local actualDist = origin:Distance(hitPos)
		if actualDist < self.FireSpreadMinDistance * 0.5 or actualDist > self.FireSpreadRadius + 8 then continue end

		local spawnPos = hitPos + normal * self.FireSurfaceOffset
		if IsWaterAt(spawnPos) then continue end

		local occupied = false

		for _, ent in ipairs(ents.FindInSphere(spawnPos, self.FireSpreadCheckRadius)) do
			if ent ~= self && ent:GetClass() == self:GetClass() then
				occupied = true
				break
			end
		end

		if occupied then continue end

		local remaining = self.FireExpireTime - CurTime()
		local childLifetime = remaining * 0.5 * (surfaceType == "wood" && self.FireWoodLifetimeBoost or 1)
		if childLifetime <= 0.5 then continue end

		local child = ents.Create(self:GetClass())
		if not IsValid(child) then continue end

		child:SetPos(spawnPos)
		child:SetAngles(SurfaceToAngles(normal))
		child.FireSurfaceNormal = normal
		child.FireInitialLifetime = childLifetime
		child:Spawn()
		child:Activate()

		self.FireChildren = self.FireChildren + 1
		break
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:CustomOnThink()
	if self.FireSurfaceAngles then self:SetAngles(self.FireSurfaceAngles) end
	self:AddFlags(FL_NOTARGET)
	self:RemoveFlags(FL_AIMTARGET)

	if self:WaterLevel() > 0 or IsWaterAt(self:GetPos()) then
		self.MovementType = VJ_MOVETYPE_STATIONARY
		self.SightDistance = 1
		self.CallForHelp = false
		self:VJ_TASK_IDLE_STAND("TASK_IDLE_STAND")
		self:SetVelocity(Vector(0, 0, 1))
		self.Bleeds = false
		self.DisableChasingEnemy = true
		self.HasLeapAttack = false
		self.GodMode = false
		self:TakeDamage(500)
	end

	if self.NextFireSpread && CurTime() >= self.NextFireSpread then
		self.NextFireSpread = CurTime() + self:GetFireSpreadDelay()
		self:SpreadFire()
	end

	util.VJ_SphereDamage(self, self, self:GetPos(), 36, 0.4, DMG_BURN, true, true, {Force = 1}, function(ent)
		if IsValid(ent) && not ent:IsOnFire() && (ent:IsPlayer() or ent:IsNPC()) then
			ent:Ignite(self.BurnTime)
		end
	end)

	if self:IsOnFire() then 
		self.Bleeds = false 
	end
end