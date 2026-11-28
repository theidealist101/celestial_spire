---@diagnostic disable-next-line: deprecated
local exp, log, atan, sin, floor, sqrt, abs, min, sign, max = math.exp, math.log, math.atan2, math.sin, math.floor, math.sqrt, math.abs, math.min, math.sign, math.max

local VOID_END = -32
local CLOUDLANDS_START = 0
local CLOUDLANDS_END = 16
local CLOUDLANDS_SCALE = 0.005
local CLOUDLANDS_NOISE_SCALE = 10
local CLOUDLANDS_NOISE_OFFSET = -1.5
local ISLANDS = 30
local ISLANDS_CHESTS = 6
local ISLANDS_NOISE_SCALE = 6
local ISLANDS_NOISE_OFFSET = 0
local PARTHENON_PILLAR_HEIGHT = 30
local PARTHENON_PILLAR_WIDTH = 3
local PARTHENON_PILLAR_GAP = 10
local PARTHENON_PILLAR_PERIOD = PARTHENON_PILLAR_GAP+PARTHENON_PILLAR_WIDTH
local PARTHENON_MARGIN = 4
local PARTHENON_FLOOR = 18
local PARTHENON_NOISE_SCALE = 70
local PARTHENON_NOISE_OFFSET = PARTHENON_FLOOR+PARTHENON_PILLAR_HEIGHT*0.5+10
local SPIRE_ATRIUM = CLOUDLANDS_END-2
local SPIRE_START = 48
local SPIRE_BOSS_START = 512
local SPIRE_END = 1024
local SPIRE_SEGMENT_HEIGHT = 16
local SPIRE_ROOM_HEIGHT = 4

local function pos_in_box(pos, minp, maxp)
    return pos.x >= minp.x and pos.x <= maxp.x
    and pos.y >= minp.y and pos.y <= maxp.y
    and pos.z >= minp.z and pos.z <= maxp.z
end

local function clamp_chunk_pos(pos, size)
    local height
    if pos.z then
        pos = vector2.new(pos.x, pos.z)
        height = pos.y
    end
    pos = vector2.copy(pos)
    size = size*0.5
    for c = 1, 2 do
        local chunkpos = floor(pos[c]*0.0125+0.4)*80+7.5
        pos[c] = min(max(pos[c], chunkpos-39+size), chunkpos+39-size)
    end
    if height then
        pos = vector.new(pos.x, height, pos.y)
    end
    return pos
end

-- Getting density of clouds in the Cloudlands

local cloudlands_densities_v = {}
local function cloudlands_density_v(y)
    local out = cloudlands_densities_v[y]
    if not out then
        local ry = (y-CLOUDLANDS_START)/(CLOUDLANDS_END-CLOUDLANDS_START) --remaps start and end to 0 and 1
        out = -0.5*(3*ry-1.5)^2
        cloudlands_densities_v[y] = out
    end
    return out
end

local unpi = 0.5/math.pi

local function cloudlands_density_h(x, z)
    x = x*CLOUDLANDS_SCALE
    z = z*CLOUDLANDS_SCALE
    local dist = x*x+z*z
    local dist_offset = dist+0.2
    local dist_func = 5.5*dist_offset*exp(-dist_offset)-1
    local dist_adjust = -0.1*exp(-dist)
    local angle = atan(z, x)
    local angle_skew = 5*log(dist-0.06)
    local angle_zone = angle*12+angle_skew
    local angle_func = sin(angle_zone)
    return angle_func+dist_func+dist_adjust, floor(angle_zone*unpi+0.25)%12
end

-- Height of the exterior of the Spire

local spire_heights = {}
local function spire_height(x, z)
    x = abs(x); z = abs(z)
    if not spire_heights[x] then spire_heights[x] = {} end
    local out = spire_heights[x][z]
    if not out then
        local dist = sqrt(x*x+z*z)
        out = -1600*log(dist*0.0625-0.5)
        if out ~= out then out = 100000 end
        spire_heights[x][z] = out
    end
    return min(out, SPIRE_END)
