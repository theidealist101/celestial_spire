celestial_spire = {}

-- fun fact, the menu images were taken in seed 6038999396295824313

math.sign = math.sign
table.copy = table.copy
math.round = math.round

core.register_craftitem("cs_core:heart", {
    description = "Heart",
    inventory_image = "heart.png",
    stack_max = 9999,
    on_pickup = function (itemstack, player)
        player:set_hp(player:get_hp()+2*itemstack:get_count())
        return ItemStack()
    end,
    on_use = function (itemstack, player)
        player:set_hp(player:get_hp()+2*itemstack:get_count())
        return ItemStack()
    end,
    groups = {not_in_creative_inventory=1}
})

local item_defs = core.registered_entities["__builtin:item"]
local old_step = item_defs.on_step
item_defs.on_step = function (self, ...)
    old_step(self, ...)
    if not self.object:is_valid() then return end
    for object in core.objects_inside_radius(self.object:get_pos(), 1) do
        if object:is_player() then
            self:on_punch(object)
        end
    end
end

core.override_item("", {
    tool_capabilities={groupcaps={temporary={times={0.2}}}},
    range = 8
})

core.register_alias("mapgen_stone", "cs_core:spire_bricks")
core.register_alias("mapgen_water_source", "cs_core:cloud")

core.register_on_joinplayer(function(player)
    player:set_clouds({height=-64})
    core.set_timeofday(0.3)
    player:set_sky({
        body_orbit_tilt = 15,
        auto_dim_skybox = false
    })
    player:set_lighting({
        saturation = 1.2,
        shadows = {intensity=0.1},
        volumetric_light = {strength=0.05},
        bloom = {intensity=0.1, strength_factor=1.5}
    })
    --core.chat_send_all(dump(celestial_spire.worldspawn))
end)

local old_register_node = core.register_node
function core.register_node(name, defs)
    if defs.infotext then
        defs.groups = defs.groups or {}
        defs.groups.infotext = 1
    end
    old_register_node(name, defs)
end

core.register_abm({
    nodenames = {"group:infotext"},
    interval = 1,
    chance = 1,
    action = function (pos, node)
        local meta = core.get_meta(pos)
        if meta:get("infotext") then return end
        meta:set_string("infotext", core.registered_nodes[node.name].infotext)
    end
})

local function clamp_chunk_pos(pos, size)
    pos = vector2.copy(pos)
    size = size*0.5
    for c = 1, 2 do
        local chunkpos = math.floor(pos[c]*0.0125+0.4)*80+7.5
        pos[c] = math.min(math.max(pos[c], chunkpos-39+size), chunkpos+39-size)
    end
    return pos
end

local rand = PcgRandom(core.get_mapgen_setting("seed"))
local airjump_ruins = clamp_chunk_pos(vector2.round(vector2.from_angle(rand:next(1, 100)*0.02*math.pi)*500), 40)
local nest_pos = clamp_chunk_pos(vector2.round(airjump_ruins+vector2.from_angle(rand:next(1, 100)*0.02*math.pi)*40), 16)
celestial_spire.worldspawn = vector.new(nest_pos.x, 17, nest_pos.y)

local function fix_light()
    local offset = vector.new(16, 16, 16)
    local done = core.fix_light(celestial_spire.worldspawn-offset, celestial_spire.worldspawn+offset)
    if not done then core.after(0.1, fix_light) end
end

core.register_on_newplayer(function(player)
    player:get_meta():set_string("respawn", core.serialize(celestial_spire.worldspawn))
    player:set_pos(celestial_spire.worldspawn)
    fix_light()
end)

local modpath = core.get_modpath(core.get_current_modname()).."/"
dofile(modpath.."sounds.lua")
dofile(modpath.."craftinator.lua")
dofile(modpath.."nodes.lua")
dofile(modpath.."campfire.lua")
dofile(modpath.."bifrost.lua")
dofile(modpath.."music.lua")
core.register_mapgen_script(modpath.."mapgen.lua")