
AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"

ENT.PrintName = "CETS Water Waves"
ENT.Category = "CETS - Environment"
ENT.Spawnable = true
ENT.AdminOnly = false

ENT.RenderGroup = RENDERGROUP_TRANSLUCENT
ENT.PhysgunDisabled = false

-- ============================================================
-- CONFIGURATION
-- ============================================================

local CFG = {

    -- Surface dimensions
    Width = 1024,
    Length = 1024,

    HeightScale = 1,
    Speed = 1,

    -- IMPORTANT:
    -- This material is used directly.
    -- No VMT conversion, texture extraction or replacement.
    Material = "models/thekins/water/fx_water_b",

    -- Mesh tiling
    TileSize = 512,

    NearDistance = 900,
    MidDistance = 1700,
    FarDistance = 2400,

    NearResolution = 16,
    MidResolution = 10,
    FarResolution = 6,

    -- How many tile meshes can be prepared each frame.
    TilesPerFrame = 16,

    -- Delay between completed mesh update cycles.
    MeshUpdateInterval = 1 / 30,

    -- Physics
    PhysicsEnabled = true,
    PhysicsInterval = 0.05,

    PhysicsDepth = 768,

    Buoyancy = 1.0,
    Drag = 1.8,
    CurrentStrength = 1.5,

    MaxAcceleration = 1200,

    MaxPhysicsEntities = 64,

}

local PI = math.pi

local sin = math.sin
local cos = math.cos
local sqrt = math.sqrt

-- ============================================================
-- GERSTNER WAVES
-- ============================================================

local WAVES = {

    {
        dx = 0.95,
        dy = 0.30,

        amplitude = 18,
        wavelength = 820,

        speed = 0.38,
        steepness = 0.85,

        phase = 0,
        seed = 0.17
    },

    {
        dx = -0.30,
        dy = 0.95,

        amplitude = 9,
        wavelength = 480,

        speed = 0.58,
        steepness = 0.85,

        phase = 1.3,
        seed = 0.31
    },

    {
        dx = 0.75,
        dy = 0.65,

        amplitude = 4.5,
        wavelength = 280,

        speed = 0.85,
        steepness = 0.75,

        phase = 2.7,
        seed = 0.47
    },

    {
        dx = -0.80,
        dy = 0.35,

        amplitude = 2,
        wavelength = 160,

        speed = 1.15,
        steepness = 0.65,

        phase = 3.8,
        seed = 0.63
    },

    {
        dx = 0.15,
        dy = -1,

        amplitude = 1,
        wavelength = 100,

        speed = 1.45,
        steepness = 0.55,

        phase = 5.1,
        seed = 0.79
    }

}

local WAVE_COUNT = #WAVES

local MAX_WAVE_HEIGHT = 0

for _, wave in ipairs(WAVES) do

    local directionLength = sqrt(
        wave.dx * wave.dx +
        wave.dy * wave.dy
    )

    wave.dx = wave.dx / directionLength
    wave.dy = wave.dy / directionLength

    wave.k = 2 * PI / wave.wavelength

    MAX_WAVE_HEIGHT = MAX_WAVE_HEIGHT + wave.amplitude

end

-- ============================================================
-- SHARED WAVE CALCULATION
-- ============================================================

-- Used by both client rendering and server physics.