end

-- Generating starting island

local rand = PcgRandom(core.get_mapgen_setting("seed"))

local airjump_angle = rand:next(1, 100)*0.02*math.pi
local airjump_ruins = clamp_chunk_pos(vector2.round(vector2.from_angle(airjump_angle)*500), 40)
local nest_pos = clamp_chunk_pos(vector2.round(airjump_ruins+vector2.from_angle(rand:next(1, 100)*0.02*math.pi)*40), 16)
-- this has to be first so other scripts can easily figure it out themselves

local islands = {}
islands[airjump_ruins] = {radius=40, unradius=1/40}

airjump_ruins = vector.new(airjump_ruins.x, CLOUDLANDS_END-6, airjump_ruins.y)
nest_pos = vector.new(nest_pos.x, CLOUDLANDS_END, nest_pos.y)

local aer_ruins = {}
aer_ruins[airjump_ruins] = "airjump_ruins"
aer_ruins[nest_pos] = "nest"

-- Generating the harpy queen arena

local parthenon_pos = vector2.round(vector2.from_angle(airjump_angle+rand:next(30, 70)*0.02*math.pi)*400)

local parthenon_w = rand:next(3, 6)
local parthenon_l = 9-parthenon_w
local parthenon_size = vector2.new(
    parthenon_w*PARTHENON_PILLAR_PERIOD+PARTHENON_PILLAR_WIDTH+PARTHENON_MARGIN*2-1,
    parthenon_l*PARTHENON_PILLAR_PERIOD+PARTHENON_PILLAR_WIDTH+PARTHENON_MARGIN*2-1
)
local parthenon_minp = vector2.round(parthenon_pos-0.5*parthenon_size)
local parthenon_maxp = parthenon_minp+parthenon_size
local parthenon_base = rand:next(7, 10)
local parthenon_frieze = PARTHENON_PILLAR_HEIGHT+rand:next(4, 6)

local function within_parthenon(x, z)
    return x >= parthenon_minp.x and x <= parthenon_maxp.x
    and z >= parthenon_minp.y and z <= parthenon_maxp.y
end

local function get_parthenon_margin(x, z)
    local out, dir = z-parthenon_minp.y, 0
    local corner = false
    local dirs = {x-parthenon_minp.x, parthenon_maxp.y-z, parthenon_maxp.x-x}
    for i, m in ipairs(dirs) do
        if m < out then out = m; dir = i; corner = false
        elseif m == out then corner = true end
    end
    return out, dir, corner
end

local function get_parthenon_pillar(x, z)
    if min(z-parthenon_minp.y, x-parthenon_minp.x, parthenon_maxp.y-z, parthenon_maxp.x-x)
        > PARTHENON_MARGIN+PARTHENON_PILLAR_WIDTH+2 then return end
    local modx = (x-parthenon_minp.x-PARTHENON_MARGIN)%(PARTHENON_PILLAR_PERIOD)
    local modz = (z-parthenon_minp.y-PARTHENON_MARGIN)%(PARTHENON_PILLAR_PERIOD)
    if modx < PARTHENON_PILLAR_WIDTH then
        if modz < PARTHENON_PILLAR_WIDTH then return true
        elseif modz == PARTHENON_PILLAR_WIDTH then return false, 2
        elseif modz == PARTHENON_PILLAR_PERIOD-1 then return false, 0 end
    elseif modz < PARTHENON_PILLAR_WIDTH then
        if modx == PARTHENON_PILLAR_WIDTH then return false, 3
        elseif modx == PARTHENON_PILLAR_PERIOD-1 then return false, 1 end
    end
end

