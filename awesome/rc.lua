-- ============================================================================
-- 1. INITIALIZATION & DEPENDENCIES
-- ============================================================================

-- If LuaRocks is installed, make sure that packages installed through it are found (e.g. lgi)
pcall(require, "luarocks.loader")

-- Standard awesome library
local gears = require("gears")
local awful = require("awful")
require("awful.autofocus")

-- Widget and layout library
local wibox = require("wibox")

-- Theme handling library
local beautiful = require("beautiful")

-- Notification library
local naughty = require("naughty")
local menubar = require("menubar")
local hotkeys_popup = require("awful.hotkeys_popup")
require("awful.hotkeys_popup.keys")

-- misc
local desktop_widgets = require("desktop_widgets")

-- ============================================================================
-- 2. ERROR HANDLING
-- ============================================================================
if awesome.startup_errors then
    naughty.notify({ preset = naughty.config.presets.critical,
                     title = "Oops, there were errors during startup!",
                     text = awesome.startup_errors })
end

do
    local in_error = false
    awesome.connect_signal("debug::error", function (err)
        if in_error then return end
        in_error = true
        naughty.notify({ preset = naughty.config.presets.critical,
                         title = "Oops, an error happened!",
                         text = tostring(err) })
        in_error = false
    end)
end


-- ============================================================================
-- 3. VARIABLE DEFINITIONS & LAYOUTS
-- ============================================================================
beautiful.init(gears.filesystem.get_themes_dir() .. "default/theme.lua")


-- Window roundings via nice library
local nice = require("nice")
nice()

terminal = "st"
editor = os.getenv("EDITOR") or "vim"
editor_cmd = terminal .. " -e " .. editor
modkey = "Mod4"

awful.layout.layouts = {
    awful.layout.suit.floating,
    awful.layout.suit.tile,
    awful.layout.suit.tile.left,
    awful.layout.suit.tile.bottom,
    awful.layout.suit.tile.top,
    awful.layout.suit.fair,
    awful.layout.suit.fair.horizontal,
    awful.layout.suit.spiral,
    awful.layout.suit.spiral.dwindle,
    awful.layout.suit.max,
    awful.layout.suit.max.fullscreen,
    awful.layout.suit.magnifier,
    awful.layout.suit.corner.nw,
}


-- ============================================================================
--[[ 4. MENUBAR & APP LAUNCHERS
-- ============================================================================
myawesomemenu = {
   { "hotkeys", function() hotkeys_popup.show_help(nil, awful.screen.focused()) end },
   { "manual", terminal .. " -e man awesome" },
   { "edit config", editor_cmd .. " " .. awesome.conffile },
   { "restart", awesome.restart },
   { "quit", function() awesome.quit() end },
}

mymainmenu = awful.menu({ items = { { "awesome", myawesomemenu, beautiful.awesome_icon },
                                    { "open terminal", terminal }
                                  }
                        })

mylauncher = awful.widget.launcher({ image = beautiful.awesome_icon,
                                     menu = mymainmenu })

menubar.utils.terminal = terminal
mykeyboardlayout = awful.widget.keyboardlayout()
]]
-- ============================================================================
-- 5. MACOS TOP BAR (WIBAR) MODULE WITH WIFI & BATTERY POPUPS
-- ============================================================================

local mac_font = "SFMono Regular Nerd Font Complete 11"

local mytextclock = wibox.widget.textclock("  %a %b %d  %l:%M %p ")

-- Apple Icon
local apple_icon = wibox.widget {
    text   = " ",
    font   = "SFMono Regular Nerd Font Bold 14",
    widget = wibox.widget.textbox
}

-- Focused Application Title (Tracks focus regardless of fullscreen state)
local focused_app_title = wibox.widget {
    markup = "<b>Finder</b>",
    font   = mac_font,
    widget = wibox.widget.textbox
}

local function update_focused_title(c)
    local target = c or client.focus
    if target and target.class then
        focused_app_title.markup = "<b>" .. target.class .. "</b>"
    else
        focused_app_title.markup = "<b>Finder</b>"
    end
end

