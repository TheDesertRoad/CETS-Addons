CETS_DISSOLVE_NORMAL = 0
CETS_DISSOLVE_ELECTRICAL = 1
CETS_DISSOLVE_ELECTRICAL_LIGHT = 2
CETS_DISSOLVE_CORE = 3
---------------------------------------------------------------------------------------------------------------------------------------------
if SERVER then
---------------------------------------------------------------------------------------------------------------------------------------------
AddCSLuaFile()
util.AddNetworkString("CETS_DissolveEffect")
---------------------------------------------------------------------------------------------------------------------------------------------
local function CopyAppearance(source, target)
	target:SetSkin(source:GetSkin())
	target:SetColor(source:GetColor())
	target:SetMaterial(source:GetMaterial())

	for i = 0, source:GetNumBodyGroups() - 1 do
		target:SetBodygroup(i, source:GetBodygroup(i))
	end

	local materials = source:GetMaterials()

	for i = 0, #materials - 1 do
		local subMaterial = source:GetSubMaterial(i)

		if subMaterial && subMaterial != "" then
			target:SetSubMaterial(i, subMaterial)
		end
	end

	target:SetCollisionGroup(source:GetCollisionGroup())
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function CreateFloatingDissolveEntity(ent, settings)
	if !IsValid(ent) || ent:IsPlayer() then return ent end

	local model = ent:GetModel()
	if !model || model == "" then return ent end

	local inheritedVelocity = ent:GetVelocity()
	local target = ent
	local existingPhysics = ent:GetMoveType() == MOVETYPE_VPHYSICS && IsValid(ent:GetPhysicsObject())

	if !existingPhysics then
		local class

		if util.IsValidRagdoll(model) then
			class = "prop_ragdoll"
		elseif util.IsValidProp(model) then
			class = "prop_physics"
		else
			return ent
		end

		local replacement = ents.Create(class)
			if !IsValid(replacement) then return ent end

			replacement:SetModel(model)
			replacement:SetPos(ent:GetPos())
			replacement:SetAngles(ent:GetAngles())
			replacement:Spawn()
			replacement:Activate()

			if !IsValid(replacement:GetPhysicsObject()) then
				replacement:Remove()
				return ent
			end

			CopyAppearance(ent, replacement)

			if class == "prop_ragdoll" then
				for i = 0, replacement:GetPhysicsObjectCount() - 1 do
					local phys = replacement:GetPhysicsObjectNum(i)
					if !IsValid(phys) then continue end

					local bone = replacement:TranslatePhysBoneToBone(i)

					if bone && bone >= 0 then
						local bonePos, boneAng = ent:GetBonePosition(bone)

						if bonePos && boneAng then
							phys:SetPos(bonePos)
							phys:SetAngles(boneAng)
						end
					end
				end
			end

			target = replacement
			ent:Remove()
		end

		local liftVelocity = settings.floatVelocity

		if isnumber(liftVelocity) then
			liftVelocity = Vector(0, 0, liftVelocity)
		elseif !isvector(liftVelocity) then
			liftVelocity = Vector(0, 0, 18)
		end

		local maxSpeed = settings.maxFloatSpeed or 50

		for i = 0, target:GetPhysicsObjectCount() - 1 do
			local phys = target:GetPhysicsObjectNum(i)

			if !IsValid(phys) then continue end

			phys:EnableMotion(true)

			if settings.zeroGravity != false then
				phys:EnableGravity(false)
			end

			phys:Wake()

			local velocity

			if target == ent then
				velocity = phys:GetVelocity()
			else
				velocity = inheritedVelocity
			end

			velocity = velocity + liftVelocity

			if velocity:Length() > maxSpeed then
				velocity = velocity:GetNormalized() * maxSpeed
			end

			phys:SetVelocity(velocity)
		end

	return target
