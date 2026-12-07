local generated = require("nixconf.generated")

local systemd_env = table.concat({
	"dbus-update-activation-environment --systemd",
	"DISPLAY",
	"HYPRLAND_INSTANCE_SIGNATURE",
	"WAYLAND_DISPLAY",
	"XDG_CURRENT_DESKTOP",
	"XDG_SESSION_TYPE",
}, " ")

local startup_commands = {
	generated.commands.kwalletInit,
	-- The journal keeps the shell's log, which otherwise dies with the session.
	"systemd-cat --identifier=quickshell qs -c bar --no-color",
	"wl-paste --type text --watch cliphist store",
	"wl-paste --type image --watch cliphist store",
	"udiskie",
	"1password --silent",
	"pcloud",
	systemd_env
		.. " && systemctl --user stop hyprland-session.target && systemctl --user start hyprland-session.target",
}

-- Steam starts here and nowhere else.
-- Its own "run at startup" setting writes an XDG autostart entry,
-- which Hyprland never runs.
if generated.steamAutostart then
	table.insert(startup_commands, "steam -silent")
end

hl.on("hyprland.start", function()
	for _, command in ipairs(startup_commands) do
		hl.exec_cmd(command)
	end
end)