client.connect_signal("focus", update_focused_title)
client.connect_signal("unfocus", update_focused_title)
client.connect_signal("property::fullscreen", update_focused_title)
client.connect_signal("property::class", update_focused_title)

-- Helper to create buttons
local function create_mac_button(name, callback)
    local btn_widget = wibox.widget {
        {
            {
                text   = name,
                font   = mac_font,
                widget = wibox.widget.textbox
            },
            left   = 8, right = 8, top = 2, bottom = 2,
            widget = wibox.container.margin
        },
        bg     = "#00000000",
        shape  = function(cr, width, height) gears.shape.rounded_rect(cr, width, height, 4) end,
        widget = wibox.container.background
    }

    btn_widget:connect_signal("mouse::enter", function() btn_widget.bg = "#ffffff22" end)
    btn_widget:connect_signal("mouse::leave", function() btn_widget.bg = "#00000000" end)
    if callback then
        btn_widget:connect_signal("button::press", function(_, _, _, button)
            if button == 1 then callback() end
        end)
    end

    return btn_widget
end

-- Workspace/Tag Indicator Widget (dwm style)
local workspace_indicator = wibox.widget {
    {
        {
            markup = "<b>[1]</b>",
            font   = mac_font,
            widget = wibox.widget.textbox
        },
        left   = 8, right = 8, top = 2, bottom = 2,
        widget = wibox.container.margin
    },
    bg     = "#00000000",
    shape  = function(cr, width, height) gears.shape.rounded_rect(cr, width, height, 4) end,
    widget = wibox.container.background
}

local function update_workspace_indicator()
    local s = mouse.screen
    if s and s.selected_tag then
        workspace_indicator.widget.widget.markup = "<b>[" .. s.selected_tag.name .. "]</b>"
    else
        workspace_indicator.widget.widget.markup = "<b>[1]</b>"
    end
end

tag.connect_signal("property::selected", update_workspace_indicator)
tag.connect_signal("tagged", update_workspace_indicator)
tag.connect_signal("untagged", update_workspace_indicator)
screen.connect_signal("tag::history::update", update_workspace_indicator)

local mac_menus = wibox.widget {
    layout  = wibox.layout.fixed.horizontal,
    spacing = 4,
    create_mac_button("File", function() awful.spawn("st -e vim new.txt") end),
    create_mac_button("Edit", function() naughty.notify({ title = "Edit Menu", text = "Clipboard active." }) end),
    create_mac_button("View", function()
        awful.layout.inc(1)
        local cur = awful.layout.getname(awful.layout.get(mouse.screen))
        naughty.notify({ title = "Layout Changed", text = "Current: " .. cur })
    end),
    create_mac_button("Window", function()
        awful.spawn("st -e htop")
    end),
    create_mac_button("Help", function()
        naughty.notify({ title = "Help", text = "Super + Enter for Terminal" })
    end),
    workspace_indicator,
}

local function set_wallpaper(s)
    awful.spawn.with_shell("feh --bg-scale  ~/Downloads/chrome_waves.png")
end

screen.connect_signal("property::geometry", set_wallpaper)

