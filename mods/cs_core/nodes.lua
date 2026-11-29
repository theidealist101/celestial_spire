core.register_node("cs_core:cloudlands_air", {
    description = "Cloudlands Air",
    walkable = false,
    pointable = false,
    buildable_to = true,
    floodable = true,
    drawtype = "airlike",
    paramtype = "light",
    sunlight_propagates = true,
    groups = {not_in_creative_inventory=1}
})

core.register_node("cs_core:void", {
    description = "Void Air",
    walkable = false,
    pointable = false,
    drawtype = "airlike",
    damage_per_second = 10000,
    paramtype = "light",
    sunlight_propagates = true,
    groups = {not_in_creative_inventory=1}
})

core.register_node("cs_core:spire_air", {
    description = "Spire Air",
    walkable = false,
    pointable = false,
    buildable_to = true,
    floodable = true,
    drawtype = "airlike",
    paramtype = "light",
    groups = {not_in_creative_inventory=1}
})

core.register_node("cs_core:spire_bricks", {
    description = "Spire Bricks",
    tiles = {"cs_core_spire_bricks.png"},
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1}
})

for i = 1, 3 do
    local j = i == 1 and "" or tostring(i)
    core.register_node("cs_core:cloud"..j, {
        description = "Cloud",
        --drawtype = "glasslike",
        tiles = {"cs_core_cloud"..j..".png^[opacity:200"},
        --use_texture_alpha = "blend",
        sounds = sounds.node_sound_dirt_defaults(),
        groups = {crumbly=1, cloud=1}
    })
    core.register_ore({
        ore_type = "blob",
        ore = "cs_core:cloud"..j,
        wherein = "cs_core:cloudlands_air",
        clust_scarcity = 30000,
        clust_size = 8,
        clust_num_ores = 200,
        y_min = 8,
        y_max = 24,
        noise_params = {
            offset = -0.2,
            spread = vector.new(8, 4, 8),
            octaves = 2
        }
    })
end

core.register_node("cs_core:grass", {
    description = "Grass",
    tiles = {"cs_core_grass_top.png", "cs_core_dirt.png", "cs_core_grass.png"},
    sounds = sounds.node_sound_dirt_defaults({
		footstep = {name = "default_grass_footstep", gain = 0.25},
	}),
    groups = {crumbly=1}
})

core.register_node("cs_core:dirt", {
    description = "Dirt",
    tiles = {"cs_core_dirt.png"},
    sounds = sounds.node_sound_dirt_defaults(),
    groups = {crumbly=1}
})

core.register_decoration({
    deco_type = "simple",
    place_on = "cs_core:dirt",
    sidelen = 8,
    fill_ratio = 10,
    y_min = 0,
    y_max = 32,
    decoration = "cs_core:grass",
    place_offset_y = -1,
    flags = "all_floors, force_placement"
})

core.register_node("cs_core:slime", {
    description = "Slime\n"..core.colorize("#cccccc", "Can be placed and broken"),
    drawtype = "glasslike",
    tiles = {"cs_core_slime_frame.png^cs_core_slime.png"},
    use_texture_alpha = "blend",
    sounds = sounds.node_sound_ice_defaults(),
    stack_max = 9999,
    groups = {temporary=1}
})

local crate_drops, spire_drops = {}, {}
local crate_weights, spire_weights = 0, 0
function celestial_spire.register_crate_drop(item, weight, spire)
    assert(item, "no item in registered crate drop")
    weight = weight or 1
    table.insert(spire and spire_drops or crate_drops, {item, weight, spire})
    if spire then spire_weights = spire_weights+weight
    else crate_weights = crate_weights+weight end
end

core.register_node("cs_core:crate", {
    description = "Crate",
    tiles = {"cs_core_crate.png"},
    sounds = sounds.node_sound_wood_defaults(),
    groups = {temporary=1},
    drop = {},
    infotext = "Smash crate",
    on_dig = function (pos, node, player)
        if not player:get_inventory():contains_item("main", "cs_core:bifrost_orb") then
            local give = true
            for object in core.objects_inside_radius(pos, 32) do
                local entity = object:get_luaentity()
                if entity and entity.name == "__builtin:item"
                and ItemStack(entity.itemstring):get_name() == "cs_core:bifrost_orb" then give = false end
            end
            if give then
                core.add_item(pos, "cs_core:bifrost_orb")
                return core.node_dig(pos, node, player)
            end
        end
        celestial_spire.do_crate_drop(pos)
        return core.node_dig(pos, node, player)
    end
})

