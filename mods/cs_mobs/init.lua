mobkit.gravity = -30
mobkit.safe_velocity = 100000
mobkit.terminal_velocity = 1000000

math.hypot = math.hypot

function celestial_spire.vitals(self, killer)
    mobkit.vitals(self)
    if self.hp <= 0 then
        local pos = self.object:get_pos()
        self.object:set_properties({static_save=false})
        if self.on_death then self:on_death(killer) end
        if self.bestiary and killer then celestial_spire.record_entry(killer, self.bestiary) end
        if self.drop then for _, i in ipairs(self.drop) do
            if type(i) == "table" and i[2] and math.random() >= i[2] then --pass
            else
                local item = core.add_item(pos, type(i) == "table" and i[1] or i)
                if item then item:set_velocity(vector.random_direction()) end
            end
        end end
        mobkit.clear_queue_high(self)
        if self.die then self:die() else mobkit.hq_die(self) end
        return true
    end
end

---@diagnostic disable-next-line: duplicate-set-field
function mobkit.animate(self, anim)
    if not anim or self.anim == anim then return end
    local anim_defs = self.animations[anim]
    if not anim_defs then core.chat_send_all("missing animation: "..anim) return end
    self.anim = anim
    self.object:stop_animation()
    self.object:play_animation(anim, {speed=anim_defs.speed or 1, loop=anim_defs.loop, blend=anim_defs.blend or 0.2})
end

local old_hurt = mobkit.hurt
---@diagnostic disable-next-line: duplicate-set-field
function mobkit.hurt(self, damage)
    if not self then return end
	mobkit.make_sound(self, "hurt")
    self.hurtframes = 0.2
    if not self.otextures then self.otextures = self.object:get_properties().textures end
    local hurttex = table.copy(self.otextures)
    for i, t in ipairs(hurttex) do hurttex[i] = t.."^[brighten" end
    self.object:set_properties({textures=hurttex})
    return old_hurt(self, damage)
end

local old_rentity = core.register_entity
function core.register_entity(name, defs)
    local old_punch = defs.on_punch
    defs.on_punch = function (self, puncher, ...)
        if self.hp and self.hp <= 0 then return end
        local out = old_punch and old_punch(self, puncher, ...)
        if self.hp then celestial_spire.vitals(self, puncher) end
        return out
    end
    if not defs.bestiary then
        local stripped = string.split(string.split(name, ":")[2], "_")
        for i, sub in ipairs(stripped) do
            stripped[i] = string.upper(string.sub(sub, 1, 1))..string.sub(sub, 2)
        end
        defs.bestiary = table.concat(stripped, " ")
    end
    return old_rentity(name, defs)
end

core.register_globalstep(function(delta)
    for _, object in pairs(core.object_refs) do
        local entity = object:get_luaentity()
        if entity and entity.hurtframes and entity.hurtframes > 0 then
            entity.hurtframes = entity.hurtframes-delta
            if entity.hurtframes <= 0 then
                object:set_properties({textures=entity.otextures})
            end
        end
    end
end)

--[[
local animations = {
    hq_hunt = "run",
    hq_attack = {"attack", false},
    lq_dumbwalk = "walk",
    lq_dumbjump = "walk",
    lq_turn2pos = "walk",
    lq_idle = "idle"
}

local next_anim

for func, anim in pairs(animations) do
    local old_func = mobkit[func]
    mobkit[func] = function (...)
        next_anim = type(anim) == "string" and {anim} or anim
        return old_func(...)
    end
end

local old_queue_high = mobkit.queue_high
---@diagnostic disable-next-line: duplicate-set-field
function mobkit.queue_high(self, func, priority)
    old_queue_high(self, function (...)
        if next_anim then celestial_spire.set_animation(self, unpack(next_anim)); next_anim = nil end
        return func(...)
    end, priority)
end

local old_queue_low = mobkit.queue_low
---@diagnostic disable-next-line: duplicate-set-field
function mobkit.queue_low(self, func)
    old_queue_low(self, function (...)
        if next_anim then core.chat_send_all(dump(next_anim)) celestial_spire.set_animation(self, unpack(next_anim)); next_anim = nil end
        return func(...)
    end)
end
]]

local iframes = {}
local last_punch = {}

core.register_on_player_hpchange(function(player, hp_change, reason)
    if not iframes[player] then iframes[player] = 0 end
    if hp_change >= 0 or reason.type ~= "punch" then return hp_change end
    if iframes[player] <= 0 then
        iframes[player] = 1
        last_punch[player] = hp_change
        return hp_change
    end
    if hp_change >= last_punch[player] then return 0, true end
    local diff = hp_change-last_punch[player]
    last_punch[player] = hp_change
    return diff
end, true)

