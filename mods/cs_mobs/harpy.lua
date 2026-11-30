local function actfunc(self, ...)
    mobkit.actfunc(self, ...)
    if not mobkit.is_alive(self) then return end
    if not mobkit.recall(self, "variant") then mobkit.remember(self, "variant", math.random(3)) end
    self.object:set_properties({textures={({"harpy.png", "harpy2.png", "harpy3.png"})[mobkit.recall(self, "variant")]}})
    mobkit.animate(self, "stand")
    self.wings = core.add_entity(self.object:get_pos(), "cs_abilities:aerwings")
    self.wings:set_attach(self.object, "body", {x=0, y=0.2, z=0}, {x=0, y=0, z=0}, true)
    self.wings:set_properties({textures={"cs_mobs_harpy_aerwings.png"}, visual_size={x=1, y=1, z=1}})
    self.wings:stop_animation()
    self.wings:play_animation("air", {speed=2, loop=true, blend=0.2})
    self.ground_height = 16 --mobkit.get_stand_pos(self).y
end

local function update_ground(self)
    local height = mobkit.get_terrain_height(self.object:get_pos(), 10, -1)
    if height then self.ground_height = height; return end
    height = mobkit.get_terrain_height(self.object:get_pos(), 30, -1)
    if height then self.ground_height = height end
end

local function lq_turn2yaw(self, yaw, speed_factor)
	local func = function()
        local vel = core.yaw_to_dir(yaw)*self.max_speed*speed_factor
        vel.y = self.object:get_velocity().y
        self.object:set_velocity(vel)
		return mobkit.turn2yaw(self, yaw)
	end
	mobkit.queue_low(self, func)
end

local function airjump(self, height, speed_factor)
    self.airjump_timer = 0.5
    self.gravity = 0.2
    local vel = core.yaw_to_dir(self.object:get_yaw())*self.max_speed*speed_factor
    vel.y = -(mobkit.gravity*self.gravity) * math.sqrt((height + 0.35) * 2 / -(mobkit.gravity*self.gravity))
    self.object:set_velocity(vel)
    self.wings:stop_animation()
    self.wings:play_animation("airjump", {speed=2, loop=false, blend=0.2})
    mobkit.make_sound(self, "jump")
    mobkit.lq_idle(self, 0.5)
end

local function hq_roam(self, priority, time)
    self.wings:stop_animation()
    self.wings:play_animation("air", {speed=2, loop=true, blend=0.2})
    local function func()
        self.gravity = 0.2
        if time then
            time = time-self.dtime
            if time <= 0 then return true end
        end
        update_ground(self)
        local height = mobkit.get_stand_pos(self).y-self.ground_height
        if height < 8 and math.random()*8 > height and self.airjump_timer <= 0 then
            airjump(self, self.jump_height, 0.3)
        end
        if mobkit.is_queue_empty_low(self) then
            if math.random() < 0.3 then lq_turn2yaw(self, math.random()*2*math.pi, 0.3) else mobkit.lq_idle(self, 0.5) end
        end
    end
    mobkit.queue_high(self, func, priority)
end

local function lq_hover(self, target)
    local function func()
        self.object:set_velocity(vector.zero())
        self.gravity = 0
        self.wings:stop_animation()
        self.wings:play_animation("glide", {speed=2, loop=true, blend=0.2})
		return mobkit.turn2yaw(self, core.dir_to_yaw(target:get_pos()-self.object:get_pos()))
    end
    mobkit.queue_low(self, func)
end

local function hq_attack(self, priority, target)
    local time = 1
    local function func()
        if not mobkit.is_alive(target) then return true end
        if time == 1 then
            mobkit.make_sound(self, "hover")
        end
        time = time-self.dtime
        if time <= 0 then
            core.add_entity(self.object:get_pos(), "cs_mobs:harpy_orb",
                core.serialize(10*vector.direction(self.object:get_pos(), target:get_pos()+vector.new(0, 1.5, 0)))
            )
            mobkit.make_sound(self, "attack")
            hq_roam(self, priority+1, 5)
            return true
        end
        if mobkit.is_queue_empty_low(self) then
            lq_hover(self, target)
        end
    end
    mobkit.queue_high(self, func, priority)
end

local function hq_hunt(self, priority, target)
    local function func()
        if not mobkit.is_alive(target) then return true end
        local dir = target:get_pos()-self.object:get_pos()
        local dist = vector.length(dir)
        if dist > self.view_range then return true end
        if dist > 16 and dist < 20 then
            hq_attack(self, priority+1, target)
            return true
        end
        local speed_factor = dist < 20 and -0.3 or 0.3
        if vector.dot(mobkit.rot_to_dir(self.object:get_rotation()), vector.normalize(dir)) < 0.8 then
            lq_turn2yaw(self, core.dir_to_yaw(dir), speed_factor)
        end
        update_ground(self)
        if mobkit.timer(self, 3) then
            mobkit.make_sound(self, "idle")
        end
        local height = mobkit.get_stand_pos(self).y-self.ground_height
        if height < 8 and math.random()*8 > height and self.airjump_timer <= 0 then
            airjump(self, self.jump_height, speed_factor)
        end
    end
    mobkit.queue_high(self, func, priority)
end