awful.screen.connect_for_each_screen(function(s)
    set_wallpaper(s)
    awful.tag({ "1", "2", "3", "4", "5", "6", "7", "8", "9" }, s, awful.layout.layouts[1])

    s.mypromptbox = awful.widget.prompt()
    s.mylayoutbox = awful.widget.layoutbox(s)
    s.mylayoutbox:buttons(gears.table.join(
        awful.button({ }, 1, function () awful.layout.inc(1) end),
        awful.button({ }, 3, function () awful.layout.inc(-1) end),
        awful.button({ }, 4, function () awful.layout.inc(1) end),
        awful.button({ }, 5, function () awful.layout.inc(-1) end)
    ))
    -- ========================================================================
    -- ROBUST WI-FI MODULE & CONTROL CENTER POPUP
    -- ========================================================================
    local wifi_list_layout = wibox.layout.fixed.vertical()
    wifi_list_layout.spacing = 4

    local wifi_icon_widget = wibox.widget {
        {
            text   = " 󰤨 ",
            font   = mac_font,
            widget = wibox.widget.textbox
        },
        bg     = "#00000000",
        shape  = function(cr, w, h) gears.shape.rounded_rect(cr, w, h, 4) end,
        widget = wibox.container.background
    }

    local control_center_popup = awful.popup {
        screen = s,
        widget = {
            {
                {
                    { text = "Wi-Fi Networks", font = "SFMono Regular Nerd Font Complete Bold 13", widget = wibox.widget.textbox },
                    wifi_list_layout,
                    spacing = 10,
                    layout = wibox.layout.fixed.vertical
                },
                margins = 16,
                widget = wibox.container.margin
            },
            bg = "#1c1c1ee6",
            shape = function(cr, w, h) gears.shape.rounded_rect(cr, w, h, 14) end,
            border_width = 1,
            border_color = "#ffffff33",
            widget = wibox.container.background
        },
        ontop = true,
        visible = false,
        bg = "#00000000",
        placement = function(d)
            awful.placement.top_right(d, { margins = { top = 34, right = 45 } })
        end
    }

    local function refresh_wifi_networks()
        wifi_list_layout:reset()
        wifi_list_layout:add(wibox.widget {
            { text = "Scanning networks...", font = mac_font, widget = wibox.widget.textbox },
            left = 12, top = 6, bottom = 6, widget = wibox.container.margin
        })

        awful.spawn.easy_async_with_shell("nmcli -t -f IN-USE,SSID,SECURITY device wifi list", function(stdout)
            wifi_list_layout:reset()
            local seen_ssids = {}

            for line in stdout:gmatch("[^\r\n]+") do
                local in_use, ssid, security = line:match("^([^:]*):([^:]*):(.*)$")
                if ssid and ssid ~= "" and not seen_ssids[ssid] then
                    seen_ssids[ssid] = true
                    local prefix = (in_use == "*") and "󰄬 " or "  "
                    local sec_label = (security ~= "" and security ~= "--") and " (Secured)" or " (Open)"

                    local net_widget = wibox.widget {
                        {
                            {
                                text   = prefix .. ssid .. sec_label,
                                font   = mac_font,
                                widget = wibox.widget.textbox
                            },
                            left = 12, right = 12, top = 6, bottom = 6,
                            widget = wibox.container.margin
                        },
                        bg     = "#ffffff11",
                        shape  = function(cr, w, h) gears.shape.rounded_rect(cr, w, h, 6) end,
                        widget = wibox.container.background
                    }

                    net_widget:connect_signal("mouse::enter", function() net_widget.bg = "#ffffff33" end)
                    net_widget:connect_signal("mouse::leave", function() net_widget.bg = "#ffffff11" end)
                    net_widget:connect_signal("button::press", function(_, _, _, btn)
                        if btn == 1 then
                            control_center_popup.visible = false
                            if security ~= "" and security ~= "--" then
                                awful.prompt.run {
                                    prompt        = "Password for " .. ssid .. ": ",
                                    textbox       = s.mypromptbox.widget,
                                    exe_callback = function(input)
                                        if input and input ~= "" then
                                            naughty.notify({ title = "Wi-Fi", text = "Connecting to " .. ssid .. "..." })
                                            awful.spawn.with_shell(string.format("nmcli device wifi connect '%s' password '%s'", ssid, input))
                                        end
                                    end,
                                    completion = function() end,
                                }
                            else
                                naughty.notify({ title = "Wi-Fi", text = "Connecting to open network " .. ssid .. "..." })
                                awful.spawn.with_shell(string.format("nmcli device wifi connect '%s'", ssid))
                            end
                        end
                    end)

                    wifi_list_layout:add(net_widget)
                end
            end

            if next(seen_ssids) == nil then
                wifi_list_layout:add(wibox.widget {
                    { text = "No networks found.", font = mac_font, widget = wibox.widget.textbox },
                    left = 12, top = 6, bottom = 6, widget = wibox.container.margin
                })
            end
        end)
    end

    wifi_icon_widget:connect_signal("mouse::enter", function() wifi_icon_widget.bg = "#ffffff22" end)
    wifi_icon_widget:connect_signal("mouse::leave", function() wifi_icon_widget.bg = "#00000000" end)
    wifi_icon_widget:connect_signal("button::press", function(_, _, _, button)
        if button == 1 then
            control_center_popup.visible = not control_center_popup.visible
            if control_center_popup.visible then refresh_wifi_networks() end
        end
    end)

    -- ========================================================================
    -- BATTERY MODULE & POPUP (SYSFS BACKEND)
    -- ========================================================================
    local battery_status_text = wibox.widget.textbox("Fetching battery status...")
    battery_status_text.font = mac_font

    local battery_popup = awful.popup {
        screen = s,
        widget = {
            {
                {
                    { text = "Battery Details", font = "SFMono Regular Nerd Font Complete 13", widget = wibox.widget.textbox },
                    battery_status_text,
                    spacing = 10,
                    layout = wibox.layout.fixed.vertical
                },
                margins = 16,
                widget = wibox.container.margin
            },
            bg = "#1c1c1ee6",
            shape = function(cr, w, h) gears.shape.rounded_rect(cr, w, h, 14) end,
            border_width = 1,
            border_color = "#ffffff33",
            widget = wibox.container.background
        },
        ontop = true,
        visible = false,
        bg = "#00000000",
        placement = function(d)
            awful.placement.top_right(d, { margins = { top = 34, right = 15 } })
        end
    }

    local battery_icon_widget = wibox.widget {
        {
            text   = " 󰁹 ",
            font   = mac_font,
            widget = wibox.widget.textbox
        },
        bg     = "#00000000",
        shape  = function(cr, w, h) gears.shape.rounded_rect(cr, w, h, 4) end,
        widget = wibox.container.background
    }

    local function refresh_battery_info()
        awful.spawn.easy_async_with_shell(
            "cat /sys/class/power_supply/BAT0/status /sys/class/power_supply/BAT0/capacity 2>/dev/null",
            function(stdout)
                local lines = {}
                for line in stdout:gmatch("[^\r\n]+") do
                    table.insert(lines, line)
                end

                local state = lines[1] or "Unknown"
                local capacity = lines[2] or "?"

                local text = string.format("<b>State:</b> %s\n<b>Level:</b> %s%%", state, capacity)
                battery_status_text.markup = text
            end
        )
    end

    battery_icon_widget:connect_signal("mouse::enter", function() battery_icon_widget.bg = "#ffffff22" end)
    battery_icon_widget:connect_signal("mouse::leave", function() battery_icon_widget.bg = "#00000000" end)
    battery_icon_widget:connect_signal("button::press", function(_, _, _, button)
        if button == 1 then
            battery_popup.visible = not battery_popup.visible
            if battery_popup.visible then refresh_battery_info() end
        end
    end)
    -- ========================================================================
    -- WIBAR SETUP
    -- ========================================================================
    s.mywibox = awful.wibar({
        position = "top",
        screen = s,
        height = 28,
        bg = "#16161677",
        fg = "#f0f0f0"
    })

    s.mywibox:setup {
        layout = wibox.layout.align.horizontal,
        { -- Left side
            layout = wibox.layout.fixed.horizontal,
            {
                { apple_icon, widget = wibox.container.background },
                bg = "#00000000", left = 10, right = 4,
                widget = wibox.container.margin,
                buttons = gears.table.join(awful.button({ }, 1, function () end))
            },
            {
                { focused_app_title, widget = wibox.container.background },
                left = 6, right = 6,
                widget = wibox.container.margin
            },
            mac_menus,
            s.mypromptbox,
        },
        { -- Middle
            layout = wibox.layout.fixed.horizontal,
        },
        { -- Right side
            layout = wibox.layout.fixed.horizontal,
            mykeyboardlayout,
            {
                wibox.widget.systray(),
                top = 4, bottom = 4, left = 6, right = 6,
                widget = wibox.container.margin
            },
            mytextclock,
            {
                { s.mylayoutbox, widget = wibox.container.margin },
                top = 6, bottom = 6, left = 2, right = 4,
                widget = wibox.container.margin
            },
            {
                { wifi_icon_widget, widget = wibox.container.margin },
                top = 4, bottom = 4, left = 2, right = 2,
                widget = wibox.container.margin
            },
            {
                { battery_icon_widget, widget = wibox.container.margin },
                top = 4, bottom = 4, left = 2, right = 8,
                widget = wibox.container.margin
            }
        }
    }
end)
--============================================================================
-- 6. MOUSE & KEY BINDINGS
-- ============================================================================
root.buttons(gears.table.join(
    awful.button({ }, 3, function () end),
    awful.button({ }, 4, awful.tag.viewnext),
    awful.button({ }, 5, awful.tag.viewprev)
))

