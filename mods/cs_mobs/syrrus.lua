local function update_ground(self)
    local height = mobkit.get_terrain_height(self.object:get_pos(), 10, -1)
    if height then self.ground_height = height; return end
    height = mobkit.get_terrain_height(self.object:get_pos(), 30, -1)
    if height then self.ground_height = height end
    if not self.ground_height then self.ground_height = 16 end --mobkit.get_stand_pos(self).y end
end

local function lq_turn2dir(self, target, speed_factor, anim)
    speed_factor = speed_factor or 1
    local turn_factor = speed_factor == 0 and 1 or speed_factor
    local timer = anim == "aggro" and 0.1 or 1000
	local func = function()
        timer = timer-self.dtime
        if timer <= 0 then return true end
        local dir
        if type(target) == "userdata" then
            local tpos = target:get_pos()
            tpos.y = tpos.y+target:get_properties().eye_height
            dir = vector.direction(self.object:get_pos(), tpos)
        else dir = target end
        mobkit.animate(self, anim or "stand")
        local vel = vector.rotate(vector.new(0, 0, 1), self.staticrot and self.rotation or self.object:get_rotation())
        if vector.distance(vel, dir) < 0.05 then return true end
        local i = self.dtime*3*turn_factor*(2-vector.dot(vel, dir))
        vel = vel*(1-i)+dir*i
        self.object:set_velocity(vector.normalize(vel)*self.max_speed*speed_factor)
        if self.staticrot then self.rotation = vector.dir_to_rotation(vel)
        else self.object:set_rotation(vector.dir_to_rotation(vel)) end
	end
	mobkit.queue_low(self, func)
end

local function lq_attack(self, target)
    local function func()
        self.object:set_velocity(vector.zero())
        if vector.distance(self.object:get_pos(), target:get_pos()) <= self.attack.range and not self.staticrot then
            target:punch(self.object, nil, self.attack)
        end
        mobkit.animate(self, "attack")
        mobkit.lq_idle(self, 1, "attack")
        return true
    end
    mobkit.queue_low(self, func)
end

local function hq_roam(self, priority)
    local function func()
        update_ground(self)
        local height = mobkit.get_stand_pos(self).y-self.ground_height
        if mobkit.is_queue_empty_low(self) then
            local dir
            while true do
                dir = vector.random_direction()
                if height < 4 then if dir.y > 0 then break end
                elseif height > 8 then if dir.y < 0 then break end
                elseif math.abs(dir.y) < 0.3 then break end
            end
            lq_turn2dir(self, dir, 0.3)
            mobkit.lq_idle(self, math.random()*0.5+0.5)
        end
    end
    mobkit.queue_high(self, func, priority)
end

local function hq_hunt(self, priority, target)
    local function func()
        if not mobkit.is_alive(target) then
            if self.sound then core.sound_stop(self.sound); self.sound = nil end
            return true
        end
        if not self.sound then self.sound = mobkit.make_sound(self, "idle") end
        update_ground(self)
        if mobkit.is_queue_empty_low(self) then
            local dir = target:get_pos()-self.object:get_pos()
            local dist = vector.length(dir)
            if dist > self.view_range then
                if self.sound then core.sound_stop(self.sound); self.sound = nil end
                return true
            elseif dist <= self.attack.range then
                lq_turn2dir(self, target, 0, "aggro")
                lq_attack(self, target)
            else lq_turn2dir(self, target, 1, "aggro") end
        end
    end
    mobkit.queue_high(self, func, priority)
end

core.register_entity("cs_mobs:syrrus", {
    initial_properties = {
        physical = true,
        collide_with_objects = false,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "sirrus.gltf",
        textures = {"sirrus.png"},
        collisionbox = {-0.5, -0.5, -0.5, 0.5, 0.5, 0.5},
        selectionbox = {-0.5, -0.5, -0.5, 0.5, 0.5, 0.5}
    },
    timeout = 300,
    buoyancy = 1,
    max_hp = 5,
    max_speed = 6,
    gravity = 0,
    view_range = 32,
    on_activate = mobkit.actfunc,
    on_step = mobkit.stepfunc,
    get_staticdata = mobkit.statfunc,
    logic = function (self)
        if not mobkit.timer(self, 1) or celestial_spire.vitals(self) then return end
        local priority = mobkit.get_queue_priority(self)
        if priority < 10 then
            local target = mobkit.get_nearby_player(self)
            if target and not target:get_armor_groups().immortal then hq_hunt(self, 10, target) end
        end
        if mobkit.is_queue_empty_high(self) then hq_roam(self, 0) end
    end,
    on_punch = function (self, source, _, toolcaps, dir)
        if not mobkit.is_alive(self) then return end
        mobkit.hurt(self, toolcaps.damage_groups.fleshy or 1)
        self.object:add_velocity(dir*3)
        self.object:set_rotation(vector.dir_to_rotation(self.object:get_velocity()))
        if mobkit.is_alive(self) and source and source:is_player() then
            mobkit.clear_queue_high(self)
            hq_hunt(self, 10, source)
        end
    end,
    on_death = function (self)
        if self.sound then core.sound_stop(self.sound) end
    end,
    attack = {range=2, damage_groups={fleshy=4}},
    armor_groups = {fleshy=100},
    animations = {stand={}, aggro={}, attack={loop=false}},
    drop = {"cs_core:heart", "cs_mobs:dagger"},
    sounds = {
        idle = {name="541224__karinalarasart__bubble-bath", gain=1, loop=true},
        hurt = "default_dirt_footstep"
    }
})

