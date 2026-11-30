-- Obsidian Patches: small fixes for the game, each one an option in Obsidian. The four that change how
-- the game plays are also on the pause menu's Mods page (Obsidian API 1.16 and newer), bound to the same
-- options: a change there applies at once and reaches Obsidian's mod details. The other nine, fixes
-- for the game's own faults and screens to skip, are read at launch. Every
-- hook is always installed and checks its option each time, so a change from the page needs no restart.
local has_api, api = pcall(function() return obsidian.import("obsidian.api") end)
if not has_api then api = nil end

local on = {
	skip_intro = false, skip_login = false, skip_war_briefs = false, skip_planet_scanning = false,
	expedite_mission_end = "off", solo_pause = true, aim_cursor = false, toggle_map = false, widescreen = true,
	recoil_fix = true, dive_sprint_fix = true, rumbler_echo_fix = true, borderless_fix = true,
}
for id in pairs(on) do
	local ok, v = pcall(obsidian.settings.get, id)
	if ok and v ~= nil then on[id] = v end
end
local changed = {}

-- The pause menu rows, by language, as the options read in obsidian.json.
local PAGE = {
	{ id = "expedite_mission_end",
		label = { en = "Expedite mission end", fr = "Accélérer la fin de mission", es = "Agilizar el final de la misión", ["pt-BR"] = "Agilizar o fim da missão" },
		info = { en = "Faster gives each results screen about a second. Instant skips to the last one. Rewards are saved either way.",
			fr = "Plus rapide affiche chaque écran de résultats environ une seconde. Instantané passe au dernier. Les récompenses sont enregistrées dans les deux cas.",
			es = "Más rápido deja cada pantalla de resultados cerca de un segundo. Instantáneo salta a la última. Las recompensas se guardan en ambos casos.",
			["pt-BR"] = "Mais rápido deixa cada tela de resultados por cerca de um segundo. Instantâneo pula para a última. As recompensas são salvas nos dois casos." },
		choices = {
			{ id = "off", label = { en = "Off", fr = "Désactivé", es = "Desactivado", ["pt-BR"] = "Desligado" } },
			{ id = "faster", label = { en = "Faster", fr = "Plus rapide", es = "Más rápido", ["pt-BR"] = "Mais rápido" } },
			{ id = "instant", label = { en = "Instant", fr = "Instantané", es = "Instantáneo", ["pt-BR"] = "Instantâneo" } },
		} },
	{ id = "solo_pause",
		label = { en = "Dynamic solo pause", fr = "Pause dynamique en solo", es = "Pausa dinámica en solitario", ["pt-BR"] = "Pausa dinâmica solo" },
		info = { en = "With a single player in the mission, the pause menu freezes the game, even in a public or friends-only lobby. The game resumes as soon as someone joins.",
			fr = "Avec un seul joueur dans la mission, le menu pause fige le jeu, même dans un lobby public ou réservé aux amis. Le jeu reprend dès que quelqu'un rejoint.",
			es = "Con un solo jugador en la misión, el menú de pausa congela el juego, incluso en un lobby público o solo para amigos. El juego sigue en cuanto alguien se une.",
			["pt-BR"] = "Com um único jogador na missão, o menu de pausa congela o jogo, mesmo num lobby público ou só para amigos. O jogo continua assim que alguém entra." } },
	{ id = "aim_cursor",
		label = { en = "Aim cursor always visible", fr = "Curseur de visée toujours visible", es = "Cursor de apuntado siempre visible", ["pt-BR"] = "Cursor de mira sempre visível" },
		info = { en = "On PC, the cursor keeps the aiming look at all times, instead of dimming between shots.",
			fr = "Sur PC, le curseur garde toujours l'aspect de visée au lieu de s'estomper entre les tirs.",
			es = "En PC, el cursor mantiene siempre el aspecto de apuntado en vez de atenuarse entre disparos.",
			["pt-BR"] = "No PC, o cursor fica sempre com a aparência de mira, em vez de esmaecer entre os tiros." } },
	{ id = "toggle_map",
		label = { en = "Toggle minimap", fr = "Basculer la mini-carte", es = "Alternar minimapa", ["pt-BR"] = "Alternar minimapa" },
		info = { en = "The map key opens the minimap and keeps it open until pressed again, instead of only while held.",
			fr = "La touche de la carte ouvre la mini-carte et la garde ouverte jusqu'au prochain appui, au lieu de seulement pendant qu'elle est maintenue.",
			es = "La tecla del mapa abre el minimapa y lo mantiene abierto hasta volver a pulsarla, en vez de solo mientras se mantiene pulsada.",
			["pt-BR"] = "A tecla do mapa abre o minimapa e o mantém aberto até ser pressionada de novo, em vez de só enquanto está pressionada." } },
}

-- Rows bound to options came with Obsidian API 1.16 (mod_settings.BINDS); an older one gets no page.
if api and api.mod_settings and api.mod_settings.BINDS then
	local page = api.mod_settings.page("Obsidian Patches")
	for _, row in ipairs(PAGE) do
		local id = row.id
		local opts = { option = true, label = row.label, info = row.info, default = on[id], choices = row.choices,
			on_change = function(v)
				on[id] = v
				if changed[id] then changed[id](v) end
			end }
		on[id] = row.choices and page:choice(id, opts) or page:toggle(id, opts)
	end