local function EvaluateWave(x, y, phaseTime, height, speed, seed)

    local offsetX = 0
    local offsetY = 0
    local heightZ = 0

    local velocityX = 0
    local velocityY = 0
    local velocityZ = 0

    local pXX = 1
    local pXY = 0
    local pXZ = 0

    local pYX = 0
    local pYY = 1
    local pYZ = 0

    for i = 1, WAVE_COUNT do

        local wave = WAVES[i]

        local dx = wave.dx
        local dy = wave.dy

        local k = wave.k

        local phase =
            k * (x * dx + y * dy)
            - wave.speed * phaseTime
            + wave.phase
            + wave.seed * seed

        local s = sin(phase)
        local c = cos(phase)

        local amplitude = wave.amplitude * height

        local omega = wave.speed * speed

        -- Horizontal displacement.

        local horizontal =
            height * wave.steepness /
            (k * WAVE_COUNT)

        offsetX = offsetX + horizontal * dx * c
        offsetY = offsetY + horizontal * dy * c

        -- Vertical displacement.

        heightZ = heightZ + amplitude * s

        -- Wave velocity.

        velocityX = velocityX + horizontal * dx * s * omega
        velocityY = velocityY + horizontal * dy * s * omega

        velocityZ = velocityZ - amplitude * c * omega

        -- Surface derivatives.

        local steep =
            height * wave.steepness / WAVE_COUNT

        local slope = amplitude * k * c

        pXX = pXX - steep * dx * dx * s
        pXY = pXY - steep * dx * dy * s

        pYX = pYX - steep * dx * dy * s
        pYY = pYY - steep * dy * dy * s

        pXZ = pXZ + slope * dx
        pYZ = pYZ + slope * dy

    end

    -- Surface normal.

    local nx = pXY * pYZ - pXZ * pYY
    local ny = pXZ * pYX - pXX * pYZ
    local nz = pXX * pYY - pXY * pYX

    local normalLength = sqrt(
        nx * nx +
        ny * ny +
        nz * nz
    )

    if normalLength > 0.00001 then

        nx = nx / normalLength
        ny = ny / normalLength
        nz = nz / normalLength

    else

        nx = 0
        ny = 0
        nz = 1

    end

    return
        x + offsetX,
        y + offsetY,
        heightZ,

        nx,
        ny,
        nz,

        velocityX,
        velocityY,
        velocityZ

end

-- ============================================================
-- NETWORK VARIABLES
-- ============================================================

function ENT:SetupDataTables()

    self:NetworkVar("Vector", 0, "WaveSize")
    self:NetworkVar("Vector", 1, "WaveMotion")

    self:NetworkVar("Float", 0, "WaveSeed")
    self:NetworkVar("Float", 1, "WavePhysicsStrength")

    self:NetworkVar("Int", 0, "WaveResolution")

    self:NetworkVar("String", 0, "WaveMaterial")

end

-- ============================================================
-- CONFIGURATION FUNCTIONS
-- ============================================================

function ENT:SetWaveWidth(value)

    local size = self:GetWaveSize()

    self:SetWaveSize(Vector(
        math.Clamp(value, 128, 8192),
        size.y,
        size.z
    ))

    if SERVER and self._WavePhysicsReady then
        self:RebuildPhysicsBody()
    end

end

function ENT:SetWaveLength(value)

    local size = self:GetWaveSize()

    self:SetWaveSize(Vector(
        size.x,
        math.Clamp(value, 128, 8192),
        size.z
    ))

    if SERVER and self._WavePhysicsReady then
        self:RebuildPhysicsBody()
    end

end

function ENT:SetWaveHeightScale(value)

    local size = self:GetWaveSize()

    self:SetWaveSize(Vector(
        size.x,
        size.y,
        math.Clamp(value, 0, 4)
    ))

end

function ENT:SetWaveSpeed(value)

    local motion = self:GetWaveMotion()

    self:SetWaveMotion(Vector(
        math.Clamp(value, 0, 5),
        motion.y,
        motion.z
    ))

end

-- ============================================================
-- RENDER BOUNDS
-- ============================================================

-- Override GetRenderBounds instead of calling SetRenderBounds.
-- This avoids the previous SetRenderBounds error and allows
-- the engine to consider the complete water surface.

