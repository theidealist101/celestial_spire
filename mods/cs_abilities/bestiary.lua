celestial_spire.registered_entries = {}

function celestial_spire.register_entry(defs)
    defs.title = defs.title or "No title"
    defs.description = defs.description or "No description"
    defs.area = defs.area or "No area"
    defs.count = defs.count or 1
    table.insert(celestial_spire.registered_entries, defs)
end

function celestial_spire.record_entry(player, title, n)
    n = n or 1
    if not player:is_player() then
        player = player:get_luaentity()
        if player.name == "cs_mobs:dagger_thrown" or player.name == "cs_mobs:revenant_bomb" then player = player.source
        elseif player.name == "cs_mobs:gunspear" then player = player.conveyor:get_children()[1] end
        if player.name or not player:is_player() then return end
    end
    local meta = player:get_meta()
    local count = meta:get_int("bestiary_count_"..title)+n
    meta:set_int("bestiary_count_"..title, count)
end