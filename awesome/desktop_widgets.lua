local awful = require("awful")
local wibox = require("wibox")
local gears = require("gears")

local desktop_widgets = {}

function desktop_widgets.add_photo(file_path, geometry)
    geometry = geometry or { x = 100, y = 100, width = 300, height = 300 }
    local path = file_path:gsub("^~", os.getenv("HOME") or "")

    awful.screen.connect_for_each_screen(function(s)
        local widget_box = wibox({
            screen = s,
            x = geometry.x,
            y = geometry.y,
            width = geometry.width,
            height = geometry.height,
            visible = true,
            ontop = false,
            type = "utility", -- Allows compositors like Picom to attach soft drop-shadows
            bg = "#00000000"
        })

        widget_box:setup {
            {
                {
                    image = path,
                    resize = true,
                    clip_shape = function(cr, width, height)
                        gears.shape.squircle(cr, width, height, 10)
                    end,
                    widget = wibox.widget.imagebox
                },
                -- Apply shape, border, and background directly to the tight image container
                shape = function(cr, width, height)
                    gears.shape.squircle(cr, width, height, 10)
                end,
                border_width = 1,
                border_color = "#ffffff33", -- Subtle translucent white border matching the image outline
                bg = "#00000022",         -- Subtle dark background fill behind the photo
                widget = wibox.container.background
            },
            -- Center and fit the image container tightly inside the wibox geometry
            halign = "center",
            valign = "center",
            widget = wibox.container.place
        }

        if widget_box.window then
            awful.placement.no_offscreen(widget_box)
        end
    end)
end

function desktop_widgets.apply_rules(rules_list)
end

return desktop_widgets