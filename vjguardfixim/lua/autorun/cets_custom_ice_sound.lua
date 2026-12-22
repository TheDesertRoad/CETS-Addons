if SERVER then AddCSLuaFile() end
---------------------------------------------------------------------------------------------------------------------------------------------
local STEP_SOUNDS = {
	"player/footsteps/ice_cets1.wav",
	"player/footsteps/ice_cets2.wav",
	"player/footsteps/ice_cets3.wav",
	"player/footsteps/ice_cets4.wav"
}

local IMPACT_SOUNDS = {
	"physics/ice/ice_cets_impact_bullet1.wav",
	"physics/ice/ice_cets_impact_bullet2.wav",
	"physics/ice/ice_cets_impact_bullet3.wav",
	"physics/ice/ice_cets_impact_bullet4.wav"
}
---------------------------------------------------------------------------------------------------------------------------------------------
local function IsCrowbarSound(data)
	local name = string.lower(tostring(data.OriginalSoundName or "") .. " " .. tostring(data.SoundName or ""))

	return name:find("crowbar", 1, true) && (name:find("impact", 1, true) or name:find("hitworld", 1, true))
end
---------------------------------------------------------------------------------------------------------------------------------------------
if CLIENT then
	hook.Add("EntityEmitSound", "CETS_IceCrowbarRequest", function(data)
		if not IsCrowbarSound(data) then return end

		local ply = LocalPlayer()
		if not IsValid(ply) then return end

		local source = data.Entity

		if IsValid(source) then
			local owner = source:IsPlayer() && source or
				(source.GetOwner && source:GetOwner())

			if IsValid(owner) && owner:IsPlayer() && owner ~= ply then
				return
			end
		end

		local wep = ply:GetActiveWeapon()
		if not IsValid(wep) then return end
		if not string.find(string.lower(wep:GetClass()), "crowbar", 1, true) then return end

		net.Start("CETS_IceCrowbar")
		net.SendToServer()
	end)
end
---------------------------------------------------------------------------------------------------------------------------------------------
if not SERVER then return end
---------------------------------------------------------------------------------------------------------------------------------------------
util.AddNetworkString("CETS_IceCrowbar")
---------------------------------------------------------------------------------------------------------------------------------------------
local cvSteps = CreateConVar("cets_ice_footsteps", "1", FCVAR_ARCHIVE)
local cvImpacts = CreateConVar("cets_ice_impacts", "1", FCVAR_ARCHIVE)

