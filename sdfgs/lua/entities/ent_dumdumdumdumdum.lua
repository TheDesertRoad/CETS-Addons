AddCSLuaFile()
ENT.Type = "anim"
ENT.Base = "base_anim"

function ENT:Initialize()
    if SERVER then
        self:SetModel("models/hunter/misc/sphere025x025.mdl")
        self:PhysicsInit(SOLID_VPHYSICS)
        self:SetMoveType(MOVETYPE_VPHYSICS)
        self:SetSolid(SOLID_VPHYSICS)
        local phys = self:GetPhysicsObject()
        if IsValid(phys) then phys:Wake() end
    else
       self.Blob = Metaballs.AddBlob(self, 16, self:OBBCenter()) -- ent, radius, local offset
Metaballs.Configure({ cellSize = 8, blend = 2})
    end
end

function ENT:OnRemove()
    if CLIENT then Metaballs.RemoveBlob(self.Blob) end
end

function ENT:Draw()  end