end
---------------------------------------------------------------------------------------------------------------------------------------------
function CETS_DissolveEntity(ent, dissolveType, settings)
	if !IsValid(ent) then return false end
	if ent.CETS_Dissolving then return false end

	settings = settings or {}

	dissolveType = tonumber(dissolveType) or tonumber(CETS_DISSOLVE_NORMAL) or 0
	dissolveType = math.Clamp(dissolveType, 0, 3)

	local fadeInStart = settings.fadeInStart or 0
	local fadeInLength = settings.fadeInLength or 0.25

	local fadeOutStart = settings.fadeOutStart or 1.2
	local fadeOutLength = settings.fadeOutLength or 0.55

	local modelFadeOutStart = settings.modelFadeOutStart or 1.4
	local modelFadeOutLength = settings.modelFadeOutLength or 0.65

	local origin = settings.origin or ent:WorldSpaceCenter()
	local magnitude = settings.magnitude or 650
	local removeAfter = settings.remove != false

	local duration = math.max(fadeInStart + fadeInLength, fadeOutStart + fadeOutLength, modelFadeOutStart + modelFadeOutLength)
	local target = ent

	if settings.convertToPhysics != false then
		target = CreateFloatingDissolveEntity(ent, settings)
	end

	if !IsValid(target) then return false end
	if target.CETS_Dissolving then return false end

	target.CETS_Dissolving = true

	local networkDelay = 0.01

	timer.Simple(networkDelay, function()
		net.Start("CETS_DissolveEffect")
		net.WriteEntity(target)
		net.WriteFloat(CurTime())
	
		net.WriteFloat(fadeInStart)
		net.WriteFloat(fadeInLength)

		net.WriteFloat(fadeOutStart)
		net.WriteFloat(fadeOutLength)
	
		net.WriteFloat(modelFadeOutStart)
		net.WriteFloat(modelFadeOutLength)

		net.WriteUInt(dissolveType, 2)
		net.WriteVector(origin)
		net.WriteFloat(magnitude)

		net.WriteFloat(duration)
		net.WriteUInt(math.Clamp(settings.sparkAmount or 2, 0, 255), 8)
		net.WriteUInt(math.Clamp(settings.glowAmount or 3, 0, 255), 8)

		net.WriteUInt(math.Clamp(settings.coreSparkAmount or 20, 0, 255), 8)
		net.WriteUInt(math.Clamp(settings.coreGlowAmount or 15, 0, 255), 8)

		net.WriteString(settings.sparkMaterial or "effects/spark")
		net.WriteString(settings.glowMaterial or "effects/combinemuzzle2")
		net.WriteString(settings.teslaGlowMaterial or "effects/tesla_glow_noz")
		net.WriteString(settings.teslaBeamMaterial or "sprites/lgtning.vmt")

		net.WriteString(settings.sound or "")
		net.WriteUInt(math.Clamp(settings.soundLevel or 75, 0, 255), 8)
		net.WriteUInt(math.Clamp(settings.soundPitch or 100, 0, 255), 8)
		net.WriteFloat(math.Clamp(settings.soundVolume or 1, 0, 1))
		net.Broadcast()
	end)

	if settings.sound && settings.sound != "" then
		target:EmitSound(settings.sound, settings.soundLevel or 75, settings.soundPitch or 100, settings.soundVolume or 1)
	end

	timer.Simple(duration + networkDelay, function()
		if !IsValid(target) then return end

		target.CETS_Dissolving = nil

		if removeAfter then
			target:Remove()
		end
	end)

	return true
end
---------------------------------------------------------------------------------------------------------------------------------------------
end
---------------------------------------------------------------------------------------------------------------------------------------------
if CLIENT then
---------------------------------------------------------------------------------------------------------------------------------------------
local ActiveDissolves = {}