end

-- Changes a settings table as soon as the game defines it, and again if the game ever replaces the
-- table with a new one. The per-frame check is one lookup and one comparison.
local function when_defined(name, change)
	local last
	local function check()
		local t = rawget(_G, name)
		if type(t) == "table" and t ~= last then
			last = t
			change(t)
		end
	end
	check()
	obsidian.on_frame(check)
end

-- StateLogos and the intro cutscene skip when Boot.arguments.skip_splash is set. Boot.arguments is
-- built from ARGUMENTS after mods start, and the frame callback covers the case where it isn't.
if on.skip_intro then
	local a = rawget(_G, "ARGUMENTS")
	if type(a) == "table" then a.skip_splash = true end
	obsidian.on_frame(function()
		local boot = rawget(_G, "Boot")
		if type(boot) == "table" and type(boot.arguments) == "table" then
			boot.arguments.skip_splash = true
			return true
		end
	end)
end

-- Two steps, the first visit to the main menu only, so quitting to the main menu works:
-- 1. The login press: the device that presses select on the title screen becomes the player 1
--    controls (set_main_pad_number). With keyboard and mouse the only input, the menu's own
--    handle_input gets select from them every frame until the menu takes the input (showing_menu),
--    so the game's own checks (logo done, fades) still decide when. With a gamepad connected, the
--    press is left to the player, so a gamepad player keeps the gamepad as player 1.
-- 2. At the login step, the steps the menu takes for a Steam invite: ask for the ship with the
--    Steam backend. The menu finishes the online setup (backend, campaign) before it leaves.
-- ARGUMENTS.autohost would skip both but picks the LAN backend, which stays offline.
if on.skip_login then
	local clicked, done = false, false
	-- Whether a gamepad is among the game's active inputs (nil when that can't be read).
	local function gamepad(kbm)
		local util = rawget(_G, "InputUtility")
		if type(util) ~= "table" or type(util.get_active_inputs) ~= "function" then return nil end
		local ok, inputs = pcall(util.get_active_inputs)
		if not ok or type(inputs) ~= "table" then return nil end
		for _, input in ipairs(inputs) do
			if type(input) == "table" and input.pad_number ~= nil and input.pad_number ~= kbm then return true end
		end
		return false
	end
	local function click(self)
		local pad = rawget(_G, "KEYBOARD_MOUSE_PAD_NUMBER")
		if pad == nil or type(self.handle_input) ~= "function" then return end
		if gamepad(pad) then
			clicked = true
			obsidian.log("skip login: a gamepad is connected, the first press picks the player 1 controls")
			return
		end
		local input = { select = true }
		local ok, err = pcall(self.handle_input, self, input, { { pad_number = pad, input_data = input } })
		if not ok then
			clicked = true
			obsidian.log("skip login: click failed, left to the player:", err)
		elseif self.showing_menu then
			clicked = true
			obsidian.log("skip login: clicked for keyboard and mouse")
		end
	end
	local function after_update(self)
		if done or type(self) ~= "table" or self.wants_exit then return end
		if not self.showing_menu then
			if not clicked then click(self) end
			return
		end
		if self.network_setup_state == nil or self.network_setup_state ~= self.NETWORK_SETUP_LOGIN then return end
		done = true
		self.wants_exit = true
		self.wanted_state = "menu"
		self.exit_timer = 0
		self.backend_type = "STEAM"
		local sm = self.state_machine
		if type(sm) == "table" and not sm:is_prepared("menu") and not sm:is_preparing("menu") then
			if sm:is_any_preparing() then sm:unprepare() end
			sm:prepare("menu")
		end
		obsidian.log("skip login: going online to the ship")
	end
	obsidian.hook("StateMainMenu", "update", function(original, self, ...)
		local r = { original(self, ...) }
		-- Protected here, so an error never makes the hook run the game's update a second time.
		local ok, err = pcall(after_update, self)
		if not ok then
			done = true
			obsidian.log("skip login: stopped after an error:", err)
		end
		return unpack(r)
	end)
end

