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
        if anim == "airjump" then
            airjump_data[player] = 0.5
            core.sound_play("244982__ani_music__wing-flap-flag-flapping-5a", {object=player, pitch=math.random()*0.2+0.9}, true)
        elseif anim == "glide" then
            core.sound_play("833076__zeltbolt__status_breeze", {object=player, pitch=math.random()*0.2+0.9}, true)
        end
        for _, object in ipairs(player:get_children()) do
            if object:get_luaentity().name == "cs_abilities:aerwings" then
                object:stop_animation()
                object:play_animation(anim, {speed=2, loop=(anim ~= "airjump"), blend=0.2})
            end
        end
    end
end

--putting this here because this file was kinda small anyway
local function add_max_hp(player, hp)
    local hp_base = core.PLAYER_MAX_HP_DEFAULT
    local hp_max = player:get_properties().hp_max
    if hp_max >= hp_base*2 then return end
    local new_hp_max = math.min(hp_max+hp*hp_base, hp_base*2)
    player:set_properties({hp_max=new_hp_max})
    player:get_meta():set_float("hp_max", new_hp_max)
    return new_hp_max-hp_max
end

local hp_bars = {}

core.register_on_joinplayer(function(player)
    player:hud_set_flags({healthbar=false})
    player:set_properties({hp_max=math.max(core.PLAYER_MAX_HP_DEFAULT, player:get_meta():get_float("hp_max"))})
    hp_bars[player] = player:hud_add({ --based on builtins/game/hud.lua
		type = "statbar",
		position = {x=0.5, y=1},
		text = "heart.png",
		text2 = "heart_gone.png",
		number = player:get_hp(),
		item = player:get_properties().hp_max,
		direction = 0,
		size = {x=24, y=24},
		offset = {x=(-10*24)-1, y=-(48+24+16)},
	})
end)

core.register_globalstep(function()
    for _, player in ipairs(core.get_connected_players()) do
        if hp_bars[player] then
            player:hud_change(hp_bars[player], "number", player:get_hp())
            player:hud_change(hp_bars[player], "item", player:get_properties().hp_max)
        end
    end
end)

core.register_craftitem("cs_abilities:ambrosia", {
    description = "Ambrosia\n"..core.colorize("#cccccc", "Increases max HP by 2 when consumed"),
    inventory_image = "cs_abilities_ambrosia.png",
    stack_max = 9999,
    on_drop = function () end, --you gotta collect your upgrades yourself
    on_place = function () end, --no getting around it by putting it in a craftinator
    on_use = function (itemstack, user, pointed)
        local out = add_max_hp(user, 0.1)
        if out then
            return core.do_item_eat(out, nil, itemstack, user, pointed)
        end
    end
})

return set_animation