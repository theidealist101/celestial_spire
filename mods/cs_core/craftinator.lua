celestial_spire.registered_craftinates = {}

local craftable_suffix = core.colorize("#cccccc", "\nCan be crafted with certain items")

function celestial_spire.register_craftinate(output, input1, input2)
    table.insert(celestial_spire.registered_craftinates, {output, input1, input2})
end

core.register_on_mods_loaded(function()
    for _, craft in ipairs(celestial_spire.registered_craftinates) do
        for _, itemname in ipairs({craft[2], craft[3]}) do
            local description = core.registered_items[itemname].description
            if description and string.sub(description, #description-#craftable_suffix+1) ~= craftable_suffix then
                core.override_item(itemname, {description=description..craftable_suffix})
            end
        end
    end
end)

local function get_craftinate(input1, input2)
    if type(input1) == "string" then input1 = ItemStack(input1) end
    input1 = input1:get_name()
    if type(input2) == "string" then input2 = ItemStack(input2) end
    input2 = input2:get_name()
    for _, recipe in ipairs(celestial_spire.registered_craftinates) do
        if recipe[2] == input1 and recipe[3] == input2 or recipe[2] == input2 and recipe[3] == input1 then
            return recipe[1]
        end
    end
end

local up = vector.new(0, 1, 0)

core.register_node("cs_core:craftinator", {
    description = "Craftinator",
    tiles = {"cs_core_craftinator_top.png", "cs_core_craftinator_bottom.png", "cs_core_craftinator.png"},
    sounds = sounds.node_sound_wood_defaults(),
    groups = {choppy=1},
    infotext = "Craftinator empty\nInsert items to craft",
    on_rightclick = function (pos, _, _, itemstack)
        local meta = core.get_meta(pos)
        local held_item = meta:get("item")
        if not itemstack or itemstack:is_empty() then --retrieving stored item
            core.add_item(pos+up, held_item)
            held_item = ItemStack("")
        else
            local new_item = itemstack:take_item()
            if held_item and held_item ~= "" then
                held_item = ItemStack(held_item)
                if held_item:get_name() == new_item:get_name() then --adding more to the stored item
                    held_item:add_item(new_item)
                else
                    local output = get_craftinate(held_item, new_item)
                    if output and core.add_item(pos+up, output) then --crafting an item
                        held_item:take_item()
                    else --no valid craft, so do nothing
                        itemstack:add_item(new_item)
                    end
                end
            else --no stored item, just store the new one
                held_item = new_item
            end
        end
        meta:set_string("item", held_item:to_string())
        local infotext = "Craftinator empty"
        if held_item and not held_item:is_empty() then
            infotext = "Craftinator contains "..string.split(held_item:get_description(), "\n")[1]
            local count = held_item:get_count()
            if count > 1 then infotext = infotext.." x"..count end
        end
        meta:set_string("infotext", infotext.."\nInsert items to craft")
        return itemstack
    end
})

core.register_craftitem("cs_core:tidepod", {
    description = "Tidepod\n"..core.colorize("#cccccc", "Eating not recommended"),
    inventory_image = "tidepod_zero_tidepod.png",
    stack_max = 9999,
    on_use = core.item_eat(-100000)
})

celestial_spire.register_crate_drop("cs_core:tidepod", 0.5, true)

core.register_craftitem("cs_core:apple_real", {
    description = "Fresh Apple\n"..core.colorize("#cccccc", "Heals 16 HP"),
    inventory_image = "cs_core_apple_real.png",
    stack_max = 9999,
    on_use = core.item_eat(16)
})

celestial_spire.register_craftinate("cs_core:apple_real", "cs_core:apple", "cs_core:tidepod")

core.register_craftitem("cs_core:anythingburger", {
    description = "Anything Burger\n"..core.colorize("#cccccc", "Why?"),
    inventory_image = "cs_core_anythingburger.png",
    stack_max = 9999,
    on_use = core.item_eat(-100000)
})

celestial_spire.register_craftinate("cs_core:anythingburger", "cs_core:tidepod", "cs_core:nothingburger")