-- Most war briefs are the galaxy map's recap screen, and the game opens it by itself in three places:
-- - the ship after login (StateMenu, show_recap): the war since the last brief;
-- - each opening of the galaxy map (MenuScreenCampaign.on_enter): what changed since the last brief;
-- - an open galaxy map whenever the war moves: a sector or planet changing hands, a defend or attack
--   event starting or ending (MenuScreenCampaign.update calls go_to_recap). No screen has a button for
--   it, so go_to_recap is never the player asking.
-- The recap screen still runs the game's entry, which records the war as seen, and then leaves at once.
-- Two are left to play: the war's end, which goes on to the season end and the save of that season (a
-- war seen last in an earlier season, or the season end on the ship), and the recap of the game's debug
-- menu (debug_recap).
do
	-- The recap screen's own test for a war that ended since the last brief.
	local function war_ended_since_seen()
		local seen = rawget(_G, "SaveManager"):get("last_shown_recap_status")
		local season = type(seen) == "table" and type(seen[1]) == "table" and seen[1].season
		local now = rawget(_G, "CampaignManager"):get_current_season()
		return type(season) == "number" and season ~= 0 and now ~= nil and season ~= now
	end

	obsidian.hook("StateMenu", "on_enter", function(original, self, params, ...)
		if on.skip_war_briefs and type(params) == "table" and params.show_recap then
			local ok, ended = pcall(war_ended_since_seen)
			if ok and ended then
				obsidian.log("skip war briefs: the war's end is left to play")
			else
				params.show_recap = false
				obsidian.log("skip war briefs: recap skipped")
			end
		end
		return original(self, params, ...)
	end)

	local waiting = nil
	local function keeps(self)
		local p = type(self.params) == "table" and self.params or {}
		return self.season_end_params ~= nil or p.season_end or p.debug_recap
	end
	obsidian.hook("MenuScreenCampaignRecap", "on_enter", function(original, self, ...)
		waiting = nil
		local r = { original(self, ...) }
		if on.skip_war_briefs and not keeps(self) and not self.wants_exit then
			if #(self.snapshots or {}) > 0 then
				self.wants_exit = true
				obsidian.log("skip war briefs: brief skipped")
			else
				-- The snapshots come later from the backend, and that answer starts the recap, or closes the
				-- map, even on a screen already left: the screen leaves once the answer is in.
				waiting = self
			end
		end
		return unpack(r)
	end)
	obsidian.hook("MenuScreenCampaignRecap", "recieve_snapshots", function(original, self, ...)
		local r = { original(self, ...) }
		if waiting == self then
			waiting = nil
			if not keeps(self) and not self.wants_exit then
				self.wants_exit = true
				obsidian.log("skip war briefs: brief skipped after the snapshots")
			end
		end
		return unpack(r)
	end)

	-- The ship has briefs of its own, outside the galaxy map:
	-- - the title of an event that ended, over the ship (GalacticEventManager.add_ended_event), such as
	--   ENEMY HOMEWORLD LIBERATED after an attack event: it is never added;
	-- - the ship's announcement of each war event (StateMenu.on_campaign_event queues a level flow): a
	--   sector won or lost, a defend or attack event starting or ending, an enemy beaten. The line on
	--   the news ticker stays, and so does the war's end (on_campaign_won, on_campaign_lost).
	obsidian.hook("GalacticEventManager", "add_ended_event", function(original, self, event, ...)
		if on.skip_war_briefs then
			obsidian.log("skip war briefs: event title skipped")
			return
		end
		return original(self, event, ...)
	end)
	local WAR_END = { on_campaign_won = true, on_campaign_lost = true }
	obsidian.hook("StateMenu", "on_campaign_event", function(original, self, event, ...)
		local queue = self.queued_level_events
		local r = { original(self, event, ...) }
		queue = type(self.queued_level_events) == "table" and self.queued_level_events or queue
		if on.skip_war_briefs and not WAR_END[event] and type(queue) == "table" then
			local last = queue[#queue]
			if type(last) == "table" and last.event == event then
				table.remove(queue)
				obsidian.log("skip war briefs: ship announcement skipped")
			end
		end
		return unpack(r)
	end)

	-- Back in an operation whose sector the front has left, the mission screen opens a notice of the
	-- sector the war has moved on to (region_change). Its only button closes it, so it closes at once.
	obsidian.hook("MenuScreenCampaignMission", "on_enter", function(original, self, ...)
		local r = { original(self, ...) }
		local dialog = self.confirmation_dialog
		if on.skip_war_briefs and type(dialog) == "table" and dialog.active and dialog.callback_params == "region_change" then
			dialog:on_exit()
			obsidian.log("skip war briefs: sector notice skipped")
		end
		return unpack(r)
	end)
end

-- The planet discovery animation is a list of timed steps in CampaignSettings (about 6.75 s in
-- all). Each step keeps a tiny time instead of 0, so the screen never divides by zero.
do
	local steps, real = nil, setmetatable({}, { __mode = "k" })
	local function apply()
		for _, step in ipairs(steps or {}) do
			if type(step) == "table" and type(step.time) == "number" then
				if real[step] == nil then real[step] = step.time end
				step.time = on.skip_planet_scanning and 0.01 or real[step]
			end
		end
	end
	when_defined("CampaignSettings", function(s)
		steps = s.planet_scanning_states
		apply()
	end)
	changed.skip_planet_scanning = apply
end

-- Dynamic solo pause. The game never stops a mission for its pause menu, whoever is in the lobby.
-- Alone, the menu freezes it: the scripts' clock stops (_G.PAUSED, as the game's own debug pause has
-- it), and the enemy and movement components wait, as the game's tutorial pauses them. A waiting
-- component keeps the commands sent to it, and the game takes back some of their data at the end of
-- the frame (TempTableFactory), so those get their own copy. Someone joining unfreezes it at once.
-- Only what this paused is resumed: a freeze another mod made, such as Obsidian API's, stays.
do
	local COMPONENTS = { "navmesh_mover", "enemy" }
	local WAITING = { navmesh_mover = true, enemy = true }
	local frozen, menu_open, ours, real_queue, copying = false, false, {}, nil, nil

	local function alone()
		local network = rawget(_G, "NetworkGlobal")
		local lobby = type(network) == "table" and network.lobby or nil
		if not (lobby and lobby.lobby) then return true end
		local ok, members = pcall(lobby.members, lobby)
		return ok and type(members) == "table" and #members <= 1
	end

	local function state()
		local boot = rawget(_G, "Boot")
		local sm = type(boot) == "table" and boot.state_machine
		if not sm then return nil end
		return sm:get_current_state(), sm:get_current_state_name()
	end

	local function in_mission()
		local _, name = state()
		return name == "game"
	end

	local function copy_commands(on)
		local aux = rawget(_G, "EntityAux")
		if type(aux) ~= "table" then return end
		if on and not copying then
			real_queue = aux.queue_command_master
			copying = function(unit, component, command, data, ...)
				if frozen and WAITING[component] and type(data) == "table" then
					local own = {}
					for k, v in pairs(data) do own[k] = v end
					data = own
				end
				return real_queue(unit, component, command, data, ...)
			end
			aux.queue_command_master = copying
		elseif not on and copying and aux.queue_command_master == copying then
			aux.queue_command_master = real_queue
			copying, real_queue = nil, nil
		end
	end

	local function freeze(on)
		if on == frozen then return end
		local st = state()
		local cm = type(st) == "table" and st.component_manager
		frozen = on
		rawset(_G, "PAUSED", on)
		copy_commands(on)
		if cm then
			for _, name in ipairs(COMPONENTS) do
				local index, running = cm.component_name_to_index[name], false
				for _, i in ipairs(cm.active_components) do
					if i == index then running = true end
				end
				if on and running then
					cm:pause_component(name)
					ours[name] = true
				elseif not on and ours[name] and not running then
					cm:resume_component(name)
				end
			end
		end
		if not on then ours = {} end
		obsidian.log("solo pause: " .. (on and "frozen" or "running again"))
	end

	obsidian.hook("MenuScreenMain", "set_active_pause", function(original, self, pausing, ...)
		local r = { original(self, pausing, ...) }
		menu_open = pausing == true
		local ok, err = pcall(freeze, on.solo_pause and menu_open and in_mission() and alone())
		if not ok then obsidian.log("solo pause: stopped after an error:", err) end
		return unpack(r)
	end)

	obsidian.on_frame(function()
		if not frozen then return end
		local joined = not alone()
		if joined or not menu_open or not in_mission() or not on.solo_pause then
			if joined then obsidian.log("solo pause: someone joined") end
			local ok, err = pcall(freeze, false)
			if not ok then obsidian.log("solo pause: could not unfreeze:", err) end
		end
	end)
