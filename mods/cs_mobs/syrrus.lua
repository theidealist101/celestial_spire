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
        local vel = vector.rotate(vector.new(0, 0, 1), self.object:get_rotation())
        if vector.distance(vel, dir) < 0.05 then return true end
        local i = self.dtime*3*turn_factor*(2-vector.dot(vel, dir))
        vel = vel*(1-i)+dir*i
        self.object:set_velocity(vector.normalize(vel)*self.max_speed*speed_factor)
        self.object:set_rotation(vector.dir_to_rotation(vel))
	end
	mobkit.queue_low(self, func)
end

local function lq_attack(self, target)
    local function func()
        self.object:set_velocity(vector.zero())
        if vector.distance(self.object:get_pos(), target:get_pos()) <= self.attack.range then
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
        if not mobkit.is_alive(target) then return true end
        update_ground(self)
        if mobkit.is_queue_empty_low(self) then
            local dir = target:get_pos()-self.object:get_pos()
            local dist = vector.length(dir)
            if dist > self.view_range then return true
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
    attack = {range=2, damage_groups={fleshy=4}},
    armor_groups = {fleshy=100},
    animations = {stand={}, aggro={}, attack={loop=false}},
    drop = {"cs_core:heart", "cs_mobs:dagger"}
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

local dagger_time = {}

local function throw_dagger(rightclick)
    return function(itemstack, player, pointed)
        if rightclick and pointed and pointed.type == "node" then
            local on_rightclick = core.registered_nodes[core.get_node(pointed.under).name].on_rightclick
            if on_rightclick then
                return on_rightclick(pointed.under, core.get_node(pointed.under), player, itemstack, pointed)
            end
        end
        local itemname = itemstack:get_name()
        if pointed and dagger_time[player] and dagger_time[player] > 0 then
            if dagger_time[player] < 0.2 then
                core.after(dagger_time[player], function ()
                    local inv = player:get_inventory()
                    if inv:contains_item("main", itemname) and throw_dagger()(ItemStack(itemname.." 2"), player) then
                        inv:remove_item("main", itemname)
                    end
                end)
                dagger_time[player] = 0.5
            end
            return
        end
        local hand_pos = player:get_pos()+vector.new(0, player:get_properties().eye_height, 0)
        local dir = player:get_look_dir()
        local dagger = core.add_entity(hand_pos+dir*2, "cs_mobs:dagger_thrown")
        if dagger then
            dagger:get_luaentity().bouncy = itemname == "cs_mobs:bouncy_dagger"
            dagger_time[player] = 0.5
            dagger:set_velocity(dir*30)
            itemstack:take_item()
            return itemstack
        end
    end
end

core.register_node("cs_mobs:dagger", {
    description = "Throwing Dagger\n"..core.colorize("#cccccc", "Deals 4 damage"),
    drawtype = "mesh",
    mesh = "dagger.obj",
    tiles = {"sirrus.png"},
    inventory_image = "cs_mobs_dagger.png",
    wield_scale = {x=2, y=2, z=2},
    node_placement_prediction = "",
    stack_max = 9999,
    groups = {cracky=1},
    on_place = throw_dagger(true),
    on_secondary_use = throw_dagger(),
    on_use = throw_dagger()
})

celestial_spire.register_crate_drop("cs_mobs:dagger 2")

core.register_globalstep(function(delta)
    for _, player in ipairs(core.get_connected_players()) do
        dagger_time[player] = (dagger_time[player] or 0)-delta
    end
end)

core.register_entity("cs_mobs:dagger_thrown", {
    initial_properties = {
        physical = true,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "dagger2.obj",
        textures = {"sirrus.png"},
        collisionbox = {-0.25, -0.25, -0.25, 0.25, 0.25, 0.25}
    },
    pound_immune = true,
    time = 5,
    on_step = function (self, delta, moveresult)
        self.time = self.time-delta
        if self.time <= 0 then self.object:remove(); return end
        for _, col in ipairs(moveresult.collisions) do
            if col.type == "node" then
                if self.bouncy then
                    local vel = col.old_velocity
                    vel[col.axis] = -vel[col.axis]
                    self.object:set_velocity(vel)
                    self.time = self.time-1
                else self.object:remove(); return end
            end
        end
        local pos, vel = self.object:get_pos(), self.object:get_velocity()
        local dir, speed = vector.normalize(vel), vector.length(vel)
        local target, dist
        for _, object in pairs(core.object_refs) do
            local entity = object:get_luaentity()
            if mobkit.is_alive(object) and object:get_properties().pointable and (not entity
            or entity.name ~= "__builtin:item" and entity.name ~= "cs_abilities:aerwings" and entity.name ~= "cs_mobs:dagger_thrown") then
                local opos = object:get_pos()
                local odist = vector.distance(pos, opos)
                local odiff = vector.dot(dir, vector.direction(pos, opos))
                if odist < 2 and odiff > -0.5 and not (entity and entity.deflect and entity:deflect(self.object)) then
                    object:punch(self.object, nil, {damage_groups={fleshy=self.bouncy and 3 or 4}})
                    self.object:remove()
                    return
                end
                if odiff > 0.98 and (not dist or odist < dist) then target = object; dist = odist end
            end
        end
        if target then
            local turn = delta*3
            self.object:set_velocity(speed*vector.normalize(dir*(1-turn)+vector.direction(pos, target:get_pos())*turn))
        end
        self.object:set_rotation(vector.dir_to_rotation(-self.object:get_velocity()))
    end
})

core.register_node("cs_mobs:bouncy_dagger", {
    description = "Bouncy Dagger\n"..core.colorize("#cccccc", "Deals 3 damage"),
    drawtype = "mesh",
    mesh = "dagger.obj",
    tiles = {"bouncy_sirrus.png"},
    inventory_image = "cs_mobs_bouncy_dagger.png",
    wield_scale = {x=2, y=2, z=2},
    node_placement_prediction = "",
    stack_max = 9999,
    on_place = throw_dagger(true),
    on_secondary_use = throw_dagger(),
    on_use = throw_dagger()
})

celestial_spire.register_craftinate("cs_mobs:bouncy_dagger", "cs_mobs:dagger", "cs_core:slime")