local NPC_STEP_INTERVAL = 0.38
local CROWBAR_RANGE = 85
---------------------------------------------------------------------------------------------------------------------------------------------
local function IsIce(tr)
	return tr && tr.Hit and
		string.lower(util.GetSurfacePropName(tr.SurfaceProps) or "") == "ice"
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function NPCGroundTrace(ent)
	local mins, maxs = ent:WorldSpaceAABB()

	local foot = Vector((mins.x + maxs.x) * 0.5, (mins.y + maxs.y) * 0.5, mins.z)

	local tr = util.TraceLine({
		start = foot + Vector(0, 0, 8),
		endpos = foot - Vector(0, 0, 24),
		filter = ent,
		mask = MASK_SOLID
	})

	if not tr.Hit then
		local pos = ent:GetPos()

		tr = util.TraceLine({
			start = pos + Vector(0, 0, 12),
			endpos = pos - Vector(0, 0, 64),
			filter = ent,
			mask = MASK_SOLID
		})
	end

	return tr
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function PlayStep(ent)
	ent:EmitSound(STEP_SOUNDS[math.random(#STEP_SOUNDS)], 70, math.random(95, 105), 1, CHAN_BODY)
end
---------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("PlayerFootstep", "CETS_IcePlayerSteps", function(ply, pos)
	if not cvSteps:GetBool() then return end

	local tr = util.TraceLine({
		start = pos + Vector(0, 0, 8),
		endpos = pos - Vector(0, 0, 16),
		filter = ply,
		mask = MASK_PLAYERSOLID
	})

	if IsIce(tr) then
		PlayStep(ply)
		return true
	end
end)
---------------------------------------------------------------------------------------------------------------------------------------------
local function IsNPCFootstep(ent, data)
	local name = string.lower(tostring(data.OriginalSoundName or "") .. " " .. tostring(data.SoundName or ""))

	if name:find("ice_cets", 1, true) then return false end

	if name:find("footstep", 1, true) or name:find("/footsteps/", 1, true) or name:find("stepleft", 1, true) or name:find("stepright", 1, true) or name:find(".step", 1, true) then
		return true
	end

	if ent.IsVJBaseSNPC and
		name:find("npc/metropolice/gear", 1, true) then
		return true
	end

	local sounds = ent.SoundTbl_FootStep

	if isstring(sounds) then
		return name:find(string.lower(sounds), 1, true) ~= nil
	elseif istable(sounds) then
		for _, snd in pairs(sounds) do
			if isstring(snd) && name:find(string.lower(snd), 1, true) then
				return true
			end
		end
	end

	return false
end
---------------------------------------------------------------------------------------------------------------------------------------------
local npcNextStep = setmetatable({}, {__mode = "k"})
---------------------------------------------------------------------------------------------------------------------------------------------
local function GlassBurst(tr, count)
	for i = 1, count do
		local effect = EffectData()

		effect:SetOrigin(tr.HitPos + tr.HitNormal * 3 + VectorRand() * (count > 1 && 8 or 1))

		effect:SetNormal(tr.HitNormal)

		util.Effect("GlassImpact", effect, true)
		util.Effect("GlassImpact", effect, true)
		util.Effect("GlassImpact", effect, true)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
local lastImpact = setmetatable({}, {__mode = "k"})
---------------------------------------------------------------------------------------------------------------------------------------------
local function PlayImpact(tr, shards)
	if not tr or not tr.Hit then return end

	local ent = IsValid(tr.Entity) && tr.Entity or game.GetWorld()
	local previous = lastImpact[ent]

	if previous && CurTime() - previous.time < 0.08
		and previous.pos:DistToSqr(tr.HitPos) < 32 * 32 then
		return
	end

	lastImpact[ent] = { time = CurTime(), pos = tr.HitPos}

	sound.Play(IMPACT_SOUNDS[math.random(#IMPACT_SOUNDS)], tr.HitPos, 80, math.random(90, 110))

	GlassBurst(tr, shards or 1)
end
---------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("EntityFireBullets", "CETS_IceBullets", function(ent, bullet)
	local oldCallback = bullet.Callback

	bullet.Callback = function(attacker, tr, dmginfo)
		if cvImpacts:GetBool() && IsIce(tr) then
			PlayImpact(tr, 1)
		end

		if oldCallback then
			return oldCallback(attacker, tr, dmginfo)
		end
	end
end)
---------------------------------------------------------------------------------------------------------------------------------------------
local lastCrowbar = setmetatable({}, {__mode = "k"})
---------------------------------------------------------------------------------------------------------------------------------------------
local function CrowbarImpact(ply)
	if not cvImpacts:GetBool() then return end
	if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then return end

	local wep = ply:GetActiveWeapon()
	if not IsValid(wep) then return end

	if not string.find(string.lower(wep:GetClass()), "crowbar", 1, true) then
		return
	end

	if CurTime() - (lastCrowbar[ply] or 0) < 0.12 then return end

	local startPos = ply:GetShootPos()

	local tr = util.TraceHull({
		start = startPos,
		endpos = startPos + ply:GetAimVector() * CROWBAR_RANGE,
		mins = Vector(-6, -6, -6),
		maxs = Vector(6, 6, 6),
		filter = {ply, wep},
		mask = MASK_SHOT_HULL
	})

	if IsIce(tr) then
		lastCrowbar[ply] = CurTime()
		PlayImpact(tr, 1)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
net.Receive("CETS_IceCrowbar", function(_, ply)
	CrowbarImpact(ply)
end)
---------------------------------------------------------------------------------------------------------------------------------------------
local recentBlasts = {}
---------------------------------------------------------------------------------------------------------------------------------------------
local function ExplosionBurst(origin, filter)
	if not isvector(origin) or origin == vector_origin then return end

	local now = CurTime()

	for i = #recentBlasts, 1, -1 do
		local blast = recentBlasts[i]

		if now - blast.time > 0.35 then
			table.remove(recentBlasts, i)
		elseif blast.pos:DistToSqr(origin) < 96 * 96 then
			return
		end
	end

	local hits = {}

	for i = 1, 48 do
		local z = 1 - 2 * ((i - 0.5) / 48)
		local angle = i * 2.399963
		local radius = math.sqrt(1 - z * z)

		local dir = Vector(math.cos(angle) * radius, math.sin(angle) * radius, z)
		local startPos = origin + Vector(0, 0, 18)

		local tr = util.TraceLine({
			start = startPos,
			endpos = startPos + dir * 300,
			filter = filter,
			mask = MASK_SOLID
		})

		if IsIce(tr) then
			local duplicate = false

			for _, old in ipairs(hits) do
				if old.HitPos:DistToSqr(tr.HitPos) < 32 * 32 then
					duplicate = true
					break
				end
			end

			if not duplicate then
				hits[#hits + 1] = tr
				if #hits >= 8 then break end
			end
		end
	end

	if #hits == 0 then
		local tr = util.TraceLine({
			start = origin + Vector(0, 0, 32),
			endpos = origin - Vector(0, 0, 160),
			filter = filter,
			mask = MASK_SOLID
		})

		if IsIce(tr) then
			hits[1] = tr
		end
	end

	if #hits == 0 then return end

	recentBlasts[#recentBlasts + 1] = {pos = origin, time = now}

	for i, tr in ipairs(hits) do
		GlassBurst(tr, 5)

		if i == 1 or i == 4 or i == 7 then
			sound.Play(IMPACT_SOUNDS[math.random(#IMPACT_SOUNDS)], tr.HitPos, 85, math.random(90, 110))
		end
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function IsExplosionSound(data)
	local name = string.lower(tostring(data.OriginalSoundName or "") .. " " .. tostring(data.SoundName or ""))

	return name:find("explos", 1, true) or name:find("explode", 1, true) or name:find("detonat", 1, true)
end
---------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("EntityEmitSound", "CETS_IceSoundDetection", function(data)
	local ent = data.Entity

	if cvSteps:GetBool() && IsValid(ent)
		and (ent:IsNPC() or ent:IsNextBot())
		and IsNPCFootstep(ent, data) then

		if IsIce(NPCGroundTrace(ent)) then
			if CurTime() >= (npcNextStep[ent] or 0) then
				npcNextStep[ent] = CurTime() + NPC_STEP_INTERVAL
				PlayStep(ent)
			end

			return false
		end
	end

	if not cvImpacts:GetBool() then return end

	if IsCrowbarSound(data) && IsValid(ent) then
		local owner = ent:IsPlayer() && ent or (ent.GetOwner && ent:GetOwner())

		if IsValid(owner) && owner:IsPlayer() then
			CrowbarImpact(owner)
		end
	end

	if IsExplosionSound(data) then
		local pos = data.Pos

		if not isvector(pos) or pos == vector_origin then
			if IsValid(ent) then
				pos = ent:WorldSpaceCenter()
			end
		end

		if isvector(pos) then
			ExplosionBurst(pos, ent)
		end
	end
end)
---------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("PostEntityTakeDamage", "CETS_IceDamage", function(ent, dmg, wasDamageTaken)
	if not cvImpacts:GetBool() or not wasDamageTaken then return end
	if not IsValid(ent) or ent:IsWorld() then return end

	local pos = dmg:GetDamagePosition()

	if pos == vector_origin then
		pos = ent:WorldSpaceCenter()
	end

	if dmg:IsExplosionDamage() then
		local origin = dmg:GetReportedPosition()

		if origin == vector_origin then
			origin = dmg:GetDamagePosition()
		end

		if origin == vector_origin then
			local inflictor = dmg:GetInflictor()

			if IsValid(inflictor) then
				origin = inflictor:WorldSpaceCenter()
			else
				origin = pos
			end
		end

		ExplosionBurst(origin, dmg:GetInflictor())
		return
	end

	local attacker = dmg:GetAttacker()
	local inflictor = dmg:GetInflictor()

	local startPos

	if IsValid(attacker) && attacker:IsPlayer() then
		startPos = attacker:GetShootPos()
	elseif IsValid(inflictor) then
		startPos = inflictor:WorldSpaceCenter()
	elseif IsValid(attacker) then
		startPos = attacker:WorldSpaceCenter()
	end

	if not startPos then return end

	local filter = {}
	if IsValid(attacker) then filter[#filter + 1] = attacker end
	if IsValid(inflictor) then filter[#filter + 1] = inflictor end

	local tr = util.TraceLine({
		start = startPos,
		endpos = pos,
		filter = filter,
		mask = MASK_SHOT
	})

	if IsIce(tr) && tr.Entity == ent then
		PlayImpact(tr, 1)
	end
end)