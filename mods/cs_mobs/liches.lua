core.register_entity("cs_mobs:revenant_bomb", {
    initial_properties = {
        physical = true,
        collide_with_objects = true,
        visual = "mesh",
        visual_size = {x=20, y=20, z=20},
        mesh = "spirit_bomb.obj",
        textures = {"spirit_bomb.png^[opacity:200"},
        use_texture_alpha = true,
        glow = 14,
        collisionbox = {-0.375, -0.375, -0.375, 0.375, 0.375, 0.375},
        selectionbox = {-0.375, -0.375, -0.375, 0.375, 0.375, 0.375}
    },
    gravity = vector.new(0, mobkit.gravity, 0),
    radius = 4,
    on_step = function (self, delta, moveresult)
        self.object:set_velocity(self.object:get_velocity()+self.gravity*delta)
        if not moveresult.collisions or #moveresult.collisions <= 0 then return end
        local pos = self.object:get_pos()
        local damage = math.ceil(self.radius*self.radius*0.3)*2
        for object in core.objects_inside_radius(pos, self.radius) do
            local entity = object:get_luaentity()
            if object ~= self.object and object ~= self.source and (not entity
            or entity.name ~= "__builtin:item" and entity.name ~= "cs_abilities:aerwings") then
                object:punch(self.object, nil, {damage_groups={fleshy=damage}}, vector.direction(pos, object:get_pos()))
            end
        end
        core.add_particlespawner({
            pos = pos,
            radius = {min=vector.zero(), max=vector.new(1, 0, 1)*self.radius},
            vel = {min=vector.new(0, -1, 0), max=vector.new(0, 1, 0)},
            acc = {min=vector.new(0, 8, 0), max=vector.new(0, 12, 0)},
            exptime = {min=0.5, max=1},
            amount = 10*damage,
            time = 0.01,
            texture = "cs_mobs_bomb_particle.png",
            glow = 14,
            size = 2,
            collisiondetection = true,
            collision_removal = true
        })
        core.add_particlespawner({
            pos = {min=pos+vector.new(0, 2-self.radius, 0), max=pos+vector.new(0, self.radius-2, 0)},
            vel = {min=vector.new(-1, -1, -1), max=vector.new(1, 1, 1)},
            acc = {min=vector.new(0, 8, 0), max=vector.new(0, 12, 0)},
            exptime = {min=0.5, max=1},
            amount = 10*damage,
            time = 0.01,
            texture = "cs_mobs_bomb_particle.png",
            glow = 14,
            size = 2,
            collisiondetection = true,
            collision_removal = true
        })
        self.object:remove()
    end
})