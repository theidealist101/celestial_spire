---@diagnostic disable: deprecated
local QUEEN_HEIGHT = 20
local QUEEN_RADIUS = 20

local function actfunc(self, ...)
    mobkit.actfunc(self, ...)
    if not mobkit.is_alive(self) then return end
    mobkit.animate(self, "stand")
    self.object:set_properties({is_visible=true})
    self.wings = core.add_entity(self.object:get_pos(), "cs_abilities:aerwings")
    self.wings:set_attach(self.object, "body", {x=0, y=0.2, z=0}, {x=0, y=0, z=0}, true)
    self.wings:set_properties({textures={"cs_mobs_harpyqueen_aerwings.png"}, visual_size={x=2, y=2, z=2}})
    self.wings:stop_animation()
    self.wings:play_animation("air", {speed=2, loop=true, blend=0.2})
end

local function update_target(self)
    if mobkit.is_alive(self.target) and vector.distance(self.target:get_pos(), self.object:get_pos()) <= 128
    and not (mobkit.get_queue_priority(self) < 10 and mobkit.timer(self, 1)) then return end
    self.target = nil
    local dist
    for _, player in ipairs(core.get_connected_players()) do
        local d = vector.distance(player:get_pos(), self.object:get_pos())
        if not dist or d < dist then self.target, dist = player, d end
    end
end

local function lq_turn2yaw(self, yaw, speed_factor)
    local faceyaw = yaw
    if self.inverse then yaw = yaw+math.pi end
	local func = function()
        local vel = core.yaw_to_dir(yaw)*self.max_speed*speed_factor
        vel.y = self.object:get_velocity().y
        local interp = self.dtime*5
        self.object:set_velocity(vel*interp+self.object:get_velocity()*(1-interp))
		return mobkit.turn2yaw(self, faceyaw, 2)
	end
	mobkit.queue_low(self, func)
end

local function turn2target(self, speed_factor)
    local dir = self.target:get_pos()-self.object:get_pos()
    local yaw = vector.dir_to_rotation(dir).y+math.random()-0.5
    lq_turn2yaw(self, yaw, speed_factor)
end

local function airjump(self, height, speed_factor)
    self.airjump_timer = 0.6
    self.gravity = 0.2
    local dir = self.target:get_pos()-self.object:get_pos()
    local dist = math.hypot(dir.x, dir.z)-QUEEN_RADIUS
    self.inverse = false
    if dist < -3 or dist <= 3 and math.random() < 0.5 then self.inverse = true end
    --local yaw = self.object:get_yaw()
    --if self.inverse then yaw = yaw+math.pi end
    --local vel = core.yaw_to_dir(yaw)*self.max_speed*speed_factor
    local vel = self.object:get_velocity()
    vel.y = -(mobkit.gravity*self.gravity) * math.sqrt((height + 0.35) * 2 / -(mobkit.gravity*self.gravity))
    self.object:set_velocity(vel)
    self.wings:stop_animation()
    self.wings:play_animation("airjump", {speed=1.5, loop=false, blend=0.2})
    mobkit.make_sound(self, "jump")
    turn2target(self, speed_factor)
    mobkit.lq_idle(self, 0.5)
end

local function lq_hover(self, anim, noturn)
    anim = anim or "stand"
    local function func()
        mobkit.animate(self, anim)
        self.object:set_velocity(vector.zero())
        if self.gravity ~= 0 then mobkit.make_sound(self, "hover") end
        self.gravity = 0
        self.wings:stop_animation()
        self.wings:play_animation("glide", {speed=1, loop=true, blend=0.2})
        if not noturn and mobkit.is_alive(self.target) then
		    return mobkit.turn2yaw(self, core.dir_to_yaw(self.target:get_pos()-self.object:get_pos()))
        end
    end
    mobkit.queue_low(self, func)
end

local hq_teleport

local function hq_hunt(self, priority, time)
    self.wings:stop_animation()
    self.wings:play_animation("air", {speed=2, loop=true, blend=0.2})
    local function func()
        self.gravity = 0.2
        if time then
            time = time-self.dtime
            if time <= 0 then return true end
        end
        if vector.distance(self.object:get_pos(), self.target:get_pos()) < 8 then
            hq_teleport(self, 20)
        end
        local theight = mobkit.get_terrain_height(self.object:get_pos(), 10) or 16
        local height = mobkit.get_stand_pos(self).y-math.max(self.target:get_pos().y, theight-10)
        if height < QUEEN_HEIGHT and math.random()*QUEEN_HEIGHT > height and self.airjump_timer <= 0 then
            airjump(self, self.jump_height, 0.3)
        end
        if mobkit.is_queue_empty_low(self) then
            mobkit.lq_idle(self, 0.5)
        end
    end
    mobkit.queue_high(self, func, priority)
