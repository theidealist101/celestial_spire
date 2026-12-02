local JUMP_SPEED = 18
local JUMP_TIME = 0.8
local BUFFER_TIME = 0.2
local GLIDE_COOLDOWN = 0.5
local BASE_SPEED = 2
local GLIDE_SPEED = 4
local BASE_GRAVITY = 3
local JUMP_GRAVITY = 1
local BASE_FALL = -30
local GLIDE_FALL = -3
local ATTACH_COOLDOWN = 0.5
local ATTACH_RELOAD = 1.5

local jump_data = {}
local ability_data = {}
local physics_data = {}
local abilities = {"airjump", "glide"}

local ability_text = {
    trident = [[You acquired the trident!
Hit enemies with the trident to deal damage to them.

You can also use the trident while in midair to charge it, dashing downwards.
Landing on enemies with a charged trident will deal damage to them;
the further you fall, the more damage it deals.
Landing on the ground will deal damage to enemies around you in the same way.]],

    airjump = [[Your wings gained new strength!
You can now flap your wings and jump once in midair.

By staying in the air longer, you can cross wide gaps
and deal much more damage with the trident on both grounded and aerial enemies.]],

    speargun = [[You acquired the speargun!
Grapple onto walls, or enemies, or even in midair.

Use the speargun to shoot a damaging harpoon in the direction you're facing.
Once the harpoon hits something or goes a certain distance, it pulls you to it.
The speargun reloads immediately when you land on the ground or hit something with a harpoon,
but when you harpoon in midair, it takes a few seconds to reload.]],

    glide = [[Your wings gained new strength!
You can now extend your wings to glide, falling slowly and moving more quickly.

In combination with the speargun, you can stay in the air indefinitely,
and save yourself from falling into the void below the clouds.
The decreased gravity also allows you to fling yourself to greater heights.]]
}

local function refresh_abilities(player)
    if not player then return end
    ability_data[player] = {}
    local meta = player:get_meta()
    for _, a in ipairs(abilities) do
        if meta:get(a) or core.check_player_privs(player, "allabilities") then ability_data[player][a] = true end
    end
end

core.register_privilege("allabilities", {
    description = "Allows access to all Celestial Spire abilities",
    give_to_singleplayer = false,
    on_grant = function (name) refresh_abilities(core.get_player_by_name(name)) end,
    on_revoke = function (name) refresh_abilities(core.get_player_by_name(name)) end
})

function celestial_spire.has_ability(player, ability)
    if not ability_data[player] then refresh_abilities(player) end
    return ability_data[player][ability]
end

local function ability_cutscene(player, ability)
    --placeholder, will have a separate GUI
    core.chat_send_player(player:get_player_name(), core.colorize("#00ffff", ability_text[ability]))
end

function celestial_spire.grant_ability(player, ability)
    local inv = player:get_inventory()
    if ability == "trident" and not inv:contains_item("main", "cs_abilities:trident")
    and inv:room_for_item("main", "cs_abilities:trident") then
        inv:add_item("main", "cs_abilities:trident")
        ability_cutscene(player, "trident")
    elseif ability == "speargun" and not inv:contains_item("main", "cs_abilities:speargun")
    and inv:room_for_item("main", "cs_abilities:speargun") then
        inv:add_item("main", "cs_abilities:speargun")
        ability_cutscene(player, "speargun")
    elseif ability == "airjump" or ability == "glide" then
        player:get_meta():set_string(ability, "yes")
        refresh_abilities(player)
        ability_cutscene(player, ability)
    end
end

core.register_node("cs_abilities:ability_vortex", {
    description = "Ability Vortex",
    drawtype = "mesh",
    mesh = "ability_vortex.obj",
    tiles = {{name="ability_vortex_animated.png", animation={type="sheet_2d", frames_w=2, frames_h=2, frame_length=0.1}}},
    use_texture_alpha = "blend",
    visual_scale = 2,
    wield_scale = {x=2, y=2, z=2},
    paramtype = "light",
    sunlight_propagates = true,
    light_source = 14,
    walkable = false,
    --pointable = false,
    infotext = "Enter to absorb power",
    groups = {oddly_breakable_by_hand=1}
})

core.register_globalstep(function()
    for _, player in ipairs(core.get_connected_players()) do
        local pos = player:get_pos()
        local pos2 = pos+vector.new(0, 1, 0)
        local ability = pos.y > 1000 and "glide" or "airjump"
        if (core.get_node(pos).name == "cs_abilities:ability_vortex" or core.get_node(pos2).name == "cs_abilities:ability_vortex")
        and not celestial_spire.has_ability(player, ability) then
            celestial_spire.grant_ability(player, ability)
        end
    end
end)

local modpath = core.get_modpath(core.get_current_modname()).."/"
local restock_speargun = dofile(modpath.."speargun.lua")
local set_animation = dofile(modpath.."aerwings.lua")
local end_pound, is_pounding = dofile(modpath.."trident.lua")
dofile(modpath.."bestiary.lua")

core.register_on_joinplayer(function(player)
    player:set_physics_override({
        speed = BASE_SPEED,
        jump = 0,
        gravity = BASE_GRAVITY
    })
    refresh_abilities(player)
    local armor = player:get_armor_groups()
    armor.fall_damage_add_percent = -100
    player:set_armor_groups(armor)
    player:set_properties({
        visual = "mesh",
        visual_size = vector.new(20, 20, 20),
        mesh = "player.gltf",
        textures = {"player.png"}
    })
end)

local old_knockback = core.calculate_knockback
function core.calculate_knockback(...)
    return old_knockback(...)*0.4
end