globalkeys = gears.table.join(
    awful.key({ modkey,            }, "s",      hotkeys_popup.show_help,
              {description="show help", group="awesome"}),
    awful.key({ modkey,            }, "Left",   awful.tag.viewprev,
              {description = "view previous", group = "tag"}),
    awful.key({ modkey,            }, "Right",  awful.tag.viewnext,
              {description = "view next", group = "tag"}),
    awful.key({ modkey,            }, "Escape", awful.tag.history.restore,
              {description = "go back", group = "tag"}),

    awful.key({ modkey,            }, "j", function () awful.client.focus.byidx( 1) end,
              {description = "focus next by index", group = "client"}),
    awful.key({ modkey,            }, "k", function () awful.client.focus.byidx(-1) end,
              {description = "focus previous by index", group = "client"}),
    awful.key({ modkey,            }, "w", function () mymainmenu:show() end,
              {description = "show main menu", group = "awesome"}),

    -- Layout manipulation
    awful.key({ modkey, "Shift"   }, "j", function () awful.client.swap.byidx(  1)    end,
              {description = "swap with next client by index", group = "client"}),
    awful.key({ modkey, "Shift"   }, "k", function () awful.client.swap.byidx( -1)    end,
              {description = "swap with previous client by index", group = "client"}),
    awful.key({ modkey, "Control" }, "j", function () awful.screen.focus_relative( 1) end,
              {description = "focus the next screen", group = "screen"}),
    awful.key({ modkey, "Control" }, "k", function () awful.screen.focus_relative(-1) end,
              {description = "focus the previous screen", group = "screen"}),
    awful.key({ modkey,            }, "u", awful.client.urgent.jumpto,
              {description = "jump to urgent client", group = "client"}),
    awful.key({ modkey,            }, "Tab",
        function ()
            awful.client.focus.history.previous()
            if client.focus then client.focus:raise() end
        end,
        {description = "go back", group = "client"}),

    -- Standard programs & control
    awful.key({ modkey,            }, "Return", function () awful.spawn(terminal) end,
              {description = "open a terminal", group = "launcher"}),
    awful.key({ modkey, "Control" }, "r", awesome.restart,
              {description = "reload awesome", group = "awesome"}),
    awful.key({ modkey, "Shift"   }, "q", awesome.quit,
              {description = "quit awesome", group = "awesome"}),

    awful.key({ modkey,            }, "l",     function () awful.tag.incmwfact( 0.05)          end,
              {description = "increase master width factor", group = "layout"}),
    awful.key({ modkey,            }, "h",     function () awful.tag.incmwfact(-0.05)          end,
              {description = "decrease master width factor", group = "layout"}),
    awful.key({ modkey, "Shift"   }, "h",     function () awful.tag.incnmaster( 1, nil, true) end,
              {description = "increase the number of master clients", group = "layout"}),
    awful.key({ modkey, "Shift"   }, "l",     function () awful.tag.incnmaster(-1, nil, true) end,
              {description = "decrease the number of master clients", group = "layout"}),
    awful.key({ modkey, "Control" }, "h",     function () awful.tag.incncol( 1, nil, true)    end,
              {description = "increase the number of columns", group = "layout"}),
    awful.key({ modkey, "Control" }, "l",     function () awful.tag.incncol(-1, nil, true)    end,
              {description = "decrease the number of columns", group = "layout"}),
    awful.key({ modkey,            }, "space", function () awful.layout.inc( 1)                end,
              {description = "select next", group = "layout"}),
    awful.key({ modkey, "Shift"   }, "space", function () awful.layout.inc(-1)                end,
              {description = "select previous", group = "layout"}),

    -- Prompts
    awful.key({ modkey },            "r",     function () awful.screen.focused().mypromptbox:run() end,
              {description = "run prompt", group = "launcher"}),
    awful.key({ modkey }, "x",
              function ()
                  awful.prompt.run {
                    prompt       = "Run Lua code: ",
                    textbox      = awful.screen.focused().mypromptbox.widget,
                    exe_callback = awful.util.eval,
                    history_path = awful.util.get_cache_dir() .. "/history_eval"
                  }
              end,
              {description = "lua execute prompt", group = "awesome"}),
    awful.key({ modkey }, "p", function() menubar.show() end,
              {description = "show the menubar", group = "launcher"})
)

