local MATERIAL = Material("effects/gauss_beamcets1")
local BEAM_LIFETIME = 0.1

local MAIN_WIDTH = 2.4
local MAIN_END_WIDTH = 0.05

local ELECTRIC_WIDTH = 3.0
local ELECTRIC_END_WIDTH = 0.1
local ELECTRIC_NOISE = 1.6

local NOISE_DIVISIONS = 128
local NOISE_FIXED_SHIFT = 65536

local EXTRA_ELECTRIC_BEAMS = 0
---------------------------------------------------------------------------------------------------------------------------------------------
local math = math
local random = math.random
local rand = math.Rand
local floor = math.floor
local max = math.max
local min = math.min

local CurTime = CurTime
local FrameTime = FrameTime
local IsValid = IsValid
---------------------------------------------------------------------------------------------------------------------------------------------
local function GenerateNoise(noise, base, divisions, scale)
	local half = floor(divisions * 0.5)

	if divisions < 2 then return end

	noise[base + half + 1] = (noise[base + 1] + noise[base + divisions + 1]) * 0.5 + scale * rand(-1, 1)

	if half > 1 then
		GenerateNoise(noise, base + half, half, scale * 0.5)
		GenerateNoise(noise, base, half, scale * 0.5)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function CreateNoise()
	local noise = {}

	noise[1] = 0
	noise[NOISE_DIVISIONS + 1] = 0

	GenerateNoise(noise, 0, NOISE_DIVISIONS, 1.0)

	return noise
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function GetBeamSegmentCount(length, amplitude, startWidth, endWidth)
	local segments

	if amplitude >= 0.50 then
		segments = floor(length * 0.25 + 3)
	else
		segments = floor(length * 0.075 + 3)
	end

	segments = max(segments, 2)

	local maxWidth = max(startWidth, endWidth) * 0.5
	local division = 1 / (segments - 1)

	if length * division < maxWidth * 1.414 then
		segments = floor(length / (maxWidth * 1.414)) + 1
		segments = max(segments, 2)
	end

	segments = min(segments, NOISE_DIVISIONS)

	return segments
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function GetViewForward()
	local ply = LocalPlayer()

	if IsValid(ply) then
		return ply:EyeAngles():Forward()
	end

	return EyeAngles():Forward()
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function DrawSourceBeam(source, delta, length, startWidth, endWidth, amplitude, color, noise)
	if length <= 0.01 then return end

	local segments = GetBeamSegmentCount(length, amplitude, startWidth, endWidth)
	local division = 1 / (segments - 1)

	local scaledLength = length * 0.01
	local textureStep = scaledLength * division

	local noiseStep = floor((NOISE_DIVISIONS - 1) * division * NOISE_FIXED_SHIFT)
	local noiseIndex = 0

	local direction = delta / length
	local perpendicular = GetViewForward():Cross(direction)

	if perpendicular:LengthSqr() > 0 then
		perpendicular:Normalize()
	end

	local noiseScale = amplitude * scaledLength

	local currentWidth
	local fraction
	local textureCoordinate = 0
	local point

	render.StartBeam(segments)

	for i = 0, segments - 1 do
		fraction = i * division

		point = source + delta * fraction

		if amplitude ~= 0 then
			local noiseSample = floor(noiseIndex / NOISE_FIXED_SHIFT) + 1

			local factor = noise[noiseSample] * noiseScale

			point = point + perpendicular * factor
		end

		currentWidth = (startWidth + (endWidth - startWidth) * fraction) * 4

		render.AddBeam(point, currentWidth, textureCoordinate, color)

		textureCoordinate = textureCoordinate + textureStep
		noiseIndex = noiseIndex + noiseStep
	end

	render.EndBeam()
end
---------------------------------------------------------------------------------------------------------------------------------------------
function EFFECT:Init(data)
	self.Position = data:GetStart()
	self.WeaponEnt = data:GetEntity()
	self.Attachment = data:GetAttachment()

	self.ImpactPos = data:GetOrigin()
	self.FallbackMuzzlePos = self.Position

	self.SpawnTime = CurTime()
	self.DieTime = self.SpawnTime + BEAM_LIFETIME

	self.MainColor = Color(255, 185 + random(-16, 16), 40, 255)

	local brightness = random(64, 255)
	local electricBlue = 150 + random(0, 64)

	local brightnessScale = brightness / 255

	self.ElectricColor = Color(floor(255 * brightnessScale + 0.5), floor(255 * brightnessScale + 0.5), floor(electricBlue * brightnessScale + 0.5), 255)

	self:SetRenderBoundsWS(self.ImpactPos, self.FallbackMuzzlePos, 64)
end
---------------------------------------------------------------------------------------------------------------------------------------------
function EFFECT:GetMuzzlePosition()
	if IsValid(self.WeaponEnt) then
		local tracerPosition = self:GetTracerShootPos(self.Position, self.WeaponEnt, self.Attachment)

		if tracerPosition then
			return tracerPosition
		end

		if self.Attachment and self.Attachment > 0 then
			local attachment = self.WeaponEnt:GetAttachment(self.Attachment)

			if attachment and attachment.Pos then
				return attachment.Pos
			end
		end
	end

	return self.FallbackMuzzlePos
end
---------------------------------------------------------------------------------------------------------------------------------------------
function EFFECT:Think()
	return CurTime() < self.DieTime
end
---------------------------------------------------------------------------------------------------------------------------------------------
function EFFECT:Render()
	if CurTime() >= self.DieTime then return end
	if not MATERIAL or MATERIAL:IsError() then return end

	if not self.ImpactPos then return end

	local source = self.ImpactPos
	local muzzle = self:GetMuzzlePosition()

	if not muzzle then return end

	local delta = muzzle - source
	local length = delta:Length()

	if length <= 0.01 then return end

	self:SetRenderBoundsWS(source, muzzle, 64)

	render.SetMaterial(MATERIAL)

	DrawSourceBeam(source, delta, length, MAIN_WIDTH, MAIN_END_WIDTH, 0, self.MainColor)

	for i = 1, EXTRA_ELECTRIC_BEAMS do
		local noise = CreateNoise()

		local widthScale = 0.45
		local noiseScale = 0.8 + i * 0.2

		DrawSourceBeam(source, delta, length, ELECTRIC_WIDTH * widthScale, ELECTRIC_END_WIDTH, ELECTRIC_NOISE * noiseScale, self.ElectricColor, noise)
	end

	local noise = CreateNoise()

	DrawSourceBeam(source, delta, length, ELECTRIC_WIDTH, ELECTRIC_END_WIDTH, ELECTRIC_NOISE, self.ElectricColor, noise)
end