end

-- The game's own crosshair option shows the cursor dimmed between shots. This keeps the aiming
-- cursor up instead. It answers the input code alone, so the option in the game's menu stays as the
-- player set it.
do
	local inside = false
	obsidian.hook("InputComponent", "update_masters", function(original, ...)
		inside = true
		local ok, err = pcall(original, ...)
		inside = false
		if not ok then error(err, 0) end
	end)
	obsidian.hook("SaveManager", "get", function(original, self, key, ...)
		if on.aim_cursor and inside and key == "crosshair_always_visible" then return true end
		return original(self, key, ...)
	end)
	obsidian.hook("CursorManager", "set_cursor", function(original, self, name, ...)
		if on.aim_cursor and inside and name == "hud/cursors/game_inactive" then name = "hud/cursors/game" end
		return original(self, name, ...)
	end)
end

-- The game can already make a key toggle: a sticky binding, the Keybindings menu's own setting, and
-- how a pad's map key starts. The input code gets a copy of its bindings with the map's set to that,
-- so the player's saved keybindings and that menu stay as they are.
do
	obsidian.hook("InputRebinder", "get_or_default", function(original, self, ...)
		local bindings = original(self, ...)
		if not on.toggle_map or type(bindings) ~= "table" then return bindings end
		local copy = {}
		for i, binding in ipairs(bindings) do
			copy[i] = binding
			if binding.output_name == "map_pressed" and binding.key == "FilterSticky" and type(binding.input) == "table" then
				local entry, input = {}, {}
				for k, v in pairs(binding) do entry[k] = v end
				for k, v in pairs(binding.input) do input[k] = v end
				input.start_sticky = true
				entry.input = input
				copy[i] = entry
			end
		end
		return copy
	end)
end

