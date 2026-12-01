local function hq_idle(self, priority, time)
    local function func()
        time = time-self.dtime
        if time <= 0 then return true end
        if mobkit.is_queue_empty_low(self) then
            mobkit.lq_idle(self, 1)
        end
    end
    mobkit.queue_high(self, func, priority)
end

local up = vector.new(0, 1, 0)

local function hq_attack(self, priority)
    local time = math.random(3, 5)
    local function func()
        local atime = math.floor(time)
        time = time-self.dtime
        if time <= 0 then return true end
        if math.floor(time) ~= atime then
            local rot = self.object:get_rotation()
            local bomb = core.add_entity(self.object:get_pos()+mobkit.rot_to_dir(rot)*2, "cs_mobs:polyp_bomb")
            if bomb then
                local dir = vector2.random_direction()
                bomb:set_velocity(10*vector.normalize(vector.rotate(vector.new(dir.x, dir.y, 1), rot)+up*0.5))
                mobkit.make_sound(self, "belch")
            end
        end
        if mobkit.is_queue_empty_low(self) then
            mobkit.lq_idle(self, 1)
        end
    end
    mobkit.queue_high(self, func, priority)
end

local storage = core.get_mod_storage()
local polyps = core.deserialize(storage:get_string("polyps")) or {}

local function add_polyp(pos)
    pos = core.serialize(vector.round(pos))
    if table.indexof(polyps, pos) <= 0 then
        table.insert(polyps, pos)
        storage:set_string("polyps", core.serialize(polyps))
    end
end

local function remove_polyp(pos)
    pos = core.serialize(vector.round(pos))
    local index = table.indexof(polyps, pos)
    if index > 0 then
        table.remove(polyps, index)
        storage:set_string("polyps", core.serialize(polyps))
    end
end

local function polyp_in_range(pos, radius)
    for _, p in ipairs(polyps) do
        if vector.distance(core.deserialize(p), pos) <= radius then return true end
    end
end

core.register_entity("cs_mobs:polyp", {
    initial_properties = {
        physical = false,
        collide_with_objects = false,
        visual = "mesh",
        visual_size = {x=40, y=40, z=40},
        mesh = "polyp.gltf",
        textures = {"cs_mobs_tumour256.png^([fill:256x256:#ff0000^polyp256.png^[makealpha:255,255,255)^[makealpha:255,0,0"},
        use_texture_alpha = true,
        collisionbox = {-2.5, -2.5, -2, 2.5, 2.5, 2},
        selectionbox = {-2.5, -2.5, -2, 2.5, 2.5, 2}
    },
    timeout = 1500,
    buoyancy = 1,
    max_hp = 100,
    max_speed = 0,
    jump_height = 0,
    gravity = 0,
    view_range = 32,
    on_activate = function (self, staticdata, ...)
        local pos = self.object:get_pos()
        mobkit.actfunc(self, staticdata, ...)
        mobkit.animate(self, "stand")
        --if despawned by mobkit.actfunc, the object will have been removed and we need to remove its entry too
        if self.object:get_pos() then add_polyp(pos) else remove_polyp(pos) end
    end,
    on_step = mobkit.stepfunc,
    get_staticdata = mobkit.statfunc,
    logic = function (self)
        if not self.sound then self.sound = mobkit.make_sound(self, "idle") end
        self.object:set_velocity(vector.zero())
        local properties = self.object:get_properties()
        local pos = self.object:get_pos()
        for object in core.objects_inside_radius(pos, 16) do
            local entity = object:get_luaentity()
            if not entity or entity.hp and entity.name ~= "cs_mobs:polyp" then
                local box = table.copy(properties.collisionbox)
                local pbox = object:get_properties().collisionbox or {-0.3, 0, -0.3, 0.3, 1.7, 0.3}
                for i = 1, 3 do box[i] = box[i]-pbox[i+3] end
                for i = 4, 6 do box[i] = box[i]+pbox[i-3] end
                if mobkit.is_pos_in_box(object:get_pos(), pos, box) then
                    object:punch(self.object, nil, self.attack)
                end
            end
        end
        if not mobkit.timer(self, 1) or celestial_spire.vitals(self) then return end
        local attack_time = mobkit.recall(self, "attack_time") or 10
        if mobkit.is_queue_empty_high(self) then
            if attack_time <= 0 then
                attack_time = math.random(10, 20)
                for object in core.objects_inside_radius(pos, self.view_range) do
                    if object:is_player() then
                        hq_attack(self, 10)
                        break
                    end
                end
            else
                hq_idle(self, 0, attack_time)
            end
        end
        mobkit.remember(self, "attack_time", attack_time-1)
    end,
    on_punch = function (self, source, _, toolcaps, dir)
        if not mobkit.is_alive(self) then return end
        mobkit.hurt(self, toolcaps.damage_groups.fleshy or 1)
    end,
    on_death = function (self)
        remove_polyp(self.object:get_pos())
    end,
    on_deactivate = function (self)
        if self.sound then core.sound_stop(self.sound) end
    end,
    die = function (self)
        local pos = self.object:get_pos()
        local box = self.object:get_properties().collisionbox
        for _ = 1, 30 do
            local dir = vector.random_in_area(vector.new(box[1], box[2], box[3]), vector.new(box[4], box[5], box[6]))
            local gore = core.add_entity(pos+dir, "cs_mobs:polyp_gore")
            if gore then gore:set_velocity(dir) end
        end
        self.object:remove()
    end,
    attack = {range=3, damage_groups={fleshy=10}},
    armor_groups = {fleshy=100},
    animations = {stand={}},
    drop = {"cs_core:heart 10"},
    sounds = {
        idle = {name="238163__hitrison__gurgling-sound-longwetgross", gain=4, loop=true},
        belch = {name="238163__hitrison__gurgling-sound-longwetgross_belch", gain=4, pitch={0.9, 1.1}}
    }
})