function celestial_spire.do_crate_drop(pos, spire)
    local wpos = math.random()*(spire and spire_weights or crate_weights)
    for _, defs in ipairs(spire and spire_drops or crate_drops) do
        wpos = wpos-defs[2]
        if wpos < 0 then
            core.add_item(pos, defs[1])
            return true
        end
    end
end

celestial_spire.register_crate_drop("cs_core:slime 2", 0.5)
celestial_spire.register_crate_drop("cs_core:heart 4")
celestial_spire.register_crate_drop("cs_core:heart 4", 1, true)
celestial_spire.register_crate_drop("cs_core:tidepod", 0.5, true)

core.register_decoration({
    deco_type = "simple",
    place_on = "cs_core:grass",
    sidelen = 8,
    fill_ratio = 0.005,
    y_min = 0,
    y_max = 32,
    decoration = "cs_core:crate",
    flags = "all_floors, force_placement"
})

core.register_decoration({
    deco_type = "simple",
    place_on = "group:cloud",
    sidelen = 8,
    fill_ratio = 0.001,
    y_min = 0,
    y_max = 32,
    decoration = "cs_core:crate",
    flags = "all_floors, force_placement"
})

core.register_node("cs_core:aer_bricks", {
    description = "Aer Bricks",
    tiles = {"cs_core_aer_bricks.png"},
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1}
})

core.register_node("cs_core:aer_sigil", {
    description = "Aer Sigil",
    tiles = {"cs_core_aer_sigil.png"},
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1}
})

core.register_node("cs_core:aer_pillar", {
    description = "Aer Pillar",
    tiles = {"cs_core_aer_pillar_top.png", "cs_core_aer_pillar_top.png", "cs_core_aer_pillar.png"},
    sounds = sounds.node_sound_stone_defaults(),
    paramtype2 = "wallmounted",
    groups = {cracky=1}
})

core.register_node("cs_core:aer_slab", {
    description = "Aer Slab",
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={-0.5, -0.5, -0.5, 0.5, 0, 0.5}},
    tiles = {"cs_core_aer_bricks.png"},
    paramtype = "light",
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1}
})

core.register_node("cs_core:aer_stairs", {
    description = "Aer Stairs",
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={{-0.5, -0.5, -0.5, 0.5, 0, 0.5}, {-0.5, 0, 0, 0.5, 0.5, 0.5}}},
    tiles = {"cs_core_aer_bricks.png"},
    paramtype = "light",
    paramtype2 = "4dir",
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1}
})

core.register_node("cs_core:aer_roof", {
    description = "Aer Roof",
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={{-0.5, 0, -0.5, 0.5, 0.5, 0.5}, {-0.5, -0.5, 0, 0.5, 0, 0.5}}},
    tiles = {"cs_core_aer_bricks.png"},
    paramtype = "light",
    paramtype2 = "4dir",
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1}
})

core.register_node("cs_core:aer_tile", {
    description = "Aer Tile",
    tiles = {"cs_core_aer_tile.png"},
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1}
})

core.register_decoration({
    deco_type = "simple",
    place_on = "cs_core:aer_tile",
    sidelen = 8,
    fill_ratio = 0.1,
    y_min = 0,
    y_max = 32,
    decoration = "cs_core:aer_bricks",
    place_offset_y = -1,
    flags = "all_floors, force_placement"
})

core.register_node("cs_core:nest", {
    description = "Nest",
    --drawtype = "allfaces",
    tiles = {"cs_core_nest.png"},
    --use_texture_alpha = "clip",
    sounds = sounds.node_sound_leaves_defaults(),
    groups = {snappy=1}
})