-- The recoil animations play on one layer of the Helldiver animation (entry 6 of the state the engine
-- gives for the unit), grouped by weapon kind: two-handed weapons, pistols, machine guns, launchers and
-- the saber. The on_wielded flow of a weapon taken in hand sends the event that moves the layer to the
-- kind of that weapon, and some states have no way to some kinds, so the event is lost: the launchers
-- (recoilless rifle, LAW, missile launcher, laser cannon, 20 mm cannon) have no way out at all, a
-- revolver or plasma pistol shot leads only there, and an aimed pistol, machine gun or saber, or a pump
-- or bolt shot still playing, misses some. The next weapon then plays the recoil of another kind, or
-- none. Right before on_wielded plays, the layer goes back to where a Helldiver starts (state 3, the
-- two-handed rest), from which the event of any kind lands. This runs on every machine for every
-- Helldiver shown there: the player, a second controller, bots and the other players.
do
	local LAYER, START = 6, 3

	local function reset(unit)
		local units = rawget(_G, "Unit")
		local pose = { units.animation_get_state(unit) }
		local from = pose[LAYER]
		if type(from) ~= "number" or from == START then return end
		pose[LAYER] = START
		units.animation_set_state(unit, unpack(pose))
		obsidian.log("recoil fix: weapon layer back from state " .. from .. " for the weapon taken in hand")
	end

	-- EquipmentComponent.update_slaves plays on_wielded for each weapon whose wielded flag turned on,
	-- on every machine.
	local function prepare(slaves)
		local units, aux = rawget(_G, "Unit"), rawget(_G, "EntityAux")
		for _, ctx in pairs(slaves) do
			local s = type(ctx) == "table" and ctx.state
			if type(s) == "table" and s.wielded and s.wielded ~= s.was_wielded then
				local unit = s.wielder
				if unit and units.alive(unit) and aux.has_component(unit, "character") then reset(unit) end
			end
		end
	end

	obsidian.hook("EquipmentComponent", "update_slaves", function(original, self, slaves, ...)
		if on.recoil_fix and type(slaves) == "table" then
			local ok, err = pcall(prepare, slaves)
			if not ok then obsidian.log("recoil fix: " .. tostring(err)) end
		end
		return original(self, slaves, ...)
	end)
end

-- In borderless fullscreen the engine's window keeps WS_BORDER: a thin light line on every side, the
-- window one pixel past the screen on the left and the picture two pixels short of it (seen in game,
-- 2026-11-23: style 94880000, window -1,0 and 2754 x 1152 on a 2752 x 1152 monitor, client 2752 x
-- 1150). With the style cleared and the window fitted to its monitor, the engine takes the whole
-- screen as its picture at once. Through LuaJIT's FFI and user32, on the game's own window only (the
-- one in front, of this process), checked about once a second while the borderless setting is on.
-- Each FFI declaration goes in alone, with structures as void pointers: another mod may have declared
-- the same function with its own structure type first.
do
	local WS_BORDER, SWP_FLAGS = 0x00800000, 0x0020 + 0x0004 + 0x0010 -- FRAMECHANGED, NOZORDER, NOACTIVATE
	local win = nil -- false when FFI or user32 can't be had
	local function load()
		if win ~= nil then return win end
		win = false
		pcall(function()
			local ok, ffi = pcall(require, "ffi")
			if not (ok and type(ffi) == "table") then ffi = package and package.loaded and package.loaded.ffi end
			if type(ffi) ~= "table" or ffi.os ~= "Windows" then return end
			local bit = rawget(_G, "bit") or require("bit")
			for _, decl in ipairs({
				"typedef struct { long left, top, right, bottom; } QOL_RECT;",
				"typedef struct { unsigned long cbSize; QOL_RECT rcMonitor; QOL_RECT rcWork; unsigned long dwFlags; } QOL_MONITORINFO;",
				"void *GetForegroundWindow(void);",
				"unsigned long GetWindowThreadProcessId(void *w, unsigned long *pid);",
				"unsigned long GetCurrentProcessId(void);",
				"long GetWindowLongW(void *w, int index);",
				"long SetWindowLongW(void *w, int index, long value);",
				"void *MonitorFromWindow(void *w, unsigned long flags);",
				"int GetMonitorInfoW(void *m, void *mi);",
				"int SetWindowPos(void *w, void *after, int x, int y, int cx, int cy, unsigned int flags);",
			}) do pcall(ffi.cdef, decl) end
			win = { ffi = ffi, bit = bit, user32 = ffi.load("user32"), pid = ffi.new("unsigned long[1]"), hwnd = nil }
		end)
		return win
	end

	-- The game's window: the one in front, of this process, kept once found.
	local function game_window(w)
		if w.hwnd ~= nil then return w.hwnd end
		local front = w.user32.GetForegroundWindow()
		if front == nil then return nil end
		w.user32.GetWindowThreadProcessId(front, w.pid)
		if w.pid[0] ~= w.ffi.C.GetCurrentProcessId() then return nil end
		w.hwnd = front
		return front
	end

	local function borderless()
		local app = rawget(_G, "Application")
		if not (app and app.user_setting) then return false end
		local ok, on = pcall(app.user_setting, "borderless_fullscreen")
		return ok and on and true or false
	end

	-- Window.is_fullscreen waits for the renderer: a whole frame at a capped frame rate (31 ms at 30 FPS,
	-- measured in game, 2026-11-30). Asked only for a window with the frame still on.
	local function fullscreen()
		local window = rawget(_G, "Window")
		if not (window and window.is_fullscreen) then return false end
		local ok, full = pcall(window.is_fullscreen)
		return ok and full and true or false
	end

	local function fix()
		local w = load()
		if not w then return end
		local hwnd = game_window(w)
		if hwnd == nil then return end
		local style = w.user32.GetWindowLongW(hwnd, -16)
		-- No style at all: the window is gone (the game made a new one); find it again next time.
		if style == 0 then w.hwnd = nil return end
		if w.bit.band(style, WS_BORDER) == 0 or fullscreen() then return end
		w.user32.SetWindowLongW(hwnd, -16, w.bit.band(style, w.bit.bnot(WS_BORDER)))
		local mi = w.ffi.new("QOL_MONITORINFO")
		mi.cbSize = w.ffi.sizeof(mi)
		if w.user32.GetMonitorInfoW(w.user32.MonitorFromWindow(hwnd, 2), w.ffi.cast("void *", mi)) == 0 then return end
		local m = mi.rcMonitor
		w.user32.SetWindowPos(hwnd, nil, m.left, m.top, m.right - m.left, m.bottom - m.top, SWP_FLAGS)
		obsidian.log(string.format("borderless fix: frame taken off the window, now %dx%d", m.right - m.left, m.bottom - m.top))
	end

	local wait = 0
	obsidian.on_frame(function()
		if not on.borderless_fix then return end
		wait = wait - 1
		if wait > 0 then return end
		wait = 60
		if borderless() then
			local ok, err = pcall(fix)
			if not ok then
				obsidian.log("borderless fix: " .. tostring(err))
				on.borderless_fix = false
			end
		end
	end)
