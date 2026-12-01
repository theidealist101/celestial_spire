local boss_music = {
    ["cs_mobs:harpyqueen"] = {"Queen-of-realms-no-more", 3},
    ["cs_mobs:gaping_maw"] = {{"The-ground-opens-up-phase1"}, {"The-ground-opens-up-phase1"}} --add second phase later
}

local title_music = {
    cloudlands = {"Cloudlands", "Look-out-upon-the-world"},
    spire = {"The Spire", "The-trials-begin"},
    empyrean = {"Empyrean", "Divine-light"}
}

local down = vector.new(0, -1, 0)
local music_data = {}
local music_handles = {}
local title_data = {}

local function set_music(player, music)
    if music_data[player] and music and music_data[player][1] == music[1] then return end
    if music_handles[player] then
        core.sound_fade(music_handles[player], 0.5, 0)
        music_data[player] = nil
    end
    music_data[player] = music
    if not music then return end
    music_handles[player] = core.sound_play(music[1], {
        to_player=player:get_player_name(),
        fade=music[2] and 1/music[2] or 0,
        loop=true
    })
end

local function silence(player)
    if music_handles[player] then
        core.sound_stop(music_handles[player])
        music_data[player] = nil
    end
end

local function set_title(player, title)
    if title_data[player] then player:hud_remove(title_data[player][1]) end
    title_data[player] = {player:hud_add({
        type = "text",
        position = {x=0.5, y=0.3},
        z_index = 200,
        text = title,
        number = 0x01ffffff,
        size = {x=6, y=6},
        style = 1
    }), 0}
end

local up = vector.new(0, 1, 0)

local function get_area(pos)
    if (pos.y < 30 and vector.distance(pos, celestial_spire.worldspawn) <= 12) then return end --worldspawn is neutral
    local radius = math.hypot(pos.x, pos.z)
    local exposed = not core.raycast(pos+up, pos+up*32, false):next()
    if pos.y > 1010 and (radius > 17 or exposed) then return "empyrean" end
    if pos.y >= 0 and pos.y < 100 and radius > 32 then return "cloudlands" end
    if pos.y > 47 and pos.y < 960 and radius <= 17 then return "spire" end
end

local base_sky = core.colorspec_to_table("#61b5f5")
local base_horizon = core.colorspec_to_table("#90d3f6")
local black = core.colorspec_to_table("#000000")
local black_horizon = core.colorspec_to_table("#2a1f49")

local function color_lerp(a, b, n)
    local out = {}
    for k, v in pairs(a) do
        out[k] = a[k]*(1-n)+b[k]*n
    end
    return out
end

local function actual_lerp(current, target, delta)
    current = core.colorspec_to_table(current)
    local dist = vector.distance(vector.new(current.r, current.g, current.b), vector.new(target.r, target.g, target.b))
    local factor = delta*250
    if factor > dist then return target end
    return color_lerp(current, target, factor/dist)
end

local function update_sky(player, delta)
    local pos = player:get_pos()
    local spire = math.hypot(pos.x, pos.z) <= 17 and pos.y > 47
    local empyrean = pos.y > 1000
    local sky, stars = player:get_sky(true), player:get_stars()
    player:set_sky({sky_color={
        day_sky = actual_lerp(sky.sky_color.day_sky, (spire or empyrean) and black or base_sky, delta),
        day_horizon = actual_lerp(sky.sky_color.day_horizon, spire and pos.y > 100 and pos.y < 1024 and black or empyrean and black_horizon or base_horizon, delta)
    }})
    player:set_stars({day_opacity=math.min(math.max(stars.day_opacity+(empyrean and delta or -delta), 0), 1)})
    player:set_sun({visible=not (spire or empyrean)})
end

core.register_on_joinplayer(function(player)
    update_sky(player, 100)
end)

core.register_globalstep(function(delta)
    local bosses = {}
    for _, object in pairs(core.object_refs) do
        local entity = object:get_luaentity()
        local music = entity and boss_music[entity.name]
        if music and entity.phase then music = music[entity.phase] end
        if music then
            table.insert(bosses, {object:get_pos(), music, mobkit.is_alive(entity)})
        end
    end
    for _, player in ipairs(core.get_connected_players()) do
        local meta = player:get_meta()
        local pos = player:get_pos()
        local area = get_area(pos)
        if area and meta:get_string("area") ~= area and title_music[area]
        and (core.registered_nodes[core.get_node(pos+down).name].walkable
        or core.registered_nodes[core.get_node(pos+2*down).name].walkable) then
            meta:set_string("area", area)
            core.sound_play(title_music[area][2], {to_player=player:get_player_name()})
            set_title(player, title_music[area][1])
        end
        update_sky(player, delta)
        for _, boss in ipairs(bosses) do
            if vector.distance(boss[1], pos) <= 128 then
                if boss[3] then set_music(player, boss[2]) else set_music(player) end
                goto continue
            end
        end
        set_music(player)
        ::continue::
        local title = title_data[player]
        if title then
            title[2] = title[2]+delta
            local alpha = math.min(2-0.5*math.abs(title[2]-4), 1)
            if alpha <= 0 then
                player:hud_remove(title[1])
                title_data[player] = nil
            else
                player:hud_change(title[1], "number", 0xffffff+0x1000000*math.ceil(alpha*0xff))
            end
        end
    end
end)