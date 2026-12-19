local math = math
local IsValid = IsValid
local Vector = Vector
local Color = Color
local FrameTime = FrameTime
local CurTime = CurTime
local clamp = math.Clamp
local abs = math.abs
local sin = math.sin
local cos = math.cos
local ceil = math.ceil
local pi = math.pi
---------------------------------------------------------------------------------------------------------------------------------------------
local matBeam = Material("effects/gluon_beamcets1.vmt")
local matFlare = Material("effects/gluonmuzzle_cets")
---------------------------------------------------------------------------------------------------------------------------------------------
local BEAM_MAX_DISTANCE = 2048
local BEAM_STEP_SIZE = 24
local BEAM_MAX_SEGMENTS = 512
local TRACE_DISTANCE = 4096
---------------------------------------------------------------------------------------------------------------------------------------------
local WEIGHT_SPRING = 256
local WEIGHT_DAMPING = 24
local WEIGHT_MAX_DT = 0.05

local WEIGHT_SIZE = 6
local WEIGHT_GLOW_SIZE = 12
---------------------------------------------------------------------------------------------------------------------------------------------
local BEND_STRENGTH = 0.48
local BEND_MAX_DISTANCE = 48
local BEND_RESPONSE = 16
---------------------------------------------------------------------------------------------------------------------------------------------
function EFFECT:Init(data)
	self.Position = data:GetStart()
	self.WeaponEnt = data:GetEntity()
	self.Attachment = data:GetAttachment()

	self.EndPos = data:GetOrigin()
	self.TargetEndPos = self.EndPos

	self.WeightedVelocity = Vector(0, 0, 0)

	self.BendOffset = Vector(0, 0, 0)

	self.StartPos = self.Position

	self.Alpha = 255
	self.FlashA = 255

	self.IsPlayerOwner = false

	if IsValid(self.WeaponEnt) then
		local owner = self.WeaponEnt:GetOwner()

		if IsValid(owner) and owner:IsPlayer() then
			self.IsPlayerOwner = true
			self.StartPos = owner:GetShootPos()
		else
			self.StartPos = self:GetBeamStart()
		end
	end

	self.TraceFilter = {}

	self.PlayerTrace = {
		start = self.StartPos,
		endpos = self.StartPos,
		filter = self.TraceFilter,
		mask = MASK_SHOT
	}

	self:SetRenderBoundsWS(self.StartPos, self.EndPos)
end

---------------------------------------------------------------------------------------------------------------------------------------------
function EFFECT:GetBeamStart()
	local weapon = self.WeaponEnt

	if not IsValid(weapon) then
		return self.Position
	end

	return self:GetTracerShootPos(self.Position, weapon, self.Attachment)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function EFFECT:UpdateWeightedEndpoint(dt)
	local target = self.TargetEndPos
	local position = self.EndPos
	local velocity = self.WeightedVelocity

	if not target or not position or not velocity then
		return
	end

	dt = clamp(dt, 0, WEIGHT_MAX_DT)

	if dt <= 0 then
		return
	end

	local displacement = target - position

	local acceleration = displacement * WEIGHT_SPRING - velocity * WEIGHT_DAMPING

	velocity = velocity + acceleration * dt
	position = position + velocity * dt

	self.WeightedVelocity = velocity
	self.EndPos = position
end
---------------------------------------------------------------------------------------------------------------------------------------------
function EFFECT:UpdateBeamBending(dt)
	local startPos = self.StartPos
	local endPos = self.EndPos
	local targetPos = self.TargetEndPos

	if not startPos or not endPos or not targetPos then
		return
	end

	local axis = endPos - startPos
	local lengthSqr = axis:LengthSqr()

	if lengthSqr < 1 then
		return
	end

	axis:Normalize()

	local lag = targetPos - endPos
	local lateralLag = lag - axis * lag:Dot(axis)
	local desiredBend = lateralLag * -BEND_STRENGTH
	local bendLengthSqr = desiredBend:LengthSqr()
	local maxLengthSqr = BEND_MAX_DISTANCE * BEND_MAX_DISTANCE

	if bendLengthSqr > maxLengthSqr then
		desiredBend = desiredBend:GetNormalized() * BEND_MAX_DISTANCE
	end

	local blend = clamp(dt * BEND_RESPONSE, 0, 1)

	self.BendOffset = self.BendOffset + (desiredBend - self.BendOffset) * blend