end

-- The Rumbler fires a burst of shells 0.1 s apart, and each shell sends the weapon "firing_single"
-- (LauncherComponent.do_fire, fire_on_release). On every machine that command plays the firing sound
-- and flash once the weapon's round delay has passed (update_slaves: firing_single waits for
-- fire_timer < 0, then adds round_delay, 1 s at the Rumbler's 60 rounds a minute). The first shell
-- plays at once; the second waits out that second and plays then, a shot with no shell; the third
-- falls into the same wait. Commands that come within ECHO_WINDOW of the last one played are dropped:
-- a new burst comes no sooner than the shortest charge after the last shell of the one before.
do
	local ECHO_WINDOW = 0.5
	local clock, last = 0, setmetatable({}, { __mode = "k" })
	obsidian.on_frame(function() clock = clock + (rawget(_G, "ENGINE_DT") or 0.016) end)
	obsidian.hook("LauncherComponent", "command_slave", function(original, self, unit, ctx, message, ...)
		if on.rumbler_echo_fix and message == "firing_single" and unit ~= nil then
			local t = last[unit]
			if t and clock - t < ECHO_WINDOW then return end
			last[unit] = clock
		end
		return original(self, unit, ctx, message, ...)
	end)
end

-- The sprint state sends nothing to the upper-body (weapon) layer of the character's animation, so a
-- sprint keeps whatever pose the state before it left there. Walking releases that layer as it starts
-- (animation event no_animation), so a sprint out of a walk looks right. Standing still holds the idle
-- pose there (idle_upper), and firing holds the hip-fire pose (aim_hip), so a sprint that starts
-- straight from one of them runs with the upper body frozen in that pose, until a walk on the way
-- releases it. Getting up from a dive, or from the crawl it turns into, hands over to standing, and with
-- sprint and a direction still held the sprint starts on the next frame: the stuck pose after a dive.
-- A sprint that starts from standing, firing or a weapon switch releases the layer the way a walk does.
-- A reload releases it when the reload animation ends, and the map closes with an animation of its own,
-- so those two are left alone. Only units this machine runs go through these states here.
do
	local HELD = { "CharacterStateIdle", "CharacterStateFire", "CharacterStateWalkFire", "CharacterStateSwitchWeapon" }

	local function release(unit, previous)
		if not on.dive_sprint_fix or previous == nil then return end
		for _, name in ipairs(HELD) do
			if previous == rawget(_G, name) then
				local units = rawget(_G, "Unit")
				if units.has_animation_event(unit, "no_animation") then units.animation_event(unit, "no_animation") end
				return
			end
		end
	end

	obsidian.hook("CharacterStateSprint", "on_enter", function(original, self, ctx, previous, ...)
		local ok, err = pcall(release, self, previous)
		if not ok then obsidian.log("sprint pose fix: " .. tostring(err)) end
		return original(self, ctx, previous, ...)
	end)
end