end

local pound_immune = {"__builtin:item", "cs_abilities:aerwings"}

local function hq_slam(self, priority)
    local ydir
    local stagger
    local function func()
        if stagger then
            stagger = stagger-self.dtime
            if stagger <= 0 then
                mobkit.clear_queue_low(self)
                hq_teleport(self, priority+1)
                return true
            end
        end
        if not ydir then
            self.object:set_velocity(vector.new(0, -30, 0))
            ydir = -1
        elseif ydir < 0 then
            if self.object:get_velocity().y >= 0 then
                ydir = 0
                mobkit.clear_queue_low(self)
                stagger = 5
                local pos = self.object:get_pos() --most of this part is copied from cs_abilities/trident.lua with some changes
                local radius = 6
                for object in core.objects_inside_radius(pos, radius) do
                    if object ~= self.object and (object:is_player() or table.indexof(pound_immune, object:get_luaentity().name) < 0) then
                        object:punch(self.object, nil, {damage_groups={fleshy=12}})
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
                    node = core.get_node(pos+vector.new(0, -1, 0)),
                    size = 0,
                    collisiondetection = true,
                    collision_removal = true
                })
                mobkit.make_sound(self, "pound")
            end
        end
        self.gravity = ydir and ydir < 0 and 0 or 0.2
        if mobkit.is_queue_empty_low(self) then
            mobkit.lq_idle(self, 0.5, stagger and "pound" or "leap")
        end
        self.wings:play_animation(stagger and "ground" or "air", {speed=2, loop=true, blend=0.2})
    end
    mobkit.queue_high(self, func, priority)
end

local function start_teleport(self, dest)
    local pvel = vector.new(1, 1, 1)*3
    core.add_particlespawner({
        amount = 300,
        time = 0.01,
        texture = "cs_mobs_harpyqueen_particle.png",
        size = 2,
        animation = {type="sheet_2d", frames_w=2, frames_h=1, frame_length=0.2},
        glow = 14,
        pos = self.object:get_pos(),
        vel = {min=-pvel, max=pvel},
        acc = vector.new(0, 10, 0),
        exptime = {min=0.5, max=1}
    })
    self.object:set_properties({textures={"blank.png"}})
    self.wings:set_properties({is_visible=false})
    local offset = vector.new(0.125, 0.125, 0.125)
    self.trail = core.add_particlespawner({
        amount = 200,
        time = 0,
        texture = "cs_mobs_harpyqueen_particle.png",
        size = 2,
        animation = {type="sheet_2d", frames_w=2, frames_h=1, frame_length=0.2},
        glow = 14,
        pos = {min=-offset, max=offset},
        attached = self.object,
        exptime = {min=0.5, max=1}
    })
    if dest then
        self.object:set_velocity(vector.direction(self.object:get_pos(), dest)*50)
        local rot = vector.dir_to_rotation(self.target:get_pos()-dest)
        rot.x = 0
        self.object:set_rotation(rot)
    end
    mobkit.make_sound(self, "teleport")
end

local function end_teleport(self)
    local pos = self.object:get_pos()
    local pvel = vector.new(1, 1, 1)*3
    core.add_particlespawner({
        amount = 300,
        time = 0.01,
        texture = "cs_mobs_harpyqueen_particle.png",
        size = 2,
        animation = {type="sheet_2d", frames_w=2, frames_h=1, frame_length=0.2},
        glow = 14,
        pos = pos,
        vel = {min=-pvel, max=pvel},
        acc = vector.new(0, 10, 0),
        exptime = {min=0.5, max=1}
    })
    self.object:set_velocity(vector.zero())
    self.object:set_properties({textures={"harpy_queen.png"}})
    self.wings:set_properties({is_visible=true})
    if self.trail then core.delete_particlespawner(self.trail) end
end

