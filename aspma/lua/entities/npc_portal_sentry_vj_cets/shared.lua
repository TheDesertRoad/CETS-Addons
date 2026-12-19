ENT.Base 			= "npc_engi_sentry_vj_cets"
ENT.Type 			= "ai"
ENT.PrintName 		= "Sentry"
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
local function DrawLaser(turret)
	if not IsValid(turret) then
		return
	end

	local startIndex = turret:LookupAttachment("light")

	if startIndex == 0 then
		return
	end

	local startAttachment = turret:GetAttachment(startIndex)

	if not startAttachment then
		return
	end

	local startEyeIndex = turret:LookupAttachment("eyes")

	if startEyeIndex == 0 then
		return
	end

	local startEyeAttachment = turret:GetAttachment(startEyeIndex)

	if not startEyeAttachment then
		return
	end

	local startEyePos = startEyeAttachment.Pos

	local startPos = startAttachment.Pos
	local endPos = startPos + startAttachment.Ang:Forward() * LASER_DISTANCE

	local tr = util.TraceLine({
		start = startPos,
		endpos = endPos,
		filter = {turret},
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
hook.Add("PostDrawTranslucentRenderables", "DrawCETSTurretLaser_portal", function()
	for _, turret in ipairs(ents.FindByClass("npc_portal_sentry_vj_cets")) do
		DrawLaser(turret)
	end
end)