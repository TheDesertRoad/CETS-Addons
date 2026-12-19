if SERVER then
---------------------------------------------------------------------------------------------------------------------------------------------
local function IsCETS(ent)
	return IsValid(ent) && string.find(ent:GetClass(), "_vj_cets", 1, true) != nil
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function SuppressBlood(ent)
	if !ent.CETS_ShockBloodState then
		ent.CETS_ShockBloodState = {
			Bleeds = ent.Bleeds,
			HasBloodDecal = ent.HasBloodDecal,
			HasBloodParticle = ent.HasBloodParticle,
			HasBloodPool = ent.HasBloodPool,
			EngineBloodColor = ent:GetBloodColor()
		}
	end

	ent.Bleeds = false
	ent.HasBloodDecal = false
	ent.HasBloodParticle = false
	ent.HasBloodPool = false

	ent:SetBloodColor(-1)
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function RestoreBlood(ent)
	local state = ent.CETS_ShockBloodState
	if !state then return end

	ent.Bleeds = state.Bleeds
	ent.HasBloodDecal = state.HasBloodDecal
	ent.HasBloodParticle = state.HasBloodParticle
	ent.HasBloodPool = state.HasBloodPool

	ent:SetBloodColor(state.EngineBloodColor)

	ent.CETS_ShockBloodState = nil
end
---------------------------------------------------------------------------------------------------------------------------------------------
local function HandleCETSDamage(ent, dmginfo)
	if !IsCETS(ent) then return end

	if dmginfo:IsDamageType(DMG_SHOCK) or dmginfo:IsDamageType(DMG_DISSOLVE) or dmginfo:IsDamageType(DMG_BLAST) then
		SuppressBlood(ent)
	else
		RestoreBlood(ent)
	end
end
---------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("EntityTakeDamage", "CETS_ShockBloodHandler", function(ent, dmginfo)
	HandleCETSDamage(ent, dmginfo)
end)
---------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("ScaleNPCDamage", "CETS_ShockBloodHandlerNPC", function(ent, hitgroup, dmginfo)
	HandleCETSDamage(ent, dmginfo)
end)
---------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("EntityTakeDamage", "CETS_ShockSparks", function(ent, dmginfo)
	if !IsCETS(ent) then return end
	if !dmginfo:IsDamageType(DMG_SHOCK) then return end

	local hitPos = dmginfo:GetDamagePosition()

	for i = 1, 1 do
		local spark = ents.Create("env_spark")

		if IsValid(spark) then
			spark:SetPos(hitPos)

			spark:SetKeyValue("MaxDelay", "0")
			spark:SetKeyValue("Magnitude", "2")
			spark:SetKeyValue("TrailLength", "3")
			spark:SetKeyValue("spawnflags", "256")
			spark:Spawn()
			spark:Activate()

			spark:Fire("SparkOnce", "", 0)
			spark:Fire("Kill", "", 0.1)
		end
	end
end)
---------------------------------------------------------------------------------------------------------------------------------------------
end