-- Every game state limits the viewport to GameSettings.max_aspect_ratio (16:9), which letterboxes
-- wider screens. A high limit lets the viewport fill the screen.
do
	local settings, real = nil, nil
	local function apply()
		if not settings then return end
		if real == nil then real = settings.max_aspect_ratio end
		if type(real) == "number" then settings.max_aspect_ratio = on.widescreen and 10 or real end
	end
	when_defined("GameSettings", function(s)
		settings, real = s, nil
		apply()
	end)
	changed.widescreen = apply

	-- A 3D preview, such as the Armory's character, renders into part of the screen sized against
	-- 1280x720, and shows up in a box sized the same way. On a wider screen that part is wider than
	-- the box, so the character looks squashed. The width it renders at is only what the texture
	-- coordinates read, so narrowing it to match the box leaves everything else alone.
	obsidian.hook("PreviewWindow", "update_dimensions", function(original, self)
		original(self)
		local width, height = rawget(_G, "Application").resolution()
		if on.widescreen and width / height > 16 / 9 then
			self.norm_width = self.width / 720 * height / width
			self.viewport_proxy:set_rect(self.norm_x, self.norm_y, self.norm_width, self.norm_height)
		end
	end)

	-- The HUD lays out a 1280x720 screen and centres it (HdGui.update_offsets), so on a wider screen
	-- an element meant for a corner stands inside the 16:9 middle. The position HdGui draws at adds
	-- resolution_offset_x each time (HdGui.calculate_pos): while such an element draws, the offset
	-- is doubled to reach the right edge, or zeroed for the left one, then put back. "between" takes
	-- it one and a half times: halfway from the game's place to the right edge.
	local function wide()
		local app = rawget(_G, "Application")
		local ok, w, h = pcall(app.resolution)
		return on.widescreen and ok and type(w) == "number" and h > 0 and w / h > 16 / 9 + 0.01
	end

	local function pinned(guis, side, fn, ...)
		local kept = {}
		for i, gui in ipairs(guis) do
			if type(gui) == "table" and type(gui.resolution_offset_x) == "number" then
				kept[i] = gui.resolution_offset_x
				local k = side == "right" and 2 or side == "between" and 1.5 or 0
				gui.resolution_offset_x = gui.resolution_offset_x * k
			end
		end
		local function pack(...) return { n = select("#", ...), ... } end
		local r = pack(pcall(fn, ...))
		for i, gui in ipairs(guis) do
			if kept[i] then gui.resolution_offset_x = kept[i] end
		end
		if not r[1] then error(r[2], 0) end
		return unpack(r, 2, r.n)
	end

	-- The mission's objective list, halfway between the game's place and the top right corner: at the
	-- edge, its longer lines ran off the screen, ultrawide too (1.13.0 and before).
	obsidian.hook("MissionManager", "draw_objective_list", function(original, self, gui, ...)
		if not wide() then return original(self, gui, ...) end
		return pinned({ gui }, "between", original, self, gui, ...)
	end)

	-- The galaxy map's menus draw with GuiManager, which centres the 1280x720 layout by adding
	-- (rect.w - design_width * scale) / 2 to each position (GuiManager.calculate_pos). While a panel
	-- draws, each position is moved by that much again to the side it stands on: whatever starts past
	-- 60% of the layout's width goes to the right edge, whatever ends before 40% to the left edge, and
	-- what crosses the middle, such as a title, stays.
	local function margin(gm)
		local ok, sx, sy = pcall(gm.get_scale, gm)
		if not ok then return nil end
		local s = math.min(sx, sy)
		local area = gm.gui_settings.design_width * s / (gm.ui_scale_user or 1)
		return (gm.rect.w - area) / 2, area
	end

	local function sides_pinned(gm, fn, ...)
		local extra, area = nil, nil
		if type(gm) == "table" and type(gm.rect) == "table" and type(gm.gui_settings) == "table" then extra, area = margin(gm) end
		if not extra or extra <= 0 or rawget(gm, "calculate_pos") then return fn(...) end
		local real = gm.calculate_pos
		gm.calculate_pos = function(self, pos, size, ...)
			local a, b, c = real(self, pos, size, ...)
			if a then
				local w = b and b.x or 0
				local from, to = (a.x - extra) / area, (a.x + w - extra) / area
				if from > 0.6 then a.x = a.x + extra elseif to < 0.4 then a.x = a.x - extra end
			end
			return a, b, c
		end
		local function pack(...) return { n = select("#", ...), ... } end
		local r = pack(pcall(fn, ...))
		gm.calculate_pos = nil
		if not r[1] then error(r[2], 0) end
		return unpack(r, 2, r.n)
	end

	-- The region's planet panel, and the planet's reward and mission panels.
	obsidian.hook("MenuScreenCampaignPlanet", "show_planet_info", function(original, self, gm, ...)
		if not wide() then return original(self, gm, ...) end
		return sides_pinned(gm, original, self, gm, ...)
	end)
	obsidian.hook("MenuScreenCampaignMission", "show_mission_info", function(original, self, gm, ...)
		if not wide() then return original(self, gm, ...) end
		return sides_pinned(gm, original, self, gm, ...)
	end)

	-- The galaxy map's scanline overlay is as wide as the layout: for its draw, the layout is as wide as
	-- the screen, which also takes the centring away.
	obsidian.hook("MenuScreenCampaign", "draw_scanlines", function(original, self, dt, layer, gm, ...)
		if not (wide() and type(gm) == "table" and type(gm.gui_settings) == "table" and type(gm.rect) == "table") then
			return original(self, dt, layer, gm, ...)
		end
		local settings = gm.gui_settings
		local real = settings.design_width
		local ok, sx, sy = pcall(gm.get_scale, gm)
		if ok then settings.design_width = gm.rect.w * (gm.ui_scale_user or 1) / math.min(sx, sy) end
		local done, err = pcall(original, self, dt, layer, gm, ...)
		settings.design_width = real
		if not done then error(err, 0) end
	end)

	-- A character's dialogue box, set over the first player's card at the left: on the ship, in the
	-- galaxy map's briefings and in missions. It draws on two guis, the HUD's own unless given.
	obsidian.hook("Hud", "draw_dialogue", function(original, self, ...)
		if not wide() then return original(self, ...) end
		local args = { ... }
		return pinned({ args[7] or self.hd_gui, args[8] or self.hd_gui_dialogue }, "left", original, self, ...)
	end)
end