clientkeys = gears.table.join(
    awful.key({ modkey,            }, "f",
        function (c)
            c.fullscreen = not c.fullscreen
            c:raise()
        end,
        {description = "toggle fullscreen", group = "client"}),
    awful.key({ modkey, "Shift"   }, "c",      function (c) c:kill() end,
              {description = "close", group = "client"}),
    awful.key({ modkey, "Control" }, "space",  awful.client.floating.toggle,
              {description = "toggle floating", group = "client"}),
    awful.key({ modkey, "Control" }, "Return", function (c) c:swap(awful.client.getmaster()) end,
              {description = "move to master", group = "client"}),
    awful.key({ modkey,            }, "o",      function (c) c:move_to_screen() end,
              {description = "move to screen", group = "client"}),
    awful.key({ modkey,            }, "t",      function (c) c.ontop = not c.ontop end,
              {description = "toggle keep on top", group = "client"}),
    awful.key({ modkey,            }, "n",      function (c) c.minimized = true end,
              {description = "minimize", group = "client"}),
    awful.key({ modkey,            }, "m",
        function (c)
            c.maximized = not c.maximized
            c:raise()
        end,
        {description = "(un)maximize", group = "client"})
)

for i = 1, 9 do
    globalkeys = gears.table.join(globalkeys,
        awful.key({ modkey }, "#" .. i + 9,
                  function ()
                        local screen = awful.screen.focused()
                        local tag = screen.tags[i]
                        if tag then tag:view_only() end
                  end,
                  {description = "view tag #"..i, group = "tag"}),
        awful.key({ modkey, "Shift" }, "#" .. i + 9,
                  function ()
                      if client.focus then
                          local tag = client.focus.screen.tags[i]
                          if tag then client.focus:move_to_tag(tag) end
                      end
                  end,
                  {description = "move focused client to tag #"..i, group = "tag"})
    )
