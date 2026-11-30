local POUND_SPEED = -30
local JUMP_SPEED = 18

local pound_data = {}
local enemy_data = {}

table.indexof = table.indexof

local function restock_tridents(player)
    local inv = player:get_inventory()
    for l, list in pairs(inv:get_lists()) do for i, item in ipairs(list) do
        if item:get_name() == "cs_abilities:trident_charged" then
            inv:set_stack(l, i, ItemStack("cs_abilities:trident"))
        end
    end end
end

local function start_pound(_, player, pointed)
    if player:get_attach() then return end
    local pos = player:get_pos()
    for p in core.raycast(pos, pos+vector.new(0, -2, 0)) do
        if p.type == "node" then
            core.item_place(ItemStack(""), player, pointed)
            return
        end
    end
    local yvel = player:get_velocity().y
    pound_data[player] = 3-math.min(yvel, 0)*0.2
    enemy_data[player] = {}
    player:add_velocity(vector.new(0, POUND_SPEED-yvel, 0))
    core.sound_play("537938__belanhud__suck", {object=player, pitch=math.random()*0.2+0.9}, true)
    return ItemStack("cs_abilities:trident_charged")
end

local pound_immune = {"__builtin:item", "cs_abilities:aerwings"}

local function end_pound(player, skip_slam, skip_ground)
    if not pound_data[player] or pound_data[player] <= 0 then restock_tridents(player); return end
    if not skip_slam then
        local pos = player:get_pos()
        local radius = pound_data[player]*0.5
        for object in core.objects_inside_radius(pos, radius) do
            if object ~= player and (object:is_player() or table.indexof(pound_immune, object:get_luaentity().name) < 0)
            and table.indexof(enemy_data[player], object) < 0 then
                object:punch(player, nil, {damage_groups={fleshy=pound_data[player]}}, vector.direction(pos, object:get_pos()))
            end
        end
        core.add_particlespawner({
            pos = pos,
            radius = {min=vector.zero(), max=vector.new(1, 0, 1)*radius},
            vel = {min=vector.new(0, 1, 0), max=vector.new(0, 5, 0)},
            acc = vector.new(0, -10, 0),
            exptime = {min=0.5, max=1},
            amount = 10*radius*radius,
            time = 0.01,
            --texture = "cs_abilities_pound_particle.png",
            --glow = 14,
            node = core.get_node(pos+vector.new(0, -1, 0)),
            size = 0,
            collisiondetection = true,
            collision_removal = true
        })
    end
    if not skip_ground then
        celestial_spire.ground(player)
        player:add_velocity(vector.new(0, JUMP_SPEED-player:get_velocity().y, 0))
        player:set_pos(player:get_pos()+vector.new(0, 0.1, 0))
        local gain = pound_data[player]*0.05
        local index = ""
        if gain > 2 then gain = gain*0.25; index = "4"
        elseif gain > 1 then gain = gain*0.5; index = "2" end
        core.sound_play(
            "244259__j0rd4nkzf__fall-on-carpet"..index..(skip_slam and "_short" or ""),
            {object=player, pitch=math.random()*0.2+0.9, gain=gain}, true
        )
    end
    restock_tridents(player)
    pound_data[player] = -10
    enemy_data[player] = {}
    return true
end

local function is_pounding(player)
    return pound_data[player] and pound_data[player] > 0
end

core.register_node("cs_abilities:trident", {
    description = "Trident\n"..core.colorize("#cccccc", "Deals 7 damage, or more when charged"),
    drawtype = "mesh",
    mesh = "trident.obj",
    tiles = {"trident.png"},
    inventory_image = "cs_abilities_trident.png",
    wield_scale = {x=2, y=2, z=2},
    node_placement_prediction = "",
    stack_max = 1,
    tool_capabilities = {full_punch_interval=1, damage_groups={fleshy=7}},
    on_place = start_pound,
    on_secondary_use = start_pound,
    on_drop = function () end
})

core.register_node("cs_abilities:trident_charged", {
    description = "Trident\n"..core.colorize("#cccccc", "Deals 7 damage, or more when charged"),
    drawtype = "mesh",
    mesh = "trident.obj",
    tiles = {"trident_charged.png"},
    inventory_image = "cs_abilities_trident_charged.png",
    wield_scale = {x=2, y=2, z=2},
    node_placement_prediction = "",
    stack_max = 1,
    on_place = function () end,
    on_use = function () end,
    groups = {not_in_creative_inventory=1},
    on_drop = function () end
})

core.register_on_joinplayer(function(player)
    restock_tridents(player)
end)

core.register_globalstep(function(delta)
    for player, t in pairs(pound_data) do if player then
        local item_name = player:get_wielded_item():get_name()
        if player:get_attach() or item_name ~= "cs_abilities:trident_charged" and item_name ~= "cs_abilities:trident" then
            pound_data[player] = 0
            t = 0
            restock_tridents(player)
        end
        if t ~= 0 then
            pound_data[player] = t+delta*30
            if t < 0 and pound_data[player] > 0 then pound_data[player] = 0 end
        end
        if t > 7 then
            local pos = player:get_pos()
            --if mobkit.get_terrain_height(pos, 3, -1) then return end
            for object in core.objects_inside_radius(pos, 3) do
                if object ~= player and table.indexof(enemy_data[player], object) < 0
                and (object:is_player() or table.indexof(pound_immune, object:get_luaentity().name) < 0) then
                    local immune = not object:is_player() and object:get_luaentity().pound_immune
                    if not immune then
                        --core.chat_send_all(pound_data[player])
                        object:punch(player, nil, {damage_groups={fleshy=pound_data[player]}},
                            vector.direction(player:get_pos(), object:get_pos())
                        )
                        end_pound(player, true)
                    elseif type(immune) == "number" then
                        player:set_hp(player:get_hp()-immune)
                        end_pound(player, true)
                    end
                end
            end
        end
    end end
end)

core.register_on_player_hpchange(function(player, hp_change, reason)
    local attach = player:get_attach()
    --core.chat_send_all(dump(pound_data[player]))
    if (pound_data[player] and pound_data[player] ~= 0 or attach) and hp_change < 0 and reason.type == "punch" then
        if reason.object and (attach or pound_data[player] > 0 and table.indexof(enemy_data[player], reason.object) < 0) then
            if not attach then table.insert(enemy_data[player], reason.object) end
            reason.object:punch(
                player, nil, {damage_groups={fleshy=attach and 7 or pound_data[player]}},
                vector.direction(player:get_pos(), reason.object:get_pos())
            )
        end
        return 0, true
    end
    return hp_change
end, true)

return end_pound, is_pounding