local c_air = core.CONTENT_AIR
local c_abricks = core.get_content_id("cs_core:aer_bricks")
local c_atile = core.get_content_id("cs_core:aer_tile")
local c_aslab = core.get_content_id("cs_core:aer_slab")
local c_astairs = core.get_content_id("cs_core:aer_stairs")
local c_asigil = core.get_content_id("cs_core:aer_sigil")
local c_apillar = core.get_content_id("cs_core:aer_pillar")
local c_aroof = core.get_content_id("cs_core:aer_roof")

local function get_parthenon_node(x, y, z)
    local rely = y-PARTHENON_FLOOR
    -- if we're below the base then don't bother
    if rely <= -parthenon_base then return

    -- if we're in the base, there's some cool decorating to do
    elseif rely <= 0 then
        local margin, fourdir, corner = get_parthenon_margin(x, z)
        local stair_height = rely-margin+1

        -- the stairs around the top of the base
        if stair_height > 0 then return
        elseif stair_height == 0 then
            if corner then return c_aslab, 0, 0.8 end
            return c_astairs, fourdir, 0.8
        end

        -- the tiled floor itself (harpy paradise)
        if rely == 0 then return c_atile end

        -- the funny patterns on the sides of the base
        if margin == 0 then
            local w, minw, maxw
            if fourdir%2 == 0 then w, minw, maxw = x, parthenon_minp.x, parthenon_maxp.x
            else w, minw, maxw = z, parthenon_minp.y, parthenon_maxp.y end
            if min(w-minw, maxw-w, rely+parthenon_base-1, -rely-2) == 1 then return c_asigil end
        end

        -- otherwise just fill it with bricks
        return c_abricks

    -- the iconic pillars
    elseif rely <= PARTHENON_PILLAR_HEIGHT then
        local pillar, fourdir = get_parthenon_pillar(x, z)
        if pillar then return (rely <= 2 or rely > PARTHENON_PILLAR_HEIGHT-3) and c_asigil or c_apillar
        elseif fourdir then
            if rely == 1 then return c_astairs, fourdir, 0.8
            elseif rely == PARTHENON_PILLAR_HEIGHT then return c_asigil, 0, 0.8
            elseif rely == PARTHENON_PILLAR_HEIGHT-1 then return c_aroof, fourdir, 0.8 end
        end

    -- whatever that thing is called on top of the pillars
    elseif rely <= parthenon_frieze then
        local margin = min(z-parthenon_minp.y, x-parthenon_minp.x, parthenon_maxp.y-z, parthenon_maxp.x-x)
        local frieze = min(rely-PARTHENON_PILLAR_HEIGHT-1, parthenon_frieze-rely)
        if frieze == 0 then
            if margin >= PARTHENON_MARGIN-1 and margin < PARTHENON_MARGIN+PARTHENON_PILLAR_WIDTH+1 then
                return c_abricks, 0, 0.8
            end
        elseif margin >= PARTHENON_MARGIN and margin < PARTHENON_MARGIN+PARTHENON_PILLAR_WIDTH then
            return frieze == 1 and c_asigil or c_atile, 0, 0.95
        end
    end

    -- we don't want cloud veins spawning inside the parthenon itself
    return c_air
end

local parthenon_radius = math.max(parthenon_w, parthenon_l)*PARTHENON_PILLAR_GAP
islands[parthenon_pos] = {radius=parthenon_radius, unradius=1/parthenon_radius}

local throne_zone = vector2.new(parthenon_size.x*0.5-15, parthenon_size.y*0.5-15)
local harpy_throne_pos = vector.new(
    parthenon_pos.x+rand:next(throne_zone.x*0.5, throne_zone.x)*(rand:next(0, 1)*2-1),
    PARTHENON_FLOOR+1,
    parthenon_pos.y+rand:next(throne_zone.y*0.5, throne_zone.y)*(rand:next(0, 1)*2-1)
)
--[[repeat
    harpy_throne_pos = vector.new(
        parthenon_pos.x+rand:next(throne_zone.x*0.5, throne_zone.x)*(rand:next(0, 1)*2-1),
        PARTHENON_FLOOR+1,
        parthenon_pos.y+rand:next(throne_zone.y*0.5, throne_zone.y)*(rand:next(0, 1)*2-1)
    )
until vector.equals(harpy_throne_pos, clamp_chunk_pos(harpy_throne_pos, 16))]]
local harpy_throne_rot = ({"90", "0", "270", "180"})[
    math.ceil(vector2.to_angle(parthenon_pos-vector2.new(harpy_throne_pos.x, harpy_throne_pos.z))*2/math.pi+2)
]