end

clientbuttons = gears.table.join(
    awful.button({ }, 1, function (c)
        c:emit_signal("request::activate", "mouse_click", {raise = true})
    end),
    awful.button({ modkey }, 1, function (c)
        c:emit_signal("request::activate", "mouse_click", {raise = true})
        awful.mouse.client.move(c)
    end),
    awful.button({ modkey }, 3, function (c)
        c:emit_signal("request::activate", "mouse_click", {raise = true})
        awful.mouse.client.resize(c)
    end)
)

root.keys(globalkeys)


-- ============================================================================
-- 7. RULES & SIGNALS
-- ============================================================================
awful.rules.rules = {
    { rule = { },
      properties = { border_width = beautiful.border_width,
                     border_color = beautiful.border_normal,
                     focus = awful.client.focus.filter,
                     raise = true,
                     keys = clientkeys,
                     buttons = clientbuttons,
                     screen = awful.screen.preferred,
                     placement = awful.placement.no_overlap+awful.placement.no_offscreen
      }
    },
    { rule_any = { type = { "normal", "dialog" } }, properties = { titlebars_enabled = true } },
    { rule = { class = "sxiv" },
      properties = {
          focusable = false,
          floating = true,
          sticky = true,
          skip_taskbar = true,
          below = true,
          border_width = 0,
          ontop = false,
      }
    },
}