-- The mission end screens are sub-states of StateMissionEnd: change_state(self, sub) calls
-- sub.on_enter(self), and the state's update hands sub.update(self, dt) the frame time. Waiting
-- for data writes the save and Done calls save_stats, so both always run at full length; the
-- screens between them only show results. Three screens wait until every player presses
-- continue, and this player's presses are made for them (other players still press their own).
-- Instant goes from waiting for data straight to Done, as the game's own debug skip does.
-- Faster runs each result screen in about a second: steps listed in sub_state_states are timed
-- to fit, and a screen still showing after that runs ever faster until it ends.
do
	local SHOWN = {
		"MissionEndStateMissionResult", "MissionEndStateMissionScore", "MissionEndStateGenocideResults",
		"MissionEndStateExperienceDistribution", "MissionEndStateIndividualStats", "MissionEndStatePrePlanetPause",
		"MissionEndStatePlanetCompleted", "MissionEndStatePlanetCompletedScore", "MissionEndStatePlanetCompletedReward",
		"MissionEndStateEventCompletedScore", "MissionEndStateEventCompletedReward", "MissionEndStateProvinggroundsCompleted",
		"MissionEndOverlayLevelUp",
	}
	local READY = {
		MissionEndStateGenocideResults = "is_ready_genocide",
		MissionEndStatePrePlanetPause = "is_ready_planet",
		MissionEndStateDone = "is_ready",
	}
	local PHASE = 1
	local phase = { elapsed = 0, speed = 1, pressed = false }

	local function current(self)
		for name in pairs(READY) do
			if self.current_state ~= nil and self.current_state == rawget(_G, name) then return name end
		end
	end

	-- Instant presses for all three screens at once: a host still showing one of them waits for
	-- this player's press there.
	local function press(self)
		local expedite = on.expedite_mission_end
		local name = current(self)
		if not name or phase.pressed then return end
		phase.pressed = true
		for _, p in ipairs(self.players or {}) do
			local go = p.player_go
			if go and go:owned() then
				if expedite == "instant" then
					for _, flag in pairs(READY) do go:set(flag, true) end
				else
					go:set(READY[name], true)
				end
			end
		end
	end

	-- Done draws the planet completed title, stamp included, at a screen point that only the skipped
	-- MissionEndStatePlanetCompleted (or ProvinggroundsCompleted) on_enter sets; without it the
	-- title's Vector3Aux.unbox reads nil and the game crashes. The point is worked out the same way,
	-- with no planet spawned, and the middle of the screen stands in if that fails.
	local function stamp_point(self)
		if self.planet_completed_unit_screen_position ~= nil then return end
		local V3, V3A = rawget(_G, "Vector3"), rawget(_G, "Vector3Aux")
		local ok = pcall(function()
			local cam = rawget(_G, "CampaignSettings").camera.mission_end
			local from = V3(unpack(cam.position))
			local at = from + V3.normalize(V3(unpack(cam.target)) - from) * 5 - V3(0, 0, 0.25)
			local p = self.world_proxy:viewport("menu_viewport"):world_to_viewport(at)
			local sx, sy = self.gui_manager:get_scale()
			self.planet_completed_unit_screen_position = V3A.box({}, V3(p.x / sx, p.z / sy, 0))
		end)
		if not ok then
			local w, h = rawget(_G, "Application").resolution()
			self.planet_completed_unit_screen_position = V3A.box({}, V3(w / 2, h / 2, 0))
		end
	end

	obsidian.hook("StateMissionEnd", "change_state", function(original, self, sub, ...)
		local expedite = on.expedite_mission_end
		if expedite ~= "faster" and expedite ~= "instant" then return original(self, sub, ...) end
		local done = rawget(_G, "MissionEndStateDone")
		if expedite == "instant" and done and sub ~= nil and sub ~= done and sub ~= rawget(_G, "MissionEndStateWaitingForData") then
			sub = done
			obsidian.log("expedite mission end: results skipped")
		end
		if expedite == "instant" and done and sub == done then
			pcall(stamp_point, self)
			-- Done draws the stars of a completed mission from the count that only the skipped
			-- MissionScore on_enter sets (objectives, extraction, deaths: three in every mission
			-- type); nil there ends each frame in an error.
			if self.total_stars == nil then self.total_stars = 3 end
		end
		local steps = self.sub_state_states
		local r = { original(self, sub, ...) }
		phase.elapsed, phase.pressed, phase.speed = 0, false, 2
		if self.sub_state_states ~= steps and type(self.sub_state_states) == "table" then
			local total = 0
			for _, step in ipairs(self.sub_state_states) do
				if type(step) == "table" and type(step.time) == "number" then total = total + step.time end
			end
			phase.speed = math.max(1, total / PHASE)
		end
		if expedite == "instant" then press(self) end
		return unpack(r)
	end)

	do
		obsidian.hook("StateMissionEnd", "update", function(original, self, dt, ...)
			if on.expedite_mission_end == "faster" and type(dt) == "number" then
				phase.elapsed = phase.elapsed + dt
				if phase.elapsed > PHASE then
					phase.speed = math.min(phase.speed * 1.25, 1000)
					press(self)
				end
			end
			return original(self, dt, ...)
		end)
		for _, name in ipairs(SHOWN) do
			obsidian.hook(name, "update", function(original, self, dt, ...)
				if on.expedite_mission_end == "faster" and type(dt) == "number" then dt = dt * phase.speed end
				return original(self, dt, ...)
			end)
		end
	end
end