local matSpark = Material("effects/spark")
local matGlow = Material("effects/combinemuzzle2")
local matTeslaGlow = Material("effects/tesla_glow_noz")
local matTeslaBeam = Material("particle/bendibeam_nofog")
---------------------------------------------------------------------------------------------------------------------------------------------
local function GetFadeIn(state, elapsed)
	if elapsed > state.fadeOutStart then
		return 1
	end

	if elapsed < state.fadeInStart then
		return 0
	end

	if elapsed < state.fadeInStart + state.fadeInLength then
		return math.Clamp((elapsed - state.fadeInStart) / math.max(state.fadeInLength, 0.001), 0, 1)
	end

	return 1
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function GetFadeOut(state, elapsed)
	if elapsed < state.fadeInStart then
		return 1
	end

	if elapsed > state.fadeOutStart then
		local delta = elapsed - state.fadeOutStart

		if delta > state.fadeOutLength then
			return 0
		end

		return 1 - delta / math.max(state.fadeOutLength, 0.001)
	end

	return 1
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function GetModelFade(state, elapsed)
	if elapsed < state.modelFadeOutStart then
		return 1
	end

	local delta = elapsed - state.modelFadeOutStart

	if delta > state.modelFadeOutLength then
		return 0
	end

	return 1 - delta / math.max(state.modelFadeOutLength, 0.001)
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function GetSurfacePosition(ent)
	if !IsValid(ent) then return vector_origin end

	local phys = ent:GetPhysicsObject()

	if IsValid(phys) then
		local mins, maxs = phys:GetAABB()

		if mins && maxs then
			local center = (mins + maxs) * 0.5
			local size = (maxs - mins) * 0.5

			local axis = Vector(math.Rand(-1, 1), math.Rand(-1, 1), math.Rand(-1, 1))

			axis:Normalize()

			local surface = Vector(center.x + axis.x * size.x, center.y + axis.y * size.y, center.z + axis.z * size.z)

			return surface
		end
	end

	local mins = ent:OBBMins()
	local maxs = ent:OBBMaxs()

	return ent:LocalToWorld(Vector(math.Rand(mins.x, maxs.x), math.Rand(mins.y, maxs.y), math.Rand(mins.z, maxs.z)))
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function AddParticle(emitter, material, pos, velocity, size, lifetime, rollDelta)
	local particle = emitter:Add(material, pos)
	if !particle then return end

	particle:SetLifeTime(0)
	particle:SetDieTime(lifetime)

	particle:SetVelocity(velocity)

	particle:SetStartAlpha(255)
	particle:SetEndAlpha(0)

	particle:SetStartSize(size)
	particle:SetEndSize(0)

	particle:SetColor(255, 255, 255)

	particle:SetRoll(math.Rand(0, 360))
	particle:SetRollDelta(rollDelta or math.Rand(-8, 8))

	particle:SetGravity(Vector(0, 0, 0))
	particle:SetAirResistance(0)
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function SpawnDissolveParticles(ent, state, fadePerc, modelFade)
	local emitter = state.emitter
	if !emitter then return end

	local scale = math.Clamp((CurTime() - state.start) / math.max(state.fadeOutLength, 0.001), 0.75, 1)

	local ply = LocalPlayer()
	local viewForward = IsValid(ply) and ply:EyeAngles():Forward() or Vector(1, 0, 0)

	local skew = viewForward * (8 - ((1 - fadePerc) * 32))
	local coreExplode = state.dissolveType == CETS_DISSOLVE_CORE && modelFade <= 0.2

	local tempParts = coreExplode and state.coreSparkAmount or state.sparkAmount
	local glowParts = coreExplode and state.coreGlowAmount or state.glowAmount* fadePerc

	for i = 1, tempParts do
		if !coreExplode && math.random(0, 2) != 0 then
			continue
		end

		local pos = GetSurfacePosition(ent) + skew
		local velocity = Vector(math.Rand(-4, 4), math.Rand(-4, 4), math.Rand(16, 64))

		if coreExplode then
			local direction = (pos - state.origin):GetNormalized()
			velocity = direction * state.magnitude
		end

		local size

		if velocity.z > 0 then
			size = math.Rand(4, 6) * scale
		else
			size = 2 * scale
		end

		local lifetime = math.Rand(0.4, 0.5)
		local rollDelta = math.Rand(-8, 8)

		if fadePerc <= 0 then
			lifetime = lifetime * 2
			size = 2 * scale
			rollDelta = math.Rand(-4, 4)

			if coreExplode then
				lifetime = lifetime * 2
				rollDelta = math.Rand(-1, 1)
			end
		end

		AddParticle(emitter, state.matSpark, pos, velocity, size, lifetime, rollDelta)
	end

	for i = 1, glowParts do
		local pos = GetSurfacePosition(ent) + skew

		local velocity = Vector(math.Rand(-4, 4), math.Rand(-4, 4), math.Rand(-64, 128))
		local lifetime = 0.1

		if coreExplode then
			local direction = (pos - state.origin):GetNormalized()
			velocity = direction * state.magnitude
			lifetime = 0.5
		end

		AddParticle(emitter, state.matGlow, pos, velocity, math.Rand(8, 12) * scale, lifetime, math.Rand(-2, 2))
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function BuildTeslaBeam(ent, state, origin, direction)
	local trace

	for i = 1, 4 do
		local endPos = origin + direction * 192

		trace = util.TraceLine({
			start = origin,
			endpos = endPos,
			filter = ent,
			mask = MASK_SHOT
		})

		if trace.Hit then break end

		direction = VectorRand():GetNormalized()
	end

	if !trace then return end

	local endPos = trace.HitPos - direction * 8
	local side = direction:Cross(Vector(0, 0, 1))

	if side:LengthSqr() < 0.01 then
		side = direction:Cross(Vector(0, 1, 0))
	end

	side:Normalize()

	local up = direction:Cross(side):GetNormalized()
	local points = {}

	for i = 0, 18 do
		local fraction = i / 18
		local point = LerpVector(fraction, origin, endPos)

		if i > 0 && i < 18 then
			local strength = math.sin(fraction * math.pi) * 24

			point = point + side * math.Rand(-strength, strength) + up * math.Rand(-strength, strength)
		end

		points[#points + 1] = point
	end

	state.arcs[#state.arcs + 1] = {
		points = points,
		start = CurTime(),
		lifetime = math.Rand(0.25, 1),
		width = math.Rand(8, 14)
	}

	if trace.Hit && state.emitter then
		AddParticle(state.emitter, state.matTeslaGlow, trace.HitPos, Vector(0, 0, 0), math.Rand(6, 13), math.Rand(0.5, 1), 0)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function SpawnTeslaEffect(ent, state)
	local yaw = math.Rand(0, 360)
	local entityYaw = ent:GetAngles().y

	for i = 1, 1 do
		local direction

		if i < 3 then
			local angle = Angle(math.Rand(-60, 60), entityYaw + yaw + ((360 / 3) * (i - 1)), 0)
			direction = angle:Forward()
			direction.z = math.Rand(-1, 1)
			direction:Normalize()
		else
			direction = VectorRand():GetNormalized()
		end

		local origin = GetSurfacePosition(ent)

		BuildTeslaBeam(ent, state, origin, direction)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
net.Receive("CETS_DissolveEffect", function()
	local ent = net.ReadEntity()
	local startTime = net.ReadFloat()

	if !IsValid(ent) then return end

	local state = {
		start = startTime,

		fadeInStart = net.ReadFloat(),
		fadeInLength = net.ReadFloat(),

		fadeOutStart = net.ReadFloat(),
		fadeOutLength = net.ReadFloat(),

		modelFadeOutStart = net.ReadFloat(),
		modelFadeOutLength = net.ReadFloat(),

		dissolveType = net.ReadUInt(2),
		origin = net.ReadVector(),
		magnitude = net.ReadFloat(),

		total = net.ReadFloat(),

		sparkAmount = net.ReadUInt(8),
		glowAmount = net.ReadUInt(8),

		coreSparkAmount = net.ReadUInt(8),
		coreGlowAmount = net.ReadUInt(8),

		matSpark = Material(net.ReadString()),
		matGlow = Material(net.ReadString()),
		matTeslaGlow = Material(net.ReadString()),
		matTeslaBeam = Material(net.ReadString()),

		sound = net.ReadString(),
		soundLevel = net.ReadUInt(8),
		soundPitch = net.ReadUInt(8),
		soundVolume = net.ReadFloat(),

		arcs = {},
		nextParticle = CurTime(),
		nextTesla = CurTime()
	}

	state.oldColor = ent:GetColor()
	state.oldRenderMode = ent:GetRenderMode()
	state.emitter = ParticleEmitter(ent:GetPos())

	if state.sound != "" then
		ent:EmitSound(state.sound, state.soundLevel, state.soundPitch, state.soundVolume)
	end

	ActiveDissolves[ent] = state

	ent:SetRenderMode(RENDERMODE_TRANSCOLOR)
end)
---------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("Think", "CETS_EntityDissolveThink", function()
	local now = CurTime()

	for ent, state in pairs(ActiveDissolves) do
		if !IsValid(ent) then
			if state.emitter then
				state.emitter:Finish()
			end

			ActiveDissolves[ent] = nil
			continue
		end

		local elapsed = now - state.start

		local fadeIn = GetFadeIn(state, elapsed)
		local fadeOut = GetFadeOut(state, elapsed)
		local modelFade = GetModelFade(state, elapsed)

		local fadePerc = fadeIn >= 1 and fadeOut or fadeIn

		local color = math.Clamp((1 - fadeIn) * 255, 0, 255)
		local alpha = math.Clamp(modelFade * 255, 0, 255)

		ent:SetRenderMode(RENDERMODE_TRANSCOLOR)
		ent:SetColor(Color(color, color, color, alpha))

		if now >= state.nextParticle then
			state.nextParticle = now + 0.035

			SpawnDissolveParticles(ent, state, fadePerc, modelFade)
		end

		local electrical = state.dissolveType == CETS_DISSOLVE_ELECTRICAL || state.dissolveType == CETS_DISSOLVE_ELECTRICAL_LIGHT

		if electrical && fadePerc < 0.99 && now >= state.nextTesla then
			local progress = math.Clamp(elapsed / math.max(state.fadeOutStart, 0.001), 0, 1)

			progress = progress * progress * (3 - 2 * progress)

			local interval = Lerp(progress, 0.4, engine.TickInterval() * 2)

			state.nextTesla = now + 0.06

			SpawnTeslaEffect(ent, state)
		end

		for i = #state.arcs, 1, -1 do
			local arc = state.arcs[i]

			if now - arc.start >= arc.lifetime then
				table.remove(state.arcs, i)
			end
		end

		if elapsed >= state.total then
			ent:SetColor(state.oldColor)
			ent:SetRenderMode(state.oldRenderMode)

			if state.emitter then
				state.emitter:Finish()
			end

			ActiveDissolves[ent] = nil
		end
	end
end)
---------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("PostDrawTranslucentRenderables", "CETS_EntityDissolveDraw", function(_, skybox)
	if skybox then return end

	for ent, state in pairs(ActiveDissolves) do
		if !IsValid(ent) then continue end
		if !state then continue end
		render.SetMaterial(state.matTeslaBeam)
	end

	local now = CurTime()

	for ent, state in pairs(ActiveDissolves) do
		if !IsValid(ent) then continue end

		for _, arc in ipairs(state.arcs) do
			local life = math.Clamp((now - arc.start) / arc.lifetime, 0, 1)

			local alpha = 255 * (1 - life)
			local points = arc.points
			local segmentCount = #points - 1

			for i = 1, segmentCount do
				local fraction = (i - 1) / segmentCount
				local width = Lerp(fraction, arc.width, 1)
				width = width * math.Rand(0.75, 1.25)

				render.DrawBeam(points[i], points[i + 1], width, 0, 1, Color(255, 255, 255, alpha))
			end
		end
	end
end)
---------------------------------------------------------------------------------------------------------------------------------------------
end