local function get_spire_spawn_pos(delta, interval, height, reduction)
    delta = math.min(delta, 0.1)
    local players = core.get_connected_players()
    if math.random() >= delta*#players/interval then return end
    local player = players[math.random(#players)]
    local pos = vector.new(0, player:get_pos().y+height*(math.random(2)*2-3), 0)
    repeat pos = vector.new(math.random(-16, 16), pos.y, math.random(-16, 16))
    until math.hypot(pos.x, pos.z) < 17
    local newy = mobkit.get_terrain_height(pos, 16)
    if not newy then return end
    pos.y = newy
    local chance = 0
    local objs = core.get_objects_inside_radius(pos, height*0.5)
    for _, obj in ipairs(objs) do
        if not obj:is_player() then
            local lua = obj:get_luaentity()
            if lua and lua.name ~= "__builtin:item" then
                chance = chance+(1-chance)*reduction
            end
        end
    end
    if chance < math.random() then
        objs = core.get_objects_inside_radius(pos, math.abs(pos.y-player:get_pos().y)*0.95)
        for _, obj in ipairs(objs) do
            if obj:is_player() then return end
        end
        return pos
    end
end

local spawntypes = {
    cloudlands = function (delta) return mobkit.get_spawn_pos_abr(delta, 0.2, math.random(64, 128), 1, 0.2) end,
    spire = function (delta) return get_spire_spawn_pos(delta, 0.2, math.random(64, 128), 0.3) end
}

celestial_spire.registered_spawns = {}

function celestial_spire.register_spawn(defs)
    assert(defs.entity, "no entity in registered spawn")
    defs.weight = defs.weight or 1
    defs.fail_chance = defs.fail_chance or 0
    defs.spawn_on = type(defs.spawn_on) == "string" and {defs.spawn_on} or defs.spawn_on
    defs.min_dist = defs.min_dist or 0
    defs.max_dist = defs.max_dist or 100000
    defs.min_height = defs.min_height or -100000
    defs.max_height = defs.max_height or 100000
    defs.spawntype = defs.spawntype or "cloudlands"
    table.insert(celestial_spire.registered_spawns, defs)
    if type(defs.spawntype) == "function" then
        local id = #spawntypes
        spawntypes[id] = defs.spawntype
        defs.spawntype = id
    end
end

core.register_globalstep(function(delta)
    for _, player in ipairs(core.get_connected_players()) do
        if player:get_attach() then
            iframes[player] = 1
            last_punch[player] = -1000
        else iframes[player] = (iframes[player] or 0)-delta end
    end
    for spawntype, spawnfunc in pairs(spawntypes) do
        local spawnpos, spawnrot = spawnfunc(delta)
        if spawnpos and core.get_node_or_nil(spawnpos) then
            local valid = {}
            local total_weight = 0
            local node_under = core.get_node(spawnpos+vector.new(0, -1, 0))
            local dist = spawnpos.x^2+spawnpos.z^2
            for _, defs in ipairs(celestial_spire.registered_spawns) do
                if defs.spawntype == spawntype and (not defs.spawn_on or table.indexof(defs.spawn_on, node_under.name) > 0)
                and defs.min_dist^2 <= dist and defs.max_dist^2 >= dist
                and defs.min_height <= spawnpos.y and defs.max_height >= spawnpos.y and math.random() >= defs.fail_chance then
                    valid[defs.entity] = (valid[defs.entity] or 0)+defs.weight
                    total_weight = total_weight+defs.weight
                end
            end
            local pos = math.random()*total_weight
            for entity, weight in pairs(valid) do
                pos = pos-weight
                if pos < 0 then
                    local object = core.add_entity(spawnpos, entity)
                    if spawnrot and object then object:set_rotation(spawnrot) end
                    break
                end
            end
        end
    end
end)

core.register_chatcommand("killall", {
    description = "Kills all animate objects, excluding players, items and other utility objects",
    privs = {server=true},
    func = function ()
        for _, object in pairs(core.object_refs) do
            local entity = object:get_luaentity()
            if entity and entity.name ~= "__builtin:item" and entity.name ~= "cs_abilities:aerwings" then
                if entity.on_death then entity:on_death() end
                object:remove()
            end
        end
    end
})

local modpath = core.get_modpath(core.get_current_modname()).."/"
dofile(modpath.."goblins.lua")
dofile(modpath.."slimes.lua")
dofile(modpath.."harpy.lua")
dofile(modpath.."syrrus.lua")
dofile(modpath.."daggers.lua")
dofile(modpath.."monoliths.lua")
dofile(modpath.."harpyqueen.lua")
dofile(modpath.."stun.lua")
dofile(modpath.."liches.lua")
dofile(modpath.."polyps.lua")