hq_teleport = function(self, priority, slam)
    local time = slam or 1
    local teleport, dest
    if not slam then
        local tpos = self.target:get_pos()
        local pos = self.object:get_pos()
        repeat
            local dir = vector2.random_direction()*QUEEN_RADIUS
            dest = tpos+vector.new(dir.x, QUEEN_HEIGHT, dir.y)
        until vector.distance(dest, pos) >= QUEEN_RADIUS-1
    end
    local function func()
        time = time-self.dtime
        if teleport then
            local vel = self.object:get_velocity()
            if vector.length(vel) < 30 or vector.dot(vel, dest-self.object:get_pos())/vector.length(vel) < 1 then
                end_teleport(self)
                if slam then
                    mobkit.make_sound(self, "charge")
                    hq_slam(self, priority+1)
                end
                return true
            end
        elseif time <= 0 then
            teleport = true
            if slam then
                dest = self.target:get_pos()
                dest.y = dest.y+QUEEN_HEIGHT
            end
            start_teleport(self, dest)
        elseif mobkit.is_queue_empty_low(self) then
            lq_hover(self, slam and "leap" or "teleport")
        end
    end
    mobkit.queue_high(self, func, priority)
end

local function get_add_count(self)
    local harpies = 0
    local thorns = 0
    for object in core.objects_inside_radius(self.target:get_pos(), 64) do
        local entity = object:get_luaentity()
        if entity then --pass
            if entity.name == "cs_mobs:harpy" then
                entity.queen = self
                harpies = harpies+1
            elseif entity.name == "cs_mobs:thorn" then
                thorns = thorns+0.05
            end
        end
    end
    return harpies, thorns
end

local function hq_summon(self, priority)
    local time = 2
    local function func()
        time = time-self.dtime
        if time <= 0 then
            local tpos = self.target:get_pos()
            local yaw = core.dir_to_yaw(self.object:get_pos()-tpos)
            local pvel = vector.new(1, 1, 1)*2
            local n = mobkit.recall(self, "phase") == 3 and 1.5 or 0.5
            for i = -n, n do
                local pos = tpos+vector.rotate(vector.new(0, 8, QUEEN_RADIUS), vector.new(0, yaw+i, 0))
                local add = core.add_entity(pos, "cs_mobs:harpy")
                if add then
                    add:get_luaentity().queen = self
                    core.add_particlespawner({
                        amount = 300,
                        time = 0.01,
                        texture = "cs_mobs_harpyqueen_particle.png",
                        size = 2,
                        animation = {type="sheet_2d", frames_w=2, frames_h=1, frame_length=0.2},
                        glow = 14,
                        pos = pos,
                        vel = {min=-pvel, max=pvel},
                        acc = vector.new(0, 10, 0),
                        exptime = {min=0.5, max=1}
                    })
                end
            end
            return true
        elseif mobkit.is_queue_empty_low(self) then
            lq_hover(self, "summon")
        end
    end
    mobkit.queue_high(self, func, priority)
end

local function hq_evoke(self, priority)
    local time = 2
    local function func()
        if time == 2 then
            local tpos = vector.round(self.target:get_pos())
            for _ = 1, (mobkit.recall(self, "phase") or 1)*5+5 do
                local pos = tpos+vector.new(math.random(-10, 10), 0, math.random(-10, 10))
                local height = mobkit.get_terrain_height(pos, 32)
                if height then
                    pos.y = height
                    local offset = vector.new(0.5, 0, 0.5)
                    core.add_particlespawner({
                        pos = {min=pos-offset, max=pos+offset},
                        vel = {min=vector.new(0, 1, 0), max=vector.new(0, 5, 0)},
                        acc = vector.new(0, -10, 0),
                        exptime = {min=0.5, max=1},
                        amount = 300,
                        time = time,
                        node = {name="cs_mobs:thorn_particle_dummy_node"},
                        size = 0,
                        collisiondetection = true,
                        collision_removal = true
                    })
                    core.after(time, core.add_entity, pos, "cs_mobs:thorn")
                end
            end
        end
        time = time-self.dtime
        if time <= 0 then return true end
        if mobkit.is_queue_empty_low(self) then
            lq_hover(self, "evoke")
        end
    end
    mobkit.queue_high(self, func, priority)
end

