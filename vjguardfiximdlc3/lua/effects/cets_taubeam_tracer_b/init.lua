local beamMat = Material("effects/spark")
local beamLength = 0.15
local beamColor = Color(255, 200, 150, 255)
---------------------------------------------------------------------------------------------------------------------------------------------
function EFFECT:Init(data)
	local startPos = data:GetStart()
	self.EndPos = data:GetOrigin()
	local ent = data:GetEntity()
	local att = data:GetAttachment()

	if IsValid(ent) and att > 0 then
		if ent:GetOwner() == LocalPlayer() and LocalPlayer():GetViewModel() != LocalPlayer() then ent = ent:GetOwner():GetViewModel() end
		att = ent:GetAttachment(att)
		if att then
			startPos = att.Pos
		end
	end

	self:SetRenderBoundsWS(startPos, self.EndPos)
	self.Dir = self.EndPos - startPos
	self.TracerTime = math.min(1, startPos:Distance(self.EndPos) / 10000) 
	self.DieTime = CurTime() + self.TracerTime
end
---------------------------------------------------------------------------------------------------------------------------------------------
function EFFECT:Think()
	if CurTime() > self.DieTime then
		local dirNormalized = self.Dir:GetNormalized()

		return false
	end
	return true
end
---------------------------------------------------------------------------------------------------------------------------------------------
function EFFECT:Render()
	local fDelta = math.sqrt(math.Clamp((self.DieTime - CurTime()) / self.TracerTime, 0, 1))
	local sinWave = math.sin(fDelta * math.pi)
	local offset = sinWave * beamLength
	render.SetMaterial(beamMat)
	render.DrawBeam(self.EndPos - self.Dir * (fDelta - offset), self.EndPos - self.Dir * (fDelta + offset), 5 + sinWave * 35, 1, 0, beamColor)
end