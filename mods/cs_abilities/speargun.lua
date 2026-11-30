local SPEAR_RANGE = 20
local SPEAR_SPEED = 100
local CONVEYOR_SPEED = 50

local function speargun_use(itemstack, user, pointed)
    local hand_pos = user:get_pos()+vector.new(0, user:get_properties().eye_height, 0)
    local target = pointed.type == "node" and pointed.under or pointed.type == "object" and pointed.ref:get_pos() or nil
    if not target then
        target = hand_pos+user:get_look_dir()*SPEAR_RANGE
    end
    core.sound_play("541975__16bitstudios__grappling-hook", {object=user, pitch=math.random()*0.2+0.9}, true)
    if vector.distance(hand_pos, target) <= 2 then
        user:add_velocity(vector.normalize(target-hand_pos)*CONVEYOR_SPEED)
        celestial_spire.ground(user)
        return itemstack
    end
    local gunspear = core.add_entity(hand_pos+user:get_look_dir()*2, "cs_abilities:gunspear", core.serialize(target))
    local conveyor = core.add_entity(user:get_pos(), "cs_abilities:spear_conveyor")
    gunspear:get_luaentity().conveyor = conveyor
    conveyor:get_luaentity().gunspear = gunspear
    user:set_attach(conveyor)
    return ItemStack("cs_abilities:speargun_empty")
end

local function restock_speargun(player)
    local done
    local inv = player:get_inventory()
    for l, list in pairs(inv:get_lists()) do for i, item in ipairs(list) do
        if item:get_name() == "cs_abilities:speargun_empty" then
            inv:set_stack(l, i, ItemStack("cs_abilities:speargun"))
            done = true
        end
    end end
    if done then core.sound_play("276964__gfl7__m4a1-or-m16-reload-sound", {object=player, pitch=math.random()*0.2+0.9}, true) end
end

local function spear_particles(gunspear, conveyor, delta)
    local gpos = gunspear:get_pos()
    local dir = conveyor:get_pos()+vector.new(0, 1.2, 0)-gpos
    local ndir = vector.normalize(dir)
    for i = 0, vector.length(dir), 0.5 do
        core.add_particle({
            pos = gpos+ndir*i,
            velocity = vector.zero(),
            acceleration = vector.zero(),
            expirationtime = delta,
            texture = "cs_abilities_spear_particle.png"
        })
    end
end

core.register_node("cs_abilities:speargun", {
    description = "Speargun\n"..core.colorize("#cccccc", "Shoots a harpoon dealing 7 damage"),
    drawtype = "mesh",
    mesh = "speargun.obj",
    tiles = {"speargun.png"},
    inventory_image = "cs_abilities_speargun.png",
    wield_scale = {x=2, y=2, z=2},
    use_texture_alpha = "clip",
    node_placement_prediction = "",
    stack_max = 1,
    tool_capabilities = {groupcaps={}},
    on_use = speargun_use,
    on_place = speargun_use,
    on_secondary_use = speargun_use,
    on_drop = function () end
})

core.register_node("cs_abilities:speargun_empty", {
    description = "Speargun\n"..core.colorize("#cccccc", "Shoots a harpoon dealing 7 damage"),
    drawtype = "mesh",
    mesh = "speargun.obj",
    tiles = {"speargun_empty.png"},
    inventory_image = "cs_abilities_speargun_empty.png",
    wield_scale = {x=2, y=2, z=2},
    use_texture_alpha = "clip",
    node_placement_prediction = "",
    stack_max = 1,
    on_place = function () end,
    on_use = function () end,
    groups = {not_in_creative_inventory=1},
    on_drop = function () end
})

