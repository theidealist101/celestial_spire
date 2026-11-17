local function lq_smartjump(self, tpos, height, idle, anim)
	anim = anim or "jump"
	local jump = true
    local target_vel
	local func = function(self2)
		local yaw = self2.object:get_yaw()
		if self2.isonground then
			if jump then
				mobkit.animate(self, anim)
				local dir = core.yaw_to_dir(yaw)
				dir.y = -mobkit.gravity * math.sqrt((height + 0.35) * 2 / -mobkit.gravity)
                local pos = self.object:get_pos()
                local time = -2*dir.y/mobkit.gravity
                local dist = vector.distance(pos, tpos)
                if time == time then
                    dir.x = dir.x*dist/time
                    dir.z = dir.z*dist/time
                end
                --core.chat_send_all(dump(dist).." "..dump(time))
				self2.object:set_velocity(dir)
                target_vel = dir
				jump = false
			else -- the eagle has landed
                mobkit.lq_idle(self, idle, "jump_end") -- follow through
				return true
			end
		elseif target_vel then
            local dir = vector.copy(target_vel)
            local vel = self.object:get_velocity()
            dir.y = vel.y
            self.object:set_velocity(dir*self.dtime+vel*(1-self.dtime))
		end
	end
    mobkit.lq_idle(self, 0.3, anim) -- telegraph
	mobkit.queue_low(self, func)
end

local function hq_roam(self, priority)
	local func = function()
		if mobkit.is_queue_empty_low(self) and self.isonground then
            local tpos = mobkit.get_stand_pos(self)+vector.new(math.random(2, 10)*(math.random(2)*2-3), 0, math.random(2, 10)*(math.random(2)*2-3))
            --core.chat_send_all(dump(tpos-self.object:get_pos()))
			local height, liquidflag = mobkit.get_terrain_height(tpos, 5)
			if height and not liquidflag then
				mobkit.lq_turn2pos(self, tpos)
		        lq_smartjump(self, tpos, self.jump_height-math.random(), math.random(4, 8))
			end
		end
	end
	mobkit.queue_high(self, func, priority)
end

local function hq_hunt(self, priority, target)
	local func = function()
		if not mobkit.is_alive(target) then
			return true
		end
		if mobkit.is_queue_empty_low(self) and self.isonground then
			local pos = mobkit.get_stand_pos(self) or self.object:get_pos()
			local opos = target:get_pos()
			local dist = vector.distance(pos, opos)
			if dist > self.view_range then
				return true
			else
                local tpos = vector.new(opos.x, pos.y, opos.z)
                if dist > 5 then tpos = pos+vector.direction(pos, tpos)*5 end
				mobkit.lq_turn2pos(self, tpos)
				lq_smartjump(self, tpos, self.jump_height, 1)
			end
		end
        if mobkit.is_pos_in_box(target:get_pos(), self.object:get_pos(), {-2, -0.5, -2, 2, 1.5, 2}) then
            target:punch(self.object, nil, self.attack)
            -- bounce off
            local vy = self.object:get_velocity().y
			local dir = core.yaw_to_dir(self.object:get_yaw())
            self.object:set_velocity({ x = dir.x * -3, y = vy, z = dir.z * -3 })
            -- play attack sound if defined
            mobkit.make_sound(self, "attack")
        end
	end
	mobkit.queue_high(self, func, priority)
end

core.register_entity("cs_mobs:slime", {
    initial_properties = {
        physical = true,
        collide_with_objects = false,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "slime.gltf",
        textures = {"slime.png"},
        use_texture_alpha = true,
        collisionbox = {-1.5, 0, -1.5, 1.5, 3, 1.5},
        selectionbox = {-1.5, 0, -1.5, 1.5, 3, 1.5}
    },
    timeout = 300,
    buoyancy = 0,
    max_hp = 40,
    max_speed = 2,
    jump_height = 5,
    view_range = 16,
    on_activate = mobkit.actfunc,
    on_step = mobkit.stepfunc,
    get_staticdata = mobkit.statfunc,
    logic = function (self)
        if not mobkit.timer(self, 1) or celestial_spire.vitals(self) then return end
        local priority = mobkit.get_queue_priority(self)
        if priority < 10 then
            local target = mobkit.get_nearby_player(self)
            if target and not target:get_armor_groups().immortal then hq_hunt(self, 10, target) end
        end
        if mobkit.is_queue_empty_high(self) then hq_roam(self, 0) end
    end,
    on_punch = function (self, source, _, toolcaps, dir)
        if not mobkit.is_alive(self) then return end
        mobkit.hurt(self, toolcaps.damage_groups.fleshy or 1)
        self.object:add_velocity(dir*3)
        if mobkit.is_alive(self) and source and source:is_player() then
            mobkit.clear_queue_high(self)
            hq_hunt(self, 10, source)
        end
    end,
    attack = {range=2, damage_groups={fleshy=8}},
    armor_groups = {fleshy=100},
    animations = {stand={}, jump={loop=false}, jump_end={loop=false}},
    drop = {"cs_core:heart 3", "cs_core:slime"}
})

celestial_spire.register_spawn({
    entity = "cs_mobs:slime",
    spawn_on = {"cs_core:cloud", "cs_core:cloud3"}
})

celestial_spire.register_spawn({
    entity = "cs_mobs:slime",
    spawn_on = "cs_core:cloud2",
    weight = 3
})