string.split = string.split

function celestial_spire.register_monolith(mob, time)
    time = time or 5
    local stripped = string.split(mob, ":")[2]
    core.register_node(mob.."_monolith", {
        description = string.upper(string.sub(stripped, 1, 1))..string.sub(stripped, 2).." Monolith",
        drawtype = "mesh",
        visual_scale = 2,
        wield_scale = vector.new(2, 2, 2),
        mesh = "monolith.obj",
        tiles = {stripped.."_monolith.png^monolith_overlay.png"},
        collision_box = {type="fixed", fixed={-0.375, -0.5, -0.375, 0.375, 1, 0.375}},
        selection_box = {type="fixed", fixed={-0.375, -0.5, -0.375, 0.375, 1, 0.375}},
        paramtype = "light",
        sunlight_propagates = true,
        --light_source = 14,
        sounds = sounds.node_sound_stone_defaults(),
        groups = {cracky=1},
        infotext = "Disable "..stripped.." monolith",
        on_rightclick = function (pos) core.swap_node(pos, {name=mob.."_monolith_off"}) end
    })
    core.register_node(mob.."_monolith_off", {
        description = string.upper(string.sub(stripped, 1, 1))..string.sub(stripped, 2).." Monolith (Off)",
        drawtype = "mesh",
        visual_scale = 2,
        wield_scale = vector.new(2, 2, 2),
        mesh = "monolith.obj",
        tiles = {stripped.."_monolith.png"},
        collision_box = {type="fixed", fixed={-0.375, -0.5, -0.375, 0.375, 1, 0.375}},
        selection_box = {type="fixed", fixed={-0.375, -0.5, -0.375, 0.375, 1, 0.375}},
        paramtype = "light",
        sunlight_propagates = true,
        sounds = sounds.node_sound_stone_defaults(),
        groups = {cracky=1},
        infotext = "Enable "..stripped.." monolith",
        on_rightclick = function (pos) core.swap_node(pos, {name=mob.."_monolith"}) end
    })
    core.register_abm({
        nodenames = {mob.."_monolith"},
        interval = time,
        chance = 1,
        min_y = 0,
        max_y = 32,
        action = function (pos)
            local do_spawn = false
            local mob_count = 0
            for object in core.objects_inside_radius(pos, 16) do
                if object:is_player() then
                    do_spawn = true
                elseif object:get_luaentity().name == mob and mobkit.is_alive(object) then
                    mob_count = mob_count+1
                    if mob_count >= 4 then return end
                end
            end
            if do_spawn then for _ = 1, 16 do
                local spawnpos = pos+vector.new(math.random(-4, 4), 0, math.random(-4, 4))
                local height = mobkit.get_terrain_height(spawnpos, 4)
                if height then
                    spawnpos.y = height
                    core.add_entity(spawnpos, mob)
                    return
                end
            end end
        end
    })
end

celestial_spire.register_monolith("cs_mobs:goblin", 2)
celestial_spire.register_monolith("cs_mobs:slime")
celestial_spire.register_monolith("cs_mobs:harpy")