function ENT:GetRenderBounds()

    local size = self:GetWaveSize()

    local width = size.x > 0 and size.x or CFG.Width
    local length = size.y > 0 and size.y or CFG.Length

    local height = size.z > 0 and size.z or CFG.HeightScale

    local padding = 128
    local vertical = MAX_WAVE_HEIGHT * height + padding

    return
        Vector(
            -width * 0.5 - padding,
            -length * 0.5 - padding,
            -vertical
        ),

        Vector(
            width * 0.5 + padding,
            length * 0.5 + padding,
            vertical
        )

end

-- ============================================================
-- PHYSICS BODY
-- ============================================================

if SERVER then

    function ENT:RebuildPhysicsBody()

        if not IsValid(self) then return end

        local size = self:GetWaveSize()

        local width = math.Clamp(size.x, 128, 8192)
        local length = math.Clamp(size.y, 128, 8192)

        -- Thin rectangular physics body.
        -- The visible surface is generated separately.

        local success = self:PhysicsInitBox(
            Vector(
                -width * 0.1,
                -length * 0.1,
                -4
            ),

            Vector(
                width * 0.5,
                length * 0.5,
                4
            ),

            "water"
        )

        if not success then

            ErrorNoHalt(
                "[CETS Water Waves] Failed to create physics body.\n"
            )

            return false

        end

        self:SetCustomCollisionCheck(true)

        local phys = self:GetPhysicsObject()

        if IsValid(phys) then

            phys:SetMass(1000)

            phys:EnableGravity(false)
            phys:EnableMotion(true)

            phys:SetDamping(0.05, 0.05)

            phys:Wake()

        end

        self._WavePhysicsReady = true

        return true

    end

end

-- ============================================================
-- COLLISION FILTER
-- ============================================================

-- Water should not act as a solid platform.
-- It only collides with world geometry.
-- Props and players are affected by the separate water physics.

function ENT:ShouldCollide(other)

    if not IsValid(other) then return true end

    return other:IsWorld()

end

-- ============================================================
-- SPAWNING
-- ============================================================

function ENT:SpawnFunction(ply, tr, class)

    if not tr.Hit then return end

    local ent = ents.Create(class)

    if not IsValid(ent) then return end

    ent:SetPos(tr.HitPos + Vector(0, 0, 2))

    ent:SetAngles(Angle(
        0,
        ply:EyeAngles().y,
        0
    ))

    ent:Spawn()
    ent:Activate()

    return ent

end

-- ============================================================
-- INITIALIZATION
-- ============================================================

function ENT:Initialize()

    if SERVER then

        -- Hidden anchor model.
        -- The actual visible geometry is rendered by IMesh.

        self:SetModel(
            "models/hunter/blocks/cube025x025x025.mdl"
        )

        self:DrawShadow(false)

        self:SetWaveSize(Vector(
            CFG.Width,
            CFG.Length,
            CFG.HeightScale
        ))

        self:SetWaveMotion(Vector(
            CFG.Speed,
            1,
            1 / 256
        ))

        self:SetWaveSeed(math.Rand(0, 1000))

        self:SetWaveResolution(CFG.NearResolution)

        self:SetWaveMaterial(CFG.Material)

        self:SetWavePhysicsStrength(1)

        self:RebuildPhysicsBody()

        self._LastPhysicsUpdate = CurTime()

        self:NextThink(CurTime() + CFG.PhysicsInterval)

    end

    if CLIENT then

        self._WaveTiles = nil

        self._TileLayoutKey = nil

        self._TileBuildQueue = nil
        self._TileBuildCursor = 1

        self._NextMeshCycle = 0

        self._WaveMaterialObject = nil
        self._WaveMaterialName = nil

    end

end

function ENT:UpdateTransmitState()

    return TRANSMIT_ALWAYS

end

-- ============================================================
-- PHYSICS GUN PICKUP
-- ============================================================

if SERVER then

    hook.Add(
        "PhysgunPickup",
        "CETS_WaterWaves_PhysgunPickup",
        function(ply, ent)

            if not IsValid(ent) then return end

            if ent:GetClass() == "ent_cets_water_waves" then

                return true

            end

        end
    )