-- The ruins next to the Spire where the speargun is found

local speargun_ruins = clamp_chunk_pos(vector2.round(vector2.from_angle(rand:next(1, 100)*0.02*math.pi)*60), 10)
aer_ruins[vector.new(speargun_ruins.x, CLOUDLANDS_END, speargun_ruins.y)] = "speargun_ruins"
islands[speargun_ruins] = {radius=10, unradius=0.1}

-- Choosing types of cloud for each arm

local arms = {}
for i = 0, 11 do
    local next
    repeat next = rand:next(1, 3)
    until i == 0 or next ~= arms[i-1] and (i < 11 or next ~= arms[0])
    arms[i] = next
end

-- Getting positions for new islands that are far away from others

local function new_island_pos(minr, maxr)
    maxr = maxr or minr
    local pos
    for _ = 1, 16 do
        local new = vector2.round(vector2.from_angle(rand:next(1, 100)*0.02*math.pi)*rand:next(minr, maxr))
        for p, defs in pairs(islands) do
            if vector2.distance(p, new) < defs.radius+50 then goto continue end
        end
        pos = new
        ::continue::
    end
    return pos
end

local chests_left = ISLANDS_CHESTS
for i = 1, ISLANDS do
    local pos = new_island_pos(80, chests_left > 0 and 300 or 500)
    if pos then
        local radius = rand:next(5, 15)
        local defs = {
            radius = radius,
            unradius = 1/radius,
            campfire = pos+vector2.round(vector2.from_angle(rand:next(1, 100)*0.02*math.pi)*rand:next(0, radius*0.5))
        }
        islands[pos] = defs
        if chests_left > 0 then
            aer_ruins[vector.new(pos.x, CLOUDLANDS_END-1, pos.y)] = "chest_ruins"
            chests_left = chests_left-1
        end
    end
end

-- Why is this even a thing

local silly_island_pos = clamp_chunk_pos(new_island_pos(400, 500), 10)
silly_island_pos = vector.new(silly_island_pos.x, rand:next(CLOUDLANDS_START+4, CLOUDLANDS_END-4), silly_island_pos.y)

-- Getting density of islands

local function island_dist(x, z)
    for pos, defs in pairs(islands) do
        local dx, dy = abs(x-pos.x)*defs.unradius, abs(z-pos.y)*defs.unradius
        if dx <= 2 and dy <= 2 then
            local out = dx*dx+dy*dy
            if out <= 2 then return defs, out end
        end
    end
end

local function island_density(dist, y)
    local ry = (y-CLOUDLANDS_START)/(CLOUDLANDS_END-CLOUDLANDS_START)-0.8
    local rry = 2.5*ry*(sign(ry)*0.75+1.25)
    return 1-dist-rry*rry
end

-- Choosing Spire segments

local segschems = {"spire_hall", "spire_stairs"}

local spire_segments = {
    {vector.new(0, SPIRE_ATRIUM, 0), "spire_atrium", tostring(90*rand:next(0, 3))},
    {vector.new(0, SPIRE_START, 0), "spire_hall", "0"},
    {vector.new(0, SPIRE_START, 0), "spire_lights", "0"}
}
local spire_rooms = {}
local last_segment = "spire_hall"
local rot = "0"
local segs_in_row = 1
local last_rooms = {}

