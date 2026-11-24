--the code for the Chaos Vortex enemy is in syrrus.lua

local function hq_stun(self)
    local function func()
        if celestial_spire.vitals(self, self.die) then return end
        local stun = mobkit.recall(self, "stun")
        if not stun or stun <= 0 then return true end
        if mobkit.is_queue_empty_low(self) then
            mobkit.lq_idle(self, 0.5)
        end
    end
    mobkit.queue_high(self, func, 200)
end

function celestial_spire.stun(object, time)
    time = time or 1
    local entity = object:get_luaentity()
    if object:is_player() then
        object:get_meta():set_float("stun", time)
    elseif entity and mobkit.is_alive(object) and entity.memory and not entity.stun_immune then
        local stun = mobkit.recall(entity, "stun")
        if not stun or stun <= 0 then
            entity.old_logic = entity.old_logic or entity.logic
            entity.logic = function () end
            mobkit.clear_queue_high(entity)
            mobkit.clear_queue_low(entity)
            object:set_velocity(vector.zero())
            hq_stun(entity)
        end
        mobkit.remember(entity, "stun", time)
    end
end

local spawners = {}
local stun_huds = {}

core.register_globalstep(function(delta)
    for _, object in pairs(core.object_refs) do
        local entity = object:get_luaentity()
        local stun
        if object:is_player() then
            local meta = object:get_meta()
            stun = meta:get_float("stun")-delta
            meta:set_float("stun", stun)
            if stun > 0 then
                if not stun_huds[object] then
                    stun_huds[object] = object:hud_add({
                        type = "image",
                        z_index = -100,
                        scale = {x=-100, y=-100},
                        alignment = {x=1, y=1},
                        text = "cs_mobs_stun_vignette.png^[verticalframe:2:0"
                    })
                else
                    object:hud_change(stun_huds[object], "text", "cs_mobs_stun_vignette.png^[verticalframe:2:"..math.floor(stun*10%2))
                end
            elseif stun_huds[object] then
                object:hud_remove(stun_huds[object])
                stun_huds[object] = nil
            end
        elseif entity and mobkit.is_alive(object) and entity.memory then
            stun = mobkit.recall(entity, "stun")
            if stun and stun > 0 then
                stun = stun-delta
                mobkit.remember(entity, "stun", stun)
                if stun <= 0 then entity.logic = entity.old_logic or entity.logic end
            end
        end
        if stun and stun > 0 then
            if not spawners[object] then
                local properties = object:get_properties()
                local box = properties.collisionbox or properties.selectionbox or {-0.5, -0.5, -0.5, 0.5, 0.5, 0.5}
                for i = 1, 3 do box[i] = box[i]-0.5 end
                for i = 4, 6 do box[i] = box[i]+0.5 end
                spawners[object] = core.add_particlespawner({
                    amount = 10*stun*(box[4]-box[1])*(box[5]-box[2])*(box[6]-box[3]),
                    time = stun,
                    texture = "cs_mobs_stun_particle.png",
                    size = 2,
                    animation = {type="vertical_frames", aspect_w=8, aspect_h=8, length=0.4},
                    glow = 14,
                    pos = {min=vector.new(box[1], box[2], box[3]), max=vector.new(box[4], box[5], box[6])},
                    attached = object,
                    vel = vector.zero(),
                    exptime = 0.4,
                    --exclude_player = object:get_player_name()
                })
            end
        else spawners[object] = nil end
    end
end)

local function orb_use(rightclick)
    return function(itemstack, player, pointed)
        if rightclick and pointed and pointed.type == "node" then
            local on_rightclick = core.registered_nodes[core.get_node(pointed.under).name].on_rightclick
            if on_rightclick then
                return on_rightclick(pointed.under, core.get_node(pointed.under), player, itemstack, pointed)
            end
        end
        if pointed.type == "object" and mobkit.is_alive(pointed.ref) then
            pointed.ref:punch(player, nil, {damage_groups={fleshy=2}})
            celestial_spire.stun(pointed.ref, 2)
            itemstack:take_item()
            return itemstack
        end
    end
end

core.register_node("cs_mobs:volt_orb", {
    description = "Volt Orb\n"..core.colorize("#cccccc", "Stuns enemies and deals 2 damage"),
    drawtype = "nodebox",
    node_box = {type="fixed", fixed={-0.375, -0.375, -0.375, 0.375, 0.375, 0.375}},
    tiles = {"cs_mobs_volt_cube.png"},
    use_texture_alpha = "blend",
    inventory_image = "cs_mobs_volt_orb.png",
    node_placement_prediction = "",
    stack_max = 9999,
    on_use = orb_use(),
    on_place = orb_use(true),
    on_secondary_use = orb_use()
})

celestial_spire.register_crate_drop("cs_mobs:volt_orb", 1, true)
