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
                mobkit.make_sound(self, "impact")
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
            local tpos = mobkit.get_stand_pos(self)+vector.new(
                math.random(2, self.jump_height*2)*(math.random(2)*2-3), 0,
                math.random(2, self.jump_height*2)*(math.random(2)*2-3))
            --core.chat_send_all(dump(tpos-self.object:get_pos()))
			local height, liquidflag = mobkit.get_terrain_height(tpos, self.jump_height)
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
                if dist > self.jump_height then tpos = pos+vector.direction(pos, tpos)*self.jump_height end
				mobkit.lq_turn2pos(self, tpos)
				lq_smartjump(self, tpos, self.jump_height, 1)
			end
		end
        local properties = self.object:get_properties()
        local box = properties.collisionbox or properties.selectionbox or {-0.5, -0.5, -0.5, 0.5, 0.5, 0.5}
        local pbox = {-0.3, 0, -0.3, 0.3, 1.7, 0.3}
        for i = 1, 3 do box[i] = box[i]-pbox[i+3] end
        for i = 4, 6 do box[i] = box[i]+pbox[i-3] end
        if mobkit.is_pos_in_box(target:get_pos(), self.object:get_pos(), box) then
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

local function slime_logic(self)
    if not mobkit.timer(self, 1) or celestial_spire.vitals(self) then return end
    local priority = mobkit.get_queue_priority(self)
    if priority < 10 then
        local target = mobkit.get_nearby_player(self)
        if target and not target:get_armor_groups().immortal then hq_hunt(self, 10, target) end
    end
    if mobkit.is_queue_empty_high(self) then hq_roam(self, 0) end
end

local function slime_punch(self, source, _, toolcaps, dir)
    if not mobkit.is_alive(self) then return end
    mobkit.hurt(self, toolcaps.damage_groups.fleshy or 1)
    self.object:add_velocity(dir*3)
    if mobkit.is_alive(self) and source and source:is_player() then
        mobkit.clear_queue_high(self)
        hq_hunt(self, 10, source)
    end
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
    logic = slime_logic,
    on_punch = slime_punch,
    attack = {range=2, damage_groups={fleshy=8}},
    armor_groups = {fleshy=100},
    animations = {stand={}, jump={loop=false}, jump_end={loop=false}},
    drop = {"cs_core:heart 3", "cs_core:slime"},
    sounds = {
        impact = "default_ice_dug_bigger",
        hurt = "default_ice_dig"
    }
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

celestial_spire.register_entry({
    title = "Slime",
    area = "Found throughout Cloudlands, especially on blue clouds, and from a monolith in the airjump shrine",
    description = "These huge masses of goop act purely on instinct. They are largely peaceful, but take care not to get too close.",
    count = 20
})

local function activate_mimic(pos, node)
    local object = core.add_entity(pos, node.name.."_active")
    if not object then return end
    core.remove_node(pos)
    object:set_properties({node=node})
end

