core.register_entity("cs_abilities:aerwings", {
    initial_properties = {
        physical = false,
        pointable = false,
        visual = "mesh",
        --visual_size = {x=20, y=20, z=20},
        mesh = "aerwings.gltf",
        textures = {"aerwings.png"},
        use_texture_alpha = true
    },
    on_activate = function (self, staticdata)
        if staticdata and staticdata ~= "" then self.object:remove() end
    end,
    on_step = function (self)
        if not self.object:get_attach() then self.object:remove() end
    end,
    get_staticdata = function () return "delete this" end
})

core.register_on_joinplayer(function(player)
    local wings = core.add_entity(player:get_pos(), "cs_abilities:aerwings")
    wings:set_attach(player, "body", {x=0, y=0.24, z=0}, {x=0, y=0, z=0})
end)

local anim_data = {}
local airjump_data = {}

core.register_globalstep(function(delta)
    for player, d in pairs(airjump_data) do
        airjump_data[player] = d-delta
    end
end)

local function set_animation(player, anim)
    if airjump_data[player] and airjump_data[player] > 0 then return end
    if anim_data[player] ~= anim then
        anim_data[player] = anim
        if anim == "airjump" then airjump_data[player] = 0.5 end
        for _, object in ipairs(player:get_children()) do
            if object:get_luaentity().name == "cs_abilities:aerwings" then
                object:stop_animation()
                object:play_animation(anim, {speed=2, loop=(anim ~= "airjump"), blend=0.2})
            end
        end
    end
end

return set_animation