local function hq_attack(self, priority)
    local time = 1
    local attacks = math.random(2, 4)*2+1
    local function func()
        time = time-self.dtime
        if time <= 0 then
            local dir = vector.direction(self.object:get_pos(), self.target:get_pos()+vector.new(0, 1, 0))
            local perp = vector.normalize(vector.new(dir.z, 0, -dir.x))*0.3
            local up = vector.new(0, 0.5, 0)
            local phase = mobkit.recall(self, "phase")
            if phase == 3 then
                core.add_entity(self.object:get_pos(), "cs_mobs:harpy_orb", core.serialize(10*dir))
                for i = 1, 7 do
                    core.after(i*0.125, function ()
                        core.add_entity(self.object:get_pos(), "cs_mobs:harpy_orb",
                            core.serialize(10*vector.normalize(dir+perp*(math.random()*2-1)+up*(math.random()*2-1)))
                        )
                    end)
                end
            else
                for i = -1, 1 do
                    core.add_entity(self.object:get_pos(), "cs_mobs:harpy_orb",
                        core.serialize(10*vector.normalize(dir+perp*i))
                    )
                end
                if phase == 2 then for i = -0.5, 0.5 do for j = -1, 1, 2 do
                    core.add_entity(self.object:get_pos(), "cs_mobs:harpy_orb",
                        core.serialize(10*vector.normalize(dir+perp*i+up*j))
                    )
                end end end
            end
            attacks = attacks-1
            time = 1
            if attacks <= 0 then return true end
        end
        if mobkit.is_queue_empty_low(self) then
            lq_hover(self, "cast")
        end
    end
    mobkit.queue_high(self, func, priority)
end

local function hq_blast(self, priority)
    local blast, blast2
    local time = 0.5
    local sound
    local function func()
        if time > 0 then
            time = time-self.dtime
            if time <= 0 then
                local phase = mobkit.recall(self, "phase")
                local pos = self.object:get_pos()
                pos.y = pos.y+2
                blast = core.add_entity(pos, "cs_mobs:harpyblast")
                local rot = vector.dir_to_rotation(self.target:get_pos()-pos)+vector.random_direction()*0.5
                if blast then
                    blast:set_rotation(rot)
                    blast:get_luaentity().queen = self
                    if phase == 2 then blast:get_luaentity().time = 10 end
                else return true end
                if phase == 3 then
                    blast2 = core.add_entity(pos, "cs_mobs:harpyblast")
                    local rot2 = vector.dir_to_rotation(self.target:get_pos()-pos)+vector.random_direction()*0.5
                    if blast2 then
                        blast2:set_rotation(rot2)
                        blast2:get_luaentity().queen = self
                    end
                end
                sound = mobkit.make_sound(self, "blast")
            end
        elseif not blast or not blast:is_valid() then
            core.sound_stop(sound)
            return true
        end
        if mobkit.is_queue_empty_low(self) then
            lq_hover(self, "cast", time <= 0)
        end
    end
    mobkit.queue_high(self, func, priority)
end

local function fib_sphere(n) --sphere spacing algorithm from https://www.youtube.com/watch?v=c-6DV4ZyCdo
    local x = 0.1+1.2*n
    local out = {}
    local pi, sign, sqrt, abs, sin, cos = math.pi, math.sign, math.sqrt, math.abs, math.sin, math.cos
    for s = 1/(n-1)-1, 1-1/(n-1), (2-2/(n-1))/(n-1) do
        local yaw = s*x
        local pitch = pi*0.5*sign(s)*(1-sqrt(1-abs(s)))
        table.insert(out, mobkit.rot_to_dir({x=pitch, y=yaw}))
    end
    return out
end

