local function build_bridge(pos, dir, timer)
    if timer and timer >= 100 then return end
    local node = core.get_node(pos).name
    if node == "cs_core:bifrost" and timer then timer = timer-1
    elseif core.registered_nodes[node].buildable_to then
        if not timer then timer = 0 end
        core.set_node(pos, {name="cs_core:bifrost"})
        core.get_node_timer(pos):start(5+timer*0.1)
    elseif timer then return end
    core.after(0.05, build_bridge, pos+dir, dir, timer and timer+1)
end

local function orb_use(itemstack, player)
    local pos, dir = player:get_pos(), player:get_look_dir()
    pos.y = pos.y-1
    dir.y = 0
    build_bridge(pos, dir)
    itemstack:take_item()
    return itemstack
end

core.register_node("cs_core:bifrost_orb", {
    description = "Bifrost Orb\n"..core.colorize("#cccccc", "Casts a bridge"),
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={-0.375, -0.375, -0.375, 0.375, 0.375, 0.375}},
    tiles = {"cs_core_bifrost_cube.png"},
    use_texture_alpha = "blend",
    inventory_image = "cs_core_bifrost_orb.png",
    node_placement_prediction = "",
    stack_max = 9999,
    on_place = orb_use,
    on_secondary_use = orb_use
})

celestial_spire.register_crate_drop("cs_core:bifrost_orb", 0.2)

core.register_node("cs_core:bifrost", {
    description = "Bifrost",
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={-0.5, -0.375, -0.5, 0.5, 0.375, 0.5}},
    tiles = {"cs_core_bifrost_top.png", "cs_core_bifrost_bottom.png", "cs_core_bifrost.png"},
    use_texture_alpha = "blend",
    groups = {oddly_breakable_by_hand=1},
    drop = {},
    on_timer = function (pos)
        core.remove_node(pos)
    end
})