core.register_node("cs_core:down", {
    description = "Down",
    drawtype = "firelike",
    tiles = {"cs_core_down.png"},
    use_texture_alpha = "clip",
    paramtype = "light",
    sunlight_propagates = true,
    light_source = 7,
    walkable = false,
    selection_box = {type="fixed", fixed={-0.375, -0.5, -0.375, 0.375, -0.125, 0.375}},
    sounds = sounds.node_sound_leaves_defaults(),
    groups = {snappy=1}
})

core.register_node("cs_core:egg", {
    description = "Egg",
    drawtype = "mesh",
    mesh = "egg.obj",
    visual_scale = 2,
    wield_scale = vector.new(2, 2, 2),
    tiles = {"egg.png"},
    paramtype = "light",
    sunlight_propagates = true,
    collision_box = {type="fixed", fixed={-0.75, -0.5, -0.5, 0.75, 0.5, 0.5}},
    selection_box = {type="fixed", fixed={-0.75, -0.5, -0.5, 0.75, 0.5, 0.5}},
    sounds = sounds.node_sound_wood_defaults(),
    groups = {choppy=1}
})

local nest_tablet_text = [[The tower's blight grows stronger each day.
The last of my companions has fallen to thornbacks.
If any other aerfolk survive somewhere, I do not know.

Within this egg lies our final hope, the very last of our people.
I feel myself growing weak, I can only keep running so long. I doubt I will live to see it hatch.

I shall lay it alongside this tablet, near the ruins of the airjump shrine,
out of reach of the goblins that now infest the place.
The chest contains the last remaining tridents, our traditional weapons.
If anyone happens upon this, take care of the egg for me.

If you are the one born from the egg, then good luck.]]

core.register_node("cs_core:nest_tablet", {
    description = "Nest Tablet",
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={-0.375, -0.5, -0.25, 0.375, 0.5, 0.25}},
    tiles = {"cs_core_aer_tablet_top.png", "cs_core_aer_tablet_top.png", "cs_core_aer_tablet_side.png",
        "cs_core_aer_tablet_side.png", "cs_core_aer_tablet.png", "cs_core_aer_tablet.png"},
    paramtype = "light",
    sunlight_propagates = true,
    paramtype2 = "4dir",
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1},
    infotext = "Read tablet",
    on_rightclick = function (_, _, player)
        core.chat_send_player(player:get_player_name(), core.colorize("#ffff00", nest_tablet_text))
    end
})

local queen_tablet_text = [[We the Queen Celeste of all the aerfolk give this commandment unto our subjects.
We are in dire need. The Spireblight is encroaching upon us.
Its effects we have seen; the afflicted gain unnatural powers at the cost of their minds.
The numbers of our people dwindle, and something must be done.

We have arrived at the decision to prepare for an invasion of this accursed tower.
Arms shall be manufactured and stockpiled in all quarters.
Tridents and spearguns shall be kept at the treasury next to the Spire itself,
that in time of need our people may take refuge therein.

The incursion must wait a short time, we are not ready for the task.
We feel a tiredness setting on - we must rest for a time -
as soon as the fatigue departs we shall lead our people to victory.]]

core.register_node("cs_core:queen_tablet", {
    description = "Queen Tablet",
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={-0.375, -0.5, -0.25, 0.375, 0.5, 0.25}},
    tiles = {"cs_core_aer_tablet_top.png", "cs_core_aer_tablet_top.png", "cs_core_aer_tablet_side.png",
        "cs_core_aer_tablet_side.png", "cs_core_aer_tablet.png", "cs_core_aer_tablet.png"},
    paramtype = "light",
    sunlight_propagates = true,
    paramtype2 = "4dir",
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1},
    infotext = "Read tablet",
    on_rightclick = function (_, _, player)
        core.chat_send_player(player:get_player_name(), core.colorize("#ffff00", queen_tablet_text))
    end
})