local dirs = {
    vector.new(1, 0, 0), vector.new(-1, 0, 0),
    vector.new(0, 1, 0), vector.new(0, -1, 0),
    vector.new(0, 0, 1), vector.new(0, 0, -1)
}

local function spawn_rot(pos)
    if math.hypot(pos.x, pos.z) >= 17 then return end
    for _, dir in ipairs(dirs) do
        if core.get_node(pos-dir).name == "cs_core:spire_bricks"
        and core.get_node(pos+3*dir).name == "cs_core:spire_air" then
            for _, d in ipairs(dirs) do
                if core.get_node(pos+dir+d).name ~= "cs_core:spire_air" then goto continue end
            end
            return mobkit.dir_to_rot(dir)
        end
        ::continue::
    end
end

local valid_spawns = {}
local spawn_rots = {}

core.register_abm({
    nodenames = {"cs_core:spire_air"},
    neighbors = {"cs_core:spire_bricks"},
    interval = 10,
    chance = 10,
    min_y = 100,
    max_y = 500,
    action = function (pos)
        local rot = spawn_rot(pos)
        if rot then
            table.insert(valid_spawns, pos)
            spawn_rots[pos] = rot
        elseif spawn_rots[pos] then
            table.remove(valid_spawns, table.indexof(valid_spawns, pos))
            spawn_rots[pos] = nil
        end
        for object in core.objects_inside_radius(pos, 8) do
            local entity = object:get_luaentity()
            if entity and entity.name == "cs_mobs:polyp" then return end
        end
        remove_polyp(pos)
    end
})

