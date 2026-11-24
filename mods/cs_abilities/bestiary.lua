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
    local meta = player:get_meta()
    local count = meta:get_int("bestiary_count_"..title)+n
    meta:set_int("bestiary_count_"..title, count)
    core.chat_send_all(title.." "..count)
end