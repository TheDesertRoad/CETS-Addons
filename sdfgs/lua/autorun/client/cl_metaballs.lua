--[[---------------------------------------------------------------------------
	cl_metaballs.lua  -  Clientside 3D metaballs for Garry's Mod

	How it works (all optimized for Lua):
	  * Each ball adds a compact-support smooth kernel (1 - (d/R)^2)^3 to a
	    SPARSE scalar field (only cells inside a ball's reach are touched).
	  * The surface is extracted with Naive Surface Nets: one vertex per surface
	    cell, smooth normals from the field gradient, no giant lookup tables.
	  * The mesh is rebuilt only when something moved (and throttled), pooled
	    tables are reused so there is almost no garbage, and drawing is a single
	    IMesh:Draw() with a model matrix.

	Usage on your dummy entity (cl_init.lua):

		include("cl_metaballs.lua") -- or just put this file in lua/autorun/client/

		function ENT:Initialize()
			self.MB = Metaballs.New({
				cellSize   = 4,                  -- smaller = smoother, slower
				blend      = 2,                  -- merge reach (bigger = gooier)
				color      = Color(80, 200, 255),
				simulate   = true,               -- built-in wander/attract motion
				container  = 40,                 -- keep balls inside this radius
				attraction = 2,                  -- pull toward the center
			})
			for i = 1, 6 do
				self.MB:AddBall(VectorRand() * 20, math.Rand(8, 14), VectorRand() * 30)
			end
		end

		function ENT:Draw()
			self:DrawModel()
			self.MB:Draw(self:GetPos(), self:GetAngles())
			self:SetRenderBounds(self.MB:GetRenderBounds())
		end

		function ENT:OnRemove()
			if self.MB then self.MB:Remove() end
		end

	Ball positions are in the entity's LOCAL space.

	  AddStaticBall(pos, radius)       -> anchor ball, never moved by physics
	  AddBall / Splat(pos, r, vel)     -> dynamic ball, simulated (simulate = true)
	  strength < 0                     -> Blender-style negative ball (carves / repels)
	  Impulse(localPos, force, range)  -> kick nearby dynamic balls (hits, explosions)
	  gravity / floorZ / container     -> world gravity, floor plane, spherical bounds
	  absorb = true                    -> static balls swallow blobs that reach their core

	Dynamic balls are NOT scripted: they fall, get pulled toward other balls,
	stretch into bridges, snap off and settle - all from pairwise forces.
-----------------------------------------------------------------------------]]

if SERVER then return end

local floor, ceil, max, min, sqrt = math.floor, math.ceil, math.max, math.min, math.sqrt

Metaballs = Metaballs or {}

local META = {}
META.__index = META
Metaballs.Meta = META

-- Default material (swap it with opts.material or Metaballs.DefaultMaterial = ...)
Metaballs.DefaultMaterial = Metaballs.DefaultMaterial or CreateMaterial("cl_metaballs_default_v1", "VertexLitGeneric", {
	["$basetexture"] = "color/white",
	["$envmap"]      = "env_cubemap",
	["$envmaptint"]  = "[0.25 0.25 0.25]",
	["$halflambert"] = 1,
	["$nocull"]      = 1,
})

-------------------------------------------------------------------------------
-- Shared scratch data (the rebuild is never re-entrant, so instances share it)
-------------------------------------------------------------------------------
local field, touched, inside = {}, {}, {}   -- sparse scalar field + index lists
local cellVert, cellKeys     = {}, {}       -- cell index -> vertex index cache
local VX, VY, VZ             = {}, {}, {}   -- vertex positions (numbers)
local NX, NY, NZ             = {}, {}, {}   -- vertex normals (numbers)
local TI                     = {}           -- triangle vertex indices
local pool                   = {}           -- reusable MeshVertex tables
local cv                     = {}           -- 8 corner values of a cell
local DEGENERATE = { pos = Vector(0, 0, 0), normal = Vector(0, 0, 1), u = 0, v = 0 } -- padding vertex

-- cube corner n: bit0 = x, bit1 = y, bit2 = z
local CX = { [0] = 0, 1, 0, 1, 0, 1, 0, 1 }
local CY = { [0] = 0, 0, 1, 1, 0, 0, 1, 1 }
local CZ = { [0] = 0, 0, 0, 0, 1, 1, 1, 1 }
local EA = { 0, 2, 4, 6,  0, 1, 4, 5,  0, 1, 2, 3 }
local EB = { 1, 3, 5, 7,  2, 3, 6, 7,  4, 5, 6, 7 }

-- per-rebuild state (upvalues are faster than table fields)
local g_sy, g_sz = 1, 1
local g_ox, g_oy, g_oz, g_cell, g_T = 0, 0, 0, 1, 0.4
local g_vc, g_ck, g_tc, g_maxTris = 0, 0, 0, 10000

-- Builds (or fetches) the surface vertex of a cell that is crossed by the surface
local function getVertex(cidx)
	local vi = cellVert[cidx]
	if vi then return vi end

	local sy, sz = g_sy, g_sz
	local c0 = cidx - 1
	local k = floor(c0 / sz)
	local r = c0 - k * sz
	local j = floor(r / sy)
	local i = r - j * sy

	cv[0] = field[cidx] or 0
	cv[1] = field[cidx + 1] or 0
	cv[2] = field[cidx + sy] or 0
	cv[3] = field[cidx + sy + 1] or 0
	cv[4] = field[cidx + sz] or 0
	cv[5] = field[cidx + sz + 1] or 0
	cv[6] = field[cidx + sz + sy] or 0
	cv[7] = field[cidx + sz + sy + 1] or 0

	local T = g_T
	local ax, ay, az, cnt = 0, 0, 0, 0
	for e = 1, 12 do
		local a, b = EA[e], EB[e]
		local fa, fb = cv[a], cv[b]
		if (fa >= T) ~= (fb >= T) then
			local t = (T - fa) / (fb - fa)
			ax = ax + CX[a] + (CX[b] - CX[a]) * t
			ay = ay + CY[a] + (CY[b] - CY[a]) * t
			az = az + CZ[a] + (CZ[b] - CZ[a]) * t
			cnt = cnt + 1
		end
	end

	g_vc = g_vc + 1
	vi = g_vc
	cellVert[cidx] = vi
	g_ck = g_ck + 1
	cellKeys[g_ck] = cidx

	local cell = g_cell
	VX[vi] = g_ox + (i + ax / cnt) * cell
	VY[vi] = g_oy + (j + ay / cnt) * cell
	VZ[vi] = g_oz + (k + az / cnt) * cell

	-- smooth normal = -gradient of the field (points outward)
	local gx = (cv[1] + cv[3] + cv[5] + cv[7]) - (cv[0] + cv[2] + cv[4] + cv[6])
	local gy = (cv[2] + cv[3] + cv[6] + cv[7]) - (cv[0] + cv[1] + cv[4] + cv[5])
	local gz = (cv[4] + cv[5] + cv[6] + cv[7]) - (cv[0] + cv[1] + cv[2] + cv[3])
	local len = sqrt(gx * gx + gy * gy + gz * gz)
	if len > 1e-9 then
		len = -1 / len
		NX[vi], NY[vi], NZ[vi] = gx * len, gy * len, gz * len
	else
		NX[vi], NY[vi], NZ[vi] = 0, 0, 1
	end

	return vi
end

-- Emits a quad (2 triangles) from the 4 cells around a crossing edge
local function emitQuad(c1, c2, c3, c4)
	if g_tc + 2 > g_maxTris then return end

	local a, b, c, d = getVertex(c1), getVertex(c2), getVertex(c3), getVertex(c4)

	-- orient the quad so its geometric normal agrees with the smooth normal
	local ux, uy, uz = VX[b] - VX[a], VY[b] - VY[a], VZ[b] - VZ[a]
	local wx, wy, wz = VX[c] - VX[a], VY[c] - VY[a], VZ[c] - VZ[a]
	local cx = uy * wz - uz * wy
	local cy = uz * wx - ux * wz
	local cz = ux * wy - uy * wx
	if cx * NX[a] + cy * NY[a] + cz * NZ[a] < 0 then
		b, d = d, b
	end

	local o = g_tc * 3
	TI[o + 1], TI[o + 2], TI[o + 3] = a, b, c
	TI[o + 4], TI[o + 5], TI[o + 6] = a, c, d
	g_tc = g_tc + 2
end

-------------------------------------------------------------------------------
-- Public API
-------------------------------------------------------------------------------
function Metaballs.New(opts)
	opts = opts or {}

	local self = setmetatable({}, META)
	self.Balls        = {}
	self.CellSize     = opts.cellSize or 4        -- grid resolution in units
	self.Blend        = max(opts.blend or 2, 1.25) -- kernel reach multiplier
	self.UpdateRate   = opts.updateRate or 30      -- max rebuilds/sec (0 = every frame)
	self.MoveEpsilon  = opts.moveEpsilon or 0.05   -- ignore movement smaller than this
	self.MaxTris      = min(opts.maxTris or 10000, 10900) -- IMesh vertex limit
	self.MaxCells     = opts.maxCells or 50000     -- field cells per rebuild; bigger -> coarser grid
	self.MeshCap      = 0
	self.ShrinkCount  = 0
	self.Color        = opts.color or Color(80, 200, 255)
	self.Material     = opts.material or Metaballs.DefaultMaterial

	-- physics (only used when simulate = true)
	self.Simulate       = opts.simulate or false
	self.Gravity        = opts.gravity or 0             -- WORLD-space pull down, units/s^2
	self.Overlap        = opts.overlap or 0.65          -- rest distance as a fraction of (r1 + r2)
	self.Reach          = max(opts.reach or 1.7, self.Overlap + 0.2) -- cohesion range, fraction of (r1 + r2)
	self.Cohesion       = opts.cohesion or 90           -- goo pull between nearby balls
	self.Repulsion      = opts.repulsion or 400         -- push when balls overlap too much
	self.Viscosity      = opts.viscosity or 4           -- neighbours drag each other's velocity
	self.Damping        = opts.damping or 1.2           -- global drag (1/s)
	self.MaxSpeed       = opts.maxSpeed or 500
	self.SubStep        = opts.subStep or 1 / 60
	self.MaxSubSteps    = opts.maxSubSteps or 3
	self.MaxBalls       = opts.maxBalls or 32           -- past this the oldest dynamic ball is dropped
	self.Container      = opts.container                -- sphere radius (local space) or nil
	self.Attraction     = opts.attraction or 0          -- pull toward the entity origin
	self.FloorZ         = opts.floorZ                   -- local-space floor height or nil
	self.FloorOffset    = opts.floorOffset or 0.45      -- ball center height over the floor (fraction of radius)
	self.Bounce         = opts.bounce or 0.05
	self.FloorFriction  = opts.floorFriction or 6
	self.Absorb         = opts.absorb or false          -- static balls swallow dynamic ones that reach their core
	self.AbsorbDistance = opts.absorbDistance or 0.4    -- fraction of the static ball's radius
	self.AbsorbKick     = opts.absorbKick or 4          -- jiggle strength when something is absorbed
	self.PulseStiffness = opts.pulseStiffness or 150
	self.PulseDamping   = opts.pulseDamping or 6
	self.GravVec        = Vector()

	self.Dirty        = true
	self.Mesh         = nil
	self.TriCount     = 0
	self.Verts        = {}
	self.LastVerts    = 0
	self.Matrix       = Matrix()
	self.Mins         = Vector(-16, -16, -16)
	self.Maxs         = Vector(16, 16, 16)
	self.LastFrame    = -1
	self.LastTime     = RealTime()
	self.NextBuild    = 0

	return self
end

-- Dynamic ball: moved by the physics when simulate = true.
-- strength < 0 makes a Blender-style NEGATIVE ball (carves a hole, repels others).
function META:AddBall(pos, radius, vel, strength)
	local r = radius or 10
	local ball = {
		pos        = Vector(pos or vector_origin),
		vel        = Vector(vel or vector_origin),
		radius     = r,
		baseRadius = r,
		strength   = strength or 1,
		static     = false,
	}

	local balls = self.Balls
	balls[#balls + 1] = ball

	-- stay under MaxBalls by dropping the oldest dynamic ball
	if #balls > self.MaxBalls then
		for i = 1, #balls - 1 do
			if not balls[i].static then
				table.remove(balls, i)
				break
			end
		end
	end

	self.Dirty = true
	return ball
end

-- Spawn a blob at runtime (drip, hit, projectile...). Same as AddBall.
META.Splat = META.AddBall

-- Static ball: the physics never moves it, but every other ball reacts to it.
-- To resize it yourself set ball.baseRadius (ball.radius is animated by absorb jiggle).
function META:AddStaticBall(pos, radius, strength)
	local r = radius or 10
	local ball = {
		pos        = Vector(pos or vector_origin),
		radius     = r,
		baseRadius = r,
		strength   = strength or 1,
		static     = true,
	}
	self.Balls[#self.Balls + 1] = ball
	self.Dirty = true
	return ball
end

function META:RemoveBall(ball)
	if table.RemoveByValue(self.Balls, ball) then
		self.Dirty = true
	end
end

function META:Clear()
	self.Balls = {}
	self.Dirty = true
end

function META:SetColor(col) self.Color = col end
function META:SetCellSize(size) self.CellSize = max(size, 0.5); self.Dirty = true end
function META:SetBlend(blend) self.Blend = max(blend, 1.25); self.Dirty = true end

function META:GetRenderBounds()
	return self.Mins, self.Maxs
end

function META:Remove()
	if self.Mesh and self.Mesh:IsValid() then self.Mesh:Destroy() end
	self.Mesh = nil
	self.MeshCap, self.ShrinkCount, self.LastVerts = 0, 0, 0
	self.TriCount = 0
	self.Balls = {}
	self.Verts = {}
end

-- Scratch arrays for the physics step (numbers only, no userdata in the hot loop)
local BX, BY, BZ, BVX, BVY, BVZ = {}, {}, {}, {}, {}, {}
local BAX, BAY, BAZ = {}, {}, {}
local BR, BM, BST, BPOS, BDEAD = {}, {}, {}, {}, {}

-- Kicks nearby dynamic balls away from `origin` (LOCAL space): hits, explosions, wind...
-- e.g. MB:Impulse(ent:WorldToLocal(hitPos), 300, 60)
function META:Impulse(origin, strength, range)
	local ox, oy, oz = origin:Unpack()
	local r2 = range * range
	local balls = self.Balls
	for n = 1, #balls do
		local b = balls[n]
		if not b.static and b.vel then
			local px, py, pz = b.pos:Unpack()
			local dx, dy, dz = px - ox, py - oy, pz - oz
			local d2 = dx * dx + dy * dy + dz * dz
			if d2 < r2 then
				local d = sqrt(d2)
				if d < 1e-4 then dx, dy, dz, d = 0, 0, 1, 1 end
				local s = strength * (1 - d / range) / d
				local vx, vy, vz = b.vel:Unpack()
				b.vel:SetUnpacked(vx + dx * s, vy + dy * s, vz + dz * s)
			end
		end
	end
end

-- Goo physics: every ball interacts with every other ball (static ones never move).
--   too close  -> repulsion (balls don't collapse into each other)
--   mid range  -> cohesion that fades to zero at `reach` (stretch, bridge, snap off)
--   neighbours -> viscosity (they drag each other's velocity together)
-- glx/gly/glz = gravity in the entity's LOCAL space.
function META:Step(dt, glx, gly, glz)
	local balls = self.Balls
	local n = #balls
	if n == 0 or dt <= 0 then return end

	local reachK, overlap = self.Reach, self.Overlap
	local cohesion, repulsion, viscosity = self.Cohesion, self.Repulsion, self.Viscosity
	local maxSpeed2 = self.MaxSpeed * self.MaxSpeed
	local maxSpeed = self.MaxSpeed
	local attr, cont = self.Attraction, self.Container
	local floorZ, floorOff, bounce, fric = self.FloorZ, self.FloorOffset, self.Bounce, self.FloorFriction

	-- load state
	for i = 1, n do
		local b = balls[i]
		BX[i], BY[i], BZ[i] = b.pos:Unpack()
		if b.vel then
			BVX[i], BVY[i], BVZ[i] = b.vel:Unpack()
		else
			BVX[i], BVY[i], BVZ[i] = 0, 0, 0
		end
		local r = b.radius
		BR[i] = r
		BM[i] = r * r * r
		BST[i] = b.static
		BPOS[i] = b.strength > 0
		BDEAD[i] = false
	end

	local steps = min(self.MaxSubSteps, max(1, ceil(dt / self.SubStep)))
	local h = dt / steps
	local damp = max(0, 1 - self.Damping * h)

	for _ = 1, steps do
		for i = 1, n do BAX[i], BAY[i], BAZ[i] = glx, gly, glz end

		-- pair forces
		for i = 1, n - 1 do
			local xi, yi, zi, ri, si = BX[i], BY[i], BZ[i], BR[i], BST[i]
			for j = i + 1, n do
				local sj = BST[j]
				if not (si and sj) then
					local dx, dy, dz = BX[j] - xi, BY[j] - yi, BZ[j] - zi
					local rs = ri + BR[j]
					local reach = rs * reachK
					local d2 = dx * dx + dy * dy + dz * dz
					if d2 < reach * reach then
						local d = sqrt(d2)
						if d > 1e-4 then
							local inv = 1 / d
							dx, dy, dz = dx * inv, dy * inv, dz * inv
						else
							dx, dy, dz, d = 0, 0, 1, 1e-4
						end

						local rest = rs * overlap
						local f
						if d < rest then
							f = -repulsion * (rest - d) / rest
						else
							local t = (d - rest) / (reach - rest)
							f = cohesion * 4 * t * (1 - t)
							if not (BPOS[i] and BPOS[j]) then f = -f end -- negative balls repel
						end

						-- inverse-mass weights (static = infinite mass)
						local wi, wj
						if si then
							wi, wj = 1, 0
						elseif sj then
							wi, wj = 0, 1
						else
							local mi, mj = BM[i], BM[j]
							wi = mi / (mi + mj)
							wj = 1 - wi
						end

						local k = viscosity * (1 - d / reach)
						local ex = dx * f + (BVX[j] - BVX[i]) * k
						local ey = dy * f + (BVY[j] - BVY[i]) * k
						local ez = dz * f + (BVZ[j] - BVZ[i]) * k

						local ai, aj = 2 * wj, 2 * wi
						BAX[i] = BAX[i] + ex * ai
						BAY[i] = BAY[i] + ey * ai
						BAZ[i] = BAZ[i] + ez * ai
						BAX[j] = BAX[j] - ex * aj
						BAY[j] = BAY[j] - ey * aj
						BAZ[j] = BAZ[j] - ez * aj
					end
				end
			end
		end

		-- integrate
		for i = 1, n do
			if not BST[i] then
				local x, y, z = BX[i], BY[i], BZ[i]
				local vx = (BVX[i] + BAX[i] * h) * damp
				local vy = (BVY[i] + BAY[i] * h) * damp
				local vz = (BVZ[i] + BAZ[i] * h) * damp

				if attr > 0 then
					local f = attr * h
					vx, vy, vz = vx - x * f, vy - y * f, vz - z * f
				end

				local sp2 = vx * vx + vy * vy + vz * vz
				if sp2 > maxSpeed2 then
					local s = maxSpeed / sqrt(sp2)
					vx, vy, vz = vx * s, vy * s, vz * s
				end

				x, y, z = x + vx * h, y + vy * h, z + vz * h
				local r = BR[i]

				if cont then
					local lim = max(cont - r, 0.01)
					local l2 = x * x + y * y + z * z
					if l2 > lim * lim then
						local inv = 1 / sqrt(l2)
						local nx, ny, nz = x * inv, y * inv, z * inv
						x, y, z = nx * lim, ny * lim, nz * lim
						local vn = vx * nx + vy * ny + vz * nz
						if vn > 0 then
							vx, vy, vz = vx - 2 * vn * nx, vy - 2 * vn * ny, vz - 2 * vn * nz
						end
					end
				end

				if floorZ then
					local minz = floorZ + r * floorOff
					if z < minz then
						z = minz
						if vz < 0 then vz = -vz * bounce end
						local ff = max(0, 1 - fric * h)
						vx, vy = vx * ff, vy * ff
					end
				end

				BX[i], BY[i], BZ[i] = x, y, z
				BVX[i], BVY[i], BVZ[i] = vx, vy, vz
			end
		end
	end

	-- absorb: a static ball swallows dynamic balls that reach its core and jiggles
	if self.Absorb then
		local ad = self.AbsorbDistance
		for i = 1, n do
			if not BST[i] and BPOS[i] then
				for j = 1, n do
					if BST[j] and BR[j] > BR[i] then
						local dx, dy, dz = BX[j] - BX[i], BY[j] - BY[i], BZ[j] - BZ[i]
						local lim = BR[j] * ad
						if dx * dx + dy * dy + dz * dz < lim * lim then
							BDEAD[i] = true
							local sb = balls[j]
							sb._rv = (sb._rv or 0) + BR[i] * self.AbsorbKick
							break
						end
					end
				end
			end
		end
	end

	-- static balls spring back to their base radius (the jiggle)
	for i = 1, n do
		local b = balls[i]
		local rv = b._rv
		if rv then
			local base, r = b.baseRadius or b.radius, b.radius
			rv = rv + (-self.PulseStiffness * (r - base) - self.PulseDamping * rv) * dt
			r = r + rv * dt
			if math.abs(r - base) < 0.01 and math.abs(rv) < 0.05 then
				b.radius, b._rv = base, nil
			else
				b.radius, b._rv = r, rv
			end
		end
	end

	-- write back
	for i = 1, n do
		if not BST[i] then
			local b = balls[i]
			if not b.vel then b.vel = Vector() end
			b.pos:SetUnpacked(BX[i], BY[i], BZ[i])
			b.vel:SetUnpacked(BVX[i], BVY[i], BVZ[i])
		end
	end

	for i = n, 1, -1 do
		if BDEAD[i] then
			table.remove(balls, i)
			self.Dirty = true
		end
	end
end

-- Did any ball change since the last build?
function META:IsDirty()
	if self.Dirty then return true end
	local eps = self.MoveEpsilon
	local balls = self.Balls
	for n = 1, #balls do
		local b = balls[n]
		local p = b.pos
		local x, y, z = p:Unpack()
		if not b._sx
			or math.abs(x - b._sx) > eps or math.abs(y - b._sy) > eps or math.abs(z - b._sz) > eps
			or b._sr ~= b.radius or b._ss ~= b.strength then
			return true
		end
	end
	return false
end

function META:Rebuild()
	self.Dirty = false

	local balls = self.Balls
	local nBalls = #balls
	if nBalls == 0 then
		self.TriCount = 0
		return
	end

	local cell = self.CellSize
	local invCell = 1 / cell
	local k = self.Blend
	local T = (1 - 1 / (k * k)) ^ 3 -- iso level: a lone ball's surface sits at its radius
	local pad = 2

	-- bounds of all kernels
	local minx, miny, minz = math.huge, math.huge, math.huge
	local maxx, maxy, maxz = -math.huge, -math.huge, -math.huge
	local cost = 0
	for n = 1, nBalls do
		local b = balls[n]
		local x, y, z = b.pos:Unpack()
		local r = b.radius * k
		cost = cost + r * r * r
		if x - r < minx then minx = x - r end
		if y - r < miny then miny = y - r end
		if z - r < minz then minz = z - r end
		if x + r > maxx then maxx = x + r end
		if y + r > maxy then maxy = y + r end
		if z + r > maxz then maxz = z + r end
	end

	-- keep the work bounded: if the field would need too many cells, coarsen the grid
	-- (on a 1.2^n ladder so the grid doesn't change size every frame)
	local cells = 4.19 * cost / (cell * cell * cell)
	if cells > self.MaxCells then
		local f = (cells / self.MaxCells) ^ (1 / 3)
		f = 1.2 ^ ceil(math.log(f) / math.log(1.2))
		cell = cell * f
		invCell = 1 / cell
	end

	-- grid origin snapped to the cell size so the surface doesn't "swim"
	local gi, gj, gk = floor(minx * invCell) - pad, floor(miny * invCell) - pad, floor(minz * invCell) - pad
	local ox, oy, oz = gi * cell, gj * cell, gk * cell
	local nx = ceil(maxx * invCell) + pad - gi + 1
	local ny = ceil(maxy * invCell) + pad - gj + 1
	local nz = ceil(maxz * invCell) + pad - gk + 1

	local sy, sz = nx, nx * ny
	g_sy, g_sz = sy, sz
	g_ox, g_oy, g_oz, g_cell, g_T = ox, oy, oz, cell, T
	g_vc, g_ck, g_tc = 0, 0, 0
	g_maxTris = self.MaxTris

	self.Mins:SetUnpacked(minx, miny, minz)
	self.Maxs:SetUnpacked(maxx, maxy, maxz)

	-- 1) splat kernels into the sparse field
	local tc = 0
	for n = 1, nBalls do
		local b = balls[n]
		local bx, by, bz = b.pos:Unpack()
		local px, py, pz = bx - ox, by - oy, bz - oz
		local R = b.radius * k
		local R2 = R * R
		local invR2 = 1 / R2
		local s = b.strength

		local i0, i1 = max(0, ceil((px - R) * invCell)), min(nx - 1, floor((px + R) * invCell))
		local j0, j1 = max(0, ceil((py - R) * invCell)), min(ny - 1, floor((py + R) * invCell))
		local k0, k1 = max(0, ceil((pz - R) * invCell)), min(nz - 1, floor((pz + R) * invCell))

		for kk = k0, k1 do
			local dz = kk * cell - pz
			local dz2 = dz * dz
			if dz2 < R2 then
				for jj = j0, j1 do
					local dy = jj * cell - py
					local dyz = dy * dy + dz2
					if dyz < R2 then
						local base = jj * sy + kk * sz + 1
						for ii = i0, i1 do
							local dx = ii * cell - px
							local d2 = (dx * dx + dyz) * invR2
							if d2 < 1 then
								local t = 1 - d2
								local w = t * t * t * s
								local idx = base + ii
								local cur = field[idx]
								if cur then
									field[idx] = cur + w
								else
									field[idx] = w
									tc = tc + 1
									touched[tc] = idx
								end
							end
						end
					end
				end
			end
		end

		-- snapshot for dirty detection
		b._sx, b._sy, b._sz, b._sr, b._ss = bx, by, bz, b.radius, b.strength
	end

	-- 2) collect corners inside the surface
	local ic = 0
	for n = 1, tc do
		local idx = touched[n]
		if field[idx] >= T then
			ic = ic + 1
			inside[ic] = idx
		end
	end

	-- 3) every crossing edge has exactly one inside endpoint -> one quad per edge
	for n = 1, ic do
		local idx = inside[n]

		-- X edges
		if (field[idx + 1] or 0) < T then
			emitQuad(idx, idx - sy, idx - sy - sz, idx - sz)
		end
		if (field[idx - 1] or 0) < T then
			local cm = idx - 1
			emitQuad(cm, cm - sy, cm - sy - sz, cm - sz)
		end
		-- Y edges
		if (field[idx + sy] or 0) < T then
			emitQuad(idx, idx - sz, idx - sz - 1, idx - 1)
		end
		if (field[idx - sy] or 0) < T then
			local cm = idx - sy
			emitQuad(cm, cm - sz, cm - sz - 1, cm - 1)
		end
		-- Z edges
		if (field[idx + sz] or 0) < T then
			emitQuad(idx, idx - 1, idx - 1 - sy, idx - sy)
		end
		if (field[idx - sz] or 0) < T then
			local cm = idx - sz
			emitQuad(cm, cm - 1, cm - 1 - sy, cm - sy)
		end
	end

	-- 4) clear scratch (only what we touched)
	for n = 1, tc do field[touched[n]] = nil end
	for n = 1, g_ck do cellVert[cellKeys[n]] = nil end

	-- 5) upload
	local triVerts = g_tc * 3
	self.TriCount = g_tc
	if g_tc == 0 then return end

	for v = 1, g_vc do
		local p = pool[v]
		if not p then
			p = { pos = Vector(), normal = Vector(), u = 0, v = 0 }
			pool[v] = p
		end
		p.pos:SetUnpacked(VX[v], VY[v], VZ[v])
		p.normal:SetUnpacked(NX[v], NY[v], NZ[v])
		p.u = VX[v] * 0.02
		p.v = VZ[v] * 0.02
	end

	-- The IMesh always holds `cap` triangles (unused ones are degenerate), so its
	-- vertex count stays constant and it is almost never recreated. Creating and
	-- destroying IMeshes every frame leaks GPU buffers and eventually crashes.
	local need = g_tc
	local cap = self.MeshCap
	local mesh = self.Mesh
	local valid = mesh and mesh:IsValid()

	if not valid or need > cap or (need * 8 < cap and cap > 256 and self.ShrinkCount > 90) then
		cap = 128
		while cap < need do cap = cap * 2 end
		if cap > self.MaxTris then cap = self.MaxTris end

		if valid then mesh:Destroy() end
		mesh = Mesh()
		self.Mesh, self.MeshCap, self.ShrinkCount = mesh, cap, 0
		self.LastVerts = 0

		local pad = self.Verts
		for q = 1, cap * 3 do pad[q] = DEGENERATE end
		for q = cap * 3 + 1, #pad do pad[q] = nil end
	elseif need * 8 < cap then
		self.ShrinkCount = self.ShrinkCount + 1
	else
		self.ShrinkCount = 0
	end

	local verts = self.Verts
	for q = 1, triVerts do verts[q] = pool[TI[q]] end
	for q = triVerts + 1, self.LastVerts do verts[q] = DEGENERATE end
	self.LastVerts = triVerts

	mesh:BuildFromTriangles(verts)
end

-- Runs once per frame no matter how many times Draw is called (shadows, etc.)
function META:Update(ang)
	local frame = FrameNumber()
	if frame == self.LastFrame then return end
	self.LastFrame = frame

	local now = RealTime()
	local dt = min(now - self.LastTime, 0.1)
	self.LastTime = now

	if self.Simulate then
		local glx, gly, glz = 0, 0, 0
		local g = self.Gravity
		if g ~= 0 then
			-- world gravity -> entity local space, so goo always falls down
			self.GravVec:SetUnpacked(0, 0, -g)
			local lg = WorldToLocal(self.GravVec, angle_zero, vector_origin, ang or angle_zero)
			glx, gly, glz = lg:Unpack()
		end
		self:Step(dt, glx, gly, glz)
	end

	if self.UpdateRate > 0 and now < self.NextBuild then return end
	if self:IsDirty() then
		self:Rebuild()
		if self.UpdateRate > 0 then self.NextBuild = now + 1 / self.UpdateRate end
	end
end

-- Draws the cached mesh only (never updates or rebuilds). pos/ang = world transform.
function META:Render(pos, ang)
	local mesh = self.Mesh
	if not mesh or self.TriCount <= 0 or not mesh:IsValid() then return end

	local m = self.Matrix
	m:Identity()
	m:SetTranslation(pos)
	m:SetAngles(ang)

	local c = self.Color
	render.SetMaterial(self.Material)
	render.SetColorModulation(c.r / 255, c.g / 255, c.b / 255)
	cam.PushModelMatrix(m)
		-- pcall: an error here must never leave the matrix stack unbalanced
		pcall(mesh.Draw, mesh)
	cam.PopModelMatrix()
	render.SetColorModulation(1, 1, 1)
end

-- pos / ang = world position and angles of the entity the balls are relative to
function META:Draw(pos, ang)
	self:Update(ang)
	self:Render(pos, ang)
end


-------------------------------------------------------------------------------
-- SHARED BLOB MANAGER: one blob per entity, blobs that get close merge
--
--	function ENT:Initialize()
--		if CLIENT then
--			self.Blob = Metaballs.AddBlob(self, 40, self:OBBCenter()) -- ent, radius, local offset
--		end
--	end
--	function ENT:OnRemove()
--		if CLIENT then Metaballs.RemoveBlob(self.Blob) end
--	end
--
-- That's all: no Draw code needed. The blob follows the entity, and every frame
-- the manager groups blobs whose fields touch into clusters and draws ONE smooth
-- mesh per cluster (world space). Blobs that are far apart stay separate; bring
-- them close and they bridge into one shape, pull them apart and they split.
--
-- The returned blob is a plain table you can tweak live:
--	blob.radius = 50            -- animate the size
--	blob.strength = -1          -- negative blob: carves a hole in neighbours
--	blob.color = Color(255, 80, 80)
-- Metaballs.Configure({ cellSize = 3, blend = 2.2, budgetMs = 3 }) changes the
-- global settings (rebuilds everything). Console: metaballs_stats
--
-- Performance / safety design:
--  * meshes have a fixed vertex count and are pooled (no per-frame Mesh()/Destroy())
--  * rebuilds run under a per-frame time budget, oldest shape first: under load
--    shapes lag a little instead of the framerate dropping
--  * huge clusters automatically use coarser cells (maxCells), far ones too (lodDistance)
--  * invalid positions / radii are ignored, draw errors can't unbalance render state
-------------------------------------------------------------------------------
local DEFAULTS = {
	cellSize        = 4,        -- grid resolution (units). Smaller = smoother, slower
	blend           = 2,        -- field reach multiplier (bigger = gooier bridges)
	color           = Color(60, 140, 255),
	material        = nil,      -- nil = Metaballs.DefaultMaterial
	maxTris         = 10000,    -- per cluster (hard limit 10900)
	moveEpsilon     = 0.1,      -- ignore movement smaller than this (units)
	maxCells        = 50000,    -- field cells per cluster; bigger clusters get coarser cells
	budgetMs        = 2,        -- rebuild time budget per frame (at least 1 rebuild always runs)
	lodDistance     = 1200,     -- cells are 1.5x coarser beyond this distance, 2x beyond double
	maxDrawDistance = 4000,
	lighting        = true,     -- light the world-space mesh from the map's lightmap
	lightBoost      = 1.4,
}

Metaballs.Blobs     = Metaballs.Blobs or {}
Metaballs.Clusters  = Metaballs.Clusters or {}
Metaballs.FreeInsts = Metaballs.FreeInsts or {}
Metaballs.Settings  = Metaballs.Settings or {}
Metaballs.Stats     = Metaballs.Stats or {}
for key, v in pairs(DEFAULTS) do
	if Metaballs.Settings[key] == nil then Metaballs.Settings[key] = v end
end

local blobSeq = 0
for _, b in ipairs(Metaballs.Blobs) do blobSeq = max(blobSeq, b.id) end

local function destroyAllClusters()
	for key, inst in pairs(Metaballs.Clusters) do
		inst:Remove()
		Metaballs.Clusters[key] = nil
	end
	local free = Metaballs.FreeInsts
	for i = #free, 1, -1 do
		free[i]:Remove()
		free[i] = nil
	end
end

function Metaballs.Configure(tbl)
	table.Merge(Metaballs.Settings, tbl)
	destroyAllClusters()
end

local function updateBlobPos(blob)
	local ent = blob.ent
	local p = blob.offset and ent:LocalToWorld(blob.offset) or ent:GetPos()
	local x, y, z = p:Unpack()
	blob.pos:SetUnpacked(x, y, z)
	return x, y, z
end

function Metaballs.AddBlob(ent, radius, offset, color)
	blobSeq = blobSeq + 1
	local r = radius or 20
	local blob = {
		id         = blobSeq,
		ent        = ent,
		offset     = offset and Vector(offset) or nil, -- local to the entity
		pos        = Vector(),                         -- world position (updated every frame)
		radius     = r,
		baseRadius = r,
		strength   = 1,
		static     = true,
		color      = color,
	}
	updateBlobPos(blob)
	table.insert(Metaballs.Blobs, blob)
	return blob
end

function Metaballs.RemoveBlob(blob)
	if blob then table.RemoveByValue(Metaballs.Blobs, blob) end
end

-- instance pool: meshes are reused instead of being created/destroyed as clusters come and go
local function acquireInstance(S, k)
	local inst = table.remove(Metaballs.FreeInsts)
	if not inst then
		inst = Metaballs.New({
			cellSize   = S.cellSize,
			blend      = k,
			updateRate = 0,
			maxTris    = S.maxTris,
			color      = Color(S.color.r, S.color.g, S.color.b),
		})
		inst._ids = {}
	end
	inst.Blend       = k
	inst.MoveEpsilon = S.moveEpsilon
	inst.MaxCells    = S.maxCells
	inst.Material    = S.material or Metaballs.DefaultMaterial
	inst.TriCount    = 0 -- nothing to draw until it has been built
	inst.Dirty       = true
	inst._n          = 0
	return inst
end

local function releaseInstance(inst)
	local balls, ids = inst.Balls, inst._ids
	for m = #balls, 1, -1 do balls[m] = nil end
	for m = #ids, 1, -1 do ids[m] = nil end
	inst._n = 0
	inst.TriCount = 0

	local free = Metaballs.FreeInsts
	if #free < 6 then
		free[#free + 1] = inst
	else
		inst:Remove()
	end
end

-- scratch for clustering
local act, px, py, pz, sup = {}, {}, {}, {}, {}
local parent, groupCount, groupPool = {}, {}, {}
local drawList, drawCount = {}, 0
local lastFrame = -1

local function find(i)
	local r = i
	while parent[r] ~= r do r = parent[r] end
	while parent[i] ~= r do
		local nxt = parent[i]
		parent[i] = r
		i = nxt
	end
	return r
end

local function resetScratch()
	for key in pairs(field) do field[key] = nil end
	for key in pairs(cellVert) do cellVert[key] = nil end
end

-- Once per frame: refresh blob positions, group touching blobs, rebuild meshes within budget
function Metaballs.Think()
	local frame = FrameNumber()
	if frame == lastFrame then return end
	lastFrame = frame

	local t0 = SysTime()
	local S = Metaballs.Settings
	local k = max(S.blend, 1.25)
	local blobs, clusters = Metaballs.Blobs, Metaballs.Clusters
	local ex, ey, ez = EyePos():Unpack()
	local maxD, lodD = S.maxDrawDistance, S.lodDistance

	for i = #blobs, 1, -1 do
		if not IsValid(blobs[i].ent) then table.remove(blobs, i) end
	end

	-- live blobs (skip dormant entities and invalid positions / radii)
	local n = 0
	for i = 1, #blobs do
		local b = blobs[i]
		if not b.ent:IsDormant() then
			local x, y, z = updateBlobPos(b)
			if (x - x) == 0 and (y - y) == 0 and (z - z) == 0 and b.radius > 0.5 then
				n = n + 1
				act[n] = b
				px[n], py[n], pz[n] = x, y, z
				sup[n] = b.radius * k
			end
		end
	end

	-- union-find: two blobs belong together when their field supports overlap
	for i = 1, n do parent[i] = i; groupCount[i] = 0 end
	for i = 1, n - 1 do
		local xi, yi, zi, si = px[i], py[i], pz[i], sup[i]
		for j = i + 1, n do
			local lim = si + sup[j]
			local dx, dy, dz = px[j] - xi, py[j] - yi, pz[j] - zi
			if dx * dx + dy * dy + dz * dz < lim * lim then
				local ri, rj = find(i), find(j)
				if ri < rj then parent[rj] = ri elseif rj < ri then parent[ri] = rj end
			end
		end
	end

	for i = 1, n do
		local r = find(i)
		local c = groupCount[r] + 1
		groupCount[r] = c
		local g = groupPool[r]
		if not g then g = {}; groupPool[r] = g end
		g[c] = act[i]
	end

	-- one persistent mesh instance per cluster (keyed by its oldest blob)
	local dc = 0
	for r = 1, n do
		local cnt = groupCount[r]
		if cnt > 0 then
			local g = groupPool[r]
			local key = g[1].id
			local inst = clusters[key]
			if not inst then
				inst = acquireInstance(S, k)
				clusters[key] = inst
			end
			inst._seen = frame

			-- membership (changed membership forces a rebuild)
			local balls, ids = inst.Balls, inst._ids
			local changed = inst._n ~= cnt
			local sx, sy, sz, cr, cg, cb = 0, 0, 0, 0, 0, 0
			for m = 1, cnt do
				local b = g[m]
				if ids[m] ~= b.id then changed = true; ids[m] = b.id end
				balls[m] = b
				local x, y, z = b.pos:Unpack()
				sx, sy, sz = sx + x, sy + y, sz + z
				local c = b.color or S.color
				cr, cg, cb = cr + c.r, cg + c.g, cb + c.b
			end
			for m = cnt + 1, inst._n do balls[m] = nil; ids[m] = nil end
			inst._n = cnt
			if changed then inst.Dirty = true end

			local col = inst.Color
			col.r, col.g, col.b = cr / cnt, cg / cnt, cb / cnt

			-- bounding sphere
			local cx, cy, cz = sx / cnt, sy / cnt, sz / cnt
			local rad = 0
			for m = 1, cnt do
				local b = g[m]
				local x, y, z = b.pos:Unpack()
				local dx, dy, dz = x - cx, y - cy, z - cz
				local d = sqrt(dx * dx + dy * dy + dz * dz) + b.radius * k
				if d > rad then rad = d end
			end
			inst._cx, inst._cy, inst._cz, inst._cr = cx, cy, cz, rad

			-- distance: skip rebuilds of far clusters, coarser cells (LOD) for distant ones
			local dx, dy, dz = cx - ex, cy - ey, cz - ez
			local dist = max(sqrt(dx * dx + dy * dy + dz * dz) - rad, 0)
			inst._visible = dist < maxD
			local lod = 1
			if dist > lodD * 2 then lod = 2 elseif dist > lodD then lod = 1.5 end
			local cs = S.cellSize * lod
			if inst.CellSize ~= cs then
				inst.CellSize = cs
				inst.Dirty = true
			end

			dc = dc + 1
			drawList[dc] = inst
		end
	end
	drawCount = dc

	-- clusters that no longer exist go back to the pool
	for key, inst in pairs(clusters) do
		if inst._seen ~= frame then
			releaseInstance(inst)
			clusters[key] = nil
		end
	end

	-- rebuild what changed, never-built first and then the stalest, until the budget is spent
	for i = 1, dc do
		local inst = drawList[i]
		inst._needs = inst._visible and inst:IsDirty()
	end

	local budget = S.budgetMs * 0.001
	local now = RealTime()
	local rebuilds = 0
	while true do
		local best, bestScore
		for i = 1, dc do
			local inst = drawList[i]
			if inst._needs then
				local score = (inst.TriCount == 0) and -1 or (inst._lastBuild or 0)
				if not best or score < bestScore then best, bestScore = inst, score end
			end
		end
		if not best then break end

		-- a Lua error mid-rebuild must not leave stale scratch data behind
		local ok, err = pcall(best.Rebuild, best)
		if not ok then
			resetScratch()
			best.Dirty = false
			if not best._errored then
				best._errored = true
				ErrorNoHalt("[Metaballs] rebuild error: " .. tostring(err) .. "\n")
			end
		end
		best._needs = false
		best._lastBuild = now
		rebuilds = rebuilds + 1

		if SysTime() - t0 > budget then break end
	end

	local st = Metaballs.Stats
	st.blobs, st.clusters, st.rebuilds = n, dc, rebuilds
	st.thinkMs = (SysTime() - t0) * 1000
	st.pooled = #Metaballs.FreeInsts
end

local lightPos = Vector()

local function setupLighting(cx, cy, cz, boost)
	lightPos:SetUnpacked(cx, cy, cz)
	local r, g, b = render.GetLightColor(lightPos):Unpack()
	r, g, b = min(max(r, 0.1) * boost, 1), min(max(g, 0.1) * boost, 1), min(max(b, 0.1) * boost, 1)
	render.SuppressEngineLighting(true)
	render.SetModelLighting(BOX_TOP,    r * 1.2,  g * 1.2,  b * 1.2)
	render.SetModelLighting(BOX_FRONT,  r * 0.85, g * 0.85, b * 0.85)
	render.SetModelLighting(BOX_BACK,   r * 0.85, g * 0.85, b * 0.85)
	render.SetModelLighting(BOX_LEFT,   r * 0.85, g * 0.85, b * 0.85)
	render.SetModelLighting(BOX_RIGHT,  r * 0.85, g * 0.85, b * 0.85)
	render.SetModelLighting(BOX_BOTTOM, r * 0.45, g * 0.45, b * 0.45)
end

hook.Add("PostDrawOpaqueRenderables", "Metaballs_DrawBlobs", function(bDepth, bSkybox)
	if bDepth or bSkybox then return end

	Metaballs.Think()
	if drawCount == 0 then return end

	local S = Metaballs.Settings
	local ex, ey, ez = EyePos():Unpack()
	local fx, fy, fz = EyeVector():Unpack()
	local maxD = S.maxDrawDistance
	local lit, boost = S.lighting, S.lightBoost

	for i = 1, drawCount do
		local inst = drawList[i]
		local cx, cy, cz, cr = inst._cx, inst._cy, inst._cz, inst._cr
		local dx, dy, dz = cx - ex, cy - ey, cz - ez
		local lim = maxD + cr

		-- distance + behind-the-camera culling
		if dx * dx + dy * dy + dz * dz < lim * lim and (dx * fx + dy * fy + dz * fz) > -cr then
			if lit then setupLighting(cx, cy, cz, boost) end
			inst:Render(vector_origin, angle_zero)
			if lit then render.SuppressEngineLighting(false) end
		end
	end
end)

hook.Add("ShutDown", "Metaballs_Cleanup", destroyAllClusters)

concommand.Add("metaballs_stats", function()
	local st = Metaballs.Stats
	print(string.format("[Metaballs] blobs=%s clusters=%s rebuilds(last frame)=%s think=%.2fms pooled meshes=%s",
		tostring(st.blobs), tostring(st.clusters), tostring(st.rebuilds), st.thinkMs or 0, tostring(st.pooled)))
end)

-- hot-reload friendly: drop stale meshes when this file is re-run
destroyAllClusters()