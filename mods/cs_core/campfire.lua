core.register_node("cs_core:campfire_lit", {
    description = "Campfire",
    drawtype = "mesh",
    mesh = "campfire.obj",
    tiles = {{name="campfire_animated.png", animation={type="vertical_frames", aspect_w=32, aspect_h=32, length=0.4}}},
    use_texture_alpha = "clip",
    visual_scale = 2,
    wield_scale = vector.new(2, 2, 2),
    paramtype = "light",
    sunlight_propagates = true,
    light_source = 14,
    walkable = false,
    selection_box = {type="fixed", fixed={-0.375, -0.5, -0.375, 0.375, 0.25, 0.375}},
    sounds = sounds.node_sound_wood_defaults(),
    groups = {choppy=1, not_in_creative_inventory=1},
    infotext = "Set or remove respawn point",
    drop = "cs_core:campfire",
    on_rightclick = function (pos, _, player)
        if vector.equals(celestial_spire.get_respawn(player), pos) then
            celestial_spire.set_respawn(player)
            core.chat_send_player(player:get_player_name(), core.colorize("#00ff00", "Respawn point removed!"))
            core.swap_node(pos, {name="cs_core:campfire"})
        else
            celestial_spire.set_respawn(player, pos)
            core.chat_send_player(player:get_player_name(), core.colorize("#00ff00", "Respawn point set!"))
        end
        --player:set_hp(100000)
        core.get_node_timer(pos):start(1)
    end,
    on_timer = function (pos)
        for _, player in ipairs(core.get_connected_players()) do
            if vector.equals(celestial_spire.get_respawn(player), pos) then return true end
        end
        core.swap_node(pos, {name="cs_core:campfire"})
        return true
    end
})

core.register_node("cs_core:campfire", {
    description = "Campfire",
    drawtype = "mesh",
    mesh = "campfire.obj",
    tiles = {"campfire_unlit.png"},
    use_texture_alpha = "clip",
    visual_scale = 2,
    wield_scale = vector.new(2, 2, 2),
    paramtype = "light",
    sunlight_propagates = true,
    walkable = false,
    selection_box = {type="fixed", fixed={-0.375, -0.5, -0.375, 0.375, 0.25, 0.375}},
    sounds = sounds.node_sound_wood_defaults(),
    groups = {choppy=1},
    infotext = "Set or remove respawn point",
    on_rightclick = function (pos, _, player)
        celestial_spire.set_respawn(player, pos)
        --player:set_hp(100000)
        core.chat_send_player(player:get_player_name(), core.colorize("#00ff00", "Respawn point set!"))
        core.swap_node(pos, {name="cs_core:campfire_lit"})
        core.get_node_timer(pos):start(1)
    end,
    on_timer = function (pos)
        for _, player in ipairs(core.get_connected_players()) do
            local respawn = celestial_spire.get_respawn(player)
            if respawn and vector.equals(respawn, pos) then
                core.swap_node(pos, {name="cs_core:campfire_lit"})
                return true
            end
        end
        return true
    end
})

core.register_abm({
    nodenames = {"cs_core:campfire", "cs_core:campfire_lit"},
    interval = 10,
    chance = 1,
    action = function (pos)
        local timer = core.get_node_timer(pos)
        if not timer:is_started() then timer:start(1) end
    end
})

function celestial_spire.set_respawn(player, pos)
    player:get_meta():set_string("respawn", pos and core.serialize(pos))
end

function celestial_spire.get_respawn(player)
    local out = player:get_meta():get("respawn")
    return out and core.deserialize(out) or celestial_spire.worldspawn, not out
end

core.register_on_respawnplayer(function(player)
    local respawn, missing = celestial_spire.get_respawn(player)
    if respawn then
        player:set_pos(respawn)
        if missing then
            core.chat_send_player(player:get_player_name(), core.colorize("#ffff00", "No respawn point, returning to world spawn"))
            celestial_spire.set_respawn(player, celestial_spire.worldspawn)
        end
        return true
    end
end)

core.register_node("cs_core:campfire_dirt", {
    description = "Dirt",
    tiles = {"cs_core_dirt.png"},
    sounds = sounds.node_sound_dirt_defaults(),
    groups = {crumbly=1, not_in_creative_inventory=1},
    drop = "cs_core:dirt"
})

core.register_decoration({
    deco_type = "simple",
    place_on = "cs_core:campfire_dirt",
    sidelen = 8,
    fill_ratio = 10,
    y_min = 0,
    y_max = 32,
    decoration = "cs_core:campfire",
    flags = "all_floors, force_placement"
})