celestial_spire.register_spawn({
    entity = "cs_mobs:syrrus",
    spawn_on = "cs_core:cloud",
    weight = 4,
    min_dist = 200
})

celestial_spire.register_spawn({
    entity = "cs_mobs:syrrus",
    spawn_on = {"cs_core:cloud2", "cs_core:cloud3"},
    weight = 2,
    min_dist = 200
})

celestial_spire.register_entry({
    title = "Syrrus",
    area = "Found in the outer regions of Cloudlands, especially on yellow clouds",
    description = "Small patches of cloud given a twisted life through blight. Nobody knows where they got their daggers and helmets from.",
    count = 30
})

local function chaos_die(self)
    local pos = self.object:get_pos()
    core.add_particlespawner({
        amount = 100,
        time = 0.01,
        texture = "cs_mobs_stun_particle.png",
        size = 2,
        animation = {type="vertical_frames", aspect_w=8, aspect_h=8, length=0.4},
        glow = 14,
        pos = {min=pos+vector.new(-0.5, -0.5, -0.5), max=pos+vector.new(0.5, 0.5, 0.5)},
        vel = vector.zero(),
        exptime = {min=0.4, max=1},
        --exclude_player = object:get_player_name()
    })
    if self.sound then core.sound_stop(self.sound) end
    core.after(0, function () self.object:remove() end)
end

core.register_entity("cs_mobs:chaos_vortex", {
    initial_properties = {
        physical = true,
        collide_with_objects = false,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "ability_vortex.obj",
        textures = {"chaos_vortex_animated.png^[sheet:2x2:0,0"},
        use_texture_alpha = true,
        glow = 14,
        collisionbox = {-0.5, -0.5, -0.5, 0.5, 0.5, 0.5},
        selectionbox = {-0.5, -0.5, -0.5, 0.5, 0.5, 0.5}
    },
    timeout = 300,
    buoyancy = 1,
    max_hp = 5,
    max_speed = 6,
    gravity = 0,
    view_range = 32,
    on_activate = mobkit.actfunc,
    on_step = mobkit.stepfunc,
    get_staticdata = mobkit.statfunc,
    animtime = 0,
    animframe = 0,
    basetex = "chaos_vortex_animated.png^[sheet:2x2:",
    staticrot = true,
    stun_immune = true,
    logic = function (self)
        self.animtime = self.animtime+self.dtime
        if self.animtime >= 0.1 then
            self.animtime = self.animtime-0.1
            self.animframe = (self.animframe+1)%4
            self.object:set_properties({textures={
                self.basetex..(self.animframe%2)..","..math.floor(self.animframe*0.5)
            }})
        end
        for _, player in ipairs(core.get_connected_players()) do
            if mobkit.is_pos_in_box(self.object:get_pos(), player:get_pos(), {-0.75, -0.5, -0.75, 0.75, 2.25, 0.75}) then
                local hp = player:get_hp()
                player:punch(self.object, nil, self.attack)
                if player:get_hp() < hp then
                    celestial_spire.stun(player)
                    mobkit.make_sound(self, "attack")
                end
                self.object:set_velocity(-self.object:get_velocity())
                self.rotation = vector.dir_to_rotation(self.object:get_velocity())
            end
        end
        if not mobkit.timer(self, 1) or celestial_spire.vitals(self) then return end
        local priority = mobkit.get_queue_priority(self)
        if priority < 10 then
            local target = mobkit.get_nearby_player(self)
            if target and not target:get_armor_groups().immortal then hq_hunt(self, 10, target) end
        end
        if mobkit.is_queue_empty_high(self) then hq_roam(self, 0) end
    end,
    on_punch = function (self, _, _, toolcaps, dir)
        if not mobkit.is_alive(self) then return end
        mobkit.hurt(self, toolcaps.damage_groups.fleshy or 1)
        self.object:add_velocity(dir*3)
        self.rotation = vector.dir_to_rotation(self.object:get_velocity())
    end,
    die = chaos_die,
    attack = {range=0.5, damage_groups={fleshy=2}},
    armor_groups = {fleshy=100},
    animations = {stand={}, aggro={}, attack={loop=false}},
    drop = {{"cs_mobs:volt_orb", 0.2}},
    sounds = {
        idle = {name="62266__kijjaz__20081102kijjaz-mediumrecordcracklessynthesis-01", gain=0.5, loop=true},
        hurt = "398274__flashtrauma__electricity_short",
        attack = "398274__flashtrauma__electricity"
    }
})

celestial_spire.register_spawn({
    spawntype = "spire",
    entity = "cs_mobs:chaos_vortex",
    spawn_on = "cs_core:spire_bricks",
    min_height = 100
})

celestial_spire.register_entry({
    title = "Chaos Vortex",
    area = "Found throughout the Spire, except near the bottom, and from monoliths in the Spire",
    description = "When enough energy is concentrated in a small area, it can condense into a vortex. Natural examples were known and venerated by the aerfolk, but the strength of the tower's chaotic energy is enough that these are a regular sight.",
    count = 30
})