for y = SPIRE_START+SPIRE_SEGMENT_HEIGHT, SPIRE_END-SPIRE_SEGMENT_HEIGHT, SPIRE_SEGMENT_HEIGHT do
    local next = last_segment
    local next2
    if y > SPIRE_BOSS_START then
        next = "spire_hall"
    elseif y == SPIRE_BOSS_START then
        next = "maw_room"
        next2 = {vector.new(0, y, 0), "spire_lights", rot}
    elseif y == SPIRE_BOSS_START-SPIRE_SEGMENT_HEIGHT then
        next = "spire_stairs"
        if last_segment ~= "spire_stairs" then
            rot = tostring(90*rand:next(0, 3))
            next2 = {vector.new(0, y-1, 0), "spire_lights", rot}
        end
    elseif rand:next(1, 5) <= segs_in_row then
        repeat next = segschems[rand:next(1, #segschems)] until next ~= last_segment
        if next == "spire_hall" then
            next2 = {vector.new(0, y, 0), "spire_lights", rot}
        else
            rot = tostring(90*rand:next(0, 3))
            next2 = {vector.new(0, y-1, 0), "spire_lights", rot}
        end
        segs_in_row = 1
    else segs_in_row = segs_in_row+1 end
    last_segment = next
    table.insert(spire_segments, {vector.new(0, y, 0), next, rot})
    if next2 then table.insert(spire_segments, next2) end
    if next ~= "maw_room" then
        for roomy = 0, SPIRE_SEGMENT_HEIGHT-SPIRE_ROOM_HEIGHT, SPIRE_ROOM_HEIGHT do
            local slots = next == "spire_stairs" and {tostring((tonumber(rot)+360*roomy/SPIRE_SEGMENT_HEIGHT)%360)}
                or {"0", "90", "180", "270"}
            local rooms = {}
            if y < SPIRE_BOSS_START and not last_rooms[""] and rand:next(0, next == "spire_stairs" and 1 or 3) == 0 then
                table.insert(spire_rooms, {vector.new(0, y+roomy, 0), "spire_room1", slots[rand:next(1, #slots)]})
                rooms[""] = true
            end
            for _, r in ipairs(slots) do
                if not last_rooms[r] and rand:next(0, next == "spire_stairs" and 1 or y < SPIRE_BOSS_START and 2 or 3) == 0 then
                    table.insert(spire_rooms, {vector.new(0, y+roomy, 0),
                        y > SPIRE_BOSS_START and rand:next(0, 4) == 0 and "spire_room3" or "spire_room2", r})
                    rooms[r] = true
                end
            end
            last_rooms = rooms
        end
    end
end
table.insert(spire_segments, {vector.new(0, SPIRE_END, 0), "spire_top", "0"})

-- Noise params for terrain

local cloudlands_noiseparams = {}
for i = 1, 3 do
    cloudlands_noiseparams[i] = {
        scale = CLOUDLANDS_NOISE_SCALE*0.25,
        offset = CLOUDLANDS_NOISE_OFFSET,
        spread = vector.new(16, 8, 16),
        octaves = 2,
        persistence = 0.4,
        lacunarity = 1.6,
        seed = i
    }
end

local islands_noiseparams = {
    scale = ISLANDS_NOISE_SCALE*0.25,
    offset = ISLANDS_NOISE_OFFSET,
    spread = vector.new(32, 16, 32),
    octaves = 3,
    persistence = 0.4,
    lacunarity = 1.6,
    seed = 4
}

local parthenon_noiseparams = {
    scale = PARTHENON_NOISE_SCALE*0.25,
    offset = PARTHENON_NOISE_OFFSET,
    spread = vector.new(32, 32, 32),
    octaves = 3,
    seed = 5
}

-- All important content IDs

local c_cloud = core.get_content_id("cs_core:cloud")
local c_cloud2 = core.get_content_id("cs_core:cloud2")
local c_cloud3 = core.get_content_id("cs_core:cloud3")
local c_cair = core.get_content_id("cs_core:cloudlands_air")
local c_void = core.get_content_id("cs_core:void")
local c_bricks = core.get_content_id("cs_core:spire_bricks")
local c_dirt = core.get_content_id("cs_core:dirt")
local c_cdirt = core.get_content_id("cs_core:campfire_dirt")

local c_clouds = {c_cloud, c_cloud2, c_cloud3}
local modpath = core.get_modpath("cs_core")

-- Buffers for data so we don't have to keep making more 

local data, data2 = {}, {}
local noise = {}
local noise_data = {{}, {}, {}}
local island_noise
local island_noise_data = {}
local parthenon_noise
local parthenon_noise_data = {}

local test = false

-- The big function itself

core.register_on_generated(function(_, minp, maxp, seed)
    local vm, emin, emax = core.get_mapgen_object("voxelmanip")
	local area = VoxelArea:new{MinEdge=emin, MaxEdge=emax}

    local sl = maxp.y-minp.y+1
    local size2d = {x=sl, y=sl, z=1}
    local size3d = {x=sl, y=sl, z=sl}

	vm:get_data(data)
    vm:get_param2_data(data2)

    for i = 1, 3 do
        noise[i] = noise[i] or core.get_value_noise_map(cloudlands_noiseparams[i], size3d)
        noise[i]:get_3d_map_flat(minp, noise_data[i])
    end
    island_noise = island_noise or core.get_value_noise_map(islands_noiseparams, size3d)
    island_noise:get_3d_map_flat(minp, island_noise_data)
    parthenon_noise = parthenon_noise or core.get_value_noise_map(parthenon_noiseparams, size2d)
    parthenon_noise:get_2d_map_flat({x=minp.x, y=minp.z}, parthenon_noise_data)

    local rng = PcgRandom(seed)

    -- A little testing function to show the position of mapgen areas
    -- On default settings it appears that each mapgen area is an 80x80x80 mapchunk,
    -- with the central ones on each axis ranging from -32 to 47 inclusive

    if test then
        test = false
        for x = minp.x, maxp.x do for y = minp.y, maxp.y do for z = minp.z, maxp.z do
            data[area:index(x, y, z)] = c_bricks
        end end end

    -- Below the Cloudlands, place void

    elseif maxp.y < CLOUDLANDS_START then
        for y = minp.y, maxp.y do
            if y < VOID_END then
                for x = minp.x, maxp.x do for z = minp.z, maxp.z do
                    local vi = area:index(x, y, z)
                    data[vi] = c_void
                end end
            end
        end

    -- Within the Cloudlands, the fun begins

    elseif minp.y < CLOUDLANDS_END then
        for x = minp.x, maxp.x do for z = minp.z, maxp.z do
            local density_h, arm = cloudlands_density_h(x, z)
            local idefs, idist = island_dist(x, z)
            local parth = within_parthenon(x, z)
            if density_h > -1 or idist or parth then --if we're nowhere near clouds or islands, don't bother
                arm = arms[arm]
                local ni2d = sl*(z-minp.z)+x-minp.x+1
                local pheight = max(parthenon_noise_data[ni2d], PARTHENON_FLOOR+1)
                for y = minp.y, maxp.y do
                    local vi = area:index(x, y, z)
                    if data[vi] and data[vi] ~= c_air then goto continue end
                    if parth and y <= pheight then --if we're in the parthenon we can skip all the rest
                        local cid, param2, chance = get_parthenon_node(x, y, z)
                        if cid and (not chance or rng:next(0, 99) < chance*100) then
                            data[vi] = cid
                            if param2 then data2[vi] = param2 end
                            goto continue
                        end
                    end
                    local ni = sl*sl*(z-minp.z)+sl*(y-minp.y)+x-minp.x+1
                    if idist and y <= CLOUDLANDS_END then --first check if we're in an island
                        local campfire = idefs.campfire and x == idefs.campfire.x and z == idefs.campfire.y
                        local idensity = island_density(idist, y)+island_noise_data[ni]
                        if idensity >= 0 then
                            data[vi] = campfire and c_cdirt or c_dirt
                            goto continue
                        end
                    end
                    local density = density_h+cloudlands_density_v(y)
                    if density > 0 then --then check if we're in a cloud
                        density = density+noise_data[arm][ni]
                        if density > 0 then data[vi] = c_clouds[arm]; goto continue end
                    end
                    data[vi] = c_cair --otherwise, it's available for small cloud veins
                    ::continue::
                end
            end
        end end

    -- Might still have to do the top of the parthenon, it goes quite high

    elseif minp.y <= PARTHENON_FLOOR+parthenon_frieze then
        for x = minp.x, maxp.x do for z = minp.z, maxp.z do
            if within_parthenon(x, z) then
                local ni2d = sl*(z-minp.z)+x-minp.x+1
                local pheight = max(parthenon_noise_data[ni2d], PARTHENON_FLOOR+1)
                for y = minp.y, min(maxp.y, pheight) do
                    local vi = area:index(x, y, z)
                    local cid, param2, chance = get_parthenon_node(x, y, z)
                    if cid and (not chance or rng:next(0, 99) < chance*100) then
                        data[vi] = cid
                        if param2 then data2[vi] = param2 end
                    end
                end
            end
        end end
    end

    -- Fill the Spire with bricks

    if maxp.y < -300 or minp.y < SPIRE_END and minp.x < 50 and maxp.x > -50 and minp.z < 50 and maxp.z > -50 then
        for x = minp.x, maxp.x do for z = minp.z, maxp.z do
            local height = spire_height(x, z)
            if height >= minp.y then for y = minp.y, min(maxp.y, height) do
                local vi = area:index(x, y, z)
                data[vi] = c_bricks
            end end
        end end
    end

    vm:set_data(data)
    vm:set_param2_data(data2)
    core.generate_ores(vm)

    -- Ruins and spire rooms go after cloud veins, but before decorations such as grass

    for pos, name in pairs(aer_ruins) do
        if pos_in_box(pos, minp, maxp) then
            core.place_schematic_on_vmanip(vm, pos, modpath.."/schems/"..name..".mts", "0", {}, true, "place_center_x, place_center_z")
        end
    end
    for _, seg in ipairs(spire_segments) do
        if pos_in_box(seg[1], minp, maxp) then
            core.place_schematic_on_vmanip(vm, seg[1], modpath.."/schems/"..seg[2]..".mts", seg[3],
                (seg[2] == "spire_atrium" or seg[2] == "maw_room" or seg[2] == "spire_top")
                and {["cs_core:aer_bricks"]="cs_core:spire_air"} or {air="cs_core:spire_air"},
                true, "place_center_x, place_center_z")
        end
    end
    for _, seg in ipairs(spire_rooms) do
        if pos_in_box(seg[1], minp, maxp) then
            core.place_schematic_on_vmanip(vm, seg[1], modpath.."/schems/"..seg[2]..".mts", seg[3],
                {["cs_core:spire_grille"]="cs_core:spire_air", ["cs_core:aer_bricks"]="cs_core:spire_loot",
                    ["cs_core:spire_bricks"]=(seg[2] == "spire_room3" and "cs_mobs:spire_bricks_cracked" or nil)},
                true, "place_center_x, place_center_z")
        end
    end

	core.generate_decorations(vm)

    -- This stupid bitch goes after decorations, it already has grass and we don't want crates on it

    if silly_island_pos and pos_in_box(silly_island_pos, minp, maxp) then
        core.place_schematic_on_vmanip(vm, silly_island_pos, modpath.."/schems/silly_island.mts", "0", {}, true, "place_center_x, place_center_z")
    end
    if harpy_throne_pos and pos_in_box(harpy_throne_pos, minp, maxp) then
        core.place_schematic_on_vmanip(vm, harpy_throne_pos, modpath.."/schems/harpy_throne.mts", harpy_throne_rot, {}, true, "place_center_x, place_center_z")
    end

    vm:calc_lighting()
    vm:update_liquids()
end)