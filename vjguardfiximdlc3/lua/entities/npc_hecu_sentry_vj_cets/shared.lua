ENT.Base 			= "npc_engi_sentry_vj_cets"
ENT.Type 			= "ai"
ENT.PrintName 		= "HECU Sentry"
ENT.Author 			= "VALVe"

ENT.VJ_ID_Turret = true
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:PhysicsCollide(data, physobj) end
---------------------------------------------------------------------------------------------------------------------------------------------
function ENT:PhysicsUpdate(physobj) end
---------------------------------------------------------------------------------------------------------------------------------------------
local laserMaterial = Material("effects/redlaser1.vmt")
local laserPointMaterial = Material("effects/redflare_cets.vmt")

local LASER_WIDTH = 1.5
local LASER_DISTANCE = 99999
local LASER_POINT_SIZE = 6
local LASER_START_SIZE = 16
---------------------------------------------------------------------------------------------------------------------------------------------
local function DrawLaser(HECUturret)
	if not IsValid(HECUturret) then
		return
	end

	local startIndex = HECUturret:LookupAttachment("laser")

	if startIndex == 0 then
		return
	end

	local startAttachment = HECUturret:GetAttachment(startIndex)

	if not startAttachment then
		return
	end

	local startEyeIndex = HECUturret:LookupAttachment("laser")

	if startEyeIndex == 0 then
		return
	end

	local startEyeAttachment = HECUturret:GetAttachment(startEyeIndex)

	if not startEyeAttachment then
		return
	end

	local startEyePos = startEyeAttachment.Pos

	local startPos = startAttachment.Pos
	local endPos = startPos + startAttachment.Ang:Forward() * LASER_DISTANCE

	local tr = util.TraceLine({
		start = startPos,
		endpos = endPos,
		filter = {HECUturret},
		mask = MASK_SHOT
	})

	endPos = tr.HitPos

	render.SetMaterial(laserMaterial)
	render.DrawBeam(startPos, endPos, LASER_WIDTH, 0, 1, Color(255, 32, 32, 128))

	if tr.Hit then
		render.SetMaterial(laserPointMaterial)
		render.DrawSprite(tr.HitPos,LASER_POINT_SIZE, LASER_POINT_SIZE, Color(255, 0, 0, 128))
	end
end

---------------------------------------------------------------------------------------------------------------------------------------------
hook.Add("PostDrawTranslucentRenderables", "DrawCETSTurretLaser_HECU", function()
	for _, HECUturret in ipairs(ents.FindByClass("npc_hecu_sentry_vj_cets")) do
		DrawLaser(HECUturret)
	end
end)