client.connect_signal("manage", function (c)
    if c.class == "sxiv" then
        c.below = true
        c.focusable = false
    end
    if awesome.startup and not c.size_hints.user_position and not c.size_hints.program_position then
        awful.placement.no_offscreen(c)
    end
end)
-- ============================================================================
-- 8. MACOS FLOATING DOCK MODULE WITH WORKING TASKLIST
-- ============================================================================
local menubar_utils = require("menubar.utils")
beautiful.icon_theme = "MacTahoe"

local PINNED_APPS = {
    { command = "st",       icon = "xfce4-terminal" },
    { command = "chromium", icon = "chromium" },
    { command = "thunar",     icon = "thunar" },
    { command = "anki",     icon = "anki" },
}

local DOCK_HEIGHT = 5
local DOCK_BOTTOM_MARGIN = 10

awful.screen.connect_for_each_screen(function(s)

    local function get_icon_path(icon_name)
        if not icon_name or icon_name == "" then return "" end
        if icon_name:match("^/") then return icon_name end
        local icon_path = menubar_utils.lookup_icon(icon_name)
        if icon_path then return icon_path end
        
        local status, icon_theme_mod = pcall(require, "menubar.icon_theme")
        if status then
            local theme = icon_theme_mod()
            if theme and theme.find_icon_path then
                local path = theme:find_icon_path(icon_name)
                if path then return path end
            end
        end
        return ""
    end

    local dock_buttons = gears.table.join(
        awful.button({ }, 1, function (c)
            if c == client.focus then
                c.minimized = true
            else
                c:emit_signal("request::activate", "tasklist", {raise = true})
            end
        end),
        awful.button({ }, 3, function (c) c:kill() end)
    )

    s.dock_tasklist = awful.widget.tasklist {
        screen   = s,
        filter   = awful.widget.tasklist.filter.currenttags,
        buttons  = dock_buttons,
        layout   = { spacing = 10, layout = wibox.layout.fixed.horizontal },
        widget_template = {
            {
                {
                    {
                        {
                            id     = 'app_icon',
                            widget = wibox.widget.imagebox,
                            forced_height = 60,
                            forced_width  = 60,
                            resize        = true,
                        },
                        top = 5, bottom = 5, left = 5, right = 5,
                        widget = wibox.container.margin,
                    },
                    {
                        {
                            id            = 'indicator_dot',
                            forced_height = 4,
                            forced_width  = 4,
                            shape         = gears.shape.circle,
                            widget        = wibox.container.background
                        },
                        halign = "center",
                        valign = "bottom",
                        widget = wibox.container.place
                    },
                    layout = wibox.layout.stack
                },
                id     = 'bg_container',
                shape  = function(cr, width, height) gears.shape.rounded_rect(cr, width, height, 14) end,
                widget = wibox.container.background,
            },
            widget = wibox.container.background,
            bg     = "#00000000",
            
            create_callback = function(self, c, index, objects)
                local icon_box = self:get_children_by_id('app_icon')[1]
                
                -- Fallback lookup using window class if c.icon is missing
                if c.icon then
                    icon_box.image = c.icon
                else
                    local class_icon = c.class and get_icon_path(c.class:lower()) or ""
                    if class_icon ~= "" then
                        icon_box.image = class_icon
                    else
                        icon_box.image = get_icon_path("application-x-executable")
                    end
                end

                local dot = self:get_children_by_id('indicator_dot')[1]
                dot.bg = (client.focus == c) and "#ffffff" or "#ffffff66"

                local container = self:get_children_by_id('bg_container')[1]
                container.bg = "#00000000"

                container:connect_signal("mouse::enter", function() container.bg = "#ffffff26" end)
                container:connect_signal("mouse::leave", function() container.bg = "#00000000" end)
            end,

            update_callback = function(self, c, index, objects)
                local icon_box = self:get_children_by_id('app_icon')[1]
                if c.icon then
                    icon_box.image = c.icon
                end
                local dot = self:get_children_by_id('indicator_dot')[1]
                dot.bg = (client.focus == c) and "#ffffff" or "#ffffff66"
            end,
        }
    }

    s.pinned_layout = wibox.layout.fixed.horizontal()
    s.pinned_layout.spacing = 10

    for _, app in ipairs(PINNED_APPS) do
        local resolved_icon = get_icon_path(app.icon)
        
        local pinned_icon = wibox.widget {
            {
                {
                    image         = resolved_icon ~= "" and resolved_icon or nil,
                    forced_height = 60,
                    forced_width  = 60,
                    resize        = true,
                    widget        = wibox.widget.imagebox
                },
                top = 5, bottom = 9, left = 5, right = 5,
                widget = wibox.container.margin,
            },
            id     = 'bg_container',
            shape  = function(cr, width, height) gears.shape.rounded_rect(cr, width, height, 14) end,
            widget = wibox.container.background,
        }

        pinned_icon:connect_signal("mouse::enter", function() pinned_icon.bg = "#ffffff26" end)
        pinned_icon:connect_signal("mouse::leave", function() pinned_icon.bg = "#00000000" end)
        pinned_icon:connect_signal("button::press", function(_, _, _, button)
            if button == 1 then awful.spawn(app.command) end
        end)

        s.pinned_layout:add(pinned_icon)
    end

    local dock_separator = wibox.widget {
        {
            bg           = "#ffffff33",
            forced_width = 1,
            widget       = wibox.container.background
        },
        top = 10, bottom = 12, left = 6, right = 6,
        widget = wibox.container.margin
    }

    s.dock_master_layout = wibox.layout.fixed.horizontal()
    s.dock_master_layout:add(s.pinned_layout)
    s.dock_master_layout:add(dock_separator)
    s.dock_master_layout:add(s.dock_tasklist)

    s.macos_dock = awful.popup {
        screen        = s,
        bg            = "#00000000",
        ontop         = true,
        visible       = true,
        shape         = function(cr, width, height) gears.shape.rounded_rect(cr, width, height, 20) end,
        placement     = function(d) awful.placement.bottom(d, { margins = { bottom = DOCK_BOTTOM_MARGIN } }) end,
        widget        = {
            {
                {
                    s.dock_master_layout,
                    left = 14, right = 14, top = 6, bottom = 6,
                    widget = wibox.container.margin,
                },
                shape        = function(cr, width, height) gears.shape.rounded_rect(cr, width, height, 20) end,
                border_width = 1,
                border_color = "#ffffff26", 
                widget       = wibox.container.background,
            },
            bg     = "#16161640", 
            widget = wibox.container.background,
        }
    }

    s.dock_trigger_zone = awful.wibar {
        position = "bottom",
        screen   = s,
        height   = 4,
        opacity  = 0,
        visible  = true,
        ontop    = true,
        bg       = "#00000000"
    }

    s.dock_trigger_zone:connect_signal("mouse::enter", function()
        s.macos_dock.visible = true
    end)
    
    s.macos_dock:connect_signal("mouse::leave", function()
        s.macos_dock:emit_signal("intellihide::check")
    end)

    s.macos_dock:connect_signal("intellihide::check", function()
        local screen_geo = s.geometry
        local threshold_y = screen_geo.y + screen_geo.height - (DOCK_HEIGHT + DOCK_BOTTOM_MARGIN + 30)
        
        local should_hide = false
        for _, c in ipairs(s.clients) do
            if c.valid and not c.minimized and c:isvisible() then
                local c_geo = c:geometry()
                if (c_geo.y + c_geo.height) >= threshold_y then
                    should_hide = true
                    break
                end
            end
        end
        s.macos_dock.visible = not should_hide
    end)

end)
-----------------------------
----------------------------
-- Desktop Widgets --------
--------------------------
-- Replace "/path/to/your/image.png" with the actual path to your photo
desktop_widgets.add_photo("~/Downloads/cd.jpg", { x = 40, y = 80, width = 200, height = 200 })

desktop_widgets.add_photo("~/Downloads/swag.jpg", { x = 40, y = 300, width = 200, height = 200 })

desktop_widgets.add_photo("~/Downloads/eye_widget.jpg", { x = 1200, y = 300, width = 200, height = 200 })

desktop_widgets.add_photo("~/Downloads/white_flowers.jpg", { x = 1140, y = 80, width = 200, height = 200 })