local lore_tablet_text = {
    [[Urgent despatch from the royal treasurer to the Queen.
This morning at the second hour our entire stock of tridents was discovered missing.
Decurion Espere, a gravid buck, has also abandoned their post by night; whether to track the thief or thieving themselves, we know not.
Only three healthy individuals remain here, we do not have the resources to hunt them down.
Requesting more manpower or alternative instructions.]],
    [[Observation 435-25-11-MM26
Maelstrom radius increased by 45.14cm since yesterday.
A fine, dark green filament can now be seen stretching through the centre perpendicular to the plane of the clouds.
Unable to approach due to unknown toxic gas emanating from it, so exact dimensions and composition are unknown.
Appears roughly 5mm in diameter, composed of a solid fleshy substance.
Further observation necessary to ascertain rate of growth.]],
    [[...after all, some of the people they've taken already must have known how to work the clouds into solid brick.
Why should it be any surprise that they're using our own materials against us now?
I can't go near the airjump shrine any more with all the goblins spewing out of the place.
Wish someone could get close enough to...]],
    [[I AM STRATUS
STRATUS LIKE YOU
COME IF WANT WEAPON
COME TO STRATUS
STRATUS PROTECT YOU
YOU PROTECT STRATUS]],
    [[It's coming for everyone. None of us can escape.
I saw my own partner unminded, taken by the blight.
There's no point in going on any more.
I hope something of our people survives, but for me, this is the end.]]
}

core.register_node("cs_core:lore_tablet", {
    description = "Lore Tablet",
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={-0.375, -0.5, -0.25, 0.375, 0.5, 0.25}},
    tiles = {"cs_core_aer_tablet_top.png", "cs_core_aer_tablet_top.png", "cs_core_aer_tablet_side.png",
        "cs_core_aer_tablet_side.png", "cs_core_aer_tablet.png", "cs_core_aer_tablet.png"},
    paramtype = "light",
    sunlight_propagates = true,
    paramtype2 = "4dir",
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1},
    infotext = "Read tablet",
    on_rightclick = function (pos, _, player)
        core.chat_send_player(player:get_player_name(), core.colorize("#ffff00", lore_tablet_text[PcgRandom(pos.y*4+pos.x*2+pos.z):next(1, #lore_tablet_text)]))
    end
})

local thanks_tablet_text = [[Thank you for playing my little game so far!
Unfortunately a month is not much time, so this is where it ends for now.

A shame, because the next area is where the combat and movement system will really come into its own.
With the addition of the glide ability, which you can see above the top of the Spire,
the dangers of using the speargun in an unenclosed space are gone, and you can fly indefinitely.
This final layer, the Empyrean, will consist mainly of large planetoids with wide gaps between for you to soar across,
and sparse but strong enemies and minibosses which you can fight without ever needing to touch the ground.

Keep an eye out for further updates, and for now, enjoy playing around with glide and exploring what's left,
you might have missed a few things along the way!]]

core.register_node("cs_core:thanks_tablet", {
    description = "Thanks Tablet",
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={-0.375, -0.5, -0.25, 0.375, 0.5, 0.25}},
    tiles = {"cs_core_aer_tablet_top.png", "cs_core_aer_tablet_top.png", "cs_core_aer_tablet_side.png",
        "cs_core_aer_tablet_side.png", "cs_core_aer_tablet.png", "cs_core_aer_tablet.png"},
    paramtype = "light",
    sunlight_propagates = true,
    paramtype2 = "4dir",
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1},
    infotext = "Read tablet",
    on_rightclick = function (pos, _, player)
        core.chat_send_player(player:get_player_name(), core.colorize("#ffff00", thanks_tablet_text))
    end
})

core.register_decoration({
    deco_type = "simple",
    place_on = "cs_core:grass",
    sidelen = 8,
    fill_ratio = 0.0002,
    y_min = 0,
    y_max = 32,
    decoration = "cs_core:lore_tablet",
    flags = "all_floors, force_placement"
})

-- why the fuck did I put so much effort into a stupid gag

core.register_node("cs_core:silly_obsidian", {
    description = "Silly Obsidian",
    tiles = {"cs_core_silly_obsidian.png"},
    sounds = sounds.node_sound_glass_defaults(),
    groups = {cracky=1}
})

core.register_node("cs_core:silly_log", {
    description = "Silly Log",
    tiles = {"cs_core_silly_log_top.png", "cs_core_silly_log_top.png", "cs_core_silly_log.png"},
    sounds = sounds.node_sound_wood_defaults(),
    paramtype2 = "wallmounted",
    groups = {choppy=1}
})

core.register_node("cs_core:silly_leaves", {
    description = "Silly Leaves",
    drawtype = "allfaces",
    tiles = {"cs_core_silly_leaves.png"},
    sounds = sounds.node_sound_leaves_defaults(),
    groups = {snappy=1}
})

