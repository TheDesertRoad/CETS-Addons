if not SERVER then return end

CETS = CETS or {}
CETS.VanillaStyleRecoil = CETS.VanillaStyleRecoil or {}

local VanillaStyleRecoil = CETS.VanillaStyleRecoil
---------------------------------------------------------------------------------------------------------------------------------------------
local DEFAULTS = {
	MaxVerticalKick = 8, 
	SlideLimit = 5,

	KickMinX = 0.2,    
	KickMinY = 0.2,    
	KickMinZ = 0.1,    

	PunchScale = 0.5,   
	Dampen = 1,      

	ResetTolerance = 10, 

	PitchLimit = 24,  
	YawLimit = 3,  
	RollLimit = 1,   

	GapMultiplier = 1.75,
	MinResetGap = 0.15,

	RandomYaw = true,
	RandomRoll = true
}
---------------------------------------------------------------------------------------------------------------------------------------------
local function GetNumber(settings, name, fallback)
	local value = tonumber(settings[name])

	if value == nil then
		return fallback
	end

	return value
end
---------------------------------------------------------------------------------------------------------------------------------------------
function VanillaStyleRecoil.Apply(weapon, owner, settings)
	if not IsValid(weapon) then return false end

	owner = IsValid(owner) and owner or weapon:GetOwner()

	if not IsValid(owner) or not owner:IsPlayer() then
		return false
	end

	settings = settings or weapon.VanillaStyleRecoil or {}

	if not istable(settings) then
		settings = {}
	end

	local primary = weapon.Primary or {}
	local curTime = CurTime()

	local fireDelay = GetNumber(settings, "FireDelay", tonumber(primary.Delay) or 0.1)
	fireDelay = math.max(fireDelay, 0.01)

	local resetGap = GetNumber(settings, "ResetGap", nil)

	if resetGap == nil then
		local gapMultiplier = GetNumber(settings, "GapMultiplier", DEFAULTS.GapMultiplier)
		local minResetGap = GetNumber(settings, "MinResetGap", DEFAULTS.MinResetGap)

		resetGap = math.max(fireDelay * gapMultiplier, minResetGap)
	end

	local state = weapon._CETS_VanillaStyleRecoilState

	if not state or state.Owner ~= owner or curTime < state.LastShot or (curTime - state.LastShot) > resetGap then

		state = {Owner = owner, StartTime = curTime, LastShot = curTime}

		weapon._CETS_VanillaStyleRecoilState = state
	else
		state.LastShot = curTime
	end

	local maxKick = GetNumber(settings, "MaxVerticalKick", DEFAULTS.MaxVerticalKick)
	local slideLimit = math.max(GetNumber(settings, "SlideLimit", DEFAULTS.SlideLimit), 0.001)
	local fireDuration = math.min(math.max(curTime - state.StartTime, 0), slideLimit)
	local kickPerc = fireDuration / slideLimit

	owner:ViewPunchReset(GetNumber(settings, "ResetTolerance", DEFAULTS.ResetTolerance))

	local maxHorizontalKick = GetNumber(settings, "MaxHorizontalKick", maxKick)
	local horizontalDivisor = math.max( GetNumber(settings, "HorizontalKickDivisor", 3), 0.001)
	local kickPitch = -(GetNumber(settings, "KickMinX", DEFAULTS.KickMinX) + maxKick * kickPerc)
	local kickYaw = -(GetNumber(settings, "KickMinY", DEFAULTS.KickMinY) + maxHorizontalKick * kickPerc) / horizontalDivisor
	local kickRoll = GetNumber(settings, "KickMinZ", DEFAULTS.KickMinZ) + maxKick * kickPerc / 8

	if settings.RandomYaw ~= false then
		if math.random(-1, 1) >= 0 then
			kickYaw = -kickYaw
		end
	end

	if settings.RandomRoll ~= false then
		if math.random(-1, 1) >= 0 then
			kickRoll = -kickRoll
		end
	end

	local currentPunch = owner:GetViewPunchAngles()
	local pitchLimit = GetNumber(settings, "PitchLimit", DEFAULTS.PitchLimit)
	local yawLimit = GetNumber(settings, "YawLimit", DEFAULTS.YawLimit)
	local rollLimit = GetNumber(settings, "RollLimit", DEFAULTS.RollLimit)

	kickPitch = math.Clamp(kickPitch + currentPunch.p, -pitchLimit, pitchLimit) - currentPunch.p
	kickYaw = math.Clamp(kickYaw + currentPunch.y, -yawLimit, yawLimit) - currentPunch.y
	kickRoll = math.Clamp(kickRoll + currentPunch.r, -rollLimit, rollLimit) - currentPunch.r

	local recoilScale = GetNumber(settings, "Scale", tonumber(primary.Recoil) or 1)
	local punchScale = GetNumber(settings, "PunchScale", DEFAULTS.PunchScale)
	local dampen = GetNumber(settings, "Dampen", DEFAULTS.Dampen)
	local finalScale = recoilScale * punchScale * dampen

	owner:ViewPunch(Angle(kickPitch * finalScale, kickYaw * finalScale, kickRoll * finalScale))

	return true
end
---------------------------------------------------------------------------------------------------------------------------------------------
function VanillaStyleRecoil.Reset(weapon)
	if not IsValid(weapon) then return end

	weapon._CETS_VanillaStyleRecoilState = nil
end