celestial_spire.register_spawn({
    entity = "cs_mobs:polyp",
    min_height = 100,
    max_height = 500,
    spawntype = function (delta)
        delta = math.min(delta, 0.1)
        local interval = 0.5
        local players = core.get_connected_players()
        if #valid_spawns <= 0 or math.random() >= delta*#players/interval then return end
        core.chat_send_all(dump(polyps))
        local pos = valid_spawns[math.random(#valid_spawns)]
        if not core.get_node_or_nil(pos) or polyp_in_range(pos, 64) then return end
        for object in core.objects_inside_radius(pos, 64) do if object then
            local entity = object:get_luaentity()
            if object:is_player() or entity and entity.name == "cs_mobs:polyp" then if entity then core.chat_send_all(entity.name) end return end
        end end
        return pos, spawn_rots[pos]
    end
})

celestial_spire.register_entry({
    title = "Polyp",
    area = "Found throughout the Spire, except near the bottom",
    description = [[The vilest of the tower's creations. Grotesque fleshy tumours, spewing out raw blight, always straining to devour whatever comes near, striving in vain to satisfy an insatiable hunger.

The bricks of the Spire seem to be made of the same substance. Are the polyps part of it, or is it itself an immense polyp?]],
    count = 10
})

core.register_entity("cs_mobs:polyp_gore", {
    initial_properties = {
        physical = true,
        collide_with_objects = false,
        visual = "cube",
        textures = {"cs_mobs_tumour.png", "cs_mobs_tumour.png", "cs_mobs_tumour.png",
            "cs_mobs_tumour.png", "cs_mobs_tumour.png", "cs_mobs_tumour.png"},
        static_save = false,
    },
    time = 5,
    gravity = vector.new(0, -20, 0),
    on_activate = function (self)
        self.time = math.random(50, 100)*0.1
        self.rotspeed = vector.dir_to_rotation(vector.random_direction())*2
    end,
    on_step = function (self, delta, moveresult)
        if moveresult and moveresult.touching_ground then
            self.rotspeed = vector.zero()
            self.object:set_velocity(vector.zero())
        end
        self.object:set_velocity(self.object:get_velocity()+self.gravity*delta)
        self.object:set_rotation(self.object:get_rotation()+self.rotspeed*delta)
        self.time = self.time-delta
        if self.time <= 0 then self.object:remove() end
    end
})

core.register_entity("cs_mobs:polyp_bomb", {
    initial_properties = {
        physical = true,
        collide_with_objects = true,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "spirit_bomb.obj",
        textures = {"polyp_bomb.png"},
        glow = 7,
        collisionbox = {-0.375, -0.375, -0.375, 0.375, 0.375, 0.375},
        selectionbox = {-0.375, -0.375, -0.375, 0.375, 0.375, 0.375}
    },
    gravity = vector.new(0, -10, 0),
    radius = vector.new(5, 3, 5),
    time = 5,
    active = false,
    on_activate = function (self, staticdata)
        if staticdata then self.time = tonumber(staticdata) end
    end,
    get_staticdata = function (self)
        return tostring(self.time)
    end,
    on_step = function (self, delta, moveresult)
        local pos = self.object:get_pos()
        self.time = self.time-delta
        if self.time <= -10 then self.object:remove(); return
        elseif self.time <= 0 and not self.active then
            self.active = true
            self.object:set_properties({textures={"blank.png"}})
            local r = self.radius
            core.add_particlespawner({
                pos = {min=pos-r, max=pos+r},
                vel = {min=vector.new(-1, -1, -1), max=vector.new(1, 0, 1)},
                acc = vector.new(0, 1, 0),
                exptime = {min=1, max=2},
                amount = 4*(self.time+10)*(8*r.x*r.y*r.z),
                time = self.time+10,
                texture = "cs_mobs_polyp_particle.png",
                animation = {type="sheet_2d", frames_w=2, frames_h=2, frame_length=0.2},
                glow = 7,
                size = 2,
                collisiondetection = true,
                collision_removal = true
            })
        end
        local factor = math.min(math.max(self.time*0.5, 0), 1)
        factor = 1+(factor-1)^5
        self.object:set_velocity((self.object:get_velocity()+self.gravity*delta)*factor)
        for _, col in ipairs(moveresult.collisions) do
            if col.type == "node" then
                local vel = col.old_velocity
                vel[col.axis] = -0.8*vel[col.axis]
                self.object:set_velocity(vel*0.7)
            end
        end
        if self.active then
            for object in core.objects_inside_radius(pos, 16) do
                local entity = object:get_luaentity()
                if not entity or entity.hp and entity.name ~= "cs_mobs:polyp" then
                    local opos = object:get_pos()
                    if vector.in_area(opos, pos-self.radius, pos+self.radius)
                    or vector.in_area(opos+up*1.5, pos-self.radius, pos+self.radius) then
                        object:punch(self.object, nil, {damage_groups={fleshy=2}}, vector.zero())
                    end
                end
            end
        end
    end,
    on_punch = function (self, _, _, _, dir)
        if dir and not self.active then
            self.object:set_velocity(5*vector.normalize(dir))
        end
        return true
    end,
    stun_immune = true
})

--might as well put this here

local function hq_maw(self, priority)
    local function func()
        local pos = self.object:get_pos()
        if not pos then return end
        local vel = self.object:get_velocity().y
        local height
        for _, player in ipairs(core.get_connected_players()) do
            local dist = player:get_pos()-pos
            if mobkit.is_alive(player) and math.hypot(dist.x, dist.z) <= 20
            and (not height or dist.y < height) then height = dist.y end
        end
        if not height and self.phase ~= 3 then
            self.object:remove()
            storage:set_string("maw", "")
            return
        end
        local tvel = self.speed*math.max((0.1*(height or 0))^1.3, 1)
        local factor = self.dtime*(self.phase or 1)
        self.object:set_velocity(vector.new(0, vel*(1-factor)+tvel*factor, 0))
    end
    mobkit.queue_high(self, func, priority)
end

local function do_buildup(self, buildup)
    buildup = buildup-1
    if buildup <= 0 then
        buildup = nil
        mobkit.forget(self, "buildup")
        self.object:set_properties({is_visible=true})
    else
        mobkit.remember(self, "buildup", buildup)
        self.object:set_properties({is_visible=false})
        if buildup <= 13 and not self.ground_shake then
            self.ground_shake = true
            local radius = 16.5
            core.add_particlespawner({
                pos = self.object:get_pos()-up*1.5,
                radius = {min=vector.zero(), max=vector.new(1, 0, 1)*radius},
                vel = {min=vector.new(0, 1, 0), max=vector.new(0, 5, 0)},
                acc = vector.new(0, -10, 0),
                exptime = {min=0.5, max=1},
                amount = buildup*200*radius*radius,
                time = buildup,
                node = {name="cs_mobs:flesh_totem"},
                size = 0,
                collisiondetection = true,
                collision_removal = true
            })
        end
    end
end

local maw_drops = {}
for _ = 1, 20 do
    table.insert(maw_drops, "cs_core:heart 4")
end

core.register_entity("cs_mobs:gaping_maw", {
    initial_properties = {
        physical = false,
        collide_with_objects = true,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "gaping_maw.gltf",
        textures = {"gaping_maw_box.png"},
        glow = 4, --due to lights only being around the walls, it has a tendency to get very dark in the middle of rooms
        selectionbox = {-16.5, -2, -16.5, 16.5, 0, 16.5}
    },
    timeout = 0,
    buoyancy = 1,
    max_hp = 10000,
    speed = 1.5,
    gravity = 0,
    start = 0,
    phase = 1,
    on_activate = function (self, ...)
        mobkit.actfunc(self, ...)
        mobkit.animate(self, "stand")
        self.start = mobkit.recall(self, "start") or self.object:get_pos().y-1
        if type(self.start) == "table" then self.start = self.start.y end
        mobkit.remember(self, "start", self.start)
        if self.object:get_pos() then storage:set_string("maw", "yes") end
    end,
    on_step = mobkit.stepfunc,
    get_staticdata = mobkit.statfunc,
    logic = function (self)
        local pos = self.object:get_pos()
        local buildup = mobkit.recall(self, "buildup")
        if not buildup and self.phase ~= 3 then
            if not self.sound then self.sound = mobkit.make_sound(self, "idle") end
            for object in core.objects_inside_radius(pos, 64) do
                local opos = object:get_pos()
                if object ~= self.object and math.hypot(opos.x-pos.x, opos.z-pos.z) < 17
                and opos.y >= math.min(self.start, pos.y-2) and opos.y < pos.y then
                    object:punch(self.object, nil, self.attack)
                end
            end
        end
        if not mobkit.timer(self, 1) or celestial_spire.vitals(self) then return end
        if pos.y > self.start+512-20 and self.phase == 2 then
            self.phase = 3
            self.speed = 0
            mobkit.clear_queue_high(self)
            self.object:set_velocity(vector.zero())
        elseif pos.y > self.start+256 and self.phase == 1 then
            self.phase = 2
            self.speed = 2.5
        elseif self.phase == 3 then
            self.object:punch(self.object, nil, {damage_groups={fleshy=self.max_hp*0.1}})
            if self.sound then core.sound_stop(self.sound); self.sound = nil end
        end
        if buildup then do_buildup(self, buildup)
        elseif self.phase ~= 3 and mobkit.is_queue_empty_high(self) then hq_maw(self, 0) end
    end,
    on_punch = function (self, _, _, toolcaps)
        if mobkit.recall(self, "buildup") then return true end
        if self.phase == 3 then
            mobkit.hurt(self, toolcaps.damage_groups.fleshy or 1)
        else
            local vel = self.object:get_velocity()
            vel.y = math.max(-1, vel.y-0.2*(toolcaps.damage_groups.fleshy or 1))
            self.object:set_velocity(vel)
        end
        return true
    end,
    on_death = function ()
        storage:set_string("maw", "")
    end,
    on_deactivate = function (self)
        if self.sound then core.sound_stop(self.sound) end
    end,
    die = function (self)
        local pos = self.object:get_pos()
        for _ = 1, 200 do
            local dir = vector.random_in_area(vector.new(-16, -2, -16), vector.new(16, 0, 16))
            if vector.length(dir) <= 16 then
                local gore = core.add_entity(pos+dir, "cs_mobs:polyp_gore")
                if gore then gore:set_velocity(dir*0.1) end
            end
        end
        self.object:remove()
    end,
    attack = {range=1.5, damage_groups={fleshy=1000}},
    armor_groups = {fleshy=100},
    animations = {stand={}},
    drop = maw_drops,
    sounds = {
        idle = {name="238163__hitrison__gurgling-sound-longwetgross_mighty", gain=8, loop=true},
    }
})

celestial_spire.register_entry({
    title = "Gaping Maw",
    area = "Summoned from the flesh totem at the centre of the Spire",
    description = "As it grew to unfathomable size, so its hunger grew tenfold, until at last in its uttermost famine it devoured itself. A fitting end for such an aberration, yet its death only opened the way for more to follow."
})

core.register_node("cs_mobs:flesh_totem", {
    description = "Flesh Totem",
    walkable = false,
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={-0.5, -0.5, -0.5, 0.5, 2.5, 0.5}},
    tiles = {"cs_mobs_tumour.png"},
    paramtype = "light",
    infotext = "Destroy totem",
    sounds = sounds.node_sound_ice_defaults(),
    groups = {temporary=1},
    after_dig_node = function (pos)
        for y = 0, 2 do
            core.add_entity(pos+up*y, "cs_mobs:polyp_gore")
        end
        if not storage:get("maw") then
            local boss = core.add_entity(pos+up, "cs_mobs:gaping_maw")
            if not boss then return end
            mobkit.remember(boss:get_luaentity(), "start", pos.y-1)
            mobkit.remember(boss:get_luaentity(), "buildup", 18)
            boss:set_properties({is_visible=false})
            core.set_node(pos, {name="cs_mobs:flesh_totem_inactive"})
            core.get_node_timer(pos):start(1)
            for x = -16, 16 do for z = -16, 16 do
                local p = pos+vector.new(x, -1, z)
                if core.get_node(p).name == "cs_core:spire_grille" then
                    core.set_node(p, {name="cs_mobs:spire_gate"})
                    core.get_node_timer(p):start(1)
                end
            end end
            for _, p in ipairs(core.get_connected_players()) do
                local ppos = p:get_pos()
                if ppos.y > pos.y-1 and ppos.y < pos.y+128 and math.hypot(pos.x-ppos.x, pos.z-ppos.z) < 17 then
                    core.chat_send_player(p:get_player_name(),
                        core.colorize("#ff0000", "Something's coming from below!!")
                    )
                end
            end
        end
    end
})

core.register_node("cs_mobs:flesh_totem_inactive", {
    description = "Inactive Flesh Totem",
    walkable = false,
    pointable = false,
    drawtype = "airlike",
    paramtype = "light",
    groups = {not_in_creative_inventory=1},
    on_timer = function (pos)
        if storage:get("maw") then return true
        else core.set_node(pos, {name="cs_mobs:flesh_totem"}) end
    end
})

core.register_node("cs_mobs:spire_gate", {
    description = "Spire Gate",
    tiles = {"cs_mobs_spire_bricks_cracked.png"},
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1},
    on_timer = function (pos)
        if storage:get("maw") then return true
        else core.set_node(pos, {name="cs_core:spire_grille"}) end
    end
})

core.register_node("cs_mobs:spire_bricks_cracked", {
    description = "Cracked Spire Bricks",
    tiles = {"cs_mobs_spire_bricks_cracked.png"},
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1}
})

local offset = vector.new(1, 1, 1)

core.register_abm({
    nodenames = {"cs_mobs:spire_bricks_cracked"},
    interval = 1,
    chance = 2,
    min_y = 0,
    --max_y = 1100,
    action = function (pos, node)
        for object in core.objects_in_area(pos-17*offset, pos+17*offset) do
            local entity = object:get_luaentity()
            if entity and entity.ground_shake then
                core.remove_node(pos)
                core.add_particlespawner({
                    pos = {min=pos-0.5*offset, max=pos+0.5*offset},
                    vel = {min=vector.zero(), max=vector.new(0, 2, 0)},
                    acc = vector.new(0, -10, 0),
                    exptime = {min=0.5, max=1},
                    amount = 20,
                    time = 0.01,
                    node = node,
                    size = 0,
                    collisiondetection = true,
                    collision_removal = true
                })
                return
            end
        end
    end
})