---@alias TempConstraint { temp: number } | { min: number } | { max: number }

---@class ConstraintString: string

---@class (exact) FluidTempConstraint
---@field name FluidID
---@field constraint TempConstraint

local ICON_SIZE = 32
local NUM_SIZE = 9
local NUM_X_OFSET = 6
local SHIFT = (ICON_SIZE / 2) - (NUM_SIZE / 2)
local SUBGROUP_NAME = "fluid-temps"

---@param c FluidTempConstraint
---@return ConstraintString
local function makeFluidConstraintString(c)
    local temp = c.constraint.temp and ("temp" .. c.constraint.temp) or ""
    local min = c.constraint.min and ("min" .. c.constraint.min) or ""
    local max = c.constraint.max and ("max" .. c.constraint.max) or ""
    return c.name..temp..min..max
end

---@param icons data.IconData
---@param str string
---@param top boolean
local function addTextToIcon(icons, str, top)
    local shift_y = top and -SHIFT or SHIFT
    for i = 1, #str do
        local char = string.sub(str, i, i)
        ---@type data.IconData
        local layer = {
            icon = "__fluid-temp-signals__/graphics/" .. char .. ".png",
            icon_size = NUM_SIZE,
            scale = 1,
            floating = true,
            shift = { y = -shift_y, x = (((i - 1) * NUM_X_OFSET) - SHIFT) }
        }
        table.insert(icons, layer)
    end
end

-- this is a """set"""
---@type table<ConstraintString, FluidTempConstraint>
local found_constraints = {}

for name, recipes in pairs(data.raw["recipe"]) do
    for _, ingredient in ipairs(recipes.ingredients or {}) do
        if ingredient.type == "fluid"
            and (ingredient.temperature or ingredient.minimum_temperature or ingredient.maximum_temperature) then
            ---@type TempConstraint
            local tc = {
                temp = ingredient.temperature,
                min = ingredient.minimum_temperature,
                max = (ingredient.maximum_temperature 
                        and math.ceil(ingredient.maximum_temperature) or nil) --[[@as number]]
            }
            ---@type FluidTempConstraint
            local fc = {
                name = ingredient.name,
                constraint = tc
            }
            found_constraints[makeFluidConstraintString(fc)] = fc
        end
    end
end

-- found_constraints converted to prototypes
---@type data.VirtualSignalPrototype[]
local prototypes = {}
for name, fc in pairs(found_constraints) do
    local fluid = data.raw["fluid"][fc.name];
    ---@type data.VirtualSignalPrototype
    local vs = {
        type = "virtual-signal",
        name = name,
        subgroup = SUBGROUP_NAME
    }

    if fluid.icons then
        vs.icons = table.deepcopy(fluid.icons)
    elseif fluid.icon then
        vs.icons = {{
            icon = fluid.icon,
            icon_size = fluid.icon_size
        }}
    else
        vs.icons = {}
    end

    log("handling " ..  tostring(fc.constraint.temp) .. " " .. tostring(fc.constraint.min) .. " " .. tostring(fc.constraint.max))

    if fc.constraint.min then
        if fc.constraint.max then
            local min = tostring(fc.constraint.min)
            local max = tostring(fc.constraint.max)
            vs.localised_name = {
                "virtual-signal-name.dynamic-fluid-temp-over-under",
                { ("fluid-name." .. fluid.name) },
                min,
                max
            }
            vs.order = fluid.name .. "d" .. min
            addTextToIcon(vs.icons, "o" .. min, true)
            addTextToIcon(vs.icons, "u" .. max, false)
        else
            local min = tostring(fc.constraint.min)
            vs.localised_name = {
                "virtual-signal-name.dynamic-fluid-temp-over",
                { ("fluid-name." .. fluid.name) },
                min
            }
            vs.order = fluid.name .. "b" .. min
            addTextToIcon(vs.icons, "o" .. min, true)
        end
    else
        if fc.constraint.max then
            local max = tostring(fc.constraint.max)
            vs.localised_name = {
                "virtual-signal-name.dynamic-fluid-temp-under",
                { ("fluid-name." .. fluid.name) },
                max
            }
            vs.order = fluid.name .. "c" .. max
            addTextToIcon(vs.icons, "u" .. max, false)
        else
            local temp = tostring(fc.constraint.temp)
            vs.localised_name = {
                "virtual-signal-name.dynamic-fluid-temp-at",
                { ("fluid-name." .. fluid.name) },
                temp
            }
            vs.order = fluid.name .. "a" .. temp
            addTextToIcon(vs.icons, temp, true)
        end
    end

    table.insert(prototypes, vs)
end

if #prototypes > 0 then
    data:extend({{
        type = "item-subgroup",
        name = SUBGROUP_NAME,
        group = "signals",
        order = "f"
    }})
    data:extend(prototypes)
end