core.register_entity("cs_abilities:gunspear", {
    initial_properties = {
        physical = false,
        pointable = false,
        visual = "mesh",
        visual_size = {x=10, y=10, z=10},
        mesh = "gunspear2.obj",
        textures = {"gunspear2.png"},
        use_texture_alpha = true,
        static_save = false
    },
    update_velocity = function (self, override)
        if not override and (not mobkit.is_alive(self.targetobj) or vector.length(self.targetobj:get_velocity()) > 10) then
            self.targetobj = nil
            return
        end
        self.target = self.targetobj and self.targetobj:get_pos() or self.target
        self.velocity = vector.normalize(self.target-self.object:get_pos())*SPEAR_SPEED
        self.object:set_rotation(vector.dir_to_rotation(-self.velocity))
    end,
    on_activate = function (self, staticdata)
        self.object:set_armor_groups({immortal=1})
        self.origin = self.object:get_pos()
        self.target = core.deserialize(staticdata)
        local dir = vector.normalize(self.target-self.origin)
        local dist
        for object in core.objects_inside_radius(self.origin, SPEAR_RANGE+4) do --largely copied from cs_mobs:dagger
            local entity = object:get_luaentity()
            if mobkit.is_alive(object) and object:get_properties().pointable and (not entity
            or entity.name ~= "__builtin:item" and entity.name ~= "cs_abilities:aerwings"
            and entity.name ~= "cs_abilities:gunspear" and entity.name ~= "cs_abilities:spear_conveyor") then
                local opos = object:get_pos()
                local odist = vector.distance(self.origin, opos)
                local odiff = vector.dot(dir, vector.direction(self.origin, opos))
                if odiff > 0.96 and (not dist or odist < dist) then self.targetobj = object; dist = odist end
            end
        end
        --core.chat_send_all(dump(self.targetobj))
        self:update_velocity(true)
    end,
    on_step = function (self, delta)
        if not self.velocity then return end
        self:update_velocity()
        local pos = self.object:get_pos()+self.velocity*delta
        for pointed in core.raycast(self.object:get_pos(), pos, true, false, {nodes={["group:speargun_transparent"]=false}}) do
            if pointed and pointed.intersection_point and pointed.ref ~= self.object then
                pos = pointed.intersection_point-vector.normalize(self.velocity)*0.5
                if pointed.ref then pointed.ref:punch(self.object, nil, {damage_groups={fleshy=7}}, vector.normalize(self.velocity)) end
                self.velocity = nil
                self.grounded = true
                break
            end
        end
        if vector.distance(self.origin, pos) > SPEAR_RANGE then
            pos = self.origin+SPEAR_RANGE*vector.normalize(pos-self.origin)
            self.velocity = nil
        end
        self.object:set_pos(pos)
        if not self.velocity and self.conveyor then self.conveyor:get_luaentity():trigger() end
        if self.conveyor then spear_particles(self.object, self.conveyor, delta) end
    end
})

core.register_entity("cs_abilities:spear_conveyor", {
    initial_properties = {
        physical = false,
        is_visible = false,
        static_save = false
    },
    on_activate = function (self)
        self.object:set_armor_groups({immortal=1})
    end,
    trigger = function (self)
        self.object:set_velocity(CONVEYOR_SPEED*vector.normalize(self.gunspear:get_pos()-self.object:get_pos()))
    end,
    on_step = function (self, delta)
        local vel = self.object:get_velocity()
        local dist = self.gunspear:get_pos()-self.object:get_pos()
        if vel ~= vector.zero() and (vector.dot(vel, dist)/vector.length(vel) < 1
        or vector.dot(vel, dist-vector.new(0, 2, 0))/vector.length(vel) < 1) then
            self:release(delta)
        end
    end,
    release = function (self, delta)
        local vel = self.object:get_velocity()
        for _, object in ipairs(self.object:get_children()) do
            object:set_detach()
            object:set_pos(self.object:get_pos()-vel*delta)
            object:add_velocity(vel*0.8)
            if self.gunspear:get_luaentity().grounded then celestial_spire.ground(object) end
        end
        self.gunspear:remove()
        self.object:remove()
    end
})

return restock_speargun