local function set_physics(player, overrides)
    if not physics_data[player] then physics_data[player] = {} end
    for k, v in pairs(overrides) do
        if physics_data[player][k] ~= v then
            physics_data[player][k] = v
            player:set_physics_override({[k]=v})
        end
    end
end

local function get_jump_data(player)
    if not jump_data[player] then
        jump_data[player] = {airjump=0, attached=0, jumping=0, expired=false, buffer=0, yvel=0, grounded=0, gliding=GLIDE_COOLDOWN}
    end
    return jump_data[player]
end

function celestial_spire.ground(player)
    --core.chat_send_all("ground")
    local jump = get_jump_data(player)
    jump.airjump = 1
    --jump.expired = true
    restock_speargun(player)
end

local anim_data = {}

local function play_animation(player, anim)
    if anim_data[player] ~= anim then
        player:stop_animation(anim_data[player])
        player:play_animation(anim, {loop=true, blend=0.2})
        anim_data[player] = anim
    end
end

sfinv.override_page("sfinv:crafting", {
	title = "Inventory",
	get = function(self, player, context)
		return sfinv.make_formspec(player, context, [[
            list[current_player;main;0,0.05;8,1;]
            list[current_player;main;0,1.2;8,3;8]
        ]], false, "size[8,4]")
	end
})

core.register_globalstep(function(delta)
    for _, player in ipairs(core.get_connected_players()) do
        -- initialise jump data if not already present
        -- airjump: number of airjumps left
        -- attached: time until attachment expires
        -- jumping: time until jump expires
        -- expired: whether the current jump keypress has already been acted on
        -- buffer: time until jump keypress expires
        -- yvel: vertical velocity when last checked
        -- grounded: time until coyote time expires
        -- gliding: whether gliding
        local jump = get_jump_data(player)

        -- update jump buffer
        local jumping = jump.jumping
        local gliding = jump.gliding
        local buffer = jump.buffer
        local controls = player:get_player_control()
        local keypress = controls.jump
        if keypress then buffer = BUFFER_TIME
        elseif jumping > 0 then jumping = 0; buffer = 0
        else buffer = buffer-delta end
        jumping = jumping-delta
        if jump.buffer > 0 and buffer <= 0 then
            jump.expired = false
            if gliding >= 10 then gliding = 0 end
        elseif gliding >= 10 and (not keypress or is_pounding(player)) then gliding = 0
        elseif gliding < GLIDE_COOLDOWN then gliding = gliding+delta end
        if jumping <= 0 and jump.jumping > 0 and buffer > 0 then jump.expired = true end
        if player:get_attach() then jump.attached = 0 else jump.attached = jump.attached+delta end

        -- if not falling, we must be on the ground
        local vel = player:get_velocity()
        local yvel = vel.y
        if jump.yvel <= 0 and yvel == 0 and jump.attached > ATTACH_COOLDOWN then
            restock_speargun(player)
            jump.grounded = BUFFER_TIME
            jump.airjump = 1
            if jump.yvel < 0 then jump.expired = false end
            if gliding >= 10 then gliding = 0; jump.expired = true end
            set_animation(player, "ground")
            if end_pound(player) then
                jump.expired = true
                core.after(0.1, function() jump.expired = false end)
            end
        else
            jump.grounded = jump.grounded-delta
            set_animation(player, gliding >= 10 and "glide" or "air")
            if jump.attached > ATTACH_RELOAD then restock_speargun(player) end
        end
        jump.yvel = yvel

        local stunned = player:get_meta():get_float("stun") > 0
        if stunned then jumping = 0 end
        if buffer > 0 and jumping <= 0 and not jump.expired and not stunned then
            -- if on the ground, just do a normal jump
            if jump.grounded > 0 then
                jump.grounded = 0
                player:add_velocity(vector.new(0, JUMP_SPEED-yvel, 0))
                jumping = JUMP_TIME

            -- if an airjump is available, use it
            elseif jump.airjump > 0 and celestial_spire.has_ability(player, "airjump") then
                jump.airjump = jump.airjump-1
                player:add_velocity(vector.new(0, JUMP_SPEED-yvel, 0))
                jumping = JUMP_TIME
                set_animation(player, "airjump")
                end_pound(player, true, true)

            -- otherwise, start gliding
            elseif gliding >= GLIDE_COOLDOWN and gliding < 10 and celestial_spire.has_ability(player, "glide") then
                gliding = 10
                if jump.gliding < 10 and yvel < GLIDE_FALL-1 then
                    player:add_velocity(vector.new(0, GLIDE_FALL-1-yvel, 0))
                end
                end_pound(player, true, true)
            end
        end

        -- change physics values if jumping
        local gravity
        local fall_speed = gliding >= 10 and GLIDE_FALL or BASE_FALL
        if yvel < fall_speed then
            gravity = 0
        elseif jumping > 0 or gliding >= 10 then gravity = JUMP_GRAVITY
        else gravity = BASE_GRAVITY end
        set_physics(player, {
            gravity=gravity,
            speed=stunned and 0 or gliding >= 10 and GLIDE_SPEED or BASE_SPEED
        })

        --play animations
        if player:get_hp() <= 0 then
            play_animation(player, "death")
        else
            if jump.grounded < BUFFER_TIME then
                play_animation(player, "air")
            elseif vel.x == 0 and vel.z == 0 then
                play_animation(player, "stand")
            else
                play_animation(player, "walk")
            end
            if controls.LMB or controls.RMB then
                if not jump.swinging then
                    jump.swinging = true
                    player:play_animation("swing")
                end
            elseif jump.swinging then
                jump.swinging = false
                player:stop_animation("swing")
            end
        end

        jump.jumping = jumping
        jump.gliding = gliding
        jump.buffer = buffer
    end
end)