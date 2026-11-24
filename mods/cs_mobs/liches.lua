core.register_entity("cs_mobs:revenant_bomb", {
    initial_properties = {
        physical = true,
        collide_with_objects = true,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "spirit_bomb.obj",
        textures = {"spirit_bomb.png"},
        use_texture_alpha = true,
        glow = 14,
        collisionbox = {-0.375, -0.375, -0.375, 0.375, 0.375, 0.375},
        selectionbox = {-0.375, -0.375, -0.375, 0.375, 0.375, 0.375}
    },
    gravity = vector.new(0, mobkit.gravity, 0),
    radius = 3.5,
    on_step = function (self, delta, moveresult)
        self.object:set_velocity(self.object:get_velocity()+self.gravity*delta)
        if moveresult.collisions then
            for _, col in ipairs(moveresult.collisions) do
                if col.type ~= "object" or col.object ~= self.source then
                    local pos = self.object:get_pos()
                    local damage = math.ceil(self.radius*self.radius*0.3)*2
                    for object in core.objects_inside_radius(pos, self.radius) do
                        local entity = object:get_luaentity()
                        if object ~= self.object and object ~= self.source and (not entity or entity.name ~= "__builtin:item"
                        and entity.name ~= "cs_abilities:aerwings" and entity.name ~= "cs_mobs:revenant_bomb"
                        and (self.source:is_player() or entity.name ~= "cs_mobs:revenant")) then
                            object:punch(self.object, nil, {damage_groups={fleshy=damage}}, vector.direction(pos, object:get_pos()))
                        end
                    end
                    core.add_particlespawner({
                        pos = pos,
                        radius = {min=vector.zero(), max=vector.new(1, 0, 1)*self.radius},
                        vel = {min=vector.new(0, -1, 0), max=vector.new(0, 1, 0)},
                        acc = {min=vector.new(0, 4, 0), max=vector.new(0, 6, 0)},
                        exptime = {min=0.5, max=1},
                        amount = 10*damage,
                        time = 0.01,
                        texture = "cs_mobs_bomb_particle.png",
                        glow = 14,
                        size = 2,
                        collisiondetection = true,
                        collision_removal = true
                    })
                    core.add_particlespawner({
                        pos = {min=pos+vector.new(0, 2-self.radius, 0), max=pos+vector.new(0, self.radius-2, 0)},
                        vel = {min=vector.new(-1, -1, -1), max=vector.new(1, 1, 1)},
                        acc = {min=vector.new(0, 4, 0), max=vector.new(0, 6, 0)},
                        exptime = {min=0.5, max=1},
                        amount = 10*damage,
                        time = 0.01,
                        texture = "cs_mobs_bomb_particle.png",
                        glow = 14,
                        size = 2,
                        collisiondetection = true,
                        collision_removal = true
                    })
                    self.object:remove()
                    return
                end
            end
        end
    end
})

local function actfunc(self, ...)
    mobkit.actfunc(self, ...)
    if not mobkit.is_alive(self) then return end
    mobkit.animate(self, "stand")
    self.ground_height = mobkit.get_stand_pos(self).y-8
end

local function update_ground(self)
    local height = mobkit.get_terrain_height(self.object:get_pos(), 10, -1)
    if height then self.ground_height = height; return end
    height = mobkit.get_terrain_height(self.object:get_pos(), 30, -1)
    if height then self.ground_height = height end
    if not self.ground_height then self.ground_height = mobkit.get_stand_pos(self).y-8 end
end

local function lq_turn2dir(self, dir, speed_factor)
	local func = function()
        local vel = dir*self.max_speed*speed_factor
        self.object:set_velocity(vel)
		return mobkit.turn2yaw(self, core.dir_to_yaw(dir))
	end
	mobkit.queue_low(self, func)
end

local function hq_roam(self, priority, time, yeet)
    local function func()
        update_ground(self)
        if time then
            time = time-self.dtime
            if time <= 0 then return true end
        end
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
            mobkit.lq_idle(self, math.random()+1, yeet and "yeet")
        end
    end
    mobkit.queue_high(self, func, priority)
end

local function hq_yeet(self, priority, target)
    local time = 0.5
    local function func()
        if not mobkit.is_alive(target) then return true end
        time = time-self.dtime
        if time <= 0 then
            local dir = target:get_pos()-self.object:get_pos()
            if dir.y > -1 then return true end
            local btime = math.sqrt(2*dir.y/mobkit.gravity)
            dir.y = 0
            dir = dir/btime
            local bomb = core.add_entity(self.object:get_pos(), "cs_mobs:revenant_bomb")
            if bomb then
                bomb:set_velocity(dir)
                bomb:get_luaentity().source = self.object
                mobkit.animate(self, "yeet")
            end
            hq_roam(self, priority+1, 0.5, bomb)
            return true
        end
        if mobkit.is_queue_empty_low(self) then
            lq_turn2dir(self, vector.direction(self.object:get_pos(), target:get_pos()), 0)
        end
    end
    mobkit.queue_high(self, func, priority)
end

local function hq_hunt(self, priority, target)
    local time = 5
    local function func()
        update_ground(self)
        if not mobkit.is_alive(target) then return true end
        time = time-self.dtime
        local pos = self.object:get_pos()
        local tpos = target:get_pos()
        local dir = vector.direction(tpos, pos)
        local dist = vector.length(dir)
        if dist > self.view_range then return true end
        local dest = vector.normalize(vector.new(dir.x, 0, dir.z))*8+vector.new(0, 6, 0)
        local aim = dest+tpos-pos
        if time <= 0 or vector.length(aim) <= 2 then
            hq_yeet(self, priority+1, target)
            return true
        end
        local factor = math.sign(vector.length(dest)-dist)
        if mobkit.is_queue_empty_low(self) then
            lq_turn2dir(self, vector.normalize(aim)*factor, 0.3*factor)
        end
    end
    mobkit.queue_high(self, func, priority)
end

core.register_entity("cs_mobs:revenant", {
    initial_properties = {
        physical = true,
        collide_with_objects = false,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "revenant.gltf",
        textures = {"revenant.png"},
        use_texture_alpha = true,
        glow = 14,
        collisionbox = {-0.5, 0, -0.5, 0.5, 1.5, 0.5},
        selectionbox = {-0.5, 0, -0.5, 0.5, 1.5, 0.5},
    },
    timeout = 300,
    buoyancy = 1,
    max_hp = 30,
    max_speed = 6,
    jump_height = 2,
    gravity = 0,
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
            if target and not target:get_armor_groups().immortal then hq_hunt(self, 10, target) end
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
    attack = {range=2, damage_groups={fleshy=6}},
    armor_groups = {fleshy=100},
    animations = {stand={}, attack={}, yeet={loop=false}},
    drop = {"cs_core:heart 5", {"cs_mobs:spirit_bomb", 0.2}}
})

celestial_spire.register_spawn({
    spawntype = "spire",
    entity = "cs_mobs:revenant",
    spawn_on = "cs_core:spire_bricks",
    weight = 0.5,
    min_height = 200
})

celestial_spire.register_entry({
    title = "Revenant",
    area = "Found in the upper regions of the Spire, and rarely from monoliths in the Spire",
    description = [[Fleeting phantoms without a cause, wielding ghostly bombs which damage the soul directly without any impact on the environment around them.

Where do they come from? What great power could have created such things?]],
    count = 10
})