end

-- ============================================================
-- SERVER WATER PHYSICS
-- ============================================================

if SERVER then

    local function ClampVectorLength(vec, maximum)

        local lengthSqr = vec:LengthSqr()

        if lengthSqr > maximum * maximum then

            return vec:GetNormalized() * maximum

        end

        return vec

    end

    -- ========================================================
    -- WATER SAMPLE
    -- ========================================================

    function ENT:GetWaterSample(position, now)

        local size = self:GetWaveSize()
        local motion = self:GetWaveMotion()

        local localPosition = self:WorldToLocal(position)

        if math.abs(localPosition.x) > size.x * 0.5 then
            return
        end

        if math.abs(localPosition.y) > size.y * 0.5 then
            return
        end

        local speed = math.Clamp(motion.x, 0, 5)

        local px, py, pz,
            nx, ny, nz,
            vx, vy, vz = EvaluateWave(
                localPosition.x,
                localPosition.y,
                now * speed,
                size.z,
                speed,
                self:GetWaveSeed()
            )

        local surfacePosition = self:LocalToWorld(
            Vector(px, py, pz)
        )

        -- Convert local surface velocity to world-space velocity.

        local flow =
            self:GetForward() * vx +
            self:GetRight() * vy +
            self:GetUp() * vz

        return surfacePosition.z, flow

    end

    -- ========================================================
    -- PLAYER AND NPC INTERACTION
    -- ========================================================

    function ENT:ApplyWaterToLivingEntity(ent, dt, now, strength)

        if not IsValid(ent) then return end

        if ent:IsPlayer() then

            if not ent:Alive() then return end

            if ent:InVehicle() then return end

            if ent:GetMoveType() == MOVETYPE_NOCLIP then
                return
            end

            if ent:GetMoveType() == MOVETYPE_OBSERVER then
                return
            end

        end

        local mins, maxs = ent:WorldSpaceAABB()

        local center = (mins + maxs) * 0.5

        local surfaceZ, flow = self:GetWaterSample(center, now)

        if not surfaceZ then return end

        local entityHeight = math.max(maxs.z - mins.z, 1)

        local submerged = math.Clamp(
            (surfaceZ - mins.z) / entityHeight,
            0,
            1
        )

        if submerged <= 0 then return end

        -- Horizontal currents and drag.

        local desiredVelocity =
            flow * CFG.CurrentStrength

        local currentVelocity = ent:GetVelocity()

        local velocityChange =
            (desiredVelocity - currentVelocity)
            * math.min(1, dt * CFG.Drag * submerged)

        -- Buoyancy.

        local buoyancy = Vector(
            0,
            0,
            600 * dt * submerged * CFG.Buoyancy * strength
        )

        velocityChange = ClampVectorLength(
            velocityChange + buoyancy,
            CFG.MaxAcceleration * dt
        )

        ent:SetVelocity(velocityChange)

    end

    -- ========================================================
    -- PROP INTERACTION
    -- ========================================================

    -- Five independent buoyancy samples create torque.
    -- This allows props to rock and rotate with the waves,
    -- instead of receiving a single force at their center.

    function ENT:ApplyWaterToPhysicsEntity(ent, dt, now, strength)

        if not IsValid(ent) then return end

        local phys = ent:GetPhysicsObject()

        if not IsValid(phys) then return end

        if not phys:IsMotionEnabled() then return end

        local mins = ent:OBBMins()
        local maxs = ent:OBBMaxs()

        local centerX = (mins.x + maxs.x) * 0.5
        local centerY = (mins.y + maxs.y) * 0.5

        local samples = {

            Vector(mins.x, mins.y, mins.z),
            Vector(maxs.x, mins.y, mins.z),

            Vector(mins.x, maxs.y, mins.z),
            Vector(maxs.x, maxs.y, mins.z),

            Vector(centerX, centerY, (mins.z + maxs.z) * 0.5)

        }

        local mass = math.Clamp(
            phys:GetMass(),
            1,
            50000
        )

        local pointMass = mass / #samples

        phys:Wake()

        for i = 1, #samples do

            local samplePosition = ent:LocalToWorld(samples[i])

            local surfaceZ, flow =
                self:GetWaterSample(samplePosition, now)

            if not surfaceZ then continue end

            local depth = surfaceZ - samplePosition.z

            local submerged = math.Clamp(
                (depth + 8) / 48,
                0,
                1
            )

            if submerged <= 0 then continue end

            -- Velocity at this exact point on the prop.

            local currentVelocity =
                phys:GetVelocityAtPoint(samplePosition)

            local desiredVelocity =
                flow * CFG.CurrentStrength

            -- Drag acceleration.

            local acceleration =
                (desiredVelocity - currentVelocity)
                * CFG.Drag
                * submerged

            -- Buoyancy acceleration.

            acceleration.z =
                acceleration.z +
                600 * CFG.Buoyancy * submerged * strength

            acceleration = ClampVectorLength(
                acceleration,
                CFG.MaxAcceleration
            )

            -- Apply at the sample point instead of the center.
            -- This generates natural angular movement.

            phys:ApplyForceOffset(
                acceleration * pointMass,
                samplePosition
            )

        end

    end

    -- ========================================================
    -- PHYSICS AREA
    -- ========================================================

    function ENT:ApplyWaterPhysics(dt, now)

        if not CFG.PhysicsEnabled then return end

        local size = self:GetWaveSize()

        local width = size.x
        local length = size.y

        if width <= 0 or length <= 0 then return end

        local strength = math.Clamp(
            self:GetWavePhysicsStrength(),
            0,
            5
        )

        if strength <= 0 then return end

        -- Rotated water area bounding box.

        local hw = width * 0.5
        local hl = length * 0.5

        local corners = {

            Vector(-hw, -hl, 0),
            Vector(hw, -hl, 0),

            Vector(hw, hl, 0),
            Vector(-hw, hl, 0)

        }

        local minX = math.huge
        local minY = math.huge

        local maxX = -math.huge
        local maxY = -math.huge

        for i = 1, 4 do

            local point = self:LocalToWorld(corners[i])

            minX = math.min(minX, point.x)
            minY = math.min(minY, point.y)

            maxX = math.max(maxX, point.x)
            maxY = math.max(maxY, point.y)

        end

        local origin = self:GetPos()

        local verticalPadding =
            CFG.PhysicsDepth +
            MAX_WAVE_HEIGHT * size.z +
            128

        local searchMins = Vector(
            minX - 64,
            minY - 64,
            origin.z - verticalPadding
        )

        local searchMaxs = Vector(
            maxX + 64,
            maxY + 64,
            origin.z + verticalPadding
        )

        local entities = ents.FindInBox(
            searchMins,
            searchMaxs
        )

        local processed = 0

        for i = 1, #entities do

            local ent = entities[i]

            if not IsValid(ent) or ent == self then
                continue
            end

            if ent:IsWorld() then continue end

            if ent:IsPlayer() or ent:IsNPC() or
               (ent.IsNextBot and ent:IsNextBot()) then

                self:ApplyWaterToLivingEntity(
                    ent,
                    dt,
                    now,
                    strength
                )

            else

                self:ApplyWaterToPhysicsEntity(
                    ent,
                    dt,
                    now,
                    strength
                )

            end

            processed = processed + 1

            if processed >= CFG.MaxPhysicsEntities then
                break
            end

        end

    end

    -- ========================================================
    -- SERVER THINK
    -- ========================================================

    function ENT:Think()

        local now = CurTime()

        local dt = math.Clamp(
            now - (self._LastPhysicsUpdate or now),
            0,
            0.1
        )

        self._LastPhysicsUpdate = now

        if dt > 0 then

            self:ApplyWaterPhysics(dt, now)

        end

        self:NextThink(now + CFG.PhysicsInterval)

        return true

    end