function celestial_spire.register_mimic(nodename, defs, actual_name)
    local nodedefs = table.copy(core.registered_nodes[nodename])
    local desc = string.split(nodedefs.description, "\n")
    desc[1] = desc[1].." Mimic"
    nodedefs.description = table.concat(desc, "\n")
    nodedefs.tiles = defs.tiles or nodedefs.tiles
    nodedefs.on_punch = activate_mimic
    nodedefs.on_rightclick = activate_mimic
    nodedefs.on_destruct = function () end
    nodename = "cs_mobs:"..string.split(nodename, ":")[2].."_mimic"
    if actual_name then core.register_node(":"..actual_name, nodedefs)
    else actual_name = nodename; core.register_node(actual_name, nodedefs) end
    local colbox = nodedefs.collision_box and nodedefs.collision_box.fixed or {-0.5, -0.5, -0.5, 0.5, 0.5, 0.5}
    core.register_entity(actual_name.."_active", {
        initial_properties = {
            physical = true, --nodedefs.walkable,
            collide_with_objects = false,
            visual = "node",
            node = {name=actual_name},
            use_texture_alpha = nodedefs.use_texture_alpha and nodedefs.use_texture_alpha ~= "opaque",
            collisionbox = colbox,
            selectionbox = colbox
        },
        timeout = 300,
        buoyancy = 0,
        max_hp = 20,
        max_speed = 4,
        jump_height = 2,
        view_range = 32,
        on_activate = mobkit.actfunc,
        on_step = mobkit.stepfunc,
        get_staticdata = mobkit.statfunc,
        logic = slime_logic,
        on_punch = slime_punch,
        on_death = defs.on_death,
        attack = {range=1.5, damage_groups={fleshy=6}},
        armor_groups = {fleshy=100},
        animations = {stand={}, jump={loop=false}, jump_end={loop=false}},
        --drop = {"cs_core:heart 3"},
        pound_immune = true,
        bestiary = "Mimic",
        sounds = {
            impact = "default_wood_footstep",
            hurt = "default_dig_choppy"
        }
    })
    core.register_entity(nodename.."_inactive", {
        on_activate = function (self)
            local pos = self.object:get_pos()
            if core.registered_nodes[core.get_node(pos).name].buildable_to then
                core.set_node(pos, {name=actual_name, param2=(nodedefs.paramtype2 == "leveled" and math.random(1, 32) or 0)})
            end
            self.object:remove()
        end
    })
    if defs.awaken then core.register_abm({
        nodenames = {actual_name},
        interval = 1,
        chance = 100,
        action = function (pos, node)
            for object in core.objects_inside_radius(pos, 64) do
                if object:is_player() then activate_mimic(pos, node); return end
            end
            core.remove_node(pos)
        end
    }) end
end

celestial_spire.register_entry({
    title = "Mimic",
    area = "Found in multiple variants throughout the Spire",
    description = [[Mimics are not creations of the Spireblight; they have existed throughout history. But as the Spire grew, they were drawn to it. No longer are they found elsewhere.

They can be found in various shapes, but fortunately they are stupid. They will often imitate things that were found in their old environments, not in the Spire; and even when they do not, they can usually be distinguished by their colour.]],
    count = 30
})

celestial_spire.register_mimic("cs_core:crate", {
    on_death = function (self)
        celestial_spire.do_crate_drop(self.object:get_pos())
    end,
    awaken = true
})

celestial_spire.register_spawn({
    spawntype = "spire",
    entity = "cs_mobs:crate_mimic_inactive",
    spawn_on = "cs_core:spire_bricks",
    weight = 0.3,
    min_height = 45
})

celestial_spire.register_mimic("cs_core:goldpile", {
    tiles = {"cs_core_goldpile.png^[multiply:#ffe0c0"},
    on_death = function (self)
        celestial_spire.do_crate_drop(self.object:get_pos(), true)
    end,
    awaken = true
})

celestial_spire.register_spawn({
    spawntype = "spire",
    entity = "cs_mobs:goldpile_mimic_inactive",
    spawn_on = "cs_core:spire_bricks",
    weight = 0.5,
    min_height = 45
})

celestial_spire.register_mimic("cs_core:craftinator", {
    tiles = {"cs_core_craftinator_top.png^[multiply:#ffe0c0",
        "cs_core_craftinator_bottom.png^[multiply:#ffe0c0", "cs_core_craftinator.png^[multiply:#ffe0c0"},
    on_death = function (self)
        core.add_item(self.object:get_pos(),
            celestial_spire.registered_craftinates[math.random(#celestial_spire.registered_craftinates)][1])
    end
})

celestial_spire.register_mimic("cs_core:chest", {
    on_death = function (self)
        core.add_item(self.object:get_pos(), "cs_abilities:ambrosia")
    end
})

celestial_spire.register_spawn({
    spawntype = "spire",
    entity = "cs_mobs:chest_mimic_inactive",
    spawn_on = "cs_core:spire_bricks",
    weight = 0.05,
    min_height = 200
})

celestial_spire.register_spire_loot("cs_mobs:craftinator_mimic")
celestial_spire.register_spire_loot("cs_mobs:chest_mimic")

celestial_spire.register_mimic("cs_core:campfire", {})