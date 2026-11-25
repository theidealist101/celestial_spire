string.split = string.split

function celestial_spire.register_monolith(mob, time, actual_mob)
    time = time or 5
    local stripped = string.split(mob, ":")[2]
    local readable = table.concat(string.split(stripped, "_"), " ")
    core.register_node(mob.."_monolith", {
        description = string.upper(string.sub(readable, 1, 1))..string.sub(readable, 2).." Monolith",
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
        infotext = "Disable "..readable.." monolith",
        on_rightclick = function (pos) core.set_node(pos, {name=mob.."_monolith_off"}) end
    })
    core.register_node(mob.."_monolith_off", {
        description = string.upper(string.sub(readable, 1, 1))..string.sub(readable, 2).." Monolith (Off)",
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
        infotext = "Enable "..readable.." monolith",
        on_rightclick = function (pos) core.set_node(pos, {name=mob.."_monolith"}) end
    })
    core.register_abm({
        nodenames = {mob.."_monolith"},
        interval = time,
        chance = 1,
        min_y = 0,
        action = function (pos)
            local do_spawn = false
            local mob_count = 0
            for object in core.objects_inside_radius(pos, 32) do
                if object:is_player() then do_spawn = true end
            end
            for object in core.objects_inside_radius(pos, 16) do
                if object:get_luaentity() and object:get_luaentity().name == mob and mobkit.is_alive(object) then
                    mob_count = mob_count+1
                    if mob_count >= 4 then return end
                end
            end
            if actual_mob then for x = pos.x-4, pos.x+4 do for y = pos.y-4, pos.y+4 do for z = pos.z-4, pos.z+4 do
                --mob_count = mob_count-1
                if core.get_node(vector.new(x, y, z)).name == mob.."_monolith" then
                    mob_count = mob_count+2
                    if mob_count >= 4 then return end
                end
            end end end end
            local second_spawn = actual_mob
            if do_spawn then for _ = 1, 16 do
                local spawnpos = pos+vector.new(math.random(-4, 4), 0, math.random(-4, 4))
                local height = mobkit.get_terrain_height(spawnpos, 4)
                if height then
                    spawnpos.y = height
                    core.add_entity(spawnpos, actual_mob or mob)
                    if second_spawn then second_spawn = false else return end
                end
            end end
        end
    })
end

celestial_spire.register_monolith("cs_mobs:goblin", 2)
celestial_spire.register_monolith("cs_mobs:slime")
celestial_spire.register_monolith("cs_mobs:hewling")
celestial_spire.register_monolith("cs_mobs:chaos_vortex")
celestial_spire.register_monolith("cs_mobs:revenant", 10)

core.register_decoration({
    deco_type = "simple",
    place_on = "cs_core:grass",
    sidelen = 8,
    fill_ratio = 0.0005,
    y_min = 0,
    y_max = 32,
    decoration = "cs_mobs:goblin_monolith",
    flags = "all_floors, force_placement"
})

celestial_spire.register_spire_loot("cs_mobs:hewling_monolith", 3)
celestial_spire.register_spire_loot("cs_mobs:chaos_vortex_monolith")
celestial_spire.register_spire_loot("cs_mobs:revenant_monolith")

--monolith mimic monolith mimic monolith
celestial_spire.register_monolith("cs_mobs:mimic", 5, "cs_mobs:mimic_monolith_mimic_inactive")
celestial_spire.register_mimic("cs_mobs:mimic_monolith", {
    on_death = function (self)
        core.add_item(self.object:get_pos(), "cs_mobs:goldcoin_mimic")
    end
}, "cs_mobs:mimic_monolith")
celestial_spire.register_spire_loot("cs_mobs:mimic_monolith")

core.register_craftitem("cs_mobs:goldcoin_mimic", {
    description = "Gold Coin Mimic\n"..core.colorize("#cccccc", "Dropped by mimic monolith mimic monolith mimics\nCannot be traded with merchants"),
    inventory_image = "cs_core_goldcoin.png^[multiply:#ffe0c0",
    stack_max = 9999
})