core.register_node("cs_core:silly_water_source", {
    description = "Silly Water Source",
    drawtype = "liquid",
    tiles = {
        {name="cs_core_silly_water.png", animation={type="vertical_frames", length=1}, backface_culling=false},
        {name="cs_core_silly_water.png", animation={type="vertical_frames", length=1}}
    },
    use_texture_alpha = "blend",
    paramtype = "light",
    sunlight_propagates = true,
    paramtype2 = "liquid",
    walkable = false,
    pointable = false,
    liquidtype = "source",
    liquid_alternative_source = "cs_core:silly_water_source",
    liquid_alternative_flowing = "cs_core:silly_water_flowing",
    liquid_viscosity = 0,
    liquid_renewable = false,
    liquid_range = 8,
    drowning = 1,
    waving = 3,
    groups = {water_source=1, water=1},
    sounds = sounds.node_sound_water_defaults({footstep={name = "default_water_footstep", gain = 0.05}})
})

core.register_node("cs_core:silly_water_flowing", {
    description = "Silly Water Flowing",
    drawtype = "flowingliquid",
    tiles = {
        {name="cs_core_silly_water.png", animation={type="vertical_frames", length=0.4}, backface_culling=false},
        {name="cs_core_silly_water.png", animation={type="vertical_frames", length=0.4}}
    },
    special_tiles = {
        {name="cs_core_silly_water.png", animation={type="vertical_frames", length=0.4}, backface_culling=false},
        {name="cs_core_silly_water.png", animation={type="vertical_frames", length=0.4}}
    },
    use_texture_alpha = "blend",
    paramtype = "light",
    sunlight_propagates = true,
    paramtype2 = "liquid",
    walkable = false,
    pointable = false,
    liquidtype = "flowing",
    liquid_alternative_source = "cs_core:silly_water_source",
    liquid_alternative_flowing = "cs_core:silly_water_flowing",
    liquid_viscosity = 0,
    liquid_renewable = false,
    liquid_range = 8,
    drowning = 1,
    waving = 3,
    groups = {water_source=1, water=1, not_in_creative_inventory=1},
    sounds = sounds.node_sound_water_defaults({footstep={name = "default_water_footstep", gain = 0.05}})
})

-- gag over

core.register_craftitem("cs_core:royal_seal", {
    description = "Royal Seal\n"..core.colorize("#cccccc", "Unlocks certain chests"),
    inventory_image = "cs_core_royal_seal.png",
    stack_max = 9999
})

local function register_chest(name, defs)
    core.register_node(name, {
        description = defs.description,
        drawtype = "mesh",
        mesh = "chest.obj",
        tiles = {defs.tile},
        visual_scale = 2,
        wield_scale = {x=2, y=2, z=2},
        collision_box = {type="fixed", fixed={-0.75, -0.5, -0.5, 0.75, 0.5, 0.5}},
        selection_box = {type="fixed", fixed={-0.75, -0.5, -0.5, 0.75, 0.5, 0.5}},
        paramtype = "light",
        paramtype2 = "4dir",
        sounds = sounds.node_sound_wood_defaults(),
        groups = {choppy=1},
        infotext = "Collect gear from chest",
        on_rightclick = function (pos, node, player, ...)
            if defs.on_rightclick(pos, node, player, ...) then
                core.swap_node(pos, {name=name.."_open", param1=node.param1, param2=node.param2})
            end
            return player:get_wielded_item()
        end
    })
    core.register_node(name.."_open", {
        description = defs.description,
        drawtype = "mesh",
        mesh = "chest_open.obj",
        tiles = {defs.tile},
        visual_scale = 2,
        wield_scale = {x=2, y=2, z=2},
        collision_box = {type="fixed", fixed={-0.75, -0.5, -0.5, 0.75, 0.125, 0.5}},
        selection_box = {type="fixed", fixed={-0.75, -0.5, -0.5, 0.75, 0.125, 0.5}},
        paramtype = "light",
        paramtype2 = "4dir",
        sounds = sounds.node_sound_wood_defaults(),
        groups = {choppy=1, not_in_creative_inventory=1},
        drop = name,
        infotext = "Collect gear from chest",
        on_rightclick = function(pos, node, player, ...)
            defs.on_rightclick(pos, node, player, ...)
            return player:get_wielded_item()
        end
    })