end

-- ============================================================
-- CLIENT RENDERING
-- ============================================================

if CLIENT then

    -- ========================================================
    -- DIRECT MATERIAL
    -- ========================================================

    local function GetWaterMaterial(materialName)

        local material = Material(materialName)

        if material:IsError() then

            ErrorNoHalt(
                "[CETS Water Waves] Material not found: "
                .. materialName
                .. "\nCheck that the material is mounted on the client.\n"
            )

            return nil

        end

        return material

    end

    -- ========================================================
    -- TILE CLEANUP
    -- ========================================================

    local function DestroyMesh(meshObject)

        if meshObject then

            meshObject:Destroy()

        end

    end

    local function DestroyAllTileMeshes(self)

        if not self._WaveTiles then return end

        for i = 1, #self._WaveTiles do

            local tile = self._WaveTiles[i]

            DestroyMesh(tile.frontMesh)
            DestroyMesh(tile.backMesh)

            tile.frontMesh = nil
            tile.backMesh = nil

        end

    end

    local function DestroyAllTiles(self)

        DestroyAllTileMeshes(self)

        self._WaveTiles = nil

        self._TileBuildQueue = nil

        self._TileBuildCursor = 1

    end

    -- ========================================================
    -- CREATE TILE LAYOUT
    -- ========================================================

    local function EnsureTileLayout(self, width, length)

        local key = tostring(width) .. "_" .. tostring(length)

        if self._TileLayoutKey == key then
            return
        end

        DestroyAllTiles(self)

        local tileSize = CFG.TileSize

        local columns = math.ceil(width / tileSize)
        local rows = math.ceil(length / tileSize)

        local tiles = {}

        for gy = 0, rows - 1 do

            for gx = 0, columns - 1 do

                local x0 =
                    -width * 0.5 + gx * tileSize

                local y0 =
                    -length * 0.5 + gy * tileSize

                local x1 = math.min(
                    x0 + tileSize,
                    width * 0.5
                )

                local y1 = math.min(
                    y0 + tileSize,
                    length * 0.5
                )

                local tile = {

                    x0 = x0,
                    y0 = y0,

                    x1 = x1,
                    y1 = y1,

                    centerX = (x0 + x1) * 0.5,
                    centerY = (y0 + y1) * 0.5,

                    frontMesh = nil,
                    backMesh = nil,

                    frontResolution = 0,
                    backResolution = 0,

                    points = {}

                }

                tiles[#tiles + 1] = tile

            end

        end

        self._WaveTiles = tiles

        self._TileLayoutKey = key

        self._NextMeshCycle = 0

    end

    -- ========================================================
    -- LOD SELECTION
    -- ========================================================

    local function GetTileResolution(distanceSqr)

        if distanceSqr <= CFG.NearDistance * CFG.NearDistance then

            return CFG.NearResolution

        end

        if distanceSqr <= CFG.MidDistance * CFG.MidDistance then

            return CFG.MidResolution

        end

        if distanceSqr <= CFG.FarDistance * CFG.FarDistance then

            return CFG.FarResolution

        end

        return 0

    end

    -- ========================================================
    -- VISIBLE TILE COLLECTION
    -- ========================================================

    local function GetVisibleTiles(self, eyePosition)

        local visible = {}

        for i = 1, #self._WaveTiles do

            local tile = self._WaveTiles[i]

            local center = self:LocalToWorld(
                Vector(
                    tile.centerX,
                    tile.centerY,
                    0
                )
            )

            local distanceSqr =
                eyePosition:DistToSqr(center)

            local resolution =
                GetTileResolution(distanceSqr)

            if resolution > 0 then

                visible[#visible + 1] = {

                    tile = tile,

                    distanceSqr = distanceSqr,

                    resolution = resolution

                }

            end

        end

        -- Build nearest tiles first.
        -- This improves initial surface appearance and LOD loading.

        table.sort(
            visible,
            function(a, b)

                return a.distanceSqr < b.distanceSqr

            end
        )

        return visible

    end

    -- ========================================================
    -- BUILD ONE TILE
    -- ========================================================

    local function BuildTile(
        tile,
        material,
        resolution,
        width,
        length,
        height,
        speed,
        seed,
        phaseTime,
        uvScale
    )

        -- Back mesh is separate from the displayed front mesh.
        -- The old surface remains visible while the new one builds.

        if not tile.backMesh or
           tile.backResolution ~= resolution then

            DestroyMesh(tile.backMesh)

            tile.backMesh = Mesh(material)

            tile.backResolution = resolution

        end

        local imesh = tile.backMesh

        local points = tile.points

        local rowSize = resolution + 1

        -- ====================================================
        -- UPDATE TILE VERTICES
        -- ====================================================

        for gy = 0, resolution do

            local fy = gy / resolution

            local y =
                tile.y0 + (tile.y1 - tile.y0) * fy

            for gx = 0, resolution do

                local fx = gx / resolution

                local x =
                    tile.x0 + (tile.x1 - tile.x0) * fx

                local px, py, pz, nx, ny, nz =
                    EvaluateWave(
                        x,
                        y,
                        phaseTime,
                        height,
                        speed,
                        seed
                    )

                local index = gy * rowSize + gx + 1

                local point = points[index]

                if not point then

                    point = {

                        pos = Vector(0, 0, 0),

                        normal = Vector(0, 0, 1),

                        u = 0,
                        v = 0

                    }

                    points[index] = point

                end

                point.pos.x = px
                point.pos.y = py
                point.pos.z = pz

                point.normal.x = nx
                point.normal.y = ny
                point.normal.z = nz

                point.u = (x + width * 0.5) * uvScale
                point.v = (y + length * 0.5) * uvScale

            end

        end

        -- ====================================================
        -- WRITE BACK MESH
        -- ====================================================

        mesh.Begin(
            imesh,
            MATERIAL_TRIANGLES,
            resolution * resolution * 2
        )

        local function EmitVertex(point)

            mesh.Position(point.pos)

            mesh.Normal(point.normal)

            mesh.TexCoord(
                0,
                point.u,
                point.v
            )

            -- Use the original material colors.
            -- No material tint or replacement shader.

            mesh.Color(255, 255, 255, 255)

            mesh.AdvanceVertex()

        end

        for gy = 0, resolution - 1 do

            for gx = 0, resolution - 1 do

                local index = gy * rowSize + gx + 1

                local a = points[index]
                local b = points[index + 1]

                local d = points[index + rowSize]
                local c = points[index + rowSize + 1]

                EmitVertex(a)
                EmitVertex(b)
                EmitVertex(c)

                EmitVertex(a)
                EmitVertex(c)
                EmitVertex(d)

            end

        end

        mesh.End()

    end

    -- ========================================================
    -- START TILE UPDATE CYCLE
    -- ========================================================

    local function StartMeshCycle(self, visible, width, length, height, speed, seed, uvScale)

        if self._TileBuildQueue then return end

        local now = RealTime()

        if now < (self._NextMeshCycle or 0) then
            return
        end

        if #visible == 0 then return end

        local queue = {}

        for i = 1, #visible do

            local entry = visible[i]

            queue[#queue + 1] = {

                tile = entry.tile,

                resolution = entry.resolution

            }

        end

        self._TileBuildQueue = queue

        self._TileBuildCursor = 1

        -- Every tile in this update cycle uses the exact same
        -- wave timestamp. This prevents borders from tearing.

        self._TileBuildSettings = {

            material = self._WaveMaterialObject,

            width = width,
            length = length,

            height = height,
            speed = speed,

            seed = seed,

            phaseTime = CurTime() * speed,

            uvScale = uvScale

        }

    end

    -- ========================================================
    -- PROCESS TILE UPDATE QUEUE
    -- ========================================================

    local function ProcessMeshQueue(self)

        local queue = self._TileBuildQueue

        if not queue then return end

        local settings = self._TileBuildSettings

        if not settings then return end

        local cursor = self._TileBuildCursor

        local built = 0

        while cursor <= #queue and built < CFG.TilesPerFrame do

            local entry = queue[cursor]

            BuildTile(
                entry.tile,

                settings.material,

                entry.resolution,

                settings.width,
                settings.length,

                settings.height,
                settings.speed,

                settings.seed,

                settings.phaseTime,

                settings.uvScale
            )

            cursor = cursor + 1

            built = built + 1

        end

        self._TileBuildCursor = cursor

        -- Do not display partially updated tiles.
        -- Commit all the new meshes together once the entire
        -- visible surface update is complete.

        if cursor > #queue then

            for i = 1, #queue do

                local tile = queue[i].tile

                local oldFront = tile.frontMesh
                local oldResolution = tile.frontResolution

                tile.frontMesh = tile.backMesh
                tile.frontResolution = tile.backResolution

                tile.backMesh = oldFront
                tile.backResolution = oldResolution

            end

            self._TileBuildQueue = nil
            self._TileBuildSettings = nil

            self._TileBuildCursor = 1

            self._NextMeshCycle =
                RealTime() + CFG.MeshUpdateInterval

        end

    end

    -- ========================================================
    -- DRAW WATER
    -- ========================================================

    function ENT:DrawTranslucent()

        if not IsValid(self) then return end

        local size = self:GetWaveSize()
        local motion = self:GetWaveMotion()

        if size.x <= 0 or size.y <= 0 then return end

        local width = math.Clamp(size.x, 128, 8192)
        local length = math.Clamp(size.y, 128, 8192)

        local height = math.Clamp(size.z, 0, 4)

        local speed = math.Clamp(motion.x, 0, 5)
        local uvScale = math.Clamp(motion.z, 0.0001, 0.1)

        local seed = self:GetWaveSeed()

        -- ====================================================
        -- MATERIAL
        -- ====================================================

        local materialName = self:GetWaveMaterial()

        if materialName == "" then
            materialName = CFG.Material
        end

        if self._WaveMaterialName ~= materialName then

            DestroyAllTileMeshes(self)

            self._WaveMaterialName = materialName

            self._WaveMaterialObject =
                GetWaterMaterial(materialName)

            self._NextMeshCycle = 0

        end

        local material = self._WaveMaterialObject

        if not material then return end

        -- ====================================================
        -- TILE LAYOUT
        -- ====================================================

        EnsureTileLayout(
            self,
            width,
            length
        )

        -- ====================================================
        -- DISTANCE LOD
        -- ====================================================

        local eyePosition = EyePos()

        local visible = GetVisibleTiles(
            self,
            eyePosition
        )

        -- ====================================================
        -- START AND PROCESS MESH UPDATES
        -- ====================================================

        StartMeshCycle(
            self,
            visible,

            width,
            length,

            height,
            speed,

            seed,

            uvScale
        )

        ProcessMeshQueue(self)

        -- ====================================================
        -- RENDER CACHED TILES
        -- ====================================================

        render.SetMaterial(material)

        local matrix = Matrix()

        matrix:SetTranslation(self:GetPos())
        matrix:SetAngles(self:GetAngles())

        cam.PushModelMatrix(matrix)

            for i = 1, #visible do

                local tile = visible[i].tile

                if tile.frontMesh then

                    tile.frontMesh:Draw()

                end

            end

        cam.PopModelMatrix()

    end

    -- ========================================================
    -- CLIENT CLEANUP
    -- ========================================================

    function ENT:OnRemove()

        DestroyAllTiles(self)

    end

end