core.register_entity("cs_mobs:harpy", {
    initial_properties = {
        physical = true,
        collide_with_objects = false,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "harpy.gltf",
        textures = {"harpy.png"},
        collisionbox = {-0.5, -0.25, -0.5, 0.5, 1.75, 0.5},
        selectionbox = {-0.5, -0.25, -0.5, 0.5, 1.75, 0.5},
    },
    timeout = 300,
    buoyancy = 1,
    max_hp = 20,
    max_speed = 10,
    jump_height = 2,
    gravity = 0.2,
    view_range = 32,
    on_activate = actfunc,
    on_step = mobkit.stepfunc,
    get_staticdata = mobkit.statfunc,
    airjump_timer = 0,
    logic = function (self)
        self.airjump_timer = self.airjump_timer-self.dtime
        if not mobkit.timer(self, 1) or celestial_spire.vitals(self) then return end
        local priority = mobkit.get_queue_priority(self)
        if priority < 10 then
            local target = mobkit.get_nearby_player(self) or mobkit.is_alive(self.queen) and self.queen.target
            if target and (mobkit.is_alive(self.queen) or not target:get_armor_groups().immortal) then hq_hunt(self, 10, target) end
        end
        if mobkit.is_queue_empty_high(self) then hq_roam(self, 0) end
    end,
    on_punch = function (self, source, _, toolcaps, dir)
        if not mobkit.is_alive(self) then return end
        mobkit.hurt(self, toolcaps.damage_groups.fleshy or 1)
        self.object:add_velocity(dir*3)
        if mobkit.is_alive(self) and source and source:is_player() then
            mobkit.clear_queue_high(self)
            hq_hunt(self, 10, source)
        end
    end,
    armor_groups = {fleshy=100},
    animations = {stand={}},
    sounds = {
        idle = {{name="cs_mobs_harpy_idle1", gain=16}, {name="cs_mobs_harpy_idle2", gain=16}, {name="cs_mobs_harpy_idle3", gain=16},
            {name="cs_mobs_harpy_idle4", gain=16}, {name="cs_mobs_harpy_idle5", gain=16}, {name="cs_mobs_harpy_idle6", gain=16}},
        attack = {name="cs_mobs_harpy_attack", pitch={0.8, 1.2}, gain=16},
        hurt = {name="cs_mobs_harpy_hurt", pitch={0.8, 1.2}, gain=16},
        jump = {name="244982__ani_music__wing-flap-flag-flapping-5a", pitch={0.9, 1.1}},
        hover = {name="833076__zeltbolt__status_breeze", pitch={0.9, 1.1}}
    },
    drop = {"cs_core:heart 2", {"cs_mobs:chicken", 0.1}}
})

core.register_craftitem("cs_mobs:chicken", {
    description = "Chicken\n"..core.colorize("#cccccc", "Heals 12 HP"), --may contain harpy
    inventory_image = "cs_mobs_chicken.png",
    on_use = core.item_eat(12)
})

--celestial_spire.register_crate_drop("cs_mobs:chicken", 0.3)
celestial_spire.register_crate_drop("cs_mobs:chicken", 1, true)

core.register_craftitem("cs_mobs:somethingburger", {
    description = "Something Burger\n"..core.colorize("#cccccc", "Heals 24 HP"),
    inventory_image = "cs_mobs_somethingburger.png",
    on_use = core.item_eat(24)
})

celestial_spire.register_craftinate("cs_mobs:somethingburger", "cs_mobs:chicken", "cs_core:nothingburger")

celestial_spire.register_spawn({
    entity = "cs_mobs:harpy",
    spawn_on = {"cs_core:cloud", "cs_core:cloud2"},
    weight = 2,
    max_dist = 200
})

celestial_spire.register_spawn({
    entity = "cs_mobs:harpy",
    spawn_on = "cs_core:cloud3",
    weight = 4,
    max_dist = 200
})

celestial_spire.register_spawn({
    entity = "cs_mobs:harpy",
    spawn_on = "cs_core:aer_tile"
})

celestial_spire.register_entry({
    title = "Harpy",
    area = "Found in the inner regions of Cloudlands, especially on pink clouds, and in certain aerfolk ruins",
    description = "Those of the aerfolk who did not die were transformed into monsters, wielding an unearthly magic not their own.",
    count = 20
})

core.register_entity("cs_mobs:harpy_orb", {
    initial_properties = {
        physical = false,
        pointable = false,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "harpy_orb.obj",
        textures = {"harpy_orb.png"},
        collisionbox = {-0.125, -0.125, -0.125, 0.125, 0.125, 0.125},
        hp_max = 1,
        glow = 14
    },
    time = 10,
    on_activate = function (self, staticdata, time)
        if time >= 5 then self.object:remove(); return end
        if staticdata and staticdata ~= "" then
            local velocity = core.deserialize(staticdata)
            if not velocity then self.object:remove(); return end
            self.object:set_velocity(velocity)
        end
    end,
    get_staticdata = function (self)
        return core.serialize(self.object:get_velocity())
    end,
    on_step = function (self, delta)
        self.time = self.time-delta
        if self.time <= 0 then self.object:remove(); return end
        local pos = self.object:get_pos()
        for object in core.objects_inside_radius(pos, 2) do
            local opos = object:get_pos()
            if object:is_player() and vector.in_area(pos, opos+vector.new(-0.5, -0.25, -0.5), opos+vector.new(0.5, 2, 0.5)) then
                object:punch(self.object, nil, {damage_groups={fleshy=6}})
                self.object:remove()
                return
            end
        end
        if core.registered_nodes[core.get_node(pos).name].walkable then self.object:remove(); return end
        local offset = vector.new(0.125, 0.125, 0.125)
        core.add_particlespawner({
            amount = math.ceil(10*delta),
            time = delta,
            texture = "cs_mobs_harpy_orb_particle.png",
            size = 2,
            animation = {type="sheet_2d", frames_w=2, frames_h=1, frame_length=0.2},
            glow = 14,
            pos = {min=pos-offset, max=pos+offset},
            exptime = {min=0.5, max=1}
        })
    end
})