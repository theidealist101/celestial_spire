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
        local defs = core.registered_items[itemname]
        local dagger = core.add_entity(hand_pos+dir*2, defs.bomb and "cs_mobs:revenant_bomb" or "cs_mobs:dagger_thrown")
        if dagger then
            local entity = dagger:get_luaentity()
            entity.bouncy = defs.bouncy
            entity.stunny = defs.stunny
            entity.radius = defs.bomb
            entity.source = player
            dagger:set_properties({textures=core.registered_nodes[itemname].tiles})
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
celestial_spire.register_crate_drop("cs_mobs:dagger 2", 2, true)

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
                    mobkit.make_sound(self, "bounce")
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
                    local hp = object:get_luaentity() and object:get_luaentity().hp or object:get_hp()
                    object:punch(self.object, nil, {damage_groups={fleshy=self.stunny and 2 or 4}})
                    if (object:get_luaentity() and object:get_luaentity().hp or object:get_hp()) < hp and self.stunny then
                        celestial_spire.stun(object, 2)
                        mobkit.make_sound(self, "stun")
                    end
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
    end,
    sounds = {
        bounce = "default_ice_dig",
        stun = "398274__flashtrauma__electricity"
    }
})

core.register_node("cs_mobs:bouncy_dagger", {
    description = "Bouncy Dagger\n"..core.colorize("#cccccc", "Deals 4 damage"),
    drawtype = "mesh",
    mesh = "dagger.obj",
    tiles = {"bouncy_sirrus.png"},
    inventory_image = "cs_mobs_bouncy_dagger.png",
    wield_scale = {x=2, y=2, z=2},
    node_placement_prediction = "",
    stack_max = 9999,
    bouncy = true,
    on_place = throw_dagger(true),
    on_secondary_use = throw_dagger(),
    on_use = throw_dagger()
})

celestial_spire.register_craftinate("cs_mobs:bouncy_dagger", "cs_mobs:dagger", "cs_core:slime")

core.register_node("cs_mobs:volt_dagger", {
    description = "Volt Dagger\n"..core.colorize("#cccccc", "Stuns enemies and deals 2 damage"),
    drawtype = "mesh",
    mesh = "dagger.obj",
    tiles = {"volt_sirrus.png"},
    inventory_image = "cs_mobs_volt_dagger.png",
    wield_scale = {x=2, y=2, z=2},
    node_placement_prediction = "",
    stack_max = 9999,
    stunny = true,
    on_place = throw_dagger(true),
    on_secondary_use = throw_dagger(),
    on_use = throw_dagger()
})

celestial_spire.register_craftinate("cs_mobs:volt_dagger", "cs_mobs:dagger", "cs_mobs:volt_orb")

core.register_node("cs_mobs:spirit_bomb", {
    description = "Spirit Bomb\n"..core.colorize("#cccccc", "Explodes dealing 22 damage"),
    drawtype = "mesh",
    mesh = "spirit_bomb.obj",
    tiles = {"spirit_bomb.png"},
    visual_scale = 2,
    wield_scale = vector.new(2, 2, 2),
    inventory_image = "cs_mobs_spirit_bomb.png",
    use_texture_alpha = "blend",
    node_placement_prediction = "",
    stack_max = 9999,
    bomb = 6,
    light_source = 14,
    on_place = throw_dagger(true),
    on_use = throw_dagger(),
    on_secondary_use = throw_dagger()
})