end

register_chest("cs_core:nest_chest", {
    description = "Nest Chest",
    tile = "chest.png",
    on_rightclick = function (_, _, player)
        celestial_spire.grant_ability(player, "trident")
        return true
    end
})

register_chest("cs_core:royal_chest", {
    description = "Royal Chest",
    tile = "royal_chest.png",
    on_rightclick = function (_, node, player, itemstack)
        if itemstack:get_name() == "cs_core:royal_seal" or node.name ~= "cs_core:royal_chest" then
            celestial_spire.grant_ability(player, "speargun")
            return true
        end
        core.chat_send_player(player:get_player_name(), core.colorize("#ffff00", "The chest is locked with a royal seal."))
    end
})

register_chest("cs_core:chest", {
    description = "Chest",
    tile = "chest.png",
    on_rightclick = function (pos, _, player)
        local meta = core.get_meta(pos)
        local name = player:get_player_name()
        if not meta:get(name) then
            meta:set_string(name, "yes")
            player:get_inventory():add_item("main", "cs_abilities:ambrosia")
            return true
        end
    end
})

core.register_craftitem("cs_core:tofu", {
    description = "Tofu\n"..core.colorize("#cccccc", "Heals 4 HP"),
    inventory_image = "cs_core_tofu.png",
    on_use = core.item_eat(4),
    stack_max = 9999
})

core.register_craftitem("cs_core:nothingburger", {
    description = "Nothing Burger\n"..core.colorize("#cccccc", "Heals 8 HP"),
    inventory_image = "cs_core_nothingburger.png",
    on_use = core.item_eat(8),
    stack_max = 9999
})

core.register_craftitem("cs_core:apple", {
    description = "Apple\n"..core.colorize("#cccccc", "Heals ?? HP"),
    inventory_image = "cs_core_apple.png",
    stack_max = 9999,
    on_use = function (itemstack, user, pointed)
        return core.do_item_eat(math.random(-4, 6)*2, nil, itemstack, user, pointed)
    end
})

celestial_spire.register_crate_drop("cs_core:tofu", 2)
celestial_spire.register_crate_drop("cs_core:nothingburger", 0.5)
celestial_spire.register_crate_drop("cs_core:apple", 0.3)
celestial_spire.register_crate_drop("cs_core:nothingburger", 1, true)
celestial_spire.register_crate_drop("cs_core:apple_real", 0.5, true)

core.register_node("cs_core:lantern", {
    description = "Lantern",
    drawtype = "mesh",
    mesh = "lantern.obj",
    tiles = {"lantern.png"},
    visual_scale = 2,
    wield_scale = {x=2, y=2, z=2},
    paramtype = "light",
    light_source = 14,
    walkable = false,
    selection_box = {type="fixed", fixed={
        {-0.375, -0.5, -0.375, 0.375, 0.25, 0.375},
        {-0.25, 0.25, -0.25, 0.25, 0.5, 0.25}
    }},
    sounds = sounds.node_sound_glass_defaults(),
    groups = {cracky=1}
})

core.register_abm({
    nodenames = {"cs_core:lantern"},
    interval = 10,
    chance = 1,
    min_y = 47,
    action = function (pos)
        if core.get_node(pos+vector.new(0, -1, 0)).name == "cs_core:spire_air"
        and core.get_node(pos+vector.new(0, 1, 0)).name == "cs_core:spire_air" then
            core.set_node(pos, {name="cs_core:spire_air"})
        end
    end
})

core.register_node("cs_core:spire_grille", {
    description = "Spire Grille",
    drawtype = "glasslike",
    tiles = {"cs_core_spire_grille.png"},
    use_texture_alpha = "clip",
    paramtype = "light",
    sunlight_propagates = true,
    sounds = sounds.node_sound_leaves_defaults(),
    groups = {snappy=1, speargun_transparent=1}
})

