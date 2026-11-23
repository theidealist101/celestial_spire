---@diagnostic disable: need-check-nil

local function goblin_logic(self)
    if not mobkit.timer(self, 1) or celestial_spire.vitals(self) then return end
    local priority = mobkit.get_queue_priority(self)
    if priority < 10 then
        local target = mobkit.get_nearby_player(self)
        if target and not target:get_armor_groups().immortal then mobkit.hq_hunt(self, 10, target) end
    end
    if mobkit.is_queue_empty_high(self) then mobkit.hq_roam(self, 0) end
end

local function goblin_punch(self, source, _, toolcaps, dir)
    if not mobkit.is_alive(self) then return end
    mobkit.hurt(self, toolcaps.damage_groups.fleshy or 1)
    self.object:add_velocity(dir*3)
    if mobkit.is_alive(self) and source and source:is_player() then
        mobkit.clear_queue_high(self)
        mobkit.hq_hunt(self, 10, source)
    end
end

core.register_entity("cs_mobs:goblin", {
    initial_properties = {
        physical = true,
        collide_with_objects = false,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "goblin.gltf",
        textures = {"goblin.png"},
        collisionbox = {-0.375, 0, -0.375, 0.375, 1.5, 0.375},
        selectionbox = {-0.375, 0, -0.375, 0.375, 1.5, 0.375}
    },
    timeout = 300,
    buoyancy = 0.5,
    max_hp = 10,
    max_speed = 10,
    jump_height = 2,
    view_range = 32,
    on_activate = mobkit.actfunc,
    on_step = mobkit.stepfunc,
    get_staticdata = mobkit.statfunc,
    logic = goblin_logic,
    on_punch = goblin_punch,
    attack = {range=1.5, damage_groups={fleshy=4}},
    armor_groups = {fleshy=100},
    animations = {stand={}, walk={}, fast={}, attack={loop=false}},
    drop = {"cs_core:heart"},
    pound_immune = true
})

celestial_spire.register_spawn({
    entity = "cs_mobs:goblin",
    spawn_on = "cs_core:grass"
})

core.register_entity("cs_mobs:thornback", {
    initial_properties = {
        physical = true,
        collide_with_objects = false,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "thornback.gltf",
        textures = {"thornback.png"},
        collisionbox = {-0.5, 0, -0.5, 0.5, 1, 0.5},
        selectionbox = {-0.75, 0, -0.75, 0.75, 1.5, 0.75}
    },
    timeout = 300,
    buoyancy = 1.5,
    max_hp = 30,
    max_speed = 8,
    jump_height = 3,
    view_range = 16,
    on_activate = mobkit.actfunc,
    on_step = mobkit.stepfunc,
    get_staticdata = mobkit.statfunc,
    logic = goblin_logic,
    on_punch = goblin_punch,
    attack = {range=1.5, damage_groups={fleshy=8}},
    armor_groups = {fleshy=100},
    animations = {stand={}, walk={}, fast={}, attack={}},
    drop = {"cs_core:heart 3"},
    pound_immune = 8
})

celestial_spire.register_spawn({
    entity = "cs_mobs:thornback",
    spawn_on = "cs_core:cloud",
    weight = 3,
    max_dist = 150
})

celestial_spire.register_spawn({
    entity = "cs_mobs:thornback",
    spawn_on = {"cs_core:cloud2", "cs_core:cloud3"},
    max_dist = 150
})

core.register_entity("cs_mobs:hewling", {
    initial_properties = {
        physical = true,
        collide_with_objects = false,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "hewling.gltf",
        textures = {"hewling.png"},
        collisionbox = {-0.375, 0, -0.375, 0.375, 1.125, 0.375},
        selectionbox = {-0.375, 0, -0.375, 0.375, 1.125, 0.375}
    },
    timeout = 300,
    buoyancy = 0.5,
    max_hp = 20,
    max_speed = 10,
    jump_height = 2,
    view_range = 32,
    on_activate = mobkit.actfunc,
    on_step = mobkit.stepfunc,
    get_staticdata = mobkit.statfunc,
    logic = goblin_logic,
    on_punch = goblin_punch,
    attack = {range=1.5, damage_groups={fleshy=6}},
    armor_groups = {fleshy=100},
    animations = {stand={}, walk={}, fast={}, attack={loop=false}},
    drop = {"cs_core:heart 2"},
    pound_immune = true
})

celestial_spire.register_spawn({
    entity = "cs_mobs:hewling",
    spawn_on = "cs_core:spire_bricks",
    weight = 0.5,
    max_dist = 16
})

celestial_spire.register_spawn({
    spawntype = "spire",
    entity = "cs_mobs:hewling",
    spawn_on = "cs_core:spire_bricks",
    weight = 2
})