local function hq_scream(self)
    local timer
    local bullets = fib_sphere(100)
    local function func()
        if not timer then
            timer = 3
            mobkit.make_sound(self, "phase")
        end
        timer = timer-self.dtime
        if timer <= 0 then return true end
        if #bullets > 0 then for _ = 1, 5 do
            local dir = table.remove(bullets, math.random(#bullets))
            core.add_entity(self.object:get_pos(), "cs_mobs:harpy_orb", core.serialize(10*dir))
        end end
        if mobkit.is_queue_empty_low(self) then
            lq_hover(self, "scream", true)
        end
    end
    mobkit.queue_high(self, func, 100)
end

local function hq_die(self)
	local timer = 5
	local start = true
	local function func()
        self.gravity = 0
        self.object:set_velocity(vector.zero())
		if start then
            self.object:set_pos(self.object:get_pos()+vector.new(0, 2, 0))
            mobkit.clear_queue_low(self)
            lq_hover(self, "scream", true)
            local pvel = vector.new(1, 1, 1)*20
            core.add_particlespawner({
                amount = 4000,
                time = 4,
                texture = "cs_mobs_harpyqueen_particle.png",
                size = 2,
                animation = {type="sheet_2d", frames_w=2, frames_h=1, frame_length=0.2},
                glow = 14,
                pos = vector.zero(),
                attached = self.object,
                vel = {min=-pvel, max=pvel},
                exptime = {min=0.5, max=1},
            })
            mobkit.make_sound(self, "phase")
			self.logic = function() end
			start = false
		end
		timer = timer-self.dtime
		if timer < 0 then
            start_teleport(self)
			self.object:remove()
		end
	end
	mobkit.queue_high(self, func, 100)
end

local queen_drops = {"cs_core:royal_seal"}
for _ = 1, 10 do
    table.insert(queen_drops, "cs_core:heart 4")
end

core.register_entity("cs_mobs:harpyqueen", {
    initial_properties = {
        physical = true,
        collide_with_objects = false,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "harpy_queen.gltf",
        textures = {"harpy_queen.png"},
        collisionbox = {-0.75, -0.25, -0.75, 0.75, 3.25, 0.75},
        selectionbox = {-0.75, -0.25, -0.75, 0.75, 3.25, 0.75},
    },
    timeout = 300,
    buoyancy = 1,
    max_hp = 200,
    max_speed = 20,
    jump_height = 2,
    gravity = 0.2,
    view_range = 128,
    on_activate = actfunc,
    on_step = mobkit.stepfunc,
    get_staticdata = mobkit.statfunc,
    airjump_timer = 0,
    logic = function (self)
        update_target(self)
        local summon_time, attack_time, tele_time = unpack(mobkit.recall(self, "cooldowns") or {
            math.random(10, 15), 10, math.random(10, 12)
        })
        local pound_time = mobkit.recall(self, "pound_time") or 20
        if not mobkit.is_alive(self.target) then self.object:remove(); return end
        self.airjump_timer = self.airjump_timer-self.dtime
        local phase = mobkit.recall(self, "phase") or 1
        local step_rate = phase == 1 and 1 or phase == 2 and 0.8 or 0.5
        if not mobkit.timer(self, step_rate) or celestial_spire.vitals(self) then return end
        local priority = mobkit.get_queue_priority(self)
        local harpies, thorns = get_add_count(self)
        local add_cap = 2+phase
        if priority < 10 then
            local tphase = math.floor(4-3*self.hp/self.max_hp)
            if tphase ~= phase then
                hq_scream(self)
                mobkit.remember(self, "phase", tphase)
                return
            elseif pound_time <= 0 then
                pound_time = 10
                summon_time, attack_time, tele_time = 0, 0, 5
                hq_teleport(self, 10, 2)
            elseif summon_time <= 0 and (harpies < add_cap or thorns < add_cap) then
                summon_time = math.random(4, 8)
                if harpies >= add_cap or thorns < add_cap and math.random() < 0.4 then hq_evoke(self, 10) else hq_summon(self, 10) end
            elseif attack_time <= 0 then
                attack_time = math.random(3, 5)
                if math.random() < 0.6 then hq_attack(self, 10) else hq_blast(self, 10) end
            elseif tele_time <= 0 then
                tele_time = math.random(3, 5)
                hq_teleport(self, 10)
            else
                summon_time = summon_time-1
                attack_time = attack_time-1
                tele_time = tele_time-1
                pound_time = pound_time-step_rate
            end
            mobkit.remember(self, "cooldowns", {summon_time, attack_time, tele_time})
            mobkit.remember(self, "pound_time", pound_time)
        end
        if mobkit.is_queue_empty_high(self) then hq_hunt(self, 0) end
    end,
    on_punch = function (self, _, _, toolcaps, dir)
        if not mobkit.is_alive(self) then return end
        mobkit.hurt(self, math.ceil((toolcaps.damage_groups.fleshy or 1)/1.4^(#core.get_connected_players()-1)))
        --core.chat_send_all(math.ceil((toolcaps.damage_groups.fleshy or 1)/1.4^(#core.get_connected_players()-1)))
        self.object:add_velocity(dir*3)
    end,
    deflect = function (self, dagger)
        if mobkit.get_queue_priority(self) > 0 then return end
        mobkit.clear_queue_low(self)
        mobkit.lq_idle(self, 0.2, "dab")
        local pos, vel = dagger:get_pos(), dagger:get_velocity()
        local targets = {}
        for object in core.objects_inside_radius(pos, 64) do
            if vector.dot(object:get_pos()-pos, vel) < 0 then
                table.insert(targets, object)
            end
        end
        if #targets > 0 then
            dagger:set_velocity(vector.length(vel)*vector.direction(pos, targets[math.random(#targets)]:get_pos()))
        else
            local newvel = vector.length(vel)*vector.random_direction()
            dagger:set_velocity(vector.dot(vel, newvel) > 0 and -newvel or newvel)
        end
        return true
    end,
    die = hq_die,
    armor_groups = {fleshy=100},
    animations = {stand={}, teleport={}, cast={}, summon={}, evoke={}, leap={}, pound={}, scream={}, dab={}},
    sounds = {
        hurt = {name="cs_mobs_harpyqueen_hurt", gain=64, pitch={0.9, 1.1}},
        phase = {name="cs_mobs_harpyqueen_phase", gain=64},
        teleport = {name="cs_mobs_harpyqueen_teleport", gain=64},
        blast = {name="453513__kyles__room-tone-high-voltage-hum2", gain=128},
        charge = {name="276964__gfl7__m4a1-or-m16-reload-sound", gain=64},
        pound = {name="244259__j0rd4nkzf__fall-on-carpet4", gain=128},
        jump = {name="244982__ani_music__wing-flap-flag-flapping-5a_mighty", gain=64, pitch={0.9, 1.1}},
        hover = {name="833076__zeltbolt__status_breeze_mighty", gain=64, pitch={0.9, 1.1}}
    },
    drop = queen_drops,
    bestiary = "Harpy Queen"
})

celestial_spire.register_entry({
    title = "Harpy Queen",
    area = "Summoned from the throne in the aerfolk temple",
    description = "The last great monarch of the aerfolk. In her time, she was renowned and loved by her people. Such is the fate of all who stand in the way of the Spire."
})

core.register_node("cs_mobs:harpy_throne", { --placeholder
    description = "Harpy Throne",
    drawtype = "mesh",
    visual_scale = 2,
    wield_scale = {x=2, y=2, z=2},
    mesh = "harpy_throne.obj",
    tiles = {"harpy_throne.png"},
    collision_box = {type="fixed", fixed={{-1, -0.5, -0.5, 1, 0.25, 0.5}, {-0.875, -0.5, 0.5, 0.875, 2.25, 1}}},
    selection_box = {type="fixed", fixed={{-1, -0.5, -0.5, 1, 0.25, 0.5}, {-0.875, -0.5, 0.5, 0.875, 2.25, 1}}},
    paramtype2 = "4dir",
    infotext = "Sit in throne",
    sounds = sounds.node_sound_stone_defaults(),
    groups = {cracky=1},
    on_rightclick = function (pos, node, player)
        celestial_spire.set_respawn(player, pos)
        core.chat_send_player(player:get_player_name(), core.colorize("#00ff00", "Respawn point set!"))
        player:set_pos(pos+vector.new(0, -0.5, 0))
        player:set_look_horizontal(math.pi-node.param2*math.pi*0.5)
        player:set_look_vertical(0)
        core.get_meta(pos):set_string("last_player", player:get_player_name())
        local timer = core.get_node_timer(pos)
        if timer:is_started() then return end
        for _, object in pairs(core.object_refs) do
            local entity = object:get_luaentity()
            if entity and entity.name == "cs_mobs:harpyqueen" then return end
        end
        timer:start(10)
        core.after(5, function ()
            for _, p in ipairs(core.get_connected_players()) do
                if vector.distance(p:get_pos(), pos) < 128 then
                    core.chat_send_player(p:get_player_name(),
                        core.colorize("#ff0000", "The flapping of regal wings approaches...")
                    )
                end
            end
        end)
    end,
    on_timer = function (pos)
        local player = core.get_player_by_name(core.get_meta(pos):get_string("last_player"))
        if not player then return end
        core.add_entity(player:get_pos()-core.yaw_to_dir(player:get_look_horizontal())*32+vector.new(0, QUEEN_HEIGHT, 0), "cs_mobs:harpyqueen")
    end
})

core.register_entity("cs_mobs:thorn", {
    initial_properties = {
        physical = false,
        hp_max = 1,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "thorn.obj",
        textures = {"thornback.png"},
        selectionbox = {-0.75, 0, -0.75, 0.75, 0.75, 0.75}
    },
    pound_immune = 6,
    on_activate = function (self, staticdata)
        if staticdata and staticdata ~= "" then self.time = tonumber(staticdata)
        else
            self.time = math.random(60, 120)
            core.sound_play("default_place_node", {pos=self.object:get_pos()}, true)
        end
    end,
    get_staticdata = function (self)
        return tostring(self.time)
    end,
    on_step = function (self, delta)
        local pos = self.object:get_pos()
        self.time = self.time-delta
        if self.time <= 0 then
            local offset = vector.new(0.5, 0, 0.5)
            core.add_particlespawner({
                pos = {min=pos-offset, max=pos+offset},
                vel = {min=vector.new(0, 1, 0), max=vector.new(0, 5, 0)},
                acc = vector.new(0, -10, 0),
                exptime = {min=0.5, max=1},
                amount = 50,
                time = 0.01,
                node = {name="cs_mobs:thorn_particle_dummy_node"},
                size = 0,
                collisiondetection = true,
                collision_removal = true
            })
            self.object:remove()
            return
        end
        for object in core.objects_inside_radius(pos, 1) do
            if object:is_player() and mobkit.is_pos_in_box(object:get_pos(), self.object:get_pos(), {-0.75, -0.25, -0.75, 0.75, 0.75, 0.75}) then
                object:punch(self.object, nil, {damage_groups={fleshy=6}})
            end
        end
    end,
    on_punch = function (self)
        local pos = self.object:get_pos()
        local offset = vector.new(0.5, 0, 0.5)
        core.add_particlespawner({
            pos = {min=pos-offset, max=pos+offset},
            vel = {min=vector.new(0, 1, 0), max=vector.new(0, 5, 0)},
            acc = vector.new(0, -10, 0),
            exptime = {min=0.5, max=1},
            amount = 50,
            time = 0.01,
            node = {name="cs_mobs:thorn_particle_dummy_node"},
            size = 0,
            collisiondetection = true,
            collision_removal = true
        })
        core.sound_play("default_break_glass", {pos=pos}, true)
        if math.random() < 0.3 then
            core.add_item(pos, "cs_core:heart")
        end
        self.object:remove()
    end
})

core.register_node("cs_mobs:thorn_particle_dummy_node", {
    description = "How did you get this?",
    drawtype = "allface",
    tiles = {"cs_mobs_thorn_particle.png"},
    use_texture_alpha = "clip",
    groups = {not_in_creative_inventory=1}
})

core.register_entity("cs_mobs:harpyblast", {
    initial_properties = {
        physical = false,
        pointable = false,
        visual = "mesh",
        visual_size = {x=20, y=20, z=400},
        mesh = "harpyblast.obj",
        textures = {"harpyblast.png^[opacity:127"},
        use_texture_alpha = true,
        glow = 14,
        static_save = false
    },
    pound_immune = true,
    aim_vel = vector.zero(),
    time = 5,
    on_step = function (self, delta)
        if not mobkit.is_alive(self.queen) or not mobkit.is_alive(self.queen.target) then self.object:remove(); return end
        self.time = self.time-delta
        if self.time <= 0 then self.object:remove(); return end
        local pos = self.object:get_pos()
        local target_dir = self.queen.target:get_pos()-pos
        target_dir.y = target_dir.y+1
        local aiming_dir = mobkit.rot_to_dir(self.object:get_rotation())
        aiming_dir = aiming_dir*target_dir.y/aiming_dir.y
        local force = vector.direction(aiming_dir, target_dir)
        force = force*math.abs(target_dir.y)*1*(2-vector.dot(vector.normalize(self.aim_vel), force))
        self.aim_vel = self.aim_vel+force*delta
        local new_aim = aiming_dir+self.aim_vel*delta
        self.object:set_rotation(mobkit.dir_to_rot(new_aim))
        for pointed in core.raycast(pos, pos+vector.normalize(aiming_dir)*128) do
            if pointed.type == "node" then
                local actual_dir = pointed.intersection_point-pos
                self.object:set_properties({visual_size={x=20, y=20, z=20+20*vector.length(actual_dir)}})
                return
            elseif pointed.type == "object" and pointed.ref:is_player() then
                pointed.ref:punch(self.object, nil, {damage_groups={fleshy=4}})
            end
        end
        self.object:set_properties({visual_size={x=20, y=20, z=20*128}})
    end
})