core.register_node("cs_core:spire_slab", {
    description = "Spire Slab",
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={-0.5, -0.5, -0.5, 0.5, 0, 0.5}},
    tiles = {"cs_core_spire_bricks.png"},
    paramtype = "light",
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1}
})

core.register_node("cs_core:spire_shelf", {
    description = "Spire Shelf",
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={-0.5, 0, -0.5, 0.5, 0.5, 0.5}},
    tiles = {"cs_core_spire_bricks.png"},
    paramtype = "light",
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1}
})

core.register_node("cs_core:spire_stairs", {
    description = "Spire Stairs",
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={{-0.5, -0.5, -0.5, 0.5, 0, 0.5}, {-0.5, 0, 0, 0.5, 0.5, 0.5}}},
    tiles = {"cs_core_spire_bricks.png"},
    paramtype = "light",
    paramtype2 = "4dir",
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1}
})

core.register_node("cs_core:spire_roof", {
    description = "Spire Roof",
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={{-0.5, 0, -0.5, 0.5, 0.5, 0.5}, {-0.5, -0.5, 0, 0.5, 0, 0.5}}},
    tiles = {"cs_core_spire_bricks.png"},
    paramtype = "light",
    paramtype2 = "4dir",
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1}
})

core.register_craftitem("cs_core:goldcoin", {
    description = "Gold Coin\n"..core.colorize("#cccccc", "Can be traded with merchants\nMerchants to be added in a future update"),
    inventory_image = "cs_core_goldcoin.png",
    stack_max = 9999
})

celestial_spire.register_crate_drop("cs_core:goldcoin 20", 0.5, true)

core.register_node("cs_core:goldpile", {
    description = "Gold",
    drawtype = "nodebox",
    node_box = {type="leveled", fixed={-0.5, -0.5, -0.5, 0.5, 0.5, 0.5}},
    tiles = {"cs_core_goldpile.png"},
    paramtype = "light",
    sunlight_propagates = true,
    paramtype2 = "leveled",
    place_param2 = 16,
    walkable = false,
    sounds = sounds.node_sound_gravel_defaults(),
    groups = {crumbly=1, temporary=1},
    infotext = "Collect gold",
    drop = {},
    on_destruct = function (pos)
        core.add_item(pos, "cs_core:goldcoin "..math.ceil(core.get_node(pos).param2*0.25))
    end
})

core.register_decoration({
    deco_type = "simple",
    place_on = "cs_core:spire_bricks",
    sidelen = 4,
    noise_params = {
        scale = 0.02,
        offset = 0,
        spread = {x=32, y=8, z=32},
        seed = 1337,
        octaves = 2,
        flags = "absvalue"
    },
    y_min = 47,
    y_max = 1000,
    spawn_by = "cs_core:spire_air",
    check_offset = 0,
    num_spawn_by = 2,
    flags = "all_floors, force_placement",
    decoration = "cs_core:goldpile",
    param2 = 1,
    param2_max = 32
})

local spire_loot_weights = 40
local arena_loot_weights = 40
local registered_spire_loot = {["cs_core:spire_air"]={spire_loot_weights}}

function celestial_spire.register_spire_loot(node, weight, not_in_arena)
    weight = weight or 1
    registered_spire_loot[node] = {weight, not_in_arena}
    spire_loot_weights = spire_loot_weights+weight
    if not not_in_arena then arena_loot_weights = arena_loot_weights+weight end
end

core.register_node("cs_core:spire_loot", {
    description = "Spire Loot (how did you get this?)",
    groups = {not_in_creative_inventory=1}
})

core.register_abm({
    nodenames = {"cs_core:spire_loot"},
    interval = 1,
    chance = 1,
    min_y = 47,
    action = function (pos)
        local arena = pos.y > 512
        local wpos = (PcgRandom(pos.y*4+pos.x*2+pos.z):next()*0.01)%(arena and arena_loot_weights or spire_loot_weights)
        for node, data in pairs(registered_spire_loot) do if not (arena and data[2]) then
            wpos = wpos-data[1]
            if wpos < 0 then
                core.set_node(pos, {name=node})
                return
            end
        end end
    end
})

celestial_spire.register_spire_loot("cs_core:craftinator", 3, true)
celestial_spire.register_spire_loot("cs_core:campfire", 5, true)