end
---------------------------------------------------------------------------------------------------------------------------------------------
function EFFECT:Think()
	local weapon = self.WeaponEnt

	if not IsValid(weapon) then
		return false
	end

	if not weapon:GetNW2Bool("CETS_GluonBeamActive", false) then
		return false
	end

	local owner = weapon:GetOwner()

	self.Alpha = 255
	self.FlashA = 255

	if IsValid(owner) and owner:IsPlayer() then
		self.StartPos = self:GetBeamStart()

		local shootPos = owner:GetShootPos()
		local aimVector = owner:GetAimVector()

		local trace = self.PlayerTrace

		local filter = self.TraceFilter
		filter[1] = owner
		filter[2] = weapon

		trace.start = shootPos
		trace.endpos = shootPos + aimVector * TRACE_DISTANCE

		local result = util.TraceLine(trace)

		self.TargetEndPos = result.HitPos
	else
		self.StartPos = self:GetBeamStart()
		self.TargetEndPos = weapon:GetNW2Vector("CETS_GluonBeamEnd", self.TargetEndPos)
	end

	local dt = FrameTime()

	self:UpdateWeightedEndpoint(dt)
	self:UpdateBeamBending(dt)

	self:SetRenderBoundsWS(self.StartPos, self.EndPos)

	return true
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function DrawFMBeam(startPos, endPos, width, noise, scrollRate, time, alpha, seed, circular, bendOffset)
	local delta = endPos - startPos
	local distanceSqr = delta:LengthSqr()

	if distanceSqr <= 0.0001 then
		return
	end

	local distance = math.sqrt(distanceSqr)
	local direction = delta / distance
	local reference = Vector(0, 0, 1)

	if abs(direction:Dot(reference)) > 0.98 then
		reference = Vector(0, 1, 0)
	end

	local right = direction:Cross(reference):GetNormalized()
	local up = right:Cross(direction):GetNormalized()

	local segments = clamp(ceil(distance / BEAM_STEP_SIZE), 2, BEAM_MAX_SEGMENTS)
	local color = Color(64, 128, 255, alpha)
	local texScroll = time * scrollRate
	local radius = width
	local rotations = distance / 128
	local angularSpeed = time * 5 + seed

	local phaseSpeed1 = time * 8 + seed
	local phaseSpeed2 = -time * 5.3 + seed * 1.7
	local phaseSpeed3 = time * 3.7 + seed * 2.3

	local phaseSpeed4 = -time * 6.4 + seed
	local phaseSpeed5 = time * 4.2 + seed * 1.4
	local phaseSpeed6 = -time * 7.1 + seed * 2.1

	render.SetMaterial(matBeam)
	render.StartBeam(segments + 1)

	for i = 0, segments do
		local fraction = i / segments
		local along = distance * fraction

		local position

		if i == 0 then
			position = startPos

		elseif i == segments then
			position = endPos

		else
			position = startPos + direction * along

			local bendShape = sin(fraction * pi)

			if bendOffset then
				position = position + bendOffset * bendShape
			end

			if circular then
				local angle = fraction * rotations * pi * -1 + angularSpeed

				local endpointFade = math.min(fraction * 8, (1 - fraction) * 8, 1)

				endpointFade = endpointFade * endpointFade * (4 - 2 * endpointFade)

				local offsetX = cos(angle) * radius * endpointFade
				local offsetY = sin(angle) * radius * endpointFade

				position = position + right * offsetX + up * offsetY

			else
				local phase = along * 0.035
				local offsetX = sin(phase + phaseSpeed1) * 0.55 + sin(phase * 2.17 + phaseSpeed2) * 0.30 + sin(phase * 4.31 + phaseSpeed3) * 0.15
				local offsetY = cos(phase * 0.83 + phaseSpeed4) * 0.55 + cos(phase * 2.61 + phaseSpeed5) * 0.30 + sin(phase * 3.73 + phaseSpeed6) * 0.15
				local amplitude = width * noise

				position = position + right * (offsetX * amplitude) + up * (offsetY * amplitude)
			end
		end

		render.AddBeam(position, width, texScroll + along / 64, color)
	end

	render.EndBeam()
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function DrawEndpointWeight(position, alpha)
	render.SetMaterial(matFlare)

	render.DrawSprite(position, WEIGHT_GLOW_SIZE, WEIGHT_GLOW_SIZE,Color(64, 32, 255, alpha * 0.65))

	render.DrawSprite(position, WEIGHT_SIZE, WEIGHT_SIZE, Color(145, 115, 255, alpha))
end

---------------------------------------------------------------------------------------------------------------------------------------------
function EFFECT:Render()
	local startPos = self:GetBeamStart()
	local endPos = self.EndPos

	if not startPos or not endPos then
		return
	end

	local delta = endPos - startPos
	local distanceSqr = delta:LengthSqr()

	if distanceSqr <= 1 then
		return
	end

	if distanceSqr > BEAM_MAX_DISTANCE * BEAM_MAX_DISTANCE then
		local distance = math.sqrt(distanceSqr)
		endPos = startPos + delta * (BEAM_MAX_DISTANCE / distance)
	end

	local time = CurTime()
	local alpha = self.Alpha
	local bend = self.BendOffset

	DrawFMBeam(startPos, endPos, 8, 0.2, 10, time, alpha * (200 / 255), 0, false, bend)
	DrawFMBeam(startPos, endPos, 4, 0, 25, time * 0.5, alpha * (200 / 255), 18, true, bend)

	DrawEndpointWeight(endPos, alpha)

	render.SetMaterial(matFlare)
	render.DrawSprite(endPos, 16, 16, Color(64, 128, 255, alpha))
end