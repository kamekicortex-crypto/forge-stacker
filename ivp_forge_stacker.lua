-- Forge Stacker 2.8.8 | Umbrella Lua
-- Оставь одну копию scripts/ivp_forge_stacker.lua. Invoker Pro не требуется.
-- Настройки и обновления в General → Forge Stacker и Heroes → Hero List → Forge Stacker.
-- Для запуска только по кнопке отключи «Авто-стак форжами (без кнопки)».
-- После выключения кнопки назначенные форжи доводят стак до :00. Ручной приказ отменяет задание форжу.
-- Для работы не нужны отдельная панель биндов, автопауза или IVP Lab.
local script = {}
local H, state, ui, K, R = {}, {}, {}, {}, {}
K.VERSION = "2.8.8"
K.REPO = "kamekicortex-crypto/forge-stacker"
K.FILE = "ivp_forge_stacker.lua"

K.HERO_NAME = "npc_dota_hero_invoker"
K.SPELLS = { forge_spirit = { ability = "invoker_forge_spirit", recipe = { "E", "Q", "E" } } }
K.ORBS = { Q = "invoker_quas", W = "invoker_wex", E = "invoker_exort" }
K.ID = "fstk" -- order identifier (must NOT start with "ivp_")

-- ===================== our orders =====================
-- every order we send goes through these: OnPrepareUnitOrders then knows it is ours (identifier or not)
R.sent_at = setmetatable({}, { __mode = "k" })
local UPlayer, UAbility = Player, Ability
local function issue(fn, unit, ...)
	R.issuing = true
	if unit then R.sent_at[unit] = GameRules.GetGameTime() end
	local ok, err = pcall(fn, ...)
	R.issuing = false
	if not ok then error(err, 0) end
end
local Player = setmetatable({
	PrepareUnitOrders = function(...) local a = { ... } issue(UPlayer.PrepareUnitOrders, a[7], ...) end,
	AttackTarget = function(...) local a = { ... } issue(UPlayer.AttackTarget, a[2], ...) end,
}, { __index = UPlayer })
local Ability = setmetatable({
	CastNoTarget = function(...) issue(UAbility.CastNoTarget, nil, ...) end,
}, { __index = UAbility })

-- ===================== localization =====================
local TXT = {
	en = {
		ivp_fs_adapt = "Adjust hit timing for camp size, pack speed and range",
		ivp_fs_wider = "Expand camp search",
		ivp_fs_wider_tip = "If nearby camps are unavailable, search farther along routes the spirit can finish in time.",
		ivp_fs_skip = "Skip · %s clear until %d:00",
		ivp_fs_verify = "Checking stack · camp %d",
		ivp_fs_confirmed = "Stack confirmed · camp %d",
		ivp_fs_failed = "Stack failed · switching camp %d",
		ivp_fs_unsure = "Stack unconfirmed · camp %d",
		ivp_fs_total = "Stacks %d/%d",
		ivp_fs_pending = "checking %s",
		ivp_fs_missed = "failed %s",
		ivp_fs_unknown = "unverified %s",
		ivp_fs_rotate = "Stack failed · looking for another camp",
		ivp_fs_fog_route = "No vision · trying a different route",
		ivp_fs_deny = "Deny a low-HP spirit with another spirit",
		ivp_fs_deny_hero = "Allow an idle Invoker to finish it",
		ivp_fs_st_far = "Forges: no suitable camp in range",
		ivp_fs_st_late = "Forges: too late to summon",
		ivp_group_tools = "Forge Stacker",
		ivp_fstack_auto = "Auto Forge Stack (No Key)",
		ivp_fstack_auto_tip = "Picks a camp by route, visibility and side. Summons ahead of time. Respects combos, Ice Wall farm and the mana reserve.",
		ivp_gear_fstack_auto = "Auto Stack Rules",
		ivp_fstack_auto_range = "Max Distance to Camp",
		ivp_fstack_auto_range_tip = "Preferred radius for the first camp. Turn off expanded search for a strict limit.",
		ivp_fstack_auto_enemy = "Pause if Enemy Hero Within",
		ivp_fstack_auto_enemy_tip = "Do not start a new stack if a visible enemy hero is this close. 0 = ignore enemies.",
		ivp_fstack_auto_mana = "Keep Mana Reserve",
		ivp_fstack_auto_mana_tip = "Do not auto-cast Forge Spirit if mana after the cast would drop below this percent.",
		ivp_forge_stack_key = "Forge Spirit Stacker Key",
		ivp_forge_stack_key_tip = "Turning the key off lets assigned spirits finish this pull until :00. Give a spirit a manual order to take it over immediately.",
		ivp_bind_fstack_name = "Forge Stacker",
		ivp_gear_fstack = "Stacker Settings",
		ivp_fstack_mode = "Key Activation Mode",
		ivp_fstack_atk_sec = "Hit Second",
		ivp_fstack_atk_sec_tip = "Base impact time. Adaptive timing can delay the hit by up to 2.25s at Dire mid or 2.1s at the Radiant bottom pond.",
		ivp_fstack_auto_cast = "Auto Invoke & Cast Forges",
		ivp_fstack_camp = "Camp Pick",
		ivp_fstack_own_only = "Stack Only Own Jungle",
		ivp_fstack_own_only_tip = "Forge stacker (auto and key) ignores enemy jungle camps.",
		ivp_fstack_multi = "Stack up to three camps",
		ivp_fstack_multi_tip = "Each available spirit gets its own reachable camp. From Radiant mid the left camp has priority. Cursor targeting still chooses the first camp.",
		ivp_fstack_camp_cursor = "Nearest to Cursor",
		ivp_fstack_camp_hero = "Nearest to Hero",
		ivp_fs_st_cast = "Forges: cast in %.1fs",
		ivp_fs_st_move = "Forges: to camp, hit in %.1fs",
		ivp_fs_st_hit = "Forges: HIT!",
		ivp_fs_st_retreat = "Forges: pulling creeps",
		ivp_fs_st_wait = "Forges: next stack in %.1fs",
		fs_disabled = "Forges: auto-summon is off",
		fs_levels = "Forges: level Quas and Exort first",
		fs_cooldown = "Forges: Forge Spirit ready in %.1fs",
		fs_invoke = "Forges: Invoke ready in %.1fs",
		fs_busy = "Forges: waiting for Invoker",
		fs_invoking = "Forges: invoking Forge Spirit",
		ivp_fs_st_pause = "Forges: auto paused (enemy near / low mana)",
		ivp_fs_st_hero_box = "Forges: LEAVE THE CAMP - hero blocks the spawn!",
		ivp_fs_st_box = "Forges: %d creeps back in camp - re-pulling",
		ivp_fs_st_hold = "Forges: pulling, %d creeps outside the camp",
		ivp_fs_st_first = "Forges: camps spawn at 1:00, first stack at 1:%02d",
		ivp_fs_st_empty = "Forges: nearby camps are empty until the next spawn",
		ivp_fs_st_check = "Forges: checking nearby camps",
		fs_outside = "Forges: no target, staying outside the spawn",
		ivp_fs_st_route = "Forges: no suitable path to camp",
		ivp_farm_key_hold = "Hold",
		ivp_farm_key_toggle = "Toggle",
		ivp_fstack_show = "Status Under Hero",
	},
	ru = {
		ivp_fs_adapt = "Подстраивать удар под размер кемпа, скорость и дальность крипов",
		ivp_fs_wider = "Расширять поиск кемпов",
		ivp_fs_wider_tip = "Если рядом нет подходящего кемпа, ищет дальше с учётом пути, времени жизни форжа и спавна.",
		ivp_fs_skip = "Пропуск · %s пуст до %d:00",
		ivp_fs_verify = "Проверка стака · кемп %d",
		ivp_fs_confirmed = "Стак подтверждён · кемп %d",
		ivp_fs_failed = "Стак не вышел · меняю кемп %d",
		ivp_fs_unsure = "Стак не подтверждён · кемп %d",
		ivp_fs_total = "Стаки %d/%d",
		ivp_fs_pending = "проверяю %s",
		ivp_fs_missed = "срыв %s",
		ivp_fs_unknown = "нет данных %s",
		ivp_fs_rotate = "Стак не вышел · ищу другой кемп",
		ivp_fs_fog_route = "Нет обзора · смена маршрута",
		ivp_fs_deny = "Добивать раненого форжа другим форжом",
		ivp_fs_deny_hero = "Разрешить добивание свободным Инвокером",
		ivp_fs_st_far = "Форжи: нет подходящего кемпа рядом",
		ivp_fs_st_late = "Форжи: уже поздно призывать",
		ivp_group_tools = "Стакер форжами",
		ivp_fstack_auto = "Авто-стак форжами (без кнопки)",
		ivp_fstack_auto_tip = "Выбирает кемп по пути, видимости и стороне. Призывает форжей заранее. Учитывает комбо, фарм стенкой и запас маны.",
		ivp_gear_fstack_auto = "Правила авто-стака",
		ivp_fstack_auto_range = "Макс. дистанция до кемпа",
		ivp_fstack_auto_range_tip = "Радиус поиска первого кемпа. Для строгого ограничения отключи расширенный поиск.",
		ivp_fstack_auto_enemy = "Пауза если враг ближе",
		ivp_fstack_auto_enemy_tip = "Не начинать новый стак, если видимый вражеский герой ближе этой дистанции. 0 = не учитывать врагов.",
		ivp_fstack_auto_mana = "Запас маны",
		ivp_fstack_auto_mana_tip = "Не кастовать форжей автоматически, если после каста маны останется меньше этого процента.",
		ivp_forge_stack_key = "Кнопка стака форжами",
		ivp_forge_stack_key_tip = "После выключения кнопки назначенные форжи доводят стак до :00. Чтобы сразу забрать форжа, отдай ему любой приказ вручную.",
		ivp_bind_fstack_name = "Стак форжами",
		ivp_gear_fstack = "Настройки стакера",
		ivp_fstack_mode = "Режим кнопки",
		ivp_fstack_atk_sec = "Секунда удара",
		ivp_fstack_atk_sec_tip = "Базовая секунда попадания. Адаптация может отложить удар до 2,25 с у мида за Тьму и до 2,1 с у нижнего пруда за Свет.",
		ivp_fstack_auto_cast = "Сам инвокать и кастовать форжей",
		ivp_fstack_camp = "Выбор кемпа",
		ivp_fstack_own_only = "Стакать только свой лес",
		ivp_fstack_own_only_tip = "Стакер форжами (авто и по кнопке) не трогает вражеские кемпы.",
		ivp_fstack_multi = "Стакать до трёх кемпов",
		ivp_fstack_multi_tip = "Каждому форжу — отдельный доступный кемп. На миду за Свет приоритет слева. При выборе курсором первый кемп остаётся за курсором.",
		ivp_fstack_camp_cursor = "Ближайший к курсору",
		ivp_fstack_camp_hero = "Ближайший к герою",
		ivp_fs_st_cast = "Форжи: каст через %.1fс",
		ivp_fs_st_move = "Форжи: к кемпу, удар через %.1fс",
		ivp_fs_st_hit = "Форжи: УДАР!",
		ivp_fs_st_retreat = "Форжи: уводят крипов",
		ivp_fs_st_wait = "Форжи: следующий стак через %.1fс",
		fs_disabled = "Форжи: автопризыв выключен",
		fs_levels = "Форжи: нужны Quas и Exort",
		fs_cooldown = "Форжи: призыв через %.1f с (перезарядка)",
		fs_invoke = "Форжи: Invoke через %.1f с",
		fs_busy = "Форжи: жду окончания действия героя",
		fs_invoking = "Форжи: готовлю Forge Spirit",
		ivp_fs_st_pause = "Форжи: авто-пауза (враг рядом / мало маны)",
		ivp_fs_st_hero_box = "Форжи: УЙДИ ИЗ КЕМПА - герой блокирует спавн!",
		ivp_fs_st_box = "Форжи: %d крипов вернулись - переагриваю",
		ivp_fs_st_hold = "Форжи: отводят, %d крипов вне кемпа",
		ivp_fs_st_first = "Форжи: кемпы появятся в 1:00, первый стак в 1:%02d",
		ivp_fs_st_empty = "Форжи: ближние кемпы пустые до следующего спавна",
		ivp_fs_st_check = "Форжи: проверяю кемпы",
		fs_outside = "Форжи: нет цели, жду за границей кемпа",
		ivp_fs_st_route = "Форжи: нет подходящего пути к кемпу",
		ivp_farm_key_hold = "Удержание",
		ivp_farm_key_toggle = "Переключение",
		ivp_fstack_show = "Статус под героем",
	},
}
local lang_w
local function lang_code()
	local ok, res = pcall(function()
		lang_w = lang_w or Menu.Find("SettingsHidden", "", "", "", "Main", "Language")
		if not lang_w then return "en" end
		local list = lang_w:List() or {}
		local name = list[(lang_w:Get() or 0) + 1]
		return (type(name) == "string" and name:lower():match("%a+") == "ru") and "ru" or "en"
	end)
	return ok and res or "en"
end
R.lang = lang_code()
local function L(k)
	return (TXT[R.lang] and TXT[R.lang][k]) or TXT.en[k] or k
end

-- ===================== menu =====================
R.loc = {}
local function loc(w, key, tip, items)
	if not w then return w end
	R.loc[#R.loc + 1] = { w = w, key = key, tip = tip, items = items }
	pcall(function() w:ForceLocalization(L(key)) end)
	if tip then pcall(function() w:ToolTip(L(tip)) end) end
	return w
end
local function loc_items(items)
	local out = {}
	for i, k in ipairs(items) do out[i] = L(k) end
	return out
end
local function relocalize()
	for _, r in ipairs(R.loc) do
		pcall(function() r.w:ForceLocalization(L(r.key)) end)
		if r.tip then pcall(function() r.w:ToolTip(L(r.tip)) end) end
		if r.items then pcall(function() r.w:Update(loc_items(r.items)) end) end
	end
	if ui.forge_stack_key then pcall(function() ui.forge_stack_key:Properties(L("ivp_bind_fstack_name")) end) end
end

-- Read only the previous stacker settings on the first load of the new tab.
-- No settings are sent to the release server or written back to gui.json.
local function decode_json(raw)
	local ok,lib=pcall(require,"assets.JSON")
	if not ok then lib=require("assets/JSON") end
	return lib:decode(raw)
end
local function migrate_menu()
	local file = io and io.open and io.open("gui.json","rb")
	if not file and Engine and Engine.GetCheatDirectory then
		local dir=Engine.GetCheatDirectory()
		if dir and dir~="" then file=io.open(dir:gsub("\\","/"):gsub("/+$","").."/gui.json","rb") end
	end
	if not file then return end
	local raw = file:read("*a")
	file:close()
	if not raw or raw:find('"Heroes/Hero List/Forge Stacker/Main/ivp_group_tools/',1,true) then return end
	local old = "Heroes/Hero List/Invoker Pro/Additional Settings/ivp_group_tools/"
	if not raw:find(old,1,true) then return end
	local cfg = decode_json(raw)
	local function copy(w,path,combo)
		local v = cfg[old..path]
		if combo and type(v)=="string" then
			for i,key in ipairs(combo) do
				if v==key or v==TXT.ru[key] or v==TXT.en[key] then v=i-1 break end
			end
		end
		if type(v)=="boolean" or type(v)=="number" then pcall(function() w:Set(v) end) end
	end
	local bind = cfg[old.."ivp_forge_stack_key"]
	if type(bind)=="table" and type(bind[1])=="number" then
		pcall(function() ui.forge_stack_key:Set(bind[1],bind[2] or 0) end)
	end
	local gear = "ivp_forge_stack_key/ivp_gear_fstack/"
	local auto = "ivp_fstack_auto/ivp_gear_fstack_auto/"
	copy(ui.fstack_auto,"ivp_fstack_auto")
	copy(ui.fstack_auto_range,auto.."ivp_fstack_auto_range")
	copy(ui.fstack_auto_enemy,auto.."ivp_fs_enemy_radius")
	copy(ui.fstack_auto_mana,auto.."ivp_fstack_auto_mana")
	copy(ui.wider,auto.."ivp_fs_wider")
	copy(ui.fstack_atk_sec,gear.."ivp_fstack_atk_sec")
	copy(ui.fstack_camp,gear.."ivp_fstack_camp",{"ivp_fstack_camp_cursor","ivp_fstack_camp_hero"})
	copy(ui.fstack_mode,gear.."ivp_fstack_mode",{"ivp_farm_key_hold","ivp_farm_key_toggle"})
	copy(ui.fstack_auto_cast,gear.."ivp_fstack_auto_cast")
	copy(ui.adapt,gear.."ivp_fs_adapt")
	copy(ui.fstack_own_only,"ivp_fstack_own_only")
	copy(ui.fstack_multi,"ivp_fstack_multi")
	copy(ui.fstack_show,"ivp_fstack_show")
	copy(ui.deny,"ivp_fs_deny")
	copy(ui.deny_hero,"ivp_fs_deny/ivp_fs_deny_rules/ivp_fs_deny_hero")
end

-- Keep the original widget paths for saved profiles, the bind panel and lab.
-- The General page edits these same values even when the hero list is filtered.
local function build_controls(ui, root, section)
	local tab = assert(Menu.Create(root, section, "Forge Stacker"))
	pcall(function() tab:Icon("\u{f06d}") end)
	local page = tab:Create("Main")
	ui.page = page
	local g = loc(page:Create("ivp_group_tools", Enum.GroupSide.Left), "ivp_group_tools")
	pcall(function() g:SearchHidden(false) end)
	ui.fstack_auto = loc(g:Switch("ivp_fstack_auto", true, "\u{f1e2}"), "ivp_fstack_auto", "ivp_fstack_auto_tip")
	local g_fsa = loc(ui.fstack_auto:Gear("ivp_gear_fstack_auto"), "ivp_gear_fstack_auto")
	ui.fstack_auto_range = loc(g_fsa:Slider("ivp_fstack_auto_range", 600, 3000, 1600, "%d"), "ivp_fstack_auto_range", "ivp_fstack_auto_range_tip")
	ui.wider = loc(g_fsa:Switch("ivp_fs_wider", true), "ivp_fs_wider", "ivp_fs_wider_tip")
	ui.fstack_auto_range:Icon("\u{f1ce}")
	-- A fresh key prevents older cloud profiles from restoring the 1500-unit guard.
	ui.fstack_auto_enemy = loc(g_fsa:Slider("ivp_fs_enemy_radius", 0, 3000, 0, "%d"), "ivp_fstack_auto_enemy", "ivp_fstack_auto_enemy_tip")
	ui.fstack_auto_enemy:Icon("\u{f05b}")
	ui.fstack_auto_mana = loc(g_fsa:Slider("ivp_fstack_auto_mana", 0, 80, 25, "%d%%"), "ivp_fstack_auto_mana", "ivp_fstack_auto_mana_tip")
	ui.fstack_auto_mana:Icon("\u{f043}")
	ui.forge_stack_key = loc(g:Bind("ivp_forge_stack_key", Enum.ButtonCode.KEY_NONE, "\u{f1e2}"), "ivp_forge_stack_key", "ivp_forge_stack_key_tip")
	pcall(function() ui.forge_stack_key:Properties(L("ivp_bind_fstack_name")) end)
	local g_fs = loc(ui.forge_stack_key:Gear("ivp_gear_fstack"), "ivp_gear_fstack")
	local mode_items = { "ivp_farm_key_hold", "ivp_farm_key_toggle" }
	ui.fstack_mode = loc(g_fs:Combo("ivp_fstack_mode", loc_items(mode_items), 1), "ivp_fstack_mode", nil, mode_items)
	ui.fstack_mode:Icon("\u{f205}")
	ui.fstack_atk_sec = loc(g_fs:Slider("ivp_fstack_atk_sec", 50.0, 58.0, 54.0, "%.1f s"), "ivp_fstack_atk_sec", "ivp_fstack_atk_sec_tip")
	ui.fstack_atk_sec:Icon("\u{f017}")
	ui.adapt = loc(g_fs:Switch("ivp_fs_adapt", true), "ivp_fs_adapt")
	ui.fstack_auto_cast = loc(g_fs:Switch("ivp_fstack_auto_cast", true, "\u{f021}"), "ivp_fstack_auto_cast")
	local camp_items = { "ivp_fstack_camp_cursor", "ivp_fstack_camp_hero" }
	ui.fstack_camp = loc(g_fs:Combo("ivp_fstack_camp", loc_items(camp_items), 0), "ivp_fstack_camp", nil, camp_items)
	ui.fstack_camp:Icon("\u{f3c5}")
	ui.fstack_own_only = loc(g:Switch("ivp_fstack_own_only", true, "\u{f3ed}"), "ivp_fstack_own_only", "ivp_fstack_own_only_tip")
	ui.fstack_multi = loc(g:Switch("ivp_fstack_multi", true, "\u{f24d}"), "ivp_fstack_multi", "ivp_fstack_multi_tip")
	ui.deny = loc(g:Switch("ivp_fs_deny", true), "ivp_fs_deny")
	ui.deny_hero = loc(ui.deny:Gear("ivp_fs_deny_rules"):Switch("ivp_fs_deny_hero", true), "ivp_fs_deny_hero")
	ui.fstack_show = loc(g:Switch("ivp_fstack_show", true, "\u{f05a}"), "ivp_fstack_show")
end

local function link_setting(original, edit, bind)
	local copying=false
	local function copy(from,to)
		if copying then return end
		copying=true
		local ok,err=pcall(function()
			local value=from:Get()
			if bind then
				local second=from:Get(1)
				if value~=to:Get() or second~=to:Get(1) then to:Set(value,second) end
			elseif value~=to:Get() then to:Set(value) end
		end)
		copying=false
		if not ok and Log and Log.Write then Log.Write("[Forge Stacker] menu sync "..tostring(err)) end
	end
	copy(original,edit)
	original:SetCallback(function() copy(original,edit) end,false)
	edit:SetCallback(function() copy(edit,original) end,false)
end

do
	local ok,err=pcall(build_controls,ui,"Heroes","Hero List")
	if not ok then
		if Log and Log.Write then Log.Write("[Forge Stacker] hero menu "..tostring(err)) end
		build_controls(ui,"General","Main")
		R.generalOnly=true
	end
	pcall(migrate_menu)
	if ok then
		local function general()
			if not ui.fstack_auto.SetCallback or not ui.forge_stack_key.SetCallback then
				local page=Menu.Create("General","Main","Forge Stacker"):Create("Main")
				local g=page:Create("Forge Stacker",Enum.GroupSide.Left)
				g:Button(R.lang=="ru" and "Открыть настройки" or "Open settings",function()
					ui.fstack_auto:Open()
				end)
				R.shortcut=true
				return
			end
			local edit={}
			build_controls(edit,"General","Main")
			pcall(function() edit.forge_stack_key:ShowInBindIsland(false) end)
			for key,w in pairs(edit) do
				if key~="page" then link_setting(ui[key],w,key=="forge_stack_key") end
			end
			R.general=edit
		end
		local visible,reason=pcall(general)
		if not visible and Log and Log.Write then Log.Write("[Forge Stacker] General unavailable "..tostring(reason)) end
	end
end

-- Public releases. The only writable target is the installed copy of this
-- script. Metadata never supplies a local path, code to run, or a host name.
local Up = {status="ready", generation=0}
do
	local function clock()
		if os and os.time then return os.time() end
		if os and os.clock then return os.clock() end
		return GameRules.GetGameTime()
	end
	local words = {
		group={"Updates","Обновления"}, mode={"Update mode","Режим обновления"},
		ask={"Notify","Уведомлять"}, auto={"Install automatically","Устанавливать автоматически"},
		off={"Off","Выкл."}, check={"Check GitHub","Проверить обновления"},
		install={"Install update","Обновить"}, reload={"Reload Lua","Перезагрузить Lua"},
		notes={"What's new","Что нового"},
		info1={"Standalone menu and bind","Отдельное меню и бинд"},
		info2={"Updates from GitHub Releases","Обновления с GitHub"},
		info3={"SHA-256 check and backup","Проверка SHA-256 и бэкап"},
		reload_tip={"Reloads all Lua scripts. Finish your match first.","Перезапускает все Lua-скрипты. Лучше после матча."},
		tip={"Only public stable releases. Auto install runs outside matches.","Только стабильные релизы GitHub. Автоустановка вне матча."},
		ready={"Ready","Готово"}, latest={"Up to date","Последняя версия"},
		checking={"Checking…","Проверяю…"}, downloading={"Downloading…","Загружаю…"},
		found={"Available","Доступна"}, deferred={"After the match","Установка после матча"},
		installed={"Installed, reload Lua","Установлено, перезагрузи Lua"},
		offline={"No published release","Релиза пока нет"}, network={"GitHub unavailable","GitHub недоступен"},
		invalid={"Invalid release or SHA-256","Ошибка релиза или SHA-256"},
		write={"Could not save","Не удалось записать файл"},
		changed={"Local file changed","Локальный файл изменён"},
		restore={"Restore .backup manually","Восстанови файл из .backup"},
	}
	local function tr(k) return words[k][R.lang=="ru" and 2 or 1] end
	local function name(w,text,dynamic)
		if not w then return end
		local ok=pcall(function() w:ForceLocalization(text) end)
		if not ok or dynamic then pcall(function() w:Name(text) end) end
	end
	local views={}
	local function show_notes(view)
		local lines={}
		if Up.release_notes then
			for raw_line in Up.release_notes:gmatch("[^\r\n]+") do
				local line=raw_line:gsub("^%s*[-*#]*%s*",""):gsub("%c"," ")
				if #line>0 then
					local cut=utf8 and utf8.offset and utf8.offset(line,43)
					lines[#lines+1]=cut and line:sub(1,cut-1).."…" or line
					if #lines==3 then break end
				end
			end
		end
		if #lines==0 then lines={tr("info1"),tr("info2"),tr("info3")} end
		for i,w in ipairs(view.lines or {}) do
			if view.expanded and lines[i] then name(w,lines[i],true) end
			pcall(function() w:Visible(view.expanded==true and lines[i]~=nil) end)
		end
	end
	function Up.render()
		if not Up.label then return end
		local text = "v"..K.VERSION.." · "..tr(Up.status)
		if Up.target and (Up.status=="found" or Up.status=="deferred" or Up.status=="installed") then
			text = text.."  v"..Up.target.version
		end
		for _,view in ipairs(views) do
			name(view.label,text,true)
			show_notes(view)
			pcall(function() view.check:Disabled(Up.busy or Up.installed or false) end)
			pcall(function() view.install:Disabled(Up.busy or Up.installed or false) end)
			pcall(function() view.reload:Disabled(Up.busy or false) end)
			pcall(function() view.reload:Visible(Up.installed==true) end)
		end
	end
	function Up.localize()
		for _,view in ipairs(views) do
			name(view.group,tr("group"))
			name(view.check,tr("check"))
			name(view.install,tr("install"))
			name(view.notes,tr("notes"))
			name(view.reload,tr("reload"))
			name(view.mode,tr("mode"))
			if view.language and view.language~=R.lang then
				pcall(function()
					local selected=view.mode:Get()
					view.mode:Update({tr("ask"),tr("auto"),tr("off")})
					if view.mode:Get()~=selected then view.mode:Set(selected) end
				end)
			end
			view.language=R.lang
			pcall(function() view.mode:ToolTip(tr("tip")) end)
			pcall(function() view.reload:ToolTip(tr("reload_tip")) end)
		end
		Up.render()
	end
	local function finish(key)
		Up.busy,Up.status,Up.deadline = false,key,nil
		Up.render()
		if Log and Log.Write then Log.Write("[Forge Stacker] update "..key) end
	end
	-- SHA-256, using Lua 5.3+ integer operations. GitHub's release asset
	-- digest is checked against the exact bytes that go to disk.
	local round = {
		0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
		0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
		0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
		0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
		0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
		0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
		0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
		0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2,
	}
	local function rotr(x,n) return ((x >> n) | (x << (32-n))) & 0xffffffff end
	function Up.sha256(s)
		local h={0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19}
		local n=#s*8
		s=s.."\128"..string.rep("\0",(55-#s)%64)..string.char(0,0,0,0,n>>24,(n>>16)&255,(n>>8)&255,n&255)
		local w={}
		for i=1,#s,64 do
			for j=1,16 do
				local p=i+(j-1)*4
				local a,b,c,d=s:byte(p,p+3)
				w[j]=(a<<24)|(b<<16)|(c<<8)|d
			end
			for j=17,64 do
				local x,y=w[j-15],w[j-2]
				local s0=rotr(x,7)~rotr(x,18)~(x>>3)
				local s1=rotr(y,17)~rotr(y,19)~(y>>10)
				w[j]=(w[j-16]+s0+w[j-7]+s1)&0xffffffff
			end
			local a,b,c,d,e,f,g,t=table.unpack(h)
			for j=1,64 do
				local v=t+(rotr(e,6)~rotr(e,11)~rotr(e,25))+((e&f)~((~e)&g))+round[j]+w[j]
				local z=(rotr(a,2)~rotr(a,13)~rotr(a,22))+((a&b)~(a&c)~(b&c))
				a,b,c,d,e,f,g,t=(v+z)&0xffffffff,a,b,c,(d+v)&0xffffffff,e,f,g
			end
			for j,u in ipairs({a,b,c,d,e,f,g,t}) do h[j]=(h[j]+u)&0xffffffff end
		end
		for j,u in ipairs(h) do h[j]=string.format("%08x",u) end
		return table.concat(h)
	end
	local function read(path)
		local f=io.open(path,"rb")
		if not f then return end
		local data=f:read("*a")
		f:close()
		return data
	end
	local function write(path,data)
		local f=io.open(path,"wb")
		if not f then return false end
		local ok,res=pcall(f.write,f,data)
		local closed=f:close()
		return ok and res and closed and read(path)==data
	end
	local function version(s)
		if type(s)~="string" or #s>18 then return end
		local a,b,c=s:match("^(%d+)%.(%d+)%.(%d+)$")
		if not a or #a>5 or #b>5 or #c>5 then return end
		return tonumber(a)*10000000000+tonumber(b)*100000+tonumber(c)
	end
	local function identify(data)
		return type(data)=="string" and data:match("^%-%- Forge Stacker (%d+%.%d+%.%d+) | Umbrella Lua[\r\n]")
	end
	local function save(data)
		local paths={"scripts/"..K.FILE}
		if Engine and Engine.GetCheatDirectory then
			local dir=Engine.GetCheatDirectory()
			if dir and dir~="" then table.insert(paths,1,dir:gsub("\\","/"):gsub("/+$","").."/scripts/"..K.FILE) end
		end
		local path,old
		for _,p in ipairs(paths) do
			old=read(p)
			if old then path=p break end
		end
		if not path then return "write" end
		if old==data then return "installed" end
		if identify(old)~=K.VERSION then return "changed" end
		local backup,temp=path..".backup",path..".tmp"
		if not write(backup,old) or read(path)~=old then return "write" end
		if os and os.rename and write(temp,data) then
			if read(path)~=old then return "changed" end
			local ok,renamed=pcall(os.rename,temp,path)
			if ok and renamed and read(path)==data then return "installed" end
			if os.remove then pcall(os.remove,temp) end
		end
		-- Windows may refuse a rename over an existing file.
		if read(path)~=old then return "changed" end
		local ok,written=pcall(write,path,data)
		if ok and written then return "installed" end
		if read(path)==old then return "write" end
		local restored,result=pcall(write,path,old)
		return restored and result and "write" or "restore"
	end
	local function get(url,cb)
		if not HTTP or not HTTP.Request then return finish("network") end
		Up.generation=Up.generation+1
		local id,done=Up.generation,false
		Up.deadline=clock()+35
		local function receive(r)
			if done or id~=Up.generation then return end
			done=true
			local ok=pcall(cb,r and tonumber(r.code),r and r.response)
			if not ok then finish("invalid") end
		end
		local ok,sent=pcall(HTTP.Request,"GET",url,{timeout=12,headers={
			["User-Agent"]="Forge-Stacker/"..K.VERSION,["Accept"]="*/*"
		}},receive,"forge_release_"..id)
		if not ok or sent==false then receive(nil) end
	end
	local function in_match()
		return Engine and Engine.IsInGame and Engine.IsInGame()
	end
	local function download(automatic)
		local target=Up.target
		if automatic and Up.mode:Get()~=1 then return finish("found") end
		if automatic and in_match() then return finish("deferred") end
		Up.busy,Up.status=true,"downloading"
		Up.render()
		local function accept(code,body)
			if code~=200 or type(body)~="string" then return finish("network") end
			if #body~=target.size or identify(body)~=target.version or not body:match("return script%s*$")
				or Up.sha256(body)~=target.sha then return finish("invalid") end
			if automatic and Up.mode:Get()~=1 then return finish("found") end
			if automatic and in_match() then return finish("deferred") end
			local ok,key=pcall(save,body)
			Up.installed=ok and key=="installed"
			finish(ok and key or "write")
		end
		local suffix="/v"..target.version.."/"..K.FILE
		get("https://raw.githubusercontent.com/"..K.REPO..suffix,function(code,body)
			if code==200 and type(body)=="string" and #body==target.size then return accept(code,body) end
			get("https://github.com/"..K.REPO.."/releases/download"..suffix,accept)
		end)
	end
	function Up.run(install,automatic)
		if Up.busy or Up.installed or not Up.mode then return end
		if automatic and Up.mode:Get()==2 then return end
		Up.release_notes=nil
		Up.busy,Up.status,Up.target=true,"checking",nil
		Up.render()
		get("https://api.github.com/repos/"..K.REPO.."/releases/latest",function(code,body)
			if code==404 then return finish("offline") end
			if code~=200 or type(body)~="string" or #body>1000000 then return finish("network") end
			local r=decode_json(body)
			local tag=type(r)=="table" and type(r.tag_name)=="string" and r.tag_name:match("^v(.+)$")
			local v=version(tag)
			if not v or r.draft or r.prerelease then return finish("invalid") end
			if v>=version(K.VERSION) and type(r.body)=="string" then Up.release_notes=r.body end
			if v<=version(K.VERSION) then return finish("latest") end
			for _,a in ipairs(r.assets or {}) do
				if a.name==K.FILE and a.state=="uploaded" then
					local sha=type(a.digest)=="string" and a.digest:match("^sha256:(%x+)$")
					if not sha or #sha~=64 or type(a.size)~="number" or a.size<30000 or a.size>1500000 then return finish("invalid") end
					Up.target={version=tag,size=a.size,sha=sha:lower()}
					if install then return download(automatic) end
					return finish("found")
				end
			end
			finish("invalid")
		end)
	end
	function Up.tick()
		if Up.busy and Up.deadline and clock()>Up.deadline then
			Up.generation=Up.generation+1
			finish("network")
		end
		if Up.status=="deferred" and not Up.busy and not in_match() then download(true) end
	end
	local function build(view,page)
		if not page then return end
		local g=page:Create("Forge Releases",Enum.GroupSide.Right)
		if not g.Button or not g.Label then return end
		view.group=g
		view.mode=g:Combo("Forge Update Mode",{tr("ask"),tr("auto"),tr("off")},1)
		view.label=g:Label("Forge Release Status","\u{f05a}")
		view.check=g:Button("Forge Check",function() Up.run(false,false) end)
		view.notes=g:Button("Forge Notes",function() view.expanded=not view.expanded show_notes(view) end)
		view.lines={}
		for i=1,3 do view.lines[i]=g:Label("Forge note "..i) end
		view.install=g:Button("Forge Install",function() Up.run(true,false) end)
		view.reload=g:Button("Forge Reload",function()
			if not Up.busy and Engine and Engine.ReloadScriptSystem then Engine.ReloadScriptSystem() end
		end)
		pcall(function()
			view.mode:Icon("\u{f021}")
			view.check:Icon("\u{f019}")
			view.notes:Icon("\u{f15c}")
			view.install:Icon("\u{f0ab}")
			view.reload:Icon("\u{f2f1}")
		end)
		if view~=Up then link_setting(Up.mode,view.mode,false) end
		views[#views+1]=view
		Up.localize()
	end
	local ok,err=pcall(build,Up,ui.page)
	if ok and R.general and Up.mode then ok,err=pcall(build,{},R.general.page) end
	if not ok and Log and Log.Write then Log.Write("[Forge Stacker] menu "..tostring(err)) end
end

-- ===================== state =====================
local function reset_state()
	state.my_summons = { forges = {}, at = -10 }
	state.pull_traces = {}
	state.stack_summary = nil
	state.check_units, state.check_note, state.check_enabled = {}, nil, false
	state.pull_timing = {}
	state.exits = {}
	state.manual_until = setmetatable({}, {__mode="k"})
	state.manual_focus = setmetatable({}, {__mode="k"})
	state.orb_lv = { Q = 1, W = 1, E = 1 }
	state.fstack, state.fstack_on, state.fstack_note = nil, false, nil
	state.fstack_user_at, state.fstack_paths, state.fstack_scan = setmetatable({}, {__mode = "k"}), {}, {}
	state.camp_memory, state.camp_roster, state.skip_note = {}, nil, nil
	state.roster_at, state.camp_team, state.camp_minute = nil, nil, nil
	state.fstack_pick_at, state.fstack_dbg_at = 0, {}
	state.invoke_q = nil
	state.ext_farm_at, state.ext_busy_until = -99, -99
	state.fade_until = -99
	state.last_group_size = nil
	state.me = nil
	state.hero_order_at, state.deny_at, state.last_cast_at = -99, 0, -99
	state.reserved, state.born = setmetatable({}, {__mode="k"}), {}
	state.scout_at, state.forge_ms, state.now = nil, nil, nil
	R.sent_at = setmetatable({}, {__mode = "k"})
end
reset_state()

-- ===================== Invoker Pro coexistence =====================
local IVP = { "Heroes", "Hero List", "Invoker Pro" }
local function find_w(...)
	local ok, w = pcall(Menu.Find, IVP[1], IVP[2], IVP[3], ...)
	return ok and w or nil
end
-- Combo and cursor keys reserve the hero. Already assigned spirits can finish.
function H.ivp_in_combo()
	if Input.IsInputCaptured() then return false end
	R.ivp_combo = R.ivp_combo or find_w("Main Settings", "ivp_group_hero", "ivp_combo_key") or false
	R.ivp_cursor = R.ivp_cursor or find_w("Main Settings", "ivp_group_hero", "ivp_cursor_key") or false
	for _, w in ipairs({ R.ivp_combo, R.ivp_cursor }) do
		if w then
			local ok, down = pcall(w.IsDown, w)
			if ok and down == true then return true end
		end
	end
	return false
end
-- Invoker Pro's Ice Wall farm issues "ivp_farm" / "ivp_wall" / "ivp_turn" orders while it runs
function H.ext_farm_active(now)
	if now - (state.ext_farm_at or -99) < 1.5 and now >= (state.ext_farm_at or -99) then return true end
	R.ivp_farm_key = R.ivp_farm_key or find_w("Additional Settings", "ivp_group_iw_farm", "ivp_iw_farm_key") or false
	if R.ivp_farm_key and not Input.IsInputCaptured() then
		local ok, down = pcall(R.ivp_farm_key.IsDown, R.ivp_farm_key)
		if ok and down == true then return true end
	end
	return false
end

-- ===================== helpers Invoker Pro has, own copies =====================
function H.slot_names(me)
	local d = NPC.GetAbilityByIndex(me, 3)
	local f = NPC.GetAbilityByIndex(me, 4)
	return d and Ability.GetName(d) or nil, f and Ability.GetName(f) or nil
end
function H.is_invoked(me, ability_name)
	local d, f = H.slot_names(me)
	return d == ability_name or f == ability_name
end
function H.is_hero_channelling(me)
	if NPC.IsChannellingAbility(me) or NPC.GetChannellingAbility(me) ~= nil then return true end
	if NPC.HasModifier(me, "modifier_teleporting") then return true end
	for slot = 0, 5 do
		local it = NPC.GetItemByIndex(me, slot)
		if it and Ability.IsChannelling(it) then return true end
	end
	local tp = NPC.GetItemByIndex(me, 16)
	if tp and Ability.IsChannelling(tp) then return true end
	return false
end
function H.orb_levels(me)
	local lv = {}
	for k, n in pairs(K.ORBS) do
		local ab = NPC.GetAbility(me, n)
		lv[k] = ab and Ability.GetLevel(ab) or 0
	end
	return lv
end
function H.hero_disabled(me)
	return NPC.IsStunned(me) or NPC.IsSilenced(me) or NPC.HasState(me, Enum.ModifierState.MODIFIER_STATE_HEXED)
end
-- Ghost Walk may be ordered between two orb presses, before the state bit appears.
local fade_cast = {
	invoker_ghost_walk = true, item_invis_sword = true, item_silver_edge = true,
	item_glimmer_cape = true, item_shadow_amulet = true,
}
local invis_mods = {
	"modifier_invoker_ghost_walk_self", "modifier_item_invisibility_edge_windwalk",
	"modifier_item_silver_edge_windwalk", "modifier_item_glimmer_cape_fade",
	"modifier_item_shadow_amulet_fade", "modifier_rune_invis", "modifier_invisible",
	"modifier_mirana_moonlight_shadow", "modifier_smoke_of_deceit",
}
function H.note_invis(data, me, now)
	if not data.ability or (data.npc and data.npc ~= me and data.target ~= me) then return end
	local ok, name = pcall(Ability.GetName, data.ability)
	if ok and fade_cast[name] then
		state.fade_until, state.invoke_q = now + 1.25, nil
	end
end
function H.invis(me, now)
	if now < state.fade_until then return true end
	local hidden = Enum.ModifierState.MODIFIER_STATE_INVISIBLE
	if hidden and NPC.HasState(me, hidden) then return true end
	for _, name in ipairs(invis_mods) do
		if NPC.HasModifier(me, name) then return true end
	end
	if Ability.IsInAbilityPhase then
		local walk = NPC.GetAbility(me, "invoker_ghost_walk")
		if walk and Ability.IsInAbilityPhase(walk) then return true end
	end
	return false
end
function H.can_cast_action(me, id)
	local def = K.SPELLS[id]
	local ent = def and NPC.GetAbility(me, def.ability)
	if not ent then return false, nil end
	if not H.is_invoked(me, def.ability) then return false, ent end
	if H.hero_disabled(me) or H.invis(me, GameRules.GetGameTime()) then return false, ent end
	if Ability.GetCooldown(ent) > 0.05 then return false, ent end
	if NPC.GetMana(me) < Ability.GetManaCost(ent) then return false, ent end
	return true, ent
end
-- invoke: orb presses then Invoke, one step per frame; aborted when Invoker Pro starts its own sequence
function H.queue_invoke(me, id)
	local def = K.SPELLS[id]
	if not def then return false end
	local lv = state.orb_lv
	if (lv.Q or 0) < 1 or (lv.E or 0) < 1 then return false end
	local now = GameRules.GetGameTime()
	if now < (state.ext_busy_until or -99) or H.hero_disabled(me) or H.invis(me, now) then return false end
	local inv_ab = NPC.GetAbility(me, "invoker_invoke")
	if not inv_ab or Ability.GetCooldown(inv_ab) > 0.05 then return false end
	if NPC.GetMana(me) < (Ability.GetManaCost(inv_ab) or 0) then return false end
	state.invoke_q = { ability = def.ability, presses = def.recipe, idx = 1, next_at = now, started = now, sent_at = nil }
	H.tick_invoke(me, now)
	return true
end
function H.tick_invoke(me, now)
	local q = state.invoke_q
	if not q then return end
	if H.invis(me, now) or now - q.started > 1.5 or now < q.started - 0.1 or (not q.sent_at and now < (state.ext_busy_until or -99)) then
		state.invoke_q = nil
		return
	end
	if q.sent_at then
		if H.is_invoked(me, q.ability) or now - q.sent_at > 0.6 then state.invoke_q = nil end
		return
	end
	if now < q.next_at then return end
	if q.idx <= #q.presses then
		local ab = NPC.GetAbility(me, K.ORBS[q.presses[q.idx]])
		if not ab or Ability.GetLevel(ab) <= 0 then state.invoke_q = nil return end
		Ability.CastNoTarget(ab, false, true, true, K.ID)
		q.idx = q.idx + 1
		q.next_at = now + 0.042
		return
	end
	-- On clients which expose orb instances, wait for the recipe to arrive before Invoke.
	local quas, exort, wex = 0, 0, 0
	if NPC.GetModifiers and Modifier and Modifier.GetName then
		for _, m in ipairs(NPC.GetModifiers(me) or {}) do
			local name = Modifier.GetName(m)
			if name == "modifier_invoker_quas_instance" then quas = quas + 1
			elseif name == "modifier_invoker_exort_instance" then exort = exort + 1
			elseif name == "modifier_invoker_wex_instance" then wex = wex + 1 end
		end
	end
	if quas + exort + wex > 0 and (quas ~= 1 or exort ~= 2 or wex ~= 0) then
		if now - q.next_at > H.latency() + 0.16 then
			state.invoke_q = nil
			H.fstack_dbg("recipe", "waiting for EEQ: retrying orb sequence", 2)
		end
		return
	end
	local inv_ab = NPC.GetAbility(me, "invoker_invoke")
	if not inv_ab or Ability.GetCooldown(inv_ab) > 0.05 then state.invoke_q = nil return end
	Ability.CastNoTarget(inv_ab, false, true, true, K.ID)
	q.sent_at = now
end
function H.farm_camp_visibility(camp_pos, camp_box)
	if not FogOfWar or type(FogOfWar.IsPointVisible) ~= "function" or not camp_pos then
		return nil, false, nil
	end
	local cz = (camp_pos.z or 128) + 24
	if FogOfWar.IsPointVisible(Vector(camp_pos.x, camp_pos.y, cz)) ~= true then
		return false, false, camp_pos
	end
	local pts = {}
	if camp_box and camp_box.min and camp_box.max then
		local x0, x1 = camp_box.min.x, camp_box.max.x
		local y0, y1 = camp_box.min.y, camp_box.max.y
		local ix0, ix1 = x0 + (x1 - x0) * 0.12, x0 + (x1 - x0) * 0.88
		local iy0, iy1 = y0 + (y1 - y0) * 0.12, y0 + (y1 - y0) * 0.88
		pts[1] = Vector(ix0, iy0, H.ground_z(ix0, iy0, camp_pos.z) + 24)
		pts[2] = Vector(ix1, iy0, H.ground_z(ix1, iy0, camp_pos.z) + 24)
		pts[3] = Vector(ix0, iy1, H.ground_z(ix0, iy1, camp_pos.z) + 24)
		pts[4] = Vector(ix1, iy1, H.ground_z(ix1, iy1, camp_pos.z) + 24)
		local mx,my = (x0+x1)*0.5,(y0+y1)*0.5
		pts[5] = Vector(mx, iy0, H.ground_z(mx, iy0, camp_pos.z) + 24)
		pts[6] = Vector(mx, iy1, H.ground_z(mx, iy1, camp_pos.z) + 24)
		pts[7] = Vector(ix0, my, H.ground_z(ix0, my, camp_pos.z) + 24)
		pts[8] = Vector(ix1, my, H.ground_z(ix1, my, camp_pos.z) + 24)
	else
		for i=0,7 do
			local a=i*math.pi/4
			pts[i+1]=Vector(camp_pos.x+220*math.cos(a),camp_pos.y+220*math.sin(a),cz)
		end
	end
	for _, pt in ipairs(pts) do
		if FogOfWar.IsPointVisible(pt) ~= true then return true, false, pt end
	end
	return true, true, nil
end

-- Reserve an idle spirit only during staging. Never interrupt a pull with HOLD.
function H.fstack_claim(player, fs, driven, tta, now)
	for _, f in ipairs(driven) do
		local st = fs.fst[f]
		local c=fs.camps[fs.assign[f]]
		local idle_ok = not st and tta > 0 and c and not H.fstack_in_box(c,Entity.GetAbsOrigin(f))
		if idle_ok and not NPC.IsRunning(f) and not NPC.IsAttacking(f) and now - (fs.ord_at[f] or -99) >= 2.0 then
			H.fstack_order(player, f, Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION, nil, Entity.GetAbsOrigin(f))
			fs.ord_at[f] = now
		end
	end
end

function H.clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end

function H.dist2d(a, b)
	if not a or not b then return 999999 end
	local dx, dy = a.x - b.x, a.y - b.y
	return math.sqrt(dx * dx + dy * dy)
end

function H.norm2d(x, y)
	local l = math.sqrt(x * x + y * y)
	if l < 0.0001 then return 0, 0, 0 end
	return x / l, y / l, l
end

function H.farm_point_in_box(pt, box, pad)
	if not box or not box.min or not box.max then return false end
	local p = pad or 0
	return pt.x >= (box.min.x - p) and pt.x <= (box.max.x + p)
		and pt.y >= (box.min.y - p) and pt.y <= (box.max.y + p)
end

local function owned_spirit(me, u)
	if not me or not u or u == me or not Entity.IsNPC(u) or not Entity.IsAlive(u) or Entity.IsDormant(u) then
		return false
	end
	if NPC.GetUnitName(u) ~= "npc_dota_invoker_forged_spirit" then
		return false
	end
	if Entity.GetTeamNum(u) ~= Entity.GetTeamNum(me) then return false end
	local owner, player = Entity.GetOwner(u), Players.GetLocal()
	if owner == me or (player and owner == player) then return true end
	owner = Entity.RecursiveGetOwner(u)
	return owner == me or (player and owner == player)
end

-- A cached entity can have expired between the last scan and this frame.
function H.is_my_forge(me, u)
	local ok, owned = pcall(owned_spirit, me, u)
	return ok and owned
end

-- A player can focus an enemy hero without ever starting a stack.
-- Do not let a spread move or a last-hit order replace that attack.
local function enemy_hero(me, target)
	return Entity.IsNPC(target) and Entity.IsHero(target) and Entity.IsAlive(target)
		and not Entity.IsSameTeam(me, target)
end

local function focus_active(f, now)
	local focus = state.manual_focus[f]
	if not focus then return false end
	if now < focus.until_at then
		local ok, alive = pcall(enemy_hero, state.me, focus.target)
		if ok and alive then return true end
	end
	state.manual_focus[f] = nil
	return false
end

function H.forge_attack_range(me, f)
	local r = (NPC.GetAttackRange(f) or 0) + (NPC.GetAttackRangeBonus(f) or 0)
	if r < 250 then
		local ql = H.clamp((state.orb_lv and state.orb_lv.Q) or 1, 1, 9)
		r = 250 + 55 * ql
	end
	return r
end

function H.refresh_my_summons(me, now, force)
	if not force and (now - (state.my_summons.at or 0) < (now - state.last_cast_at < 0.85 and 0.05 or 0.25)) then return end
	state.my_summons.at = now
	local forges, born = {}, {}
	for _, u in ipairs(NPCs.GetAll() or {}) do
		if H.is_my_forge(me, u) then
			forges[#forges + 1] = u
			born[u] = state.born[u] or (now - state.last_cast_at < 1 and state.last_cast_at or now)
			state.forge_ms = H.forge_speed(u)
		end
	end
	-- The roster is a discovery source. An assigned, still verifiable unit
	-- remains controllable during gaps in that roster.
	local fs = state.fstack
	if fs and fs.confirmed then
		for u,k in pairs(fs.assign) do
			if not born[u] and H.is_my_forge(me, u) then
				forges[#forges + 1] = u
				born[u] = state.born[u] or now
				H.fstack_dbg("roster"..k, "camp "..k.." retained live spirit missing from scan", 10)
			end
		end
	end
	state.my_summons.forges, state.born = forges, born
end

function H.ground_z(x, y, fallback_z)
	if World and World.GetGroundZ then
		local z = World.GetGroundZ(x, y)
		if type(z) == "number" and z > -4000 and z < 4000 then
			return z
		end
	end
	return fallback_z or 128
end

-- ===================== Status for the standalone binds_panel.lua =====================
function H.clear_binds_panel_status()
	if not _G then return end
	_G.__binds_panel_forge_key = nil
	if type(_G.__binds_panel_extra) == "table" then _G.__binds_panel_extra["invoker_pro"] = nil end
end

-- This key lives outside Invoker Pro's own list of hero binds. Keep it
-- configurable in the menu but inactive on every other hero.
function H.sync_forge_bind(me)
	local invoker = me ~= nil and NPC.GetUnitName(me) == K.HERO_NAME
	local mode = invoker and "invoker" or (me and "other" or "menu")
	if R.bind_hero ~= mode then
		local b = ui.forge_stack_key
		if b then
			if b.ShowInBindIsland then b:ShowInBindIsland(invoker) end
			if b.Disabled then b:Disabled(mode == "other") end
			if not invoker and b.SetToggled then b:SetToggled(false) end
		end
		if R.general then pcall(function() R.general.forge_stack_key:Disabled(mode=="other") end) end
		R.bind_hero = mode
		if not invoker then H.clear_binds_panel_status() end
	end
	return invoker
end

-- A second verification may finish several seconds later than the first.
-- Keep both verdicts tied to this spawn and to the actual assigned camps.
function H.stack_summary_line()
	local s=state.stack_summary
	if not s or not state.now or state.now>=s.until_at then return end
	local total,confirmed,notes=0,0,{}
	for k=1,3 do
		local verdict=s[k]
		if verdict then
			total=total+1
			if verdict=="confirmed" then
				confirmed=confirmed+1
			else
				local pending=verdict=="pending" and state.now<s.deadline
				local key=verdict=="failed" and "ivp_fs_missed" or pending and "ivp_fs_pending" or "ivp_fs_unknown"
				notes[#notes+1]=string.format(L(key),"#"..k)
			end
		end
	end
	if total<2 then return end
	local line=string.format(L("ivp_fs_total"),confirmed,total)
	return #notes>0 and line.." · "..table.concat(notes," · ") or line
end

function H.status_line()
	local summary=state.check_enabled and H.stack_summary_line()
	if summary then return summary end
	local result = state.check_note
	if state.check_enabled and result and state.now and state.now < result.until_at then
		return string.format(L(result.key),result.k)
	end
	if state.check_enabled then
		local _,t = next(state.check_units)
		if t then return string.format(L("ivp_fs_verify"),t.k) end
	end
	local note = state.skip_note
	if note and state.now and state.now < note.until_at and note.record.clear
		and state.camp_minute == note.record.minute and (state.fstack_on or state.fstack or ui.fstack_auto:Get()) then
		return string.format(L("ivp_fs_skip"),note.label,note.record.minute + 1)
	end
	if state.fstack and state.fstack.status_txt then return state.fstack.status_txt end
	if state.fstack_note and os.clock() - state.fstack_note.at < 0.6 then return state.fstack_note.text end
end

-- The manual toggle is independent of auto stacking and of the widget's raw toggle bit.
function H.publish_binds_panel_status()
	if not (_G and _G.__binds_panel_loaded) then return end
	local key = _G.__binds_panel_forge_key or {}
	key.on, key.at = state.fstack_on == true, os.clock()
	_G.__binds_panel_forge_key = key
	_G.__binds_panel_extra = _G.__binds_panel_extra or {}
	local st = H.status_line()
	_G.__binds_panel_extra["invoker_pro"] = st and { text = st, at = os.clock(), hero = K.HERO_NAME } or nil
end

-- ===================== Forged Spirit auto-stacker =====================
H.FORGE_MS_DEFAULT = 320

function H.dota_clock(now)
	local t = (GameRules and GameRules.GetDOTATime and GameRules.GetDOTATime(false, false))
	if type(t) ~= "number" then
		t = math.max(0, now - ((GameRules and GameRules.GetGameStartTime and GameRules.GetGameStartTime()) or 0))
	end
	return t
end

function H.fstack_list_camps()
	local out = {}
	local function add(p, box, camp)
		if not p or (math.abs(p.x) <= 1 and math.abs(p.y) <= 1) then return end
		for _, c in ipairs(out) do
			if H.dist2d(c.pos, p) < 220 then
				if not c.box and box then c.box = box end
				if camp then c.team, c.spawner = Entity.GetTeamNum(camp), camp end
				return
			end
		end
		local c = { pos = Vector(p.x, p.y, p.z or 128), box = box, spawner = camp, team = camp and Entity.GetTeamNum(camp) }
		c.key = H.fstack_camp_key(c)
		out[#out + 1] = c
	end
	local function box_center(box)
		if box and box.min and box.max then
			return Vector((box.min.x + box.max.x) * 0.5, (box.min.y + box.max.y) * 0.5, box.min.z or 128)
		end
		return nil
	end
	if JungleCampsManager and type(JungleCampsManager.camps) == "table" then
		for _, jc in ipairs(JungleCampsManager.camps) do
			local p = jc.position_
			if not p or (math.abs(p.x) <= 1 and math.abs(p.y) <= 1) then p = box_center(jc.box) end
			add(p, jc.box)
		end
	end
	if Camps and Camps.GetAll then
		for _, camp in ipairs(Camps.GetAll() or {}) do
			local box = Camp and Camp.GetCampBox and Camp.GetCampBox(camp) or nil
			local p = Entity.GetAbsOrigin(camp)
			if not p or (math.abs(p.x) <= 1 and math.abs(p.y) <= 1) then p = box_center(box) end
			add(p, box, camp)
		end
	end
	return out
end

function H.fstack_enemy_near(me, r)
	if not r or r <= 0 then return false end
	local mp = Entity.GetAbsOrigin(me)
	local team = Entity.GetTeamNum(me)
	for _, h in ipairs(Heroes.GetAll() or {}) do
		if h ~= me and Entity.GetTeamNum(h) ~= team and Entity.IsAlive(h) and not Entity.IsDormant(h) and not NPC.IsIllusion(h) then
			local hp = Entity.GetAbsOrigin(h)
			if hp and H.dist2d(hp, mp) <= r then return true end
		end
	end
	return false
end

function H.fstack_order(player, f, order, target, pos)
	Player.PrepareUnitOrders(player, order, target, pos, nil, Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, f, false, false, true, false, K.ID, false)
end

function H.fstack_camp_key(c)
	return math.floor(c.pos.x / 50 + 0.5) * 100000 + math.floor(c.pos.y / 50 + 0.5)
end

-- debug.log is cleared on client restart. Persist only pull evidence, never
-- player identifiers or other scripts' messages. Keep disk I/O off the pull.
local history_events = {
	assign=true, reroute=true, hit=true, retry=true, shot=true, missing=true,
	trace=true, blocker=true, finish=true, fogroute=true, after=true, recheck=true,
}
local history = {}
local function write_history(batch)
	local dir = Engine.GetCheatDirectory()
	if not dir or dir=="" then return false end
	local path = dir:gsub("\\","/"):gsub("/+$","").."/ivp_forge_history.log"
	local limit,mode = 256*1024,"ab"
	if not history.size or history.size+#batch>limit then
		local file=io.open(path,"rb")
		local data=""
		if file then
			local chunk,err=file:read(limit)
			file:close()
			if err then return false end
			data=chunk or ""
		end
		history.size=#data
		if history.size+#batch>limit then
			local tail=data:sub(limit//2):gsub("^[^\n]*\n","")
			batch=tail..batch
			history.size,mode=0,"wb"
		end
	end
	local file=io.open(path,mode)
	if not file then return false end
	local written=file:write(batch)
	local closed=file:close()
	if not written or not closed then return false end
	history.size=history.size+#batch
	return true
end
local function flush_history()
	if #history==0 then return end
	local ok,saved=pcall(write_history,table.concat(history))
	for i=#history,1,-1 do history[i]=nil end
	if not ok or not saved then
		history.disabled=true
		if Log and Log.Write then Log.Write("[Forge Stacker] local history unavailable") end
	end
end

-- Forge stacker events in debug.log (picks, re-picks, casts, spawn checks); each kind at most every `every` s (1)
function H.fstack_dbg(kind, msg, every)
	if not Log or type(Log.Write) ~= "function" then return end
	local now = GameRules.GetGameTime()
	state.fstack_dbg_at = state.fstack_dbg_at or {}
	local last = state.fstack_dbg_at[kind]
	if last and now >= last and now - last < (every or 1.0) then return end
	state.fstack_dbg_at[kind] = now
	local c = math.max(0, H.dota_clock(now))
	local line=string.format("[Invoker Pro forge %d:%04.1f] %s", math.floor(c / 60), c % 60, msg)
	Log.Write(line)
	if history.disabled or not history_events[kind:match("^%a+")] or #history>=96
		or not (Engine and Engine.GetCheatDirectory and io and io.open) then return end
	local ok,stamp=pcall(os.date,"%Y-%m-%d %H:%M:%S")
	local team=state.fstack and state.fstack.team or state.camp_team
	history[#history+1]=string.format("%s v%s %s %s\n",ok and stamp or "-",K.VERSION,
		team==3 and "Dire" or (team==2 and "Radiant" or "-"),line)
end

-- a status line for the binds panel while no stack is running (first spawn, empty camps)
function H.fstack_note(txt)
	state.fstack_note = txt and { text = txt, at = os.clock() } or nil
end

-- Map anchors come from npc_dota_neutral_spawner.VolumeName on the local dota map.
-- They label the live camp, never replace its spawn box or its current position.
local CAMP_SIDE = {
	{ -4824, 3915, 3, 2, 1 }, -- evil_1
	{ -4228, 8140, 3, 0, 11 }, -- evil_11
	{ 2016, 7896, 3, 1, 12 }, -- evil_12
	{ 8430, 1263, 3, 0, 13 }, -- evil_13
	{ 336, 7696, 3, 1, 14 }, -- evil_14
	{ -2596, 3850, 3, 1, 15 }, -- evil_15
	{ -3911, 4829, 3, 0, 2 }, -- evil_2
	{ -6408, 7816, 3, 1, 20 }, -- evil_20
	{ 1224, 4176, 3, 1, 4 }, -- evil_4
	{ 1064, 2580, 3, 2, 5 }, -- evil_5
	{ -852, 4940, 3, 1, 6 }, -- evil_6
	{ 7928, -120, 3, 2, 7 }, -- evil_7
	{ 4352, 48, 3, 3, 8 }, -- evil_8
	{ 3392, -1408, 3, 1, 9 }, -- evil_9
	{ 3978, -5027, 2, 0, 1 }, -- good_1
	{ -720, -7696, 2, 1, 11 }, -- good_11
	{ -2415, -8402, 2, 1, 12 }, -- good_12
	{ -8313, -553, 2, 2, 13 }, -- good_13
	{ 4520, -8336, 2, 0, 14 }, -- good_14
	{ 1922, -3975, 2, 1, 15 }, -- good_15
	{ -8023, -1838, 2, 0, 16 }, -- good_16
	{ 4649, -3699, 2, 2, 2 }, -- good_2
	{ 6712, -7632, 2, 1, 20 }, -- good_20
	{ 186, -5197, 2, 1, 4 }, -- good_4
	{ -1454, -3356, 2, 2, 5 }, -- good_5
	{ -4013, 992, 2, 1, 7 }, -- good_7
	{ -5024, -96, 2, 3, 8 }, -- good_8
	{ -1983, -4815, 2, 1, 9 }, -- good_9
}
function H.camp_side(c)
	local nearest, limit = nil, 520 * 520
	for _, anchor in ipairs(CAMP_SIDE) do
		local d = (c.pos.x - anchor[1])^2 + (c.pos.y - anchor[2])^2
		if d < limit then nearest, limit = anchor, d end
	end
	if nearest then return nearest[3], nearest[4], nearest end
	-- On unfamiliar maps prefer explicit ownership. Do not assign ambiguous river camps.
	if c.team == 2 or c.team == 3 then return c.team end
	local diagonal = c.pos.x + c.pos.y
	if math.abs(diagonal) > 1600 then return diagonal < 0 and 2 or 3 end
end

local function live_neutral(u)
	return u and Entity.IsNPC(u) and Entity.IsAlive(u) and not Entity.IsDormant(u)
		and Entity.GetTeamNum(u) == 4 and NPC.IsNeutral(u) and not NPC.IsWaitingToSpawn(u)
end

function H.neutrals(pos, r, team)
	local out = {}
	-- Some clients exclude the neutral team from TEAM_ENEMY.
	local scanned,units = pcall(NPCs.InRadius,pos, r, team, Enum.TeamType.TEAM_BOTH or Enum.TeamType.TEAM_ENEMY, false, true)
	if not scanned or type(units)~="table" then return out,false end
	local reliable=true
	for _, u in ipairs(units) do
		local ok, live = pcall(live_neutral,u)
		if not ok then reliable=false end
		if ok and live then out[#out + 1] = u end
	end
	return out,reliable
end

-- A neutral from a neighbouring pull can pass through an empty spawn.
function H.belongs_to_camp(u, c)
	local lookup = JungleCampsManager and JungleCampsManager.get_camp_by_creep
	if not lookup then return true end
	local ok, home = pcall(lookup, JungleCampsManager, u)
	if not ok or not home or not home.position_ then return true end
	local p = home.position_
	return (math.abs(p.x) < 1 and math.abs(p.y) < 1) or H.dist2d(c.pos, p) <= 380
end

-- The two camp APIs can report a different origin for the same spawn box.
-- Use the map anchor for memory, retaining the live geometry for orders.
function H.camp_record(c, clock)
	if not c.anchor then c.side,c.kind,c.anchor = H.camp_side(c) end
	local key = c.anchor or c.key
	local minute = math.floor(clock / 60)
	local e = state.camp_memory[key]
	if not e or e.minute ~= minute then
		e = {minute=minute}
		state.camp_memory[key] = e
	end
	return e
end

function H.skip_clear(c, clock, now)
	local e = H.camp_record(c,clock)
	if not e.clear or e.noted then return end
	e.noted = true
	local a = c.anchor
	local label = string.format("(%.0f, %.0f)",c.pos.x,c.pos.y)
	if a then
		local names = R.lang=="ru" and {"Свет","Тьма"} or {"Radiant","Dire"}
		label = names[a[3]-1].." "..a[5]
	end
	state.skip_note = {record=e, label=label, until_at=now+2.0}
	H.fstack_dbg("skip"..c.key, string.format("skip (%.0f,%.0f) until %d:00, %s",c.pos.x,c.pos.y,e.minute+1,e.clear))
end

-- Cross-check a negative radius scan once before abandoning a route.
-- Only visible, living neutrals count. An unavailable roster proves nothing.
local function confirm_absence(c,e)
	local ok,roster=pcall(NPCs.GetAll)
	if not ok or type(roster)~="table" then return nil end
	for _,u in ipairs(roster) do
		local valid,alive=pcall(live_neutral,u)
		if valid and alive then
			local pos=Entity.GetAbsOrigin(u)
			if pos and ((e.units and e.units[u]) or H.dist2d(c.pos,pos)<630
				or H.farm_point_in_box(pos,c.box,70)) and H.belongs_to_camp(u,c) then
				return false
			end
		end
	end
	return true
end

-- Misses last for the next pull only. They are separate from "camp cleared":
-- a failed pull normally leaves a large live pack in the box.
function H.stack_result(t, e, result, now)
	e.recheck = nil
	local s=state.stack_summary
	if s and t.spawn==s.spawn and s[t.k] then
		s[t.k],s.until_at=result,now+4
		for k=1,3 do
			if s[k]=="pending" then s.until_at=math.max(s.until_at,s.deadline+1.5) end
		end
	end
	if result == "failed" then
		e.missed = true
		state.fstack_pick_at = -99
		if state.fstack and not state.fstack.committed then state.fstack.repick_at = -99 end
	elseif result == "unsure" then
		e.recheck = {known=t.known, k=t.k, c=t.c, before=t.before, spawn=t.spawn}
	end
	local note=state.check_note
	if result=="failed" or not note or note.until_at<=now or note.key~="ivp_fs_failed" then
		state.check_note={key="ivp_fs_"..result,k=t.k,until_at=now+2.6}
	end
end

-- A short-lived spirit may expire before making it back. The next clear
-- view can still resolve the result before the next approach.
function H.check_returned_pack(e, live, full, reliable, clock, now)
	local t=e.recheck
	if not t or not reliable or clock%60>49 then return end
	local old,fresh=0,0
	for u in pairs(live) do
		if t.known[u] then old=old+1
		elseif H.fstack_in_box(t.c,Entity.GetAbsOrigin(u)) then fresh=fresh+1 end
	end
	if old==0 or (not full and (old+fresh<t.before or not select(2,H.farm_camp_visibility(t.c.pos,nil)))) then
		t.sample=nil
		return
	end
	local result=fresh>0 and "confirmed" or "failed"
	if t.sample~=result or now-(t.last or -99)>0.55 then t.sample,t.since=result,now end
	t.last=now
	if now-t.since>=0.38 then
		H.stack_result(t,e,result,now)
		H.fstack_dbg("recheck"..t.c.key,string.format("late check (%.0f,%.0f) %s old=%d new=%d",
			t.c.pos.x,t.c.pos.y,result,old,fresh))
	end
end

function H.fstack_camp_has_creeps(me, c, clock, background, on_site)
	local now = GameRules.GetGameTime()
	local e = H.camp_record(c,clock)
	c.visible,c.pending,c.known_live = false,false,false
	local center,full = H.farm_camp_visibility(c.pos,c.box)
	-- Team metadata may describe a previous spawn even on a rising edge.
	-- Keep an unseen camp eligible until a full observation or tracked deaths.
	local reliable=false
	if not background or center or e.killed_at then
		local live
		local units,ok=H.neutrals(c.pos,900,Entity.GetTeamNum(me))
		reliable=ok==true
		for _,u in ipairs(units) do
			local up = Entity.GetAbsOrigin(u)
			if not up then reliable=false end
			if up and (H.dist2d(c.pos,up)<630 or H.farm_point_in_box(up,c.box,70)
				or (e.units and e.units[u])) and H.belongs_to_camp(u,c) then
				live = live or {}
				live[u] = true
			end
		end
		if live then
			if e.recheck then H.check_returned_pack(e,live,full,reliable,clock,now) end
			e.clear,e.pending_at,e.killed_at,e.noted = nil,nil,nil,nil
			e.seen = now
			-- Do not drop a living pack member on a missed scan.
			if full and reliable then e.units,e.full_at=e.units or {},now end
			if e.units then for u in pairs(live) do e.units[u]=true end end
			c.visible,c.empty,c.known_live = true,nil,true
			return true
		end
	end
	if e.clear then return false end
	c.empty=nil
	c.known_live = e.seen ~= nil
	if clock % 60 < 1.20 then return true end
	if e.killed_at and now - e.killed_at >= 0.30 and reliable then
		e.clear = "last tracked neutral killed"
	elseif full and reliable then
		-- Short glimpses and temporarily pulled packs do not prove a clear.
		local reported=false
		if c.spawner and Camp and type(Camp.IsKnownClear)=="function" then
			local ok,clear=pcall(Camp.IsKnownClear,c.spawner)
			reported=ok and clear==true
		end
		if not e.pending_at or now-(e.sample_at or -99)>0.42 then
			e.pending_at,e.samples,e.sample_at,e.reported=now,1,now,reported
		elseif now-e.sample_at>=0.10 then
			e.samples,e.sample_at,e.reported=e.samples+1,now,e.reported and reported
		end
		local age=now-e.pending_at
		local recent=e.seen and now-e.seen<4.5
		-- An assigned spirit already on site can check the visible camp
		-- twice and still have time to reach a replacement before the hit.
		local checked=on_site and not recent and age>=0.18 and e.samples>=2
		if checked or (e.samples>=3 and ((e.reported and age>=0.35) or (not recent and age>=0.70))) then
			local absent=confirm_absence(c,e)
			if absent then
				e.clear = e.reported and "team clear under vision" or "empty under vision"
			else
				e.pending_at=nil
				if absent==false then e.seen,c.visible,c.known_live=now,true,true end
			end
		elseif recent and not e.reported then
			e.pending_at=nil
		end
	else
		e.pending_at = nil
	end
	if e.clear then
		e.recheck=nil
		e.pending_at,e.units,e.killed_at = nil,nil,nil
		c.known_live = false
		return false
	end
	c.pending = e.pending_at ~= nil or e.killed_at ~= nil
	return true
end

-- Observe independently of the key, combo, hero life and the route planner.
-- No pathfinding, casts, unit orders or UI messages from this pass.
function H.scout_camps(me,now)
	local clock,team = H.dota_clock(now),Entity.GetTeamNum(me)
	local minute = math.floor(clock/60)
	if team ~= state.camp_team or (state.camp_minute and minute < state.camp_minute) then
		state.camp_memory,state.camp_roster,state.roster_at = {},nil,nil
		state.pull_traces,state.check_units,state.check_note = {},{},nil
		state.stack_summary=nil
		state.camp_team,state.skip_note = team,nil
	end
	if minute ~= state.camp_minute then
		state.camp_minute,state.skip_note,state.scout_at = minute,nil,nil
	end
	if clock < 60 or now < (state.scout_at or 0) then return end
	state.scout_at = now + 0.25
	if not state.camp_roster or now >= (state.roster_at or 0) then
		state.camp_roster,state.roster_at = H.fstack_list_camps(),now+1
	end
	for _,c in ipairs(state.camp_roster) do H.fstack_camp_has_creeps(me,c,clock,true) end
end

function script.OnEntityKilled(data)
	if not state.me or not data or not data.target then return end
	local now = GameRules.GetGameTime()
	for _,e in pairs(state.camp_memory) do
		if e.minute == state.camp_minute and e.units and e.units[data.target] then
			e.units[data.target] = nil
			if not next(e.units) and now - e.full_at <= 4 then
				e.killed_at = now
				state.scout_at = nil
			end
		end
	end
end

function H.latency()
	local rtt = NetChannel and NetChannel.GetAvgLatency and NetChannel.GetAvgLatency() or 0.08
	return H.clamp(rtt, 0, 0.35)
end

function H.forge_speed(f)
	local ms = f and NPC.GetMoveSpeed(f) or state.forge_ms or H.FORGE_MS_DEFAULT
	if ms < 150 or ms > 550 then ms = H.FORGE_MS_DEFAULT end
	return ms
end

function H.shot_lead(f, distance)
	local anim = f and NPC.GetAttackAnimPoint and NPC.GetAttackAnimPoint(f) or 0.20
	local proj = f and NPC.GetAttackProjectileSpeed and NPC.GetAttackProjectileSpeed(f) or 1000
	if not proj or proj < 200 then proj = 1000 end
	return H.clamp(anim, 0.10, 0.6) + math.min(distance, 720) / proj + H.latency() + 0.10
end

function H.can_deny(a, victim)
	if not a or a == victim or not Entity.IsAlive(a) or NPC.IsStunned(a) then return false end
	local disarmed = Enum.ModifierState.MODIFIER_STATE_DISARMED
	if disarmed and NPC.HasState(a, disarmed) then return false end
	local range = (NPC.GetAttackRange(a) or 0) + (NPC.GetAttackRangeBonus(a) or 0)
	if H.dist2d(Entity.GetAbsOrigin(a), Entity.GetAbsOrigin(victim)) > range - 12 then return false end
	local damage = NPC.GetTrueDamage and NPC.GetTrueDamage(a) or 0
	local mult = NPC.GetArmorDamageMultiplier and NPC.GetArmorDamageMultiplier(victim) or 0.72
	local regen = NPC.GetHealthRegen and NPC.GetHealthRegen(victim) or 0
	return damage > 0 and Entity.GetHealth(victim) + math.max(0, regen) + 1 <= damage * mult
end

-- Never interrupt a pull, a recent player order or a hero's cast. Only take a last hit in range.
function H.deny_forges(me, now)
	if not ui.deny:Get() or now < state.deny_at or state.invoke_q or Input.IsInputCaptured() then return end
	state.deny_at = now + 0.12
	local spirits = state.my_summons.forges
	local function free(u)
		return H.is_my_forge(me, u) and now - (state.fstack_user_at[u] or -99) >= 12
			and now > (state.manual_until[u] or -99)
			and now > (state.reserved[u] or -99)
	end
	local player = Players.GetLocal()
	if not player then return end
	for _, weak in ipairs(spirits) do
		if free(weak) and Entity.GetHealth(weak) < Entity.GetMaxHealth(weak) * 0.50
			and not NPC.HasState(weak, Enum.ModifierState.MODIFIER_STATE_ATTACK_IMMUNE)
			and not NPC.HasState(weak, Enum.ModifierState.MODIFIER_STATE_INVULNERABLE)
			and not (Enum.ModifierState.MODIFIER_STATE_SPECIALLY_UNDENIABLE and NPC.HasState(weak, Enum.ModifierState.MODIFIER_STATE_SPECIALLY_UNDENIABLE)) then
			local attacker
			for _, other in ipairs(spirits) do
				if free(other) and H.can_deny(other, weak) then attacker = other break end
			end
			if not attacker and ui.deny_hero:Get() and now - state.last_cast_at > 1.5 and now - state.hero_order_at > 1.5
				and not (Player.GetActiveAbility and Player.GetActiveAbility(player))
				and now > state.ext_busy_until and not NPC.IsRunning(me) and not NPC.IsAttacking(me)
				and not H.is_hero_channelling(me) and not H.hero_disabled(me)
				and not H.invis(me, now)
				and H.can_deny(me, weak) then attacker = me end
			if attacker then
				Player.AttackTarget(player, attacker, weak, false, true, false, K.ID, false)
				state.deny_at = now + 1.05
				H.fstack_dbg("deny", string.format("deny order by %s, target %d HP", attacker == me and "Invoker" or "forge", Entity.GetHealth(weak)))
				return
			end
		end
	end
end


-- walking distance from p to camp c along the GridNav path (cached 3s / 200u of movement); nil when unknown
function H.fstack_path_len(p, c, now)
	if not (GridNav and type(GridNav.BuildPath) == "function" and type(GridNav.CreateNpcMap) == "function"
		and type(GridNav.ReleaseNpcMap) == "function") then
		return nil
	end
	state.fstack_paths = state.fstack_paths or {}
	local key = c.key or H.fstack_camp_key(c)
	local pc = state.fstack_paths[key]
	if pc and math.abs(now - pc.at) < (pc.blocked and 0.8 or 3.0) and H.dist2d(pc.from, p) < 200 then return pc.len,pc.blocked end
	local len,blocked
	local okm, npc_map = pcall(GridNav.CreateNpcMap, state.me and {state.me} or nil, true)
	if okm and npc_map then
		local ok, path = pcall(GridNav.BuildPath, p, c.pos, false, npc_map)
		pcall(GridNav.ReleaseNpcMap, npc_map)
		local function measure(points)
			if type(points)~="table" or #points==0 then return end
			local a,b=points[1],points[#points]
			if not a.x or not b.x then return end
			if H.dist2d(a,c.pos)<H.dist2d(b,c.pos) then a,b=b,a end
			if H.dist2d(b,c.pos)>300 then return end
			local distance=H.dist2d(p,a)+H.dist2d(b,c.pos)
			for i=2,#points do distance=distance+H.dist2d(points[i-1],points[i]) end
			return distance
		end
		if ok then len=measure(path) end
		if not len and H.dist2d(p,c.pos)>350 then
			-- A temporary unit standing at the destination can block this
			-- query. Retry the terrain path before rejecting the route.
			local valid,terrain=pcall(GridNav.BuildPath,p,c.pos,false)
			if valid then len=measure(terrain) end
			blocked=not len and ((ok and type(path)=="table") or (valid and type(terrain)=="table"))
		end
	end
	state.fstack_paths[key] = { from = Vector(p.x, p.y, p.z or 0), len = len, blocked = blocked, at = now }
	return len,blocked
end

-- camps to stack around ref, nearest first: own jungle only (option), never a camp known to be empty until :00.
-- by_path: ranked by walking distance from ref, a long detour (cliff / tree wall in between) is not "near".
-- Returns the list (each camp gets walk_d) and how many camps are in range before the empty ones are dropped.
function H.fstack_pick_camps(me, ref, max_d, clock, now, by_path, cursor)
	local own_only = ui.fstack_own_only == nil or ui.fstack_own_only:Get()
	local list, n_near, cleared, pending, skipped = {}, 0, {}, 0, 0
	for _, c in ipairs(H.fstack_list_camps()) do
		local d = H.dist2d(ref, c.pos)
		c.side, c.kind, c.anchor = H.camp_side(c)
		local side, kind = c.side, c.kind
		c.distance = d
		if d <= max_d and (not own_only or side == Entity.GetTeamNum(me)) then
			n_near = n_near + 1
			local stocked=H.fstack_camp_has_creeps(me,c,clock)
			if not cursor and H.camp_record(c,clock).missed then
				skipped=skipped+1
			elseif stocked and not c.pending then
				c.walk_d = d
				list[#list + 1] = c
			elseif not c.pending then
				cleared[#cleared+1] = c
			else
				pending=pending+1
			end
		end
	end
	table.sort(list, function(a, b) return a.walk_d < b.walk_d end)
	if by_path and now then
		for i = 1, #list do
			local pl,blocked = H.fstack_path_len(ref, list[i], now)
			list[i].blocked = blocked
			if pl and pl > list[i].walk_d then list[i].walk_d = pl end
			local c = list[i]
			c.score = c.walk_d - (c.visible and 240 or (c.known_live and 150 or 0)) + (c.kind == 0 and 160 or 0)
			if c.kind == 3 and state.orb_lv.Q < 4 then c.score = c.score + 700 end
		end
		table.sort(list, function(a, b) return a.score < b.score end)
		local out = {}
		for _, c in ipairs(list) do
			if not c.blocked and c.walk_d <= max_d * 1.5 then out[#out + 1] = c end
		end
		list = out
	end
	return list, n_near, cleared, pending, skipped
end

-- Choose the first camp separately from the other routes. The spirits all
-- start at Invoker, so distance between two different camps is irrelevant.
function H.plan_forges(me, mp, ref, follow, auto, multi, clock, now, tta, previous)
	local radius = auto and ui.fstack_auto_range:Get() or 2500
	local wide = not auto or ui.wider:Get()
	local mid = follow and Entity.GetTeamNum(me) == 2 and math.abs(mp.x - mp.y) <= 1750
		and mp.x + mp.y >= -5200 and mp.x + mp.y <= 1400
	local dire_mid = wide and follow and Entity.GetTeamNum(me) == 3 and math.abs(mp.x - mp.y) <= 1750
		and mp.x + mp.y >= -1400 and mp.x + mp.y <= 5200
	local speed = H.forge_speed()
	local lifetime = 18 + 6 * H.clamp(state.orb_lv.Q,1,9)
	local spare = math.min(tta, lifetime - (60 - ui.fstack_atk_sec:Get()) - 1.65)
	local budget = math.max(0, spare - 0.6) * speed / 1.10
	local search = wide and ((multi or mid or dire_mid or not follow) and 5400 or 3200) or radius
	-- Search the usual area first. Only request paths across the rest
	-- of the map if there is no suitable primary route.
	local list, nearby, cleared, pending, skipped = H.fstack_pick_camps(me, mp, search, clock, now, true, not follow)
	local paths=#list
	local candidates, first, best = {}, nil, math.huge
	local obscured
	for _, c in ipairs(list) do
		local x = c.anchor and c.anchor[1]
		local left = mid and (x == -4013 or x == -5024)
		local travel = c.walk_d / H.forge_speed()
		local reachable = travel <= tta + 0.3
		local rank
		if not follow then
			local d = H.dist2d(ref, c.pos)
			if d <= radius then rank = d end
		elseif left and reachable then
			-- good_7 is the normal camp west of mid, good_8 the adjacent ancients.
			rank = x == -4013 and -20000 or -10000
		elseif c.distance <= radius and c.walk_d <= radius * 1.5 then
			rank = c.score
		elseif wide and c.distance <= 3200 and c.walk_d <= 4800 then
			rank = 6000 + c.score
		elseif dire_mid and (x == 1064 or x == 3392 or x == 1224) and c.walk_d <= budget then
			-- A viable second camp used to be discarded when the primary
			-- was clear or just across the 3200-unit search boundary.
			rank = 12000 + c.score
		elseif wide and follow and c.walk_d <= budget then
			rank = 18000 + c.score
		end
		local extra = multi and reachable and travel <= 20
		-- One blind approach is not a clear. Defer this camp for one
		-- cycle only when a different reachable route is available.
		if follow and H.camp_record(c,clock).blind_route and not c.visible then
			if rank and reachable and not obscured and H.fstack_has_exit(c,now) then obscured=c end
			rank,extra=nil,false
		end
		if (rank or extra) and not H.fstack_has_exit(c, now) then
			rank, extra = nil, false
		end
		if rank then
			if not reachable then rank = rank + 30000 end
			if previous and c.key == previous.key then rank = rank - 260 end
			if rank < best then first, best = c, rank end
		end
		if extra then
			c.extra_score = c.score - (left and 12000 or 0)
			candidates[#candidates+1] = c
		end
	end
	if wide and follow and budget > search and (not first or best >= 30000) then
		local more, count, misses, waiting = H.fstack_pick_camps(me,mp,budget,clock,now,true)
		nearby,cleared,pending,paths = count,misses,waiting,#more
		for _,c in ipairs(more) do
			if c.distance > search and c.walk_d <= budget and H.fstack_has_exit(c,now) then
				if not first or best >= 30000 then first,best = c,18000+c.score end
				if not multi then break end
				c.extra_score = c.score
				candidates[#candidates+1] = c
				if #candidates >= 3 then break end
			end
		end
	end
	if obscured and (not first or best>=30000) then first=obscured end
	local skip, nearest
	for _,c in ipairs(cleared) do
		local d = H.dist2d(c.pos,ref)
		local priority = mid and c.anchor and c.anchor[1] == -4013
		if (follow or d <= radius) and (priority or not first or d <= H.dist2d(first.pos,ref)) then
			if priority or not nearest or d < nearest then skip,nearest = c,d end
			if priority then break end
		end
	end
	if skip then H.skip_clear(skip,clock,now) end
	if not first then
		local why="ivp_fs_st_far"
		if skipped>0 then why="ivp_fs_rotate"
		elseif nearby>0 and #cleared==nearby then why="ivp_fs_st_empty"
		elseif pending>0 and paths==0 then why="ivp_fs_st_check"
		elseif nearby>#cleared and paths==0 then why="ivp_fs_st_route" end
		H.fstack_dbg("search",string.format("(%d,%d) total=%d clear=%d checking=%d routes=%d",
			math.floor(mp.x),math.floor(mp.y),nearby,#cleared,pending,paths),8)
		return {}, nearby, why
	end
	local plan = {first}
	table.sort(candidates, function(a,b) return a.extra_score < b.extra_score end)
	for _, c in ipairs(candidates) do
		local distinct = true
		for _, other in ipairs(plan) do
			if H.dist2d(c.pos, other.pos) < 500 then distinct = false break end
		end
		if distinct then plan[#plan+1] = c end
		if #plan == 3 then break end
	end
	return plan, nearby
end

-- A camp seen for the first time on approach can already be farmed. Recheck
-- full vision twice, then redirect only that spirit while a new pull is feasible.
function H.check_routes(fs, me, mp, clock, now, tta, follow)
	if not fs.confirmed or fs.spawn - clock <= 0.4 or now < (fs.check_at or 0) then return end
	fs.check_at = now + 0.20
	local used = {}
	for _, k in pairs(fs.assign) do used[fs.camps[k].key] = true end
	for f, k in pairs(fs.assign) do
		local c = fs.camps[k]
		local p = H.is_my_forge(me, f) and Entity.GetAbsOrigin(f)
		local st = fs.fst[f]
		-- Never release a spirit that has already started pulling a pack out of view.
		local before_hit = not st or not (st.aggro_at or st.ord_at or st.launched_at)
		local manual = now - (state.fstack_user_at[f] or -99) < (fs.auto and 12 or 5)
		local stocked = not p or manual or not before_hit or H.fstack_camp_has_creeps(me,c,clock,false,H.dist2d(p,c.pos)<=550)
		local missed = follow and H.camp_record(c,clock).missed
		if p and not manual and before_hit and (not stocked or missed) then
			if not missed then H.skip_clear(c,clock,now) end
			local radius = (tta - 0.35) * H.forge_speed(f) / 1.12
			local choices = follow and radius > 0 and H.fstack_pick_camps(me, p, radius, clock, now, true) or {}
			local target
			for _, alt in ipairs(choices) do
				if not used[alt.key] and alt.walk_d <= radius and H.fstack_has_exit(alt, now) and
					(not fs.auto or ui.wider:Get() or H.dist2d(alt.pos, mp) <= ui.fstack_auto_range:Get()) then
					target = alt
					break
				end
			end
			c.empty = true
			fs.fst[f] = nil
			if target then
				-- An unused fallback slot can already contain this destination.
				for j, other in ipairs(fs.camps) do
					if other.key == target.key then fs.camps[j], fs.geo[j] = c, nil end
				end
				used[target.key] = true
				fs.camps[k], fs.geo[k], fs.ord_at[f] = target, nil, nil
				H.fstack_dbg("reroute"..k, string.format("camp %d %s, redirect to (%.0f, %.0f)", k, missed and "missed" or "empty", target.pos.x, target.pos.y))
			else
				fs.assign[f], state.reserved[f] = nil, nil
				-- Keep the exit independent of the assignment until the unit
				-- actually clears the box, even if the key is released.
				state.exits[f]={camp=c,spawn=fs.spawn}
				H.fstack_dbg("reroute"..k, string.format("camp %d %s, released before checking spare routes", k,missed and "missed" or "empty"))
			end
		end
	end
end

-- Use the same arrival budget for choosing a live spirit and assigning a camp.
local function arrival_limit(tta)
	return math.max(0, tta) + 1.65
end

-- Keep existing assignments even when a sibling dies or gets a manual order.
-- Match free units to open routes by arrival time. At most three destinations.
function H.assign_forges(fs, forges, ctxs, reach, tta, now)
	local owner, free, open = {}, {}, {}
	for _, f in ipairs(forges) do
		local k = fs.assign[f]
		if k and ctxs[k] and not owner[k] then owner[k] = f
		else free[#free+1] = f end
	end
	for k = 1, #ctxs do
		if not owner[k] and not fs.camps[k].empty then
			local record = H.camp_record(fs.camps[k],H.dota_clock(now))
			if not record.clear and not record.pending_at and not record.killed_at then open[#open+1] = k end
		end
	end
	-- Existing pulls keep moving through :00, but a new unit still needs
	-- enough time to land a shot and get the pack moving.
	if #free > 0 and #open > 0 and fs.spawn - H.dota_clock(now) > 1.55 then
		local eta, taken, trial, best, best_score = {}, {}, {}, {}, math.huge
		for _, k in ipairs(open) do
			eta[k] = {}
			for _, f in ipairs(free) do eta[k][f] = reach(f,k) end
		end
		local function match(i, penalty, longest, total)
			if i > #open then
				local score = penalty + longest + total * 0.35
				if score < best_score then
					best_score = score
					for _, k in ipairs(open) do best[k] = trial[k] end
				end
				return
			end
			local k = open[i]
			for _, f in ipairs(free) do
				local t = eta[k][f]
				if not taken[f] and t <= arrival_limit(tta) then
					trial[k], taken[f] = f, true
					match(i+1, penalty, math.max(longest,t), total+t)
					trial[k], taken[f] = nil, nil
				end
			end
			-- Prefer filling every reachable camp, then the earlier entries.
			match(i+1, penalty + 1000 + (3-k)*100, longest, total)
		end
		match(1,0,0,0)
		for _, k in ipairs(open) do owner[k] = best[k] end
	end
	local selected, active, assignments = {}, {}, {}
	for k, ctx in ipairs(ctxs) do
		local f = owner[k]
		if f then
			if fs.assign[f] ~= k then
				fs.fst[f] = nil
				H.fstack_dbg("assign"..k, string.format("spirit to camp %d (%.0f, %.0f), %.1fs travel", k, ctx.pos.x, ctx.pos.y, reach(f,k)))
			end
			selected[#selected+1], active[#active+1] = f, k
			assignments[f], state.reserved[f] = k, now + 0.7
			state.exits[f]=nil
		end
	end
	fs.assign = assignments
	return selected, active
end

function H.fstack_in_box(ctx, p)
	if not p then return false end
	local b = ctx.box
	if b and b.min and b.max then
		return H.farm_point_in_box(p, b, 40)
	end
	return H.dist2d(p, ctx.pos) <= 400
end

-- seconds of life left on a Forged Spirit (its timed-life modifier); nil when unknown.
-- Takes the latest finite die time among the summon's own modifiers, so a short buff never looks like expiry.
function H.fstack_forge_life(f, now)
	local born = state.born[f]
	local estimate = born and (born + 18 + 6 * H.clamp(state.orb_lv.Q, 1, 9) - now)
	if not (NPC.GetModifiers and Modifier and Modifier.GetName and Modifier.GetDieTime) then return estimate end
	local best = nil
	for _, m in ipairs(NPC.GetModifiers(f) or {}) do
		local n = Modifier.GetName(m)
		if n == "modifier_kill" or (type(n) == "string" and (n:find("forged_spirit", 1, true) or n:find("forge_spirit", 1, true))) then
			local die = Modifier.GetDieTime(m)
			if type(die) == "number" and die > now and (not best or die > best) then best = die end
		end
	end
	return best and (best - now) or estimate
end

-- distance from p along (dx, dy) to the border of the camp box (box + 40 pad); 0 when p is already outside
function H.fstack_box_exit(ctx, px, py, dx, dy)
	local b = ctx.box
	if b and b.min and b.max then
		local x0, x1, y0, y1 = b.min.x - 40, b.max.x + 40, b.min.y - 40, b.max.y + 40
		if px < x0 or px > x1 or py < y0 or py > y1 then return 0 end
		local tx = (dx > 1e-6) and (x1 - px) / dx or ((dx < -1e-6) and (x0 - px) / dx or math.huge)
		local ty = (dy > 1e-6) and (y1 - py) / dy or ((dy < -1e-6) and (y0 - py) / dy or math.huge)
		return math.min(tx, ty)
	end
	local ox, oy = px - ctx.pos.x, py - ctx.pos.y
	local c = ox * ox + oy * oy - 400 * 400
	if c >= 0 then return 0 end
	local bb = ox * dx + oy * dy
	return -bb + math.sqrt(bb * bb - c)
end

-- ground a pulled pack can walk on: GridNav-walkable and no tree (incl. temporary ones) within r
function H.fstack_open(p, r)
	if GridNav and GridNav.IsTraversable and not GridNav.IsTraversable(p) then return false end
	if r and r > 0 then
		if Trees and Trees.InRadius then
			local t = Trees.InRadius(p, r, true)
			if type(t) == "table" and #t > 0 then return false end
		end
		if TempTrees and TempTrees.InRadius then
			local t = TempTrees.InRadius(p, r)
			if type(t) == "table" and #t > 0 then return false end
		end
	end
	return true
end

-- Find a short escape from the box, avoiding trees and adjacent camps.
function H.wait_outside(c,p,avoid,inspect)
	local a=math.atan(p.y-c.pos.y,p.x-c.pos.x)
	local closest,score=nil,math.huge
	local function candidate(x,y,extra)
		local dst=Vector(x,y,H.ground_z(x,y,c.pos.z))
		if H.fstack_in_box(c,dst) or not H.fstack_open(dst,48) then return end
		local value=H.dist2d(p,dst)+extra
		if inspect then
			-- A long, offset trigger may have its nearest corner well
			-- outside vision range of the actual neutral spawn.
			local radius=H.dist2d(c.pos,dst)
			value=value+radius*0.65+math.max(0,radius-550)*3
		end
		if avoid and H.dist2d(dst,avoid)<125 then value=value+1200 end
		if value>=score then return end
		for _,other in ipairs(state.camp_roster or {}) do
			if H.dist2d(c.pos,other.pos)>250 and H.fstack_in_box(other,dst) then return end
		end
		closest,score=dst,value
	end
	local b=c.box
	if b and b.min and b.max then
		-- The closest perpendicular exit is much shorter than walking
		-- through the centre of a long or offset rectangle.
		local x=H.clamp(p.x,b.min.x,b.max.x)
		local y=H.clamp(p.y,b.min.y,b.max.y)
		candidate(b.min.x-175,y,0)
		candidate(b.max.x+175,y,0)
		candidate(x,b.min.y-175,0)
		candidate(x,b.max.y+175,0)
	end
	local function ring(margin)
		for i=0,15 do
			local angle=a+i*math.pi/8
			local dx,dy=math.cos(angle),math.sin(angle)
			local dist=H.fstack_box_exit(c,c.pos.x,c.pos.y,dx,dy)+margin
			candidate(c.pos.x+dx*dist,c.pos.y+dy*dist,10)
		end
	end
	ring(inspect and 90 or (b and 175 or 320))
	-- A ring of trees may cover the usual waiting distance.
	if not closest or (avoid and H.dist2d(closest,avoid)<125) then
		if b then ring(100) end
		ring(b and 340 or 490)
	end
	return closest
end

-- A clear may be confirmed while a previous move is still in flight.
-- Recheck the position before releasing control. A new assignment or a
-- manual order cancels this record immediately.
function H.tick_exits(me,now)
	if not next(state.exits) then return end
	local clock,player=H.dota_clock(now),Players.GetLocal()
	for f,e in pairs(state.exits) do
		if clock>=e.spawn or not H.is_my_forge(me,f) or (state.fstack and state.fstack.assign[f]) then
			state.exits[f]=nil
		elseif player and now>=(e.next_at or 0) then
			local p=Entity.GetAbsOrigin(f)
			e.next_at=now+0.12
			if p and H.fstack_in_box(e.camp,p) then
				e.safe_at=nil
				state.reserved[f]=now+0.5
				local stalled=false
				if not e.probe or now-e.probe>=0.42 then
					stalled=e.pos and H.dist2d(e.pos,p)<30
					e.probe,e.pos=now,p
				end
				if not e.last or stalled or (not NPC.IsRunning(f) and now-e.last>=0.22) then
					local dst=not stalled and e.dst or H.wait_outside(e.camp,p,e.dst)
					if dst then
						H.fstack_order(player,f,Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION,nil,dst)
						e.last,e.dst=now,dst
						H.fstack_dbg("exit"..e.camp.key,string.format("exit empty (%.0f,%.0f) %.0f units, %.2fs left",
							e.camp.pos.x,e.camp.pos.y,H.dist2d(p,dst),e.spawn-clock),0.4)
					end
				end
			elseif p then
				if not e.safe_at then
					e.safe_at=now
					e.probe,e.pos=nil,nil
					if not e.dst and (NPC.IsRunning(f) or NPC.IsAttacking(f)) then
						H.fstack_order(player,f,Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION,nil,p)
					end
				elseif now-e.safe_at>0.45 then
					state.exits[f],state.reserved[f]=nil,nil
				end
			end
		end
	end
end

H.FSTACK_RUN_MAX = 1050
-- the pull line along (dx, dy): walkable through the box, then how far past the box border the ground stays open:
-- wide = no tree within 95 of the line, narrow = within 55 (a pack still squeezes through)
function H.fstack_ray(ctx, dx, dy)
	local cx, cy, cz = ctx.pos.x, ctx.pos.y, ctx.pos.z or 128
	local ex = H.fstack_box_exit(ctx, cx, cy, dx, dy)
	local r = { dx = dx, dy = dy, ex = ex, wide = 0, narrow = 0 }
	for s = 60, ex - 20, 90 do
		local x, y = cx + dx * s, cy + dy * s
		local p = Vector(x, y, H.ground_z(x, y, cz))
		if not H.fstack_open(p, 0) then return r end
		-- The path to a shot can cross a tree line inside the spawn
		-- rectangle even when the path beyond the edge is wide open.
		if not r.trees and not H.fstack_open(p, 70) then r.trees = true end
	end
	local wide_on = true
	for s = 50, H.FSTACK_RUN_MAX, 50 do
		local x, y = cx + dx * (ex + s), cy + dy * (ex + s)
		local p = Vector(x, y, H.ground_z(x, y, cz))
		if wide_on and H.fstack_open(p, 95) then
			r.wide, r.narrow = s, s
		else
			wide_on = false
			if not H.fstack_open(p, 55) then break end
			r.narrow = s
		end
	end
	return r
end

-- 16 pull lines around a camp; trees change rarely, so the scan is kept 8s
function H.fstack_scan(ctx, now)
	state.fstack_scan = state.fstack_scan or {}
	local key = ctx.key or H.fstack_camp_key(ctx)
	local sc = state.fstack_scan[key]
	if sc and math.abs(now - sc.at) < 8.0 then return sc end
	sc = { at = now, dirs = {}, longest = 0 }
	for i = 0, 15 do
		local a = i * math.pi / 8
		sc.dirs[i + 1] = H.fstack_ray(ctx, math.cos(a), math.sin(a))
		sc.longest = math.max(sc.longest, sc.dirs[i + 1].narrow)
	end
	-- A narrow gap can fall between the initial 22.5-degree samples.
	-- The two Radiant exits west of mid have gaps between the coarse
	-- directions. A wide route towards the hero can cross the long edge.
	local west = ctx.anchor and (ctx.anchor[1]==-4013 or ctx.anchor[1]==-5024)
	local narrow = sc.longest < 300
	if narrow or west then
		for i = 0, 15 do
			local a = (i + 0.5) * math.pi / 8
			if narrow or math.cos(a)>0 then
				local d = H.fstack_ray(ctx, math.cos(a), math.sin(a))
				sc.dirs[#sc.dirs+1] = d
				sc.longest = math.max(sc.longest, d.narrow)
			end
		end
	end
	if west then
		-- Also sample the middle of the gap when the hero isn't on that line.
		local a=math.rad(ctx.anchor[1]==-4013 and -28 or -65)
		local d=H.fstack_ray(ctx,math.cos(a),math.sin(a))
		sc.dirs[#sc.dirs+1]=d
		sc.longest=math.max(sc.longest,d.narrow)
	end
	state.fstack_scan[key] = sc
	return sc
end

function H.fstack_has_exit(c, now)
	if H.fstack_scan(c, now).longest >= 250 then return true end
	H.fstack_dbg("blocked"..c.key, string.format("skip (%.0f, %.0f): no clear exit", c.pos.x, c.pos.y), 8)
	return false
end

-- The exit can be on the far side of the pack. An ordinary move to the
-- firing point can then wake the camp several seconds before the shot.
-- Follow the shorter arc around that camp, not the chord through its centre.
function H.fstack_stage_step(ctx, g, pf, dst, now)
	local c = ctx.pos
	local x, y = pf.x - c.x, pf.y - c.y
	local d = math.sqrt(x*x + y*y)
	if d < 280 then return dst end
	local dx, dy = dst.x - c.x, dst.y - c.y
	local a = math.atan(y, x)
	local turn = (math.atan(dy, dx) - a + math.pi) % (2 * math.pi) - math.pi
	if math.abs(turn) < 0.58 then g.detour = nil return dst end
	local vx, vy = dx - x, dy - y
	local t = H.clamp(-(x * vx + y * vy) / math.max(1, vx*vx + vy*vy), 0, 1)
	local clear = 375
	for _,u in ipairs(ctx.creeps) do
		clear = math.max(clear, math.min(490, H.dist2d(c, Entity.GetAbsOrigin(u)) + 265))
	end
	if (x+t*vx)^2 + (y+t*vy)^2 >= clear^2 then g.detour = nil return dst end
	if g.detour and now < g.until_at and H.dist2d(pf, g.detour) > 85 then return g.detour end
	local r = clear + 85
	local step = math.acos(math.min(1, clear/d)) + math.acos(clear/r) - 0.18
	step = H.clamp(step, 0.35, math.min(1.48, math.abs(turn)))
	local side = turn > 0 and 1 or -1
	if g.side and math.abs(turn) > 2.45 then side = g.side end
	for _, s in ipairs({1, 0.65, 0.4, -0.75}) do
		local b = a + side * step * s
		local px, py = c.x + math.cos(b)*r, c.y + math.sin(b)*r
		local p = Vector(px,py,H.ground_z(px,py,c.z))
		if H.fstack_open(p,55) and (#ctx.creeps>0 or not H.fstack_in_box(ctx,p)) then
			g.detour, g.until_at, g.side = p, now + 1.1, s > 0 and side or -side
			return p
		end
	end
	return dst
end

-- pull direction for a camp: open ground first (no trees / cliffs where the pack has to walk), then as close as
-- possible to the hero's side (the forges come from there). need = open length wanted past the box border.
-- Returns dx, dy and the open length along that line (narrow, wide).
function H.fstack_pull_dir(me, ctx, mp, now, need, camps, planned)
	local cpos = ctx.pos
	local bx, by, bl = H.norm2d(mp.x - cpos.x, mp.y - cpos.y)
	if bl < 150 then
		-- hero stands on the camp: pull towards our own base
		local team = Entity.GetTeamNum(me)
		local tx, ty = (team == 3) and 7000 or -7000, (team == 3) and 6500 or -6500
		bx, by = H.norm2d(tx - cpos.x, ty - cpos.y)
	end
	need = need or 710
	-- good_4 opens onto the pond by the bottom bounty rune. Trees on
	-- the east lip can force a turn if the route points at the hero.
	-- Prefer the open channel, but never override the live terrain scan.
	local pond=ctx.anchor and ctx.anchor[1]==186 and Entity.GetTeamNum(me)==2
	local function score(d)
		if d.narrow < 250 then return -10 end
		local q
		if d.wide >= need then
			q = 1.0
		elseif d.narrow >= need then
			q = 0.8
		else
			q = 0.6 * d.narrow / need
		end
		if d.trees then q = q - 1.15 end
		-- Two unobstructed exits can cross between adjacent Dire camps.
		-- Compare the actual paths, including the first 400 units where
		-- the trailing creeps are still leaving the box.
		if planned then
			for _,other in ipairs(planned) do
				local x,y=cpos.x-other.pos.x,cpos.y-other.pos.y
				if x*x+y*y<3300*3300 then
					local gap=800
					for step=0,1800,150 do
						local px,py=x+step*d.dx,y+step*d.dy
						local forward=H.clamp(px*other.dx+py*other.dy,0,1800)
						local sx,sy=px-forward*other.dx,py-forward*other.dy
						gap=math.min(gap,math.sqrt(sx*sx+sy*sy))
					end
					q=q-0.8*H.clamp((650-gap)/550,0,1)
				end
			end
		end
		-- Adjacent camps must not send both packs down the same passage.
		for _, other in ipairs(camps or {}) do
			if other ~= ctx then
				local x, y = other.pos.x - cpos.x, other.pos.y - cpos.y
				local along, side = x * d.dx + y * d.dy, math.abs(x * d.dy - y * d.dx)
				if along > 0 and along < (planned and 2350 or 2050) and side < 850 then
					q = q - 0.36 * (1 - side / 850)
					if planned and side<500 then q=q-0.75*(1-side/500) end
				end
			end
		end
		if ctx.anchor and ctx.anchor[4]==3 then
			-- Both ancient spawners are offset. Prefer a shorter crossing
			-- when two exits have comparable clearance.
			q=q-H.clamp((d.ex-530)*0.0007,0,0.27)
		end
		if ctx.anchor and ctx.anchor[1]==-5024 and d.wide>=need and d.ex<=610 then
			-- Give the trailing dragon space to pass the first tree.
			q=q+0.07*H.clamp((d.dx-0.34)/0.08,0,1)
		elseif ctx.anchor and ctx.anchor[1]==-5024 and d.ex>700 then
			-- A slightly shorter runway beyond the box is enough if the
			-- pack has much less distance to travel inside it.
			q=q-H.clamp((d.ex-700)*0.0014,0,0.29)
		elseif ctx.anchor and ctx.anchor[1]==-4013 and d.wide>=need then
			-- Leave the southern passage free for the ancient pack.
			q=q+0.12*H.clamp((d.dx*0.883-d.dy*0.469-0.84)/0.16,0,1)
		end
		local dot = d.dx * bx + d.dy * by
		if pond and d.wide>=need and dot>0.4 then
			local facing=d.dx*0.8+d.dy*0.6
			q=q+0.20*H.clamp((facing-0.85)/0.15,0,1)
		end
		-- A slightly narrower near-side exit beats a route through the camp.
		return q - 0.15 * (1 - dot) - 0.23 * math.max(0, -dot)
	end
	local best = H.fstack_ray(ctx, bx, by)
	local best_s = score(best)
	if pond then
		local d=H.fstack_ray(ctx,0.8,0.6)
		local s=score(d)
		if s>best_s then best,best_s=d,s end
	end
	for _, d in ipairs(H.fstack_scan(ctx, now).dirs) do
		local s = score(d)
		if s > best_s + 1e-6 then best, best_s = d, s end
	end
	return best.dx, best.dy, best.narrow, best.wide
end

-- The nearest safe corner of evil_5 can be behind the southern trees.
-- Stage on the open pull ray before the short sight check instead.
local function sight_gate(c,g,p,speed,tta,now)
	if not c.dire_mid or tta<0.25 or g.looked or g.revealed then return end
	if g.gate then
		if g.corner and H.dist2d(p,g.corner)>100 and tta>1.55 then return g.corner end
		g.corner=nil
		return g.gate
	end
	if tta<1.20 then return end
	if now<(g.gate_retry or 0) then return end
	g.gate_retry=now+0.40
	local d=H.dist2d(c.pos,p)
	local dot=(p.x-c.pos.x)*c.dx+(p.y-c.pos.y)*c.dy
	if d<950 and dot>0.80*d then return end
	local r=c.exit+105
	local x,y=c.pos.x+c.dx*r,c.pos.y+c.dy*r
	local dst=Vector(x,y,H.ground_z(x,y,c.pos.z))
	if H.fstack_in_box(c,dst) or not H.fstack_open(dst,55) then return end
	local walk=H.dist2d(p,dst)
	if walk>speed*(tta+1.4) then return end
	g.gate=dst
	return dst
end

-- Move the assigned spirit itself into vision. Reserve a walkable way
-- back out of the spawn area even if the neutral scan stays empty.
local function sight_step(c,p,speed,left,r,avoid,now)
	local dx,dy,dist=H.norm2d(p.x-c.pos.x,p.y-c.pos.y)
	if dist<r+18 or dist>1450 then return end
	local around
	local function budget(goal,walk)
		local outside=H.wait_outside(c,goal)
		if not outside then return end
		local available=left-H.dist2d(goal,outside)/speed-1.35-H.latency()*2
		if available<walk/speed+0.15 then return end
		return goal,math.min(available,walk/speed+0.68+H.latency()),available
	end
	local function step(ux,uy,r)
		local x,y=c.pos.x+ux*r,c.pos.y+uy*r
		local goal=Vector(x,y,H.ground_z(x,y,c.pos.z))
		if (avoid and H.dist2d(goal,avoid)<90) or not H.fstack_open(goal,55) then return end
		local walk=H.dist2d(p,goal)
		if walk<28 or walk>dist or (goal.x-p.x)*dx+(goal.y-p.y)*dy>=0 then return end
		for i=1,math.ceil(walk/75)-1 do
			local t=i*75/walk
			local a,b=p.x+(x-p.x)*t,p.y+(y-p.y)*t
			if not H.fstack_open(Vector(a,b,H.ground_z(a,b,c.pos.z)),55) then
				around=around or goal
				return
			end
		end
		return budget(goal,walk)
	end
	local goal,duration,available=step(dx,dy,r)
	if goal then return goal,duration,available end
	if dx*c.dx+dy*c.dy>0.45 then
		goal,duration,available=step(c.dx,c.dy,r)
		if goal then return goal,duration,available end
	end
	local a=math.atan(dy,dx)
	for _,turn in ipairs({0.36,-0.36,0.70,-0.70,1.05,-1.05}) do
		goal,duration,available=step(math.cos(a+turn),math.sin(a+turn),r)
		if goal then return goal,duration,available end
	end
	-- A tree can obstruct every straight line from the same starting
	-- position. Let the unit path around it if there is enough time.
	if around and not avoid and left>5 then
		local dst={pos=around}
		dst.key="sight:"..H.fstack_camp_key(dst)
		local length,blocked=H.fstack_path_len(p,dst,now)
		local direct=H.dist2d(p,around)
		if not blocked then return budget(around,math.max(direct,length or direct*1.35+150)) end
	end
end

-- Normal stacking, one forge per camp:
--  wait:  before the hit second the forge stands where it can hit the pack (all creeps close enough to lock on);
--  hit:   attacks and keeps attacking until the camp really aggroes (creeps start walking at it / HP drops),
--         so the attack is never cancelled before the projectile leaves;
--  pull:  keep moving across the open side of the camp, then run out through the spawn check;
--  rehit: fire from range on a turn back, and resume the pull at projectile launch.
function H.tick_forge_stack(me, in_combo, now, dead)
	if not ui.forge_stack_key then return end
	local captured = Input.IsInputCaptured()
	local manual
	if ui.fstack_mode:Get() == 0 then
		state.fstack_on = false
		manual = (not captured) and ui.forge_stack_key:IsDown()
	else
		if not captured and ui.forge_stack_key:IsPressed() then
			state.fstack_on = not state.fstack_on
		end
		manual = state.fstack_on == true
	end
	local auto = (not manual) and ui.fstack_auto ~= nil and ui.fstack_auto:Get()
	state.check_enabled = (manual or auto) and not dead
	local clock = H.dota_clock(now)
	local fs = state.fstack
	local assigned = fs and fs.committed and fs.confirmed and next(fs.assign) ~= nil
	-- Switching the key off stops new work. Finish only the units already
	-- dispatched for this minute. Do not invoke, summon, or claim a sibling.
	local finishing = not manual and not auto and assigned and not fs.auto and clock < fs.spawn
	if not manual and not auto and not finishing then
		if assigned and fs.finishing then H.fstack_dbg("done", "key off, current pull finished") end
		state.invoke_q, state.fstack, state.fstack_note = nil, nil, nil
		return
	end
	if fs then
		if finishing and not fs.finishing then
			H.fstack_dbg("finish", "key off, finishing assigned spirits until spawn")
		end
		fs.finishing = finishing
	end

	-- Work toward one spawn at a time. The slider means projectile impact, not order time.
	local atk_sec = ui.fstack_atk_sec:Get()
	local spawn = 60 * math.floor((clock + 59.15) / 60)
	local to_spawn = spawn - clock
	local hit_in = to_spawn - (60 - atk_sec)
	if clock < 60 or spawn < 120 then
		state.fstack = nil
		H.fstack_note(string.format(L("ivp_fs_st_first"), math.floor(atk_sec)))
		return
	end
	if fs and (fs.spawn ~= spawn or fs.team ~= Entity.GetTeamNum(me)) then
		state.fstack, fs, state.invoke_q = nil, nil, nil
		assigned = false
	end
	-- Do not lock in the same camp for the next minute while a returning
	-- spirit is still checking this spawn. This never delays the pull itself.
	if not fs and clock%60 < 9 and spawn > clock then
		for _,t in pairs(state.pull_traces) do
			if t.spawn==spawn-60 then return end
		end
	end
	-- The hero may be busy while already assigned spirits finish this minute's pull.
	local busy = dead or finishing or in_combo or H.ext_farm_active(now)
	if fs and fs.auto ~= auto then
		if assigned and (auto or ui.fstack_camp:Get() == 1) then
			fs.auto = auto
		else
			-- A deliberate switch to cursor targeting still picks a new camp.
			state.fstack, fs, state.invoke_q = nil, nil, nil
			assigned = false
		end
	end
	if busy then
		state.invoke_q = nil
		if not assigned then state.fstack = nil return end
	end
	if auto and not fs and hit_in > (ui.wider:Get() and math.max(26,12+6*(state.orb_lv.Q or 1)) or 26) then return end
	local mp, player = Entity.GetAbsOrigin(me), Players.GetLocal()
	if dead and not mp and fs then mp = fs.last_origin end
	if not mp or not player then return end
	local forges, user_forges = {}, 0
	for _, f in ipairs(state.my_summons.forges or {}) do
		if H.is_my_forge(me, f) then
			local current = fs and fs.assign[f]
			local life = not current and H.fstack_forge_life(f, now)
			local taken = now <= (state.manual_until[f] or -99) or focus_active(f, now)
				or now - (state.fstack_user_at[f] or -99) < (auto and 12 or 5)
			if taken then
				user_forges = user_forges + 1
			elseif current or (not busy and (not life or life > to_spawn + 0.3 or (fs and fs.committed and hit_in <= 1))) then
				forges[#forges + 1] = f
			end
		end
	end
	if assigned and #forges == 0 then
		H.fstack_dbg("lost", string.format("no live owned spirit available, manual=%d, %.2fs to spawn",user_forges,to_spawn),4)
	end
	local q, e = state.orb_lv.Q or 0, state.orb_lv.E or 0
	local atk_r = (#forges > 0) and H.forge_attack_range(me, forges[1]) or (250 + 55 * H.clamp(q, 1, 9))
	local tta = hit_in - H.shot_lead(forges[1], H.clamp(atk_r - 65, 200, 560))
	local multi = ui.fstack_multi:Get()
	if not fs and tta <= 0 then return end
	local follow = auto or ui.fstack_camp:Get() == 1
	local cleared_plan = fs and not fs.confirmed and H.camp_record(fs.camps[1],clock).clear
	if cleared_plan then
		H.skip_clear(fs.camps[1],clock,now)
		state.invoke_q,state.fstack,fs = nil,nil,nil
	end
	if not fs or (follow and not fs.committed and now - fs.repick_at >= 0.48 and tta > 0) then
		if now - state.fstack_pick_at < 0.30 then return end
		state.fstack_pick_at = now
		local ref = follow and mp or (Input.GetWorldCursorPos() or mp)
		local picked, _, reason = H.plan_forges(me, mp, ref, follow, auto, multi, clock, now, tta, fs and fs.camps[1])
		if #picked == 0 then
			state.fstack = nil
			local message = L(reason or "ivp_fs_st_far")
			H.fstack_note(message)
			H.fstack_dbg("empty", message, 8)
			return
		end
		if not fs or fs.camps[1].key ~= picked[1].key then
			fs = {spawn = spawn, team = Entity.GetTeamNum(me), auto = auto == true,
				camps = picked, assign = {}, ord_at = {}, fst = {}, cobs = {}, geo = {}, cast_try_at = -99}
			state.fstack = fs
			local routes = {}
			for i,c in ipairs(picked) do
				routes[i] = string.format("(%.0f, %.0f) walk %.0f", c.pos.x, c.pos.y, c.walk_d)
			end
			H.fstack_dbg("pick", string.format("%s team %d from (%.0f, %.0f): %s",
				auto and "auto" or "key", fs.team, mp.x, mp.y, table.concat(routes, " + ")))
		else
			for k = 2, 3 do
				if not picked[k] or not fs.camps[k] or fs.camps[k].key ~= picked[k].key then fs.geo[k] = nil end
			end
			fs.camps = picked
		end
		fs.repick_at = now
	end
	local cycle = spawn / 60
	if not dead then fs.last_origin = mp end
	if not multi and not fs.committed then fs.camps[2], fs.camps[3] = nil, nil end
	if tta <= 0 and not fs.committed and #forges == 0 then
		fs.status_txt = string.format(L("ivp_fs_st_wait"), 60 + hit_in)
		return
	end


	local hit_d = math.min(atk_r - 45, 560)
	local stage_d = H.clamp(atk_r - 110, 220, 620)
	H.check_routes(fs, me, mp, clock, now, tta, follow and not finishing and not dead)
	-- A camp may have been confirmed empty and released by check_routes.
	-- A released spirit must not be rematched while only finishing old work.
	if busy then
		for i = #forges, 1, -1 do
			if not fs.assign[forges[i]] then table.remove(forges, i) end
		end
		if #forges == 0 then return end
	end
	local ctxs = {}
	local separate=multi and fs.team==3 and #fs.camps>1 and
		(#forges>=2 or math.min(q,e)>=4 or (state.last_group_size or 0)>=2)
	for k, c in ipairs(fs.camps) do
		local g = fs.geo[k]
		if not g or (separate and not g.separate and not fs.confirmed)
			or (not fs.committed and tta > 0 and now - (g.at or 0) >= 0.5) then
			-- open ground wanted past the box border: the hold distance (creeps' attack range) + room to back off
			local r_max = g and g.r_max or 300
			local need = H.clamp(r_max + 100, 300, 700) + 310
			local dx, dy, run, wide = H.fstack_pull_dir(me, c, mp, now, need, fs.camps, separate and ctxs)
			if not g then
				H.fstack_dbg("geo" .. k, string.format("camp %d (%.0f, %.0f): pull line %.0f deg, open %.0f (wide %.0f), need %.0f",
					k, c.pos.x, c.pos.y, math.deg(math.atan(dy, dx)), run, wide, need))
			end
			g = { dx = dx, dy = dy, run = run, at = now, separate=separate, r_max = g and g.r_max or nil }
			fs.geo[k] = g
		end
		local cpos = c.pos
		local ctx = { pos = cpos, box = c.box, dx = g.dx, dy = g.dy, run = g.run, creeps = {}, box_creeps = {} }
		ctx.exit = H.fstack_box_exit(ctx, cpos.x, cpos.y, g.dx, g.dy)
		ctx.dire_mid = fs.team == 3 and c.anchor and c.anchor[1] == 1064 and ctx.exit <= 540
		ctx.dire_north = fs.team == 3 and c.anchor and c.anchor[1] == 1224
		ctx.radiant_pair = fs.team==2 and c.anchor and (c.anchor[1]==-4013 or c.anchor[1]==-5024)
		ctx.ancients = c.anchor and c.anchor[4]==3
		ctx.pond = fs.team==2 and c.anchor and c.anchor[1]==186
		ctx.radiant_lower = fs.team==2 and c.anchor and c.anchor[1]==-1454
		ctx.edge = Vector(cpos.x + g.dx * ctx.exit, cpos.y + g.dy * ctx.exit, cpos.z)
		ctx.stage = Vector(cpos.x + g.dx * stage_d, cpos.y + g.dy * stage_d, cpos.z)
		ctxs[k] = ctx
	end

	-- Give the primary camp to a spirit that can actually get there. A distant shard spirit is not a substitute.
	local function reach(f, k)
		local pf = Entity.GetAbsOrigin(f)
		if not pf then return math.huge end
		return H.dist2d(pf, ctxs[k].stage) / H.forge_speed(f)
	end
	local usable = #forges
	if fs.replacing then
		local fresh = {}
		for _, f in ipairs(forges) do if not fs.replacing[f] then fresh[#fresh + 1] = f end end
		if #fresh > 0 then
			forges, usable, fs.replacing = fresh, #fresh, nil
		elseif now - state.last_cast_at < 0.85 then
			return
		else
			-- The order may have been dropped. Re-evaluate the live units.
			fs.replacing, fs.committed = nil, false
		end
	end
	-- Invoke locks the planned camp, but the old spirit is still alive
	-- until the summon order. Keep evaluating reach until assignment.
	if not fs.confirmed and usable > 0 then
		local fastest, longest = math.huge, 0
		for k = 1, math.min(usable, #ctxs) do
			local eta = math.huge
			for _, f in ipairs(forges) do eta = math.min(eta, reach(f, k)) end
			if k == 1 then fastest = eta end
			longest = math.max(longest, eta)
		end
		local from_hero = H.dist2d(mp, ctxs[1].stage) / H.forge_speed()
		if fastest > math.max(from_hero + 2, arrival_limit(tta)) and ui.fstack_auto_cast:Get() then
			usable = 0
		elseif tta <= longest * 1.18 + 5.0 or not auto then
			fs.committed = true
		end
	end

	if usable == 0 and busy then return end
	if usable == 0 and tta > 0 then
		local function walk(k)
			local d = H.dist2d(mp, ctxs[k].stage)
			local path = H.fstack_path_len(mp, fs.camps[k], now)
			return math.max(d, path or H.dist2d(mp, ctxs[k].pos)) * (path and 1.10 or 1.22) / H.forge_speed()
		end
		local primary = walk(1)
		local travel = primary
		-- Estimate only the summon time from orb levels. Bind the actual units
		-- after they appear, including a third spirit or a staggered spawn.
		if math.min(q, e) >= 4 or state.last_group_size and state.last_group_size > 1 then
			for k = 2, #ctxs do
				local route = walk(k)
				if route <= tta + 1.0 then travel = math.max(travel, route) end
			end
		end
		local invoked = H.is_invoked(me, K.SPELLS.forge_spirit.ability)
		local fab = NPC.GetAbility(me, K.SPELLS.forge_spirit.ability)
		local inv = NPC.GetAbility(me, "invoker_invoke")
		local cost = (fab and Ability.GetManaCost(fab) or 75) + ((not invoked and inv) and Ability.GetManaCost(inv) or 0)
		local mana_left = NPC.GetMana(me) - cost
		local cd = fab and Ability.GetCooldown(fab) or 0
		local reserve = auto and (NPC.GetMaxMana(me) or 0) * ui.fstack_auto_mana:Get() / 100 or 0
		local need = travel + 3.2 + H.latency() * 2 + (invoked and 0 or 0.65)
		local enough_life = to_spawn + 0.75 < 18 + 6 * H.clamp(q, 1, 9)
		local status
		if not ui.fstack_auto_cast:Get() then
			status = L("fs_disabled")
		elseif q < 1 or e < 1 then
			status = L("fs_levels")
		elseif not enough_life or (tta > need and not fs.committed) then
			status = string.format(L("ivp_fs_st_cast"), math.max(0, tta - need))
		elseif now - state.last_cast_at < 0.85 then
			status = string.format(L("ivp_fs_st_move"), hit_in)
		elseif tta < math.max(0.25, H.dist2d(mp, ctxs[1].stage) / H.forge_speed() - 0.35) then
			status = L("ivp_fs_st_late")
			H.fstack_dbg("late", string.format("skip late summon: %.1fs until attack, %.1fs route", tta, primary), 6)
			state.invoke_q = nil
		elseif H.invis(me, now) then
			state.invoke_q = nil
			status = L("ivp_fs_st_pause")
			H.fstack_dbg("invis", "hero orders blocked: invisibility or fade", 5)
		elseif user_forges > 0 or mana_left < reserve or H.is_hero_channelling(me) or H.hero_disabled(me)
			or (auto and H.fstack_enemy_near(me, ui.fstack_auto_enemy:Get())) then
			state.invoke_q = nil
			status = L("ivp_fs_st_pause")
			H.fstack_dbg("guard", string.format("paused: manual=%d mana_after=%.0f reserve=%.0f enemy=%s", user_forges, mana_left, reserve,
				tostring(auto and H.fstack_enemy_near(me, ui.fstack_auto_enemy:Get()))), 4)
		elseif cd > 0.05 or now < state.ext_busy_until then
			status = cd > 0.05 and string.format(L("fs_cooldown"), cd) or L("fs_busy")
			H.fstack_dbg("cooldown", string.format("waiting: Forge Spirit cd %.2f, hero busy %.2f", cd, math.max(0,state.ext_busy_until-now)), 3)
		elseif now >= fs.cast_try_at then
			if not invoked then
				if state.invoke_q then
					status = L("fs_invoking")
				elseif H.queue_invoke(me, "forge_spirit") then
					fs.committed = true
					status = L("fs_invoking")
					H.fstack_dbg("invoke", string.format("EEQ: %.1fs until impact, %.1fs walk", hit_in, travel))
				else
					local left = inv and Ability.GetCooldown(inv) or 0
					status = left > 0.05 and string.format(L("fs_invoke"), left) or L("fs_busy")
					H.fstack_dbg("inv_cd",string.format("Invoke unavailable: cooldown %.2fs, %.2fs until attack, %.2fs walk",
						left,tta,primary),2)
				end
				fs.cast_try_at = now + 0.10
			else
				local ok, ent = H.can_cast_action(me, "forge_spirit")
				if ok and ent then
					state.invoke_q = nil
					Ability.CastNoTarget(ent, false, true, true, K.ID)
					fs.committed = true
					if #forges > 0 then
						fs.replacing = {}
						for _, old in ipairs(forges) do fs.replacing[old] = true end
					end
					state.last_cast_at, fs.cast_try_at = now, now + 0.85
					H.fstack_dbg("cast", string.format("summon order: %.1fs until impact, %.1fs walk", hit_in, travel))
					status = string.format(L("ivp_fs_st_move"), hit_in)
				else
					status = L("fs_busy")
				end
			end
		end
		if status then fs.status_txt = status end
		return
	end
	if #forges == 0 then return end
	if not fs.committed and tta > 0 then
		fs.status_txt = string.format(L("ivp_fs_st_wait"), hit_in)
		return
	end
	fs.committed = true
	-- A returning verifier must not first be sent farther down the pull ray.
	if to_spawn <= -0.10 then
		if not fs.released then
			fs.released = true
			for _, f in ipairs(forges) do
				local k = fs.assign[f]
				local ctx = k and ctxs[k]
				local st = fs.fst[f]
				local verify = state.check_enabled and st and (st.launched_at or st.aggro_at)
				if not verify and ctx and state.reserved[f] and state.reserved[f] >= now - 0.5 then
					local dist = math.max(50, ctx.run - 50)
					local x, y = ctx.edge.x + ctx.dx * dist, ctx.edge.y + ctx.dy * dist
					local p = Vector(x, y, H.ground_z(x, y, ctx.pos.z))
					if H.fstack_open(p, 45) and H.dist2d(ctx.pos, p) > H.dist2d(ctx.pos, Entity.GetAbsOrigin(f)) + 50 then
						H.fstack_order(player, f, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, p)
					end
				end
			end
		end
		return
	end
	local available = #forges
	if now - state.last_cast_at < 1.25 then state.last_group_size = available end
	local selected, active = H.assign_forges(fs, forges, ctxs, reach, tta, now)
	local n_used = #active
	if fs.available ~= available or fs.count ~= n_used then
		fs.available, fs.count = available, n_used
		H.fstack_dbg("seen", string.format("%d available spirits, %d assigned, %d candidate camps, %.1fs until impact",
			available, n_used, #ctxs, hit_in), 0.1)
	end
	if n_used == 0 then
		local all_clear=true
		for _,c in ipairs(fs.camps) do
			if not H.camp_record(c,clock).clear then all_clear=false break end
		end
		fs.status_txt=L(all_clear and "ivp_fs_st_empty" or "ivp_fs_st_late")
		return
	end
	fs.confirmed, forges = true, selected

	-- creeps of each camp (a creep belongs to the nearest stacked camp) and how they move
	local my_team = Entity.GetTeamNum(me)
	local seen = {}
	local fpos = {}
	for _, f in ipairs(forges) do
		local p = Entity.GetAbsOrigin(f)
		if p then fpos[fs.assign[f]] = p end
	end
	for _, k in ipairs(active) do
		local ctx = ctxs[k]
		ctx.r_max = 0
		for _, u in ipairs(H.neutrals(ctx.pos, 1500, my_team)) do
			if not seen[u] then
				local up = Entity.GetAbsOrigin(u)
				local owner_k, od = k, H.dist2d(up, ctx.pos)
				for _, k2 in ipairs(active) do
					local d2 = H.dist2d(up, ctxs[k2].pos)
					if d2 < od then owner_k, od = k2, d2 end
				end
				local previous = fs.cobs[u]
				if previous then owner_k = previous.camp end
				if owner_k == k and (previous or ((od < 630 or H.fstack_in_box(ctx, up)) and H.belongs_to_camp(u, ctx))) then
					seen[u] = true
					ctx.creeps[#ctx.creeps + 1] = u
					ctx.r_max = math.max(ctx.r_max, (NPC.GetAttackRange(u) or 100))
					local rec = fs.cobs[u]
					if not rec then
						rec = { camp = k, t = now, x = up.x, y = up.y, vx = 0, vy = 0 }
						fs.cobs[u] = rec
					elseif now - rec.t >= 0.12 then
						local dt = now - rec.t
						rec.vx, rec.vy = (up.x - rec.x) / dt, (up.y - rec.y) / dt
						rec.t, rec.x, rec.y = now, up.x, up.y
					end
					local hx, hy = H.norm2d(ctx.pos.x - up.x, ctx.pos.y - up.y)
					local v_home = rec.vx * hx + rec.vy * hy
					local spd = math.sqrt(rec.vx * rec.vx + rec.vy * rec.vy)
					rec.v_home, rec.spd = v_home, spd
					if NPC.IsAttacking(u) then rec.atk_at = now end
					local p, at_forge = fpos[k], false
					if p and spd >= 60 then
						local fx, fy = H.norm2d(p.x - up.x, p.y - up.y)
						at_forge = rec.vx * fx + rec.vy * fy > 80
					end
					if at_forge then rec.tow_at = now end
					if spd < 40 then rec.still_since = rec.still_since or now else rec.still_since = nil end
					-- a forge within this creep's attack range: a standing creep may be shooting it (IsAttacking is not
					-- reliable for creeps), so it is not "idle" until the forge has walked out of its reach
					local reach = (NPC.GetAttackRange(u) or 100) + 90
					local in_reach = p and H.dist2d(p, up) <= reach
					if in_reach then rec.reach_at = now end
					-- An actual turn back takes precedence over recent contact.
					rec.engaged = ((now - (rec.tow_at or -99)) < 1.0) or (spd < 60 and ((now - (rec.atk_at or -99)) < 2.0 or in_reach))
					local inb = H.fstack_in_box(ctx, up)
					if inb then
						ctx.box_creeps[#ctx.box_creeps + 1] = u
					end
					if v_home > 80 and spd > 120 and not at_forge then
						-- walking home (lost aggro / leashed)
						rec.back, rec.return_at = true, now
					else
						rec.back = false
					end
				end
			end
		end
		if ctx.r_max <= 0 then ctx.r_max = 300 end
		local g = fs.geo[k]
		if #ctx.creeps > 0 then g.r_max = ctx.r_max end
		-- Staging and emergency exit only. The pull uses moving waypoints.
		local hold_off = H.clamp(ctx.r_max + 100, 300, 700)
		if g.run and g.run < hold_off + 60 then hold_off = math.max(100, g.run - 60) end
		if tta <= 0 and g.hold_off and g.r_max and g.locked_hold then hold_off = g.hold_off else g.hold_off = hold_off end
		if tta <= 0 and #ctx.creeps > 0 then g.locked_hold = true end
		ctx.hold = Vector(ctx.edge.x + ctx.dx * hold_off, ctx.edge.y + ctx.dy * hold_off, ctx.pos.z)
	end

	local hero_in_box = false
	for _, k in ipairs(active) do
		if H.fstack_in_box(ctxs[k], mp) then hero_in_box = true end
	end

	-- a creep moves at the forge: velocity towards it
	local function toward(u, pf)
		local rec = fs.cobs[u]
		if not rec or not rec.spd or rec.spd < 60 then return false end
		local up = Entity.GetAbsOrigin(u)
		local fx, fy = H.norm2d(pf.x - up.x, pf.y - up.y)
		return (rec.vx * fx + rec.vy * fy) > 80
	end
	-- A neutral may already be fighting someone else. Don't cancel our windup
	-- on that animation or count an unrelated creep's HP drop as our impact.
	local function camp_aggroed(ctx, st, pf)
		if not st.launched_at and now < st.watch_at then return false end
		for _, u in ipairs(ctx.creeps) do
			if toward(u, pf) or (NPC.IsAttacking(u) and not st.attacking[u]) then return true end
			local h0 = st.hp0 and st.hp0[u]
			if u == st.target and h0 and Entity.GetHealth(u) < h0 - 0.5 then return true end
		end
		return false
	end
	local function snap_hp(ctx)
		local hp, attacking = {}, {}
		for _, u in ipairs(ctx.creeps) do
			hp[u], attacking[u] = Entity.GetHealth(u), NPC.IsAttacking(u)
		end
		return hp, attacking
	end
	-- point at distance d from creep position cp towards point tp, kept out of the camp box and out of the trees
	local function approach_point(ctx, cp, tp, d)
		local ux, uy, ul = H.norm2d(tp.x - cp.x, tp.y - cp.y)
		if ul < 1 then ux, uy = ctx.dx, ctx.dy end
		local p = Vector(cp.x + ux * d, cp.y + uy * d, cp.z)
		if H.fstack_in_box(ctx, p) then
			p = Vector(ctx.edge.x + ctx.dx * 50, ctx.edge.y + ctx.dy * 50, ctx.pos.z)
		end
		if not H.fstack_open(p, 45) then
			local t = (p.x - ctx.edge.x) * ctx.dx + (p.y - ctx.edge.y) * ctx.dy
			t = H.clamp(t, 40, math.max(40, (ctx.run or 1000) - 40))
			p = Vector(ctx.edge.x + ctx.dx * t, ctx.edge.y + ctx.dy * t, ctx.pos.z)
		end
		return p
	end
	-- The straight approach from Dire mid to the north camp runs through
	-- the other pack. Pass its east or west edge before aiming at the gate.
	local function pass_mid(f,k,p,dst)
		local g=fs.geo[k]
		if g.passed_mid or tta<1.6 then return dst end
		if g.pass_point then
			if H.dist2d(p,g.pass_point)>85 then return g.pass_point end
			g.passed_mid,g.pass_point,fs.ord_at[f]=true,nil,nil
			return dst
		end
		local mid
		for _,j in ipairs(active) do
			if j~=k and ctxs[j].dire_mid then mid=ctxs[j] break end
		end
		if not mid then return dst end
		local m=mid.pos
		if p.y>=m.y or dst.y<=m.y then return dst end
		local crossing=p.x+(dst.x-p.x)*(m.y-p.y)/(dst.y-p.y)
		if math.abs(crossing-m.x)>=490 then return dst end
		local side=crossing>=m.x and 1 or -1
		local budget=(tta+0.25)*H.forge_speed(f)
		for _,offset in ipairs({535,475,600,-535,-475,-600}) do
			local x=m.x+side*offset
			local corner=Vector(x,m.y,H.ground_z(x,m.y,m.z))
			if H.fstack_open(corner,64) and not H.fstack_in_box(mid,corner)
				and H.dist2d(p,corner)+H.dist2d(corner,dst)<budget then
				g.pass_point=corner
				H.fstack_dbg("pass"..k,string.format("camp %d around mid via (%.0f,%.0f)",k,x,m.y))
				return corner
			end
		end
		return dst
	end
	local function move(f, st, dst, min_gap, min_d)
		local pf = Entity.GetAbsOrigin(f)
		local last = fs.ord_at[f] or -99
		if H.dist2d(pf, dst) > (min_d or 50) and ((st and not st.dst and now - last >= 0.13) or (not NPC.IsRunning(f) and now - last >= (min_gap or 0.3)) or (not st and now - last >= 1.2)
			or (st and st.dst and H.dist2d(st.dst, dst) > 120 and now - last >= 0.15)) then
			H.fstack_order(player, f, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, dst)
			fs.ord_at[f] = now
			if st then st.dst, st.held = dst, false end
		end
	end
	-- The nearest neutral can be isolated on the front edge of a large
	-- stack. Prefer a target surrounded by the pack, with a bounded step.
	local function pack_target(pick,pf,rng,nearest,dmin,speed)
		local points={}
		for i,u in ipairs(pick) do points[i]=Entity.GetAbsOrigin(u) end
		local best,dist,score=nearest,dmin,-math.huge
		local budget=math.max(dmin,rng-20)+math.min(110,speed*0.33)
		for i,p in ipairs(points) do
			local d=H.dist2d(p,pf)
			if d<=budget then
				local s=-math.max(0,d-rng)/speed - 0.001*d
				for _,q in ipairs(points) do
					local dx,dy=p.x-q.x,p.y-q.y
					if dx*dx+dy*dy<=470*470 then s=s+1 end
				end
				if s>score or (s==score and pick[i]==nearest) then best,dist,score=pick[i],d,s end
			end
		end
		return best,dist
	end
	local function attack(f, st, cr, ctx)
		fs.ord_at[f] = now
		st.ord_at, st.target, st.dst, st.held = now, cr, nil, false
		st.hp0, st.attacking = snap_hp(ctx)
		st.launched_at, st.anim_at = nil, nil
		st.approach_d = H.dist2d(Entity.GetAbsOrigin(f), Entity.GetAbsOrigin(cr))
		st.progress_at, st.windup = now, false
		Player.AttackTarget(player, f, cr, false, true, false, K.ID, false)
	end
	local function scout_point(ctx,g,pf)
		local inside=H.fstack_in_box(ctx,pf)
		local gate=sight_gate(ctx,g,pf,H.forge_speed(),tta,now)
		if gate then
			local along=(pf.x-ctx.pos.x)*ctx.dx+(pf.y-ctx.pos.y)*ctx.dy
			if along < -100 and tta>1.55 and H.dist2d(pf,ctx.pos)<1300 then
				-- Do not cut through the pack when approaching from the lane.
				local sx=ctx.dx<0 and -1 or 1
				local side=Vector(ctx.pos.x+sx*485,ctx.pos.y-25,ctx.pos.z)
				if not g.corner and H.fstack_open(side,60) then g.corner=side end
				if g.corner then gate=g.corner end
			end
			if not g.gate_sent then
				g.gate_sent,g.wait_spot=true,nil
				H.fstack_dbg("gate"..ctx.pos.x,string.format("Dire mid staging (%.0f,%.0f) from (%.0f,%.0f)",gate.x,gate.y,pf.x,pf.y))
			end
			return gate
		end
		-- Approach along the planned side while there is time to walk
		-- around the camp. Never cross it to seek vision at attack time.
		if not inside and not g.wait_spot and tta>3 then
			local offset=H.clamp((ctx.run or 190)-40,80,150)
			local dst=Vector(ctx.edge.x+ctx.dx*offset,ctx.edge.y+ctx.dy*offset,ctx.pos.z)
			if H.fstack_open(dst,48) and not H.fstack_in_box(ctx,dst) then
				return H.fstack_stage_step(ctx,g,pf,dst,now)
			end
		end
		local stuck=inside and g.scout_at and now-g.scout_at>=0.5 and H.dist2d(g.scout_pos,pf)<35
		if not g.wait_spot or stuck or (inside and not g.was_inside) then
			g.wait_spot=H.wait_outside(ctx,pf,stuck and g.wait_spot) or ctx.hold
			g.scout_at,g.scout_pos=now,pf
		elseif now-g.scout_at>=0.5 then
			g.scout_at,g.scout_pos=now,pf
		end
		g.was_inside=inside
		return g.wait_spot
	end
	-- Do not walk back to a retreating unit. If the returning unit is out of
	-- reach, tag the nearest member of the same pack to renew group aggro.
	local function urgent_creep(ctx, pf, rng)
		local urgent, best, bd, alt, ad = false, nil, math.huge, nil, math.huge
		for _, u in ipairs(ctx.creeps) do
			local r = fs.cobs[u]
			local d = H.dist2d(Entity.GetAbsOrigin(u), pf)
			local turning = r and r.back and not toward(u, pf)
			local idle = r and not r.engaged and r.still_since and now - r.still_since >= 0.35
				and now - (r.reach_at or -99) > 0.6 and H.fstack_in_box(ctx, Entity.GetAbsOrigin(u))
			local stopped_home = r and now - (r.return_at or -99) < 1 and r.spd < 60 and not NPC.IsAttacking(u)
			if turning or idle or stopped_home then
				urgent = true
				if d < rng - (turning and 55 or 4) and d < bd then best, bd = u, d end
			elseif d < rng - 20 and d < ad then alt, ad = u, d end
		end
		if best then return best, bd end
		if urgent then return alt, ad end
	end

	-- Commit to one outward line. Alternating between either side of the
	-- exit wastes the chase window even if the creep never loses aggro.
	local function pull_point(ctx, st, pf, k, f)
		local dx, dy = ctx.dx, ctx.dy
		local rx, ry = pf.x - ctx.edge.x, pf.y - ctx.edge.y
		local along, side = rx * dx + ry * dy, ry * dx - rx * dy
		-- Once the entire visible pack is clear, avoid extending a long
		-- escape by another 490 every time the spirit nears its goal.
		-- Never shorten the first move or reverse back towards the camp.
		if #ctx.creeps>0 then st.last_clear = #ctx.box_creeps==0 and now or nil end
		if st.aggro_at and st.way and to_spawn<=2.4 and along>=730
			and H.dist2d(pf,ctx.pos)>=1450 and st.last_clear and now-st.last_clear<=2.4
			and not H.fstack_in_box(ctx,pf) and Entity.GetHealth(f)>240 then
			local safe=true
			for _,u in ipairs(ctx.creeps) do
				local keep = math.max(660,H.forge_attack_range(me,f)+90,(NPC.GetAttackRange(u) or 100)+180)
				if H.dist2d(pf,Entity.GetAbsOrigin(u)) < keep+math.max(0,to_spawn)*220 then
					safe=false
					break
				end
			end
			if safe and H.dist2d(pf,st.way)<=115 then return nil end
		end
		local stalled = false
		if st.way and H.dist2d(pf, st.way) > 115 then
			local left = H.dist2d(pf, st.way)
			if left < st.remaining - 28 or NPC.IsStunned(f) then
				st.remaining, st.advanced = left, now
			end
			-- A lost first move inside the box costs the back row its exit.
			-- Retry straight once before trying the usual diagonal detour.
			if ((ctx.radiant_pair and along<0) or (separate and along<80)) and st.aggro_at and not st.exit_retry
				and now-st.aggro_at<0.7 and now-st.advanced>=0.27+H.latency() then
				st.exit_retry,st.advanced,st.dst=true,now,nil
				return st.way
			end
			stalled = now - st.advanced >= 0.45 + H.latency()
			if not stalled and (st.way.x-pf.x)*dx + (st.way.y-pf.y)*dy > 50 then return st.way end
		end
		local limit = math.max(100, ctx.run - 45)
		local want = math.max(limit, along + 490)
		local sign = side >= 0 and 1 or -1
		local function point(a, b)
			local x, y = ctx.edge.x + dx * a - dy * b, ctx.edge.y + dy * a + dx * b
			return Vector(x, y, H.ground_z(x, y, ctx.pos.z))
		end
		local function path(a, b)
			local dst = point(a, b)
			local dist = H.dist2d(pf, dst)
			if dist < 110 or H.fstack_in_box(ctx, dst) then return end
			for _, j in ipairs(active) do
				if j ~= k and H.fstack_in_box(ctxs[j], dst) then return end
			end
			local steps = math.ceil(dist / 85)
			for i = 1, steps do
				local t = i / steps
				local p = point(along + (a - along) * t, side + (b - side) * t)
				if not H.fstack_open(p, 48) then return end
			end
			return dst
		end
		local lane = H.clamp(side, -90, 90)
		local dest
		if stalled then
			-- A running animation alone is not progress. Try a short step
			-- around the obstruction while continuing away from the box.
			st.dst = nil
			dest = path(math.max(160,along+350), side+sign*175)
				or path(math.max(160,along+350), side-sign*175)
			H.fstack_dbg("stalled"..k, string.format("camp %d pull stalled %.0f past edge, reissuing move",k,along),0.5)
		end
		dest = dest or path(want, lane) or path(want, 0)
			or path(want, side + sign * 170) or path(want, side - sign * 170)
			or path(along + 340, side) or path(along + 300, side + sign * 230)
			or path(along + 300, side - sign * 230)
		if not dest then
			-- A narrow or obstructed exit: try short forward diagonals first.
			for _, offset in ipairs({ 155, -155, 80, -80, 0 }) do
				dest = path(along + 140, side + offset)
				if dest then break end
			end
		end
		-- An off-axis approach may start behind a tree. Let game pathing
		-- join the pre-checked centre line instead of leaving attack active.
		if not dest and along < limit - 120 then
			local p = point(limit, 0)
			if H.fstack_open(p, 40) and not H.fstack_in_box(ctx, p) then
				dest = p
				for _, j in ipairs(active) do
					if j ~= k and H.fstack_in_box(ctxs[j],p) then dest = nil break end
				end
			end
		end
		if not dest and H.fstack_in_box(ctx,pf) then dest=H.wait_outside(ctx,pf,st.way) end
		if not dest then return nil end
		st.way, st.remaining, st.advanced = dest, H.dist2d(pf,dest), now
		return dest
	end

	local any_hit, any_pull, any_rehit, n_out_creeps = false, false, false, 0
	local next_impact
	local driven = {}
	for _, f in ipairs(forges) do
		local k = fs.assign[f] or 1
		local ctx = ctxs[k]
		local pf = Entity.GetAbsOrigin(f)
		local rng = H.forge_attack_range(me, f)
		driven[#driven + 1] = f
		if ctx and pf then
			-- hit spot: as close to the hold point as possible while the nearest creep is within hit_d
			local near_cr, nd, cr, dcr = nil, math.huge, nil, math.huge
			local pick = #ctx.box_creeps > 0 and ctx.box_creeps or ctx.creeps
			for _, u in ipairs(pick) do
				local cp = Entity.GetAbsOrigin(u)
				local d = H.dist2d(cp, ctx.hold)
				if d < nd then near_cr, nd = u, d end
				d = H.dist2d(cp, pf)
				if d < dcr then cr, dcr = u, d end
			end
			local speed = H.forge_speed(f)
			local dense = ctx.radiant_pair and #pick >= (ctx.ancients and 6 or 10)
			if dense and tta<=2.0 and (not fs.fst[f] or (fs.fst[f].mode=="hit" and not fs.fst[f].ord_at)) then
				cr,dcr=pack_target(pick,pf,rng,cr,dcr,speed)
			end
			local walk = math.max(0, dcr - rng) / speed
			local lead = H.shot_lead(f, math.min(rng, dcr))
			local g, spot = fs.geo[k], ctx.hold
			local stand_off = dense and not ctx.ancients and rng+65 or hit_d
			if near_cr and nd > stand_off then
				spot = approach_point(ctx, Entity.GetAbsOrigin(near_cr), ctx.hold, stand_off)
			end
			-- Time the vision pass to reach firing range just before the order.
			-- Never treat a missing target in fog as a confirmed clear.
			local d_camp=H.dist2d(pf,ctx.pos)
			-- A missing target is a reason to walk closer, including after a
			-- brief glimpse. Don't require an ally to light up the camp.
			local inner=d_camp<260 and tta<=0.42
			local deeper=inner or (d_camp<395 and tta<=0.85)
			local lost=g.revealed and not near_cr
			local retry=g.look and not near_cr and now>=g.look_until-0.18
				and H.dist2d(pf,g.look)>75 and not g.sight_detour
			local approaching_gate=g.gate and H.dist2d(pf,g.gate)>230 and tta>0.68
			local advance=not g.looked or (deeper and not g.deep) or (inner and not g.inner) or lost or retry
			if not near_cr and not approaching_gate and advance and not fs.fst[f]
				and (tta>0.05 or (tta> -1.85 and to_spawn>4.65))
				and now >= (g.sight_retry or 0) and tta<=H.clamp((d_camp-310)/speed+0.78,0.95,4.0) then
				g.sight_retry=now+0.18
				local _,full=H.farm_camp_visibility(ctx.pos,ctx.box)
				if not full and not fs.camps[k].empty then
					local goal,duration,budget
					local radius=inner and 105 or deeper and 230 or 340
					if ctx.dire_mid and g.gate and d_camp<730 and H.dist2d(pf,g.gate)>230 and not retry and not inner then
						-- From the side of the tree line the radial step can
						-- hit a trunk. Aim at a point on the verified exit.
						local r=deeper and 230 or 315
						local x,y=ctx.pos.x+ctx.dx*r,ctx.pos.y+ctx.dy*r
						local dst=Vector(x,y,H.ground_z(x,y,ctx.pos.z))
						local walk=H.dist2d(pf,dst)/speed
						if walk<to_spawn-3.85 and H.fstack_open(dst,55) then
							goal,duration=dst,math.min(2.15,walk+0.65)
						end
					end
					if not goal then goal,duration,budget=sight_step(ctx,pf,speed,to_spawn,radius,retry and g.look,now) end
					if goal then
						if retry then g.sight_detour=true end
						if inner then g.inner=true end
						if deeper then
							g.deep,g.probe_hp=true,g.probe_hp or Entity.GetHealth(f)
							-- Reserve time for a root before breaking off the final approach.
							duration=math.min(budget or to_spawn-3.25,math.max(duration,math.min(to_spawn-3.25,2.4)))
						end
						g.revealed=nil
						g.looked,g.look,g.look_until,fs.ord_at[f]=true,goal,now+duration,nil
						H.fstack_dbg("sight"..k,string.format("camp %d checking vision from %.0f to %.0f, %.2fs budget",
							k,d_camp,H.dist2d(goal,ctx.pos),duration),0.12)
					end
				end
			end
			-- The adjusted shot time can be later than the nominal one.
			-- Keep the revealed camp in view until the shot is ordered.
			-- The original return deadline still applies whenever vision drops.
			if ctx.dire_mid and g.gate and not g.look and near_cr and not fs.fst[f]
				and not g.revealed and d_camp<=530 and tta<=1.65 then
				-- The pack can show up while rounding the trees. The usual
				-- ranged holding point would take us straight back into fog.
				local x,y=ctx.pos.x+ctx.dx*380,ctx.pos.y+ctx.dy*380
				local dst=Vector(x,y,H.ground_z(x,y,ctx.pos.z))
				local along=(pf.x-ctx.pos.x)*ctx.dx+(pf.y-ctx.pos.y)*ctx.dy
				if along>90 and H.fstack_open(dst,55) then
					g.look,g.looked,g.look_until,g.revealed=dst,true,now+math.max(0.55,tta+0.6),true
					fs.ord_at[f]=nil
					H.fstack_dbg("revealed"..k,string.format("camp %d gate revealed %d at %.0f",k,#pick,d_camp))
				end
			end
			local leave_blind=g.look and not near_cr and (now>=g.look_until or to_spawn<=3.35
				or tta<=(g.deep and -2.75 or ctx.dire_mid and -1.78 or -0.65))
			if g.look and near_cr and not g.revealed then
				g.revealed=true
				-- Keep sight without walking deeper into the pack while
				-- waiting for the adjusted shot time.
				local x,y,d=H.norm2d(pf.x-ctx.pos.x,pf.y-ctx.pos.y)
				if d>850 then
					-- The pack appeared during the normal approach. Let the
					-- regular firing spot use the unit's full attack range.
					g.look,g.looked=nil,nil
				elseif d<=390 and dcr<=rng-20 and H.dist2d(g.look,ctx.pos)<d-65 and tta> -0.5 then
					-- The target appeared before we reached the search point.
					-- Stay just inside vision instead of continuing to the centre.
					local r=math.max(65,d-48)
					local stop=Vector(ctx.pos.x+x*r,ctx.pos.y+y*r,pf.z)
					if H.fstack_open(stop,45) then
						g.look,fs.ord_at[f]=stop,nil
						move(f,nil,stop,0.10,15)
					end
				elseif d>390 and not (ctx.dire_mid and g.gate and H.dist2d(pf,g.gate)>230) then
					local r=math.min(425,d-45)
					local stop=Vector(ctx.pos.x+x*r,ctx.pos.y+y*r,ctx.pos.z)
					if H.fstack_open(stop,55) then
						g.look,fs.ord_at[f]=stop,nil
						move(f,nil,stop,0.10,15)
					end
				end
				H.fstack_dbg("revealed"..k,string.format("camp %d revealed %d at %.0f",k,#pick,H.dist2d(ctx.pos,pf)))
			end
			if g.look and (leave_blind or fs.fst[f]) then
				g.look,g.wait_spot,fs.ord_at[f]=nil,nil,nil
			end
			if g.look then
				spot=g.look
			elseif not near_cr then
				spot=scout_point(ctx,g,pf)
			elseif g.wait_spot then
				g.wait_spot,g.was_inside=nil,nil
			end

			-- Reserve time for the slowest creep to clear the actual exit.
			-- Early hits on a short exit let the pack return before the spawn.
			local delay,slowest,crossing,adjust = 0,math.huge,0,0
			if ui.adapt:Get() and not fs.fst[f] and #ctx.creeps > 0 then
				for _, u in ipairs(ctx.creeps) do
					local up = Entity.GetAbsOrigin(u)
					local speed_u = H.clamp(NPC.GetMoveSpeed(u) or 300, 180, 480)
					slowest = math.min(slowest,speed_u)
					local out = H.fstack_box_exit(ctx, up.x, up.y, ctx.dx, ctx.dy)
					crossing = math.max(crossing, out / speed_u)
				end
				local margin = 2.90 + math.min(0.55, math.max(0, #ctx.creeps-3)*0.12)
					+ H.clamp((ctx.r_max-200)/500, 0, 0.55)
				local window = H.clamp(crossing + margin, 4.65, 5.35)
				delay = H.clamp(60 - window - atk_sec, 0, 1.65)
				-- Ranged packs can spend the first second attacking in place.
				if ctx.r_max >= 300 then delay = math.max(0, delay - 0.95) end
				if #ctx.creeps >= 6 and (Entity.GetHealth(f) <= 400 or #ctx.creeps >= 8) and ctx.r_max <= 300 then
					delay = math.max(delay, math.min(1.45, 55.8-atk_sec))
				end
				-- On long approaches the spirit can already be safely
				-- retreating when the missile lands. Don't grant the enemy
				-- the whole walking time again as part of the chase.
				local long_shot = ctx.exit>=650 and rng>=400 and walk<=2
				if (ctx.pond or ctx.radiant_lower) and walk<=2 then
					-- The pull starts at launch. Leave a shorter chase for
					-- fast melee creeps, and room for a slow ranged opener.
					local slow=slowest<300 and ctx.r_max>=250
					local span=slow and H.clamp(crossing+3.1,5.25,5.7)
						or H.clamp(crossing+2.10,4.0,4.65)
					-- The back row of an existing stack needs extra room,
					-- but the first row can return on the default :54 hit.
					if #ctx.creeps>=6 then span=math.min(span+0.35,slow and 5.65 or 4.95) end
					if long_shot and #ctx.creeps<=5 then span=math.min(span,5.0) end
					delay=H.clamp(60-atk_sec-span,0,2.1)
				elseif dense and walk<=2 then
					-- The last unit must cross before :00 without letting
					-- the front row return. Walk and flight are counted below.
					local span
					if ctx.ancients then
						-- On the long east exit the front row can reach its
						-- leash before the slowest unit clears the box.
						span=H.clamp(crossing+1.30,4.35,ctx.exit>700 and 4.50 or 4.70)
					elseif #pick>=14 and rng>=400 then
						-- Leave less time for a large pack to surround a
						-- rooted spirit. Keep enough for the back row.
						span=H.clamp(crossing+1.80,3.98,4.42)
					else
						span=H.clamp(crossing+2.10,4.30,slowest<300 and 4.85 or 4.65)
					end
					-- The longer south-east exit often requires turning away
					-- from HOLD and walking a step before the first shot.
					if not ctx.ancients and ctx.exit>540 and walk>0 then
						span=span+math.min(0.20,walk)
					end
					delay=H.clamp(60-atk_sec-span,0,2.05)
				elseif ctx.ancients and #ctx.creeps<6 and walk<=2 then
					local span = ctx.exit>700 and H.clamp(crossing+0.65,4.25,4.65)
						or H.clamp(crossing+2.25,4.55,4.95)
					delay=H.clamp(60-atk_sec-span,0,1.75)
				elseif ctx.ancients and #ctx.creeps>=6 and walk<=2.0 then
					-- The stacked pack turned around on a :53.9 impact.
					-- Preserve time for slow units without a six-second chase.
					local window_out=H.clamp(crossing+2.10,4.90,5.15)
					delay=H.clamp(60-atk_sec-window_out,0,1.35)
				elseif ctx.dire_north and #ctx.creeps <= 3 and ctx.r_max <= 220 and walk <= 1.35 then
					-- The melee pair at evil_4 crossed the diagonal by :58
					-- and repeatedly returned at :58.5. Shift the impact later.
					local window_out = H.clamp(crossing + 1.95, 4.35, 5.25)
					delay = H.clamp(60 - atk_sec - window_out, 0, 1.65)
				elseif separate and not ctx.dire_mid and not ctx.dire_north and ctx.exit<=560 and #pick<=3
					and slowest>=300 and ctx.r_max>=300 and walk<=1 then
					-- A fast melee escort can return early even if the front
					-- neutral attacks from range. Keep the final walk separate.
					delay=H.clamp(60-atk_sec-H.clamp(crossing+2.9,4.7,5.25),0,1.35)
				elseif ctx.dire_mid and walk <= 1.05 and #ctx.creeps<=5 and ctx.r_max>=300 and slowest<300 then
					-- Slow ranged groups can spend the start of the pull firing
					-- or rooting the spirit. Leave them a longer crossing window.
					local window_out=H.clamp(crossing+3.45,5.30,5.65)
					delay=H.clamp(60-atk_sec-window_out,0,1.45)
				elseif ctx.dire_mid and walk <= 1.05 and #ctx.creeps<=5 and ctx.r_max<=220 and slowest>=300 then
					-- The short exit at evil_5 lets a small pack cross early
					-- and turn back before :00. Time the impact, not the order.
					local window_out=H.clamp(crossing+2.35,3.85,4.25)
					if #ctx.creeps>3 then window_out=window_out+0.20 end
					delay=H.clamp(60-atk_sec-window_out,0,2.25)
				elseif ctx.dire_mid and walk <= 1.05 then
					-- The short evil_5 exit often leaves a low-level spirit
					-- just out of range. Keep the impact adjustment even if
					-- the last step is needed; walk is subtracted below.
					local window_out = H.clamp(crossing + 2.8, 4.65, 5.2)
					if #ctx.creeps >= 6 then window_out = math.min(window_out, 4.8) end
					delay = H.clamp(60 - atk_sec - window_out, 0, 1.45)
				elseif ctx.radiant_pair and not ctx.ancients and ctx.r_max>=300
					and slowest>=310 and #ctx.creeps<=3 and walk<=2.0 then
					-- The melee escorts of a fast ranged pack can turn back
					-- early. Slow ranged packs still need the full crossing time.
					window = H.clamp(crossing + 2.45, 4.30, 5.20)
					delay = H.clamp(60 - atk_sec - window, 0, 1.55)
				elseif ctx.radiant_pair and ctx.r_max<=220 and #ctx.creeps<=5 and walk<=2.0 then
					-- The approach is subtracted below. Keep the impact
					-- window even if the last step starts outside attack range.
					if slowest>=320 and #ctx.creeps<=3 then
						window=H.clamp(crossing+2.55,4.30,4.85)
					end
					delay=H.clamp(60-atk_sec-window,0,1.75)
				elseif ctx.exit<=400 and slowest>=320 and ctx.r_max<=220 and #ctx.creeps<=3 and walk<=1 then
					-- A fallback camp may have a much shorter exit than the
					-- original one. Fast melee packs can get back before :00.
					delay=H.clamp(60-atk_sec-H.clamp(crossing+2.55,4.0,4.3),0,2.0)
				elseif #ctx.creeps>=6 and walk<=1.5 then
					-- The approach is subtracted below. On an existing stack
					-- even a tiny last step used to reset the entire delay.
					local slow = slowest<300 and ctx.r_max>=250
					local span = slow and H.clamp(crossing+2.6,4.95,5.25)
						or H.clamp(crossing+2.30,4.45,4.85)
					delay=H.clamp(60-atk_sec-span,0,1.65)
				elseif #ctx.creeps<=5 and walk<=1.5 and ctx.exit > rng - 50 and walk > 0 then
					-- The approach is already subtracted from the order time below.
					-- Keep the adjustment on a cardinal exit too. A slow
					-- ranged pack can take the first shot standing still.
					local slow = slowest<300 and ctx.r_max>=250
					local span = slow and H.clamp(crossing+3.1,5.25,5.70)
						or H.clamp(crossing+2.25,4.35,5.15)
					if long_shot then span=math.min(span,slow and 5.0 or 4.65) end
					delay = H.clamp(60-atk_sec-span,0,1.65)
				elseif ctx.exit > rng - 50 and walk > 0 then
					delay = 0
				end
				if (ctx.radiant_pair or ctx.dire_north or ctx.dire_mid) and walk<=2 and #pick>0 then
					local prev=state.pull_timing[fs.camps[k].key]
					if prev and math.abs(fs.spawn-prev.spawn-60)<0.2 and prev.dx*ctx.dx+prev.dy*ctx.dy>0.96
						and ((dense and math.abs(prev.count-#pick)<=math.max(2,prev.count*0.25))
							or ((ctx.dire_north or ctx.dire_mid) and math.abs(prev.seen-#pick)<=1)
							or (g.revealed and prev.partial and math.abs(prev.seen-#pick)<=1)) then
						adjust=prev.adjust
						delay=math.max(0,delay-adjust)
					end
				end
			end
			-- Large spawn boxes can put the safe waiting spot well outside attack
			-- range. Budget the final approach as well as the projectile flight.
			-- At close range the front ancient can already be following
			-- the spirit. Avoid sending it back before the long box clears.
			if g.deep and ctx.ancients and ctx.exit>=600 and cr and dcr<300
				and #ctx.creeps<=4 and ui.adapt:Get() then delay=math.min(1.70,delay+0.24) end
			local order_in = tta + delay
			if cr and walk > 0 then
				order_in = math.min(order_in, hit_in + delay - lead - math.min(2.2, walk))
			end
			if not fs.fst[f] then
				local stage = to_spawn <= 7.5 and 2 or (to_spawn <= 10 and 1 or 0)
				if stage > (g.logged_stage or 0) then
					g.logged_stage = stage
					H.fstack_dbg("ready"..k, string.format(
						"camp %d approach hp=%.0f dist=%.0f run=%s stun=%s targets=%d nearest=%.0f range=%.0f order_in=%.2f exit=%.0f delay=%.2f",
						k, Entity.GetHealth(f), H.dist2d(ctx.pos,pf), tostring(NPC.IsRunning(f)),
						tostring(NPC.IsStunned(f)), #pick, cr and dcr or -1, rng, order_in, ctx.exit, delay), 0.1)
				end
			end
			if (order_in > 0 or (g.look and not cr)) and not fs.fst[f] then
				next_impact = math.min(next_impact or math.huge, hit_in + delay)
				if near_cr and not g.look then spot = H.fstack_stage_step(ctx, g, pf, spot, now) end
				if separate and ctx.dire_north and not g.look then spot=pass_mid(f,k,pf,spot) end
				local arrival=g.look and 24 or 60
				if H.dist2d(pf, spot) > arrival then
					move(f, nil, spot, 0.30, arrival)
				elseif not H.fstack_in_box(ctx,pf) and (NPC.IsAttacking(f) or NPC.IsRunning(f)) and now - (fs.ord_at[f] or -99) > 0.35 then
					H.fstack_order(player, f, Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION, nil, pf)
					fs.ord_at[f] = now
				end
			else
				local st = fs.fst[f]
				if not st then
					g.look=nil
					st = { mode = "hit", tries = 0 }
					if ctx.radiant_pair or ctx.dire_mid or ctx.dire_north then
						st.seen,st.adjust,st.partial=#pick,adjust,g.revealed
					end
					if dense then
						st.dense_upper=not ctx.ancients
						st.pack=#pick
						H.fstack_dbg("dense"..k, string.format(
							"camp %d dense pack=%d heading=%.1f exit=%.0f target_dist=%.0f walk=%.2f delay=%.2f correction=%+.2f",
							k, #pick, math.deg(math.atan(ctx.dy,ctx.dx)), ctx.exit, dcr, walk, delay,adjust), 0.5)
					end
					if ctx.dire_mid and ui.adapt:Get() and #ctx.creeps<=5 then
						st.mid_small=true
					end
					fs.fst[f] = st
				end
				-- The back row sometimes appears only as the spirit walks
				-- into range. Keep the largest observed pack for feedback.
				if ctx.dire_mid or ctx.dire_north then
					st.pack=math.max(st.pack or 0,#ctx.creeps)
				end
				if ctx.radiant_pair and #ctx.creeps>=(ctx.ancients and 6 or 10) then
					st.pack=math.max(st.pack or 0,#ctx.creeps)
					st.dense_upper=not ctx.ancients
				end
				if ctx.dire_north and ui.adapt:Get() and #ctx.creeps > 0 and #ctx.creeps <= 3 and ctx.r_max <= 220 then
					st.north_melee = true
				end
				if ctx.dire_mid and ui.adapt:Get() and #ctx.creeps >= 6 then
					st.dense_dire = true
				end
				if not cr and not st.ord_at and not st.launched_at and not st.aggro_at and st.mode=="hit" then
					st.mode,st.blind,st.ord_at,st.target,st.dst="pull",true,nil,nil,nil
					local center,full=H.farm_camp_visibility(ctx.pos,ctx.box)
					H.fstack_dbg("missing"..k,string.format("camp %d no target from (%.0f,%.0f), center=%s full=%s probe=%s, waiting outside",
						k,pf.x,pf.y,tostring(center),tostring(full),tostring(g.looked==true)))
				end
				if (st.blind or st.late) and cr and to_spawn > walk + lead + 1.15 and not st.launched_at then
					st.mode, st.blind, st.late, st.held = "hit", nil, nil, false
				end
				if st.mode == "hit" then
					any_hit = true
					if st.ord_at then
						local tgt_ok = st.target and Entity.IsAlive(st.target) and not Entity.IsDormant(st.target)
						if st.launched_at or camp_aggroed(ctx, st, pf) then
							st.mode, st.ord_at, st.held, st.aggro_at = "pull", nil, false, now
							local dest = pull_point(ctx, st, pf, k, f)
							if dest then move(f, st, dest, 0.13, 30) end
							H.fstack_dbg("drag" .. k, string.format("camp %d pulling %d, %.2fs to spawn", k, #ctx.creeps, to_spawn), 0.5)
						else
							-- An accepted order is not a shot. Retry a dropped one while
							-- idle, giving the windup and any in-flight shot time to land.
							local age = now - st.ord_at
							local running, attacking = NPC.IsRunning(f), NPC.IsAttacking(f)
							local idle = not running and not attacking
							if attacking then st.windup = true end
							-- Use projectile travel to leave the reach of a ranged pack.
							-- If launch events are unavailable, wait out a full observed
							-- attack point. An order by itself never triggers this move.
							if (ctx.r_max >= 350 or (ctx.radiant_pair and rng <= 400)) and tgt_ok then
								if attacking then st.anim_at = st.anim_at or now else st.anim_at = nil end
								if st.anim_at and now >= st.watch_at and now - st.anim_at >= H.shot_lead(f, 0) - H.latency() then
									-- A lost first move can leave a short-range spirit
									-- in the camp until impact. Retry the same exit.
									local dest = st.dst or pull_point(ctx, st, pf, k, f)
									if dest then move(f, st, dest, 0.12, 30) end
								end
							end
							if not idle then st.responded = true end
							local timeout = math.max(1.8, st.impact_wait)
							if idle then
								timeout = (walk > 0 and not st.responded) and 0.68 + H.latency() or st.impact_wait
								-- A dropped, unstarted order needs no flight-time
								-- allowance. Never interrupt a windup or a live projectile.
								if st.mid_small and not st.responded and not NPC.IsStunned(f) then
									timeout=math.min(timeout,math.max(0.39,H.shot_lead(f,0)+0.06))
								end
							end
							-- Running can still be the old staging move. Retry
							-- only before windup, and give the last attempt its
							-- full budget to turn or walk around an obstacle.
							if tgt_ok and st.tries < 2 and not st.windup then
								local gap = H.dist2d(pf, Entity.GetAbsOrigin(st.target))
								local stalled = now - st.progress_at
								-- A stationary spirit can be turning into the walk.
								-- Count a first step before considering a retry.
								local grace=st.pack and 0.40 or 0.26
								if gap < st.approach_d - (st.pack and 12 or 24) or NPC.IsStunned(f) then
									st.approach_d, st.progress_at = gap, now
								elseif (gap > rng + 55 and stalled >= grace + H.latency())
									or (running and gap > rng + 20 and now >= st.watch_at + 0.16 and stalled > 0.15)
									or (idle and gap <= rng + 55 and stalled >= H.shot_lead(f, 0) + 0.12) then
									timeout = 0
								end
							end
							-- A brief vision gap just after the order is not
							-- proof of a missed shot. Let the launch event arrive.
							local lost = not tgt_ok and age>=math.min(st.impact_wait,0.50+H.latency())
							if lost or (tgt_ok and age >= timeout) then
								st.ord_at = nil
								st.tries = st.tries + 1
								H.fstack_dbg("retry" .. k, string.format("camp %d no shot or aggro after %.2fs", k, age), 0.4)
								if st.tries >= 3 then st.mode, st.held = "pull", false end
							end
						end
					else
						if cr and walk + lead + 1.15 < to_spawn then
							-- Do not submit two first attacks on the same tick.
							-- Keep the second target live until its own order goes out.
							if not separate or now-(fs.last_attack_at or -99)>=0.055 or to_spawn<2.1 then
								fs.last_attack_at=now
								st.watch_at = now + walk + H.shot_lead(f, 0) - 0.10
								st.impact_wait, st.responded = walk + lead + 0.14, false
								attack(f, st, cr, ctx)
								H.fstack_dbg("hit" .. k, string.format("camp %d attack at %.0f (range %.0f, walk %.2fs), %.2fs to spawn", k, dcr, rng, walk, to_spawn), 0.4)
							end
						else
							st.mode, st.held, st.late = "pull", false, true
							H.fstack_dbg("late_hit" .. k, string.format("camp %d too far: %.0f, %.2fs to spawn", k, dcr, to_spawn))
						end
					end
				elseif st.blind and g.probe_hp and (st.escape or NPC.IsStunned(f) or Entity.GetHealth(f)<g.probe_hp) then
					-- The pack may already be chasing even before it comes into
					-- view. Leave along the full route without claiming a hit.
					st.escape=true
					local dest=pull_point(ctx,st,pf,k,f)
					if dest then move(f,st,dest,0.15,32) end
				elseif (st.blind or st.late) and not st.aggro_at then
					local outside=scout_point(ctx,g,pf)
					if H.fstack_in_box(ctx,pf) or H.dist2d(pf,outside)>60 then
						move(f,st,outside,0.2,35)
					elseif not st.held and NPC.IsRunning(f) then
						H.fstack_order(player, f, Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION, nil, pf)
						fs.ord_at[f], st.held = now, true
					end
					fs.status_txt = L(st.blind and "fs_outside" or "ivp_fs_st_late")
				else
					if st.mode == "rehit" then
						local valid = st.target and Entity.IsAlive(st.target) and not Entity.IsDormant(st.target)
						-- Only wait for the windup, never for the projectile's flight.
						local out = valid and now - st.ord_at > H.latency() + 0.1 and NPC.IsRunning(f)
							and not NPC.IsAttacking(f) and H.dist2d(pf, Entity.GetAbsOrigin(st.target)) > rng + 20
						if st.launched_at or not valid or out or now >= st.resume_at or to_spawn <= 0.8 then
							st.mode, st.ord_at, st.rehit_at, st.way = "pull", nil, now, nil
						end
					end
					-- Remember the initial pack size even as the front row
					-- leaves vision. A second shot can stall the entire pull.
					local can_turn = not st.dense_upper
						and (not st.dense_dire or ((st.pack or 0)<8 and not st.rehit_at and to_spawn > 2.55 and #ctx.box_creeps > 0))
						and (not st.north_melee or (to_spawn > 2.25 and #ctx.box_creeps > 0))
					if can_turn and st.mode == "pull" and st.aggro_at and to_spawn > 1.20 and not NPC.IsStunned(f)
						and now - (st.rehit_at or st.aggro_at) >= 0.95 and not H.fstack_in_box(ctx, pf) then
						local target, dist = urgent_creep(ctx, pf, rng)
						if target and to_spawn > H.shot_lead(f, dist) + 0.6 then
							st.mode, st.resume_at = "rehit", now + H.shot_lead(f, 0) + 0.22
							attack(f, st, target, ctx)
							H.fstack_dbg("turn" .. k, string.format("camp %d re-aggro at %.0f, %.2fs to spawn", k, dist, to_spawn), 0.4)
						end
					end
					if st.mode == "rehit" then
						any_rehit = true
					else
						any_pull = true
						local dest = pull_point(ctx, st, pf, k, f)
						local gap = st.aggro_at and now - st.aggro_at < 0.8 and 0.13 or 0.20
						if dest then move(f, st, dest, gap, 32) end
					end
				end
				-- never stand in the box at the spawn check
				if not (st.blind or st.late) and (st.mode ~= "pull" or not st.way)
					and H.fstack_in_box(ctx, pf) and to_spawn <= H.dist2d(pf, ctx.edge) / H.forge_speed(f) + 0.55 then
					st.mode, st.held = "pull", false
					move(f, st, ctx.hold, 0.1, 30)
				end
			end
		end
	end
	H.fstack_claim(player, fs, driven, tta, now)
	for _, k in ipairs(active) do
		for _, u in ipairs(ctxs[k].creeps) do
			if not H.fstack_in_box(ctxs[k], Entity.GetAbsOrigin(u)) then n_out_creeps = n_out_creeps + 1 end
		end
	end
	local n_in = 0
	for _, k in ipairs(active) do n_in = n_in + #ctxs[k].box_creeps end
	local txt
	if hero_in_box and to_spawn <= 8 and to_spawn > -1 then
		txt = L("ivp_fs_st_hero_box")
	elseif next_impact and not any_hit then
		txt = string.format(L("ivp_fs_st_move"), next_impact)
	elseif any_hit then
		txt = L("ivp_fs_st_hit")
	elseif any_rehit and to_spawn > 0 then
		txt = string.format(L("ivp_fs_st_box"), math.max(1, n_in))
	elseif any_pull then
		txt = (to_spawn > 0) and string.format(L("ivp_fs_st_hold"), n_out_creeps) or L("ivp_fs_st_retreat")
	end
	if txt then
		fs.status_txt = (available >= 2) and (txt .. "  [" .. n_used .. "/" .. available .. "]") or txt
	end
	fs.dbg = { camps = n_used, inbox = n_in, out = n_out_creeps, to_spawn = to_spawn }
	if to_spawn <= 0.1 and to_spawn > -1.5 and fs.res_cycle ~= cycle then
		fs.res_cycle = cycle
		H.fstack_dbg("res", string.format("spawn check: %d camp(s), %d creeps in the box, %d pulled out, %d forges", n_used, n_in, n_out_creeps, #forges))
	end
end


-- Compare identities, not the number inside the box at :59. Outgoing
-- neutrals may still be far away or crossing back through the spawn.
function H.verify_spawn(me,t,clock,now)
	local c,f=t.c,t.unit
	local elapsed=clock-t.spawn
	local skip
	if not state.check_enabled then skip="check off"
	elseif not t.st or not (t.st.launched_at or t.st.aggro_at) then skip="no aggro or shot"
	elseif not next(t.known) then skip="no visible pack before spawn"
	elseif not f or elapsed>9 then skip="unavailable"
	elseif focus_active(f,now) or (state.manual_until[f] or -99)>=now then skip="manual" end
	if skip then
		if c.pos then
			H.fstack_dbg("after"..c.key,string.format("after spawn camp %d (%.0f,%.0f): unsure, %s",
				t.k,c.pos.x,c.pos.y,skip),0.3)
		end
		return true
	end
	if elapsed<0.20 or now<(t.verify_at or 0) then return false end
	t.verify_at=now+0.16
	local old,inside,fresh=0,0,0
	local units,ok=H.neutrals(c.pos,2400,Entity.GetTeamNum(me))
	for _,u in ipairs(units) do
		local p=Entity.GetAbsOrigin(u)
		local in_box=p and (c.box and H.farm_point_in_box(p,c.box,0) or (not c.box and H.fstack_in_box(c,p)))
		if not p then ok=false
		elseif t.known[u] then
			old=old+1
			if in_box then inside=inside+1 end
		elseif in_box and H.belongs_to_camp(u,c) then
			fresh=fresh+1
		end
	end
	local center,full=H.farm_camp_visibility(c.pos,c.box)
	-- Verify the spawn area separately when the far corners are hidden.
	-- A negative scan in fog, an empty box and stale units are inconclusive.
	local core=full
	if center and not full then
		local _,visible=H.farm_camp_visibility(c.pos,nil)
		core=visible
	end
	local result
	if ok and old>0 and fresh>0 then
		result="confirmed"
	elseif elapsed>=1.15 and ok and core and fresh==0 and old>0
		and (full or (inside>0 and old>=t.before)) then
		result="failed"
	end
	if not result or t.sample_result~=result or now-(t.view_at or -99)>0.42 then
		t.sample_result,t.since=result,now
	end
	t.view_at=now
	local done=result and now-t.since>=(result=="confirmed" and 0.12 or 0.52)
	local alive=H.is_my_forge(me,f)
	local p=alive and Entity.GetAbsOrigin(f)
	if done or elapsed>=8 or (not alive and elapsed>=1.5 and not result) then
		local verdict=done and result or "unsure"
		H.stack_result(t,H.camp_record(c,clock),verdict,now)
		H.fstack_dbg("after"..c.key,string.format(
			"after spawn camp %d (%.0f,%.0f): %s, before=%d old visible=%d inside=%d newly seen in box=%d full vision=%s core=%s",
			t.k,c.pos.x,c.pos.y,verdict,t.before,old,inside,fresh,tostring(full),tostring(core)),0.3)
		if p and H.fstack_in_box(c,p) then state.exits[f]={camp=c,spawn=clock+3} end
		return true
	end
	if not p then return false end
	state.check_units[f],state.reserved[f]=t,now+0.45
	if result or NPC.IsStunned(f) then return false end
	local player=Players.GetLocal()
	if not player then return false end
	local close=t.dst and H.dist2d(p,t.dst)<100
	local stalled=false
	if not t.probe or now-t.probe>=0.60 then
		stalled=t.probe_pos and H.dist2d(t.probe_pos,p)<40
		t.probe,t.probe_pos=now,p
	end
	local change=t.dst and (stalled or close) and not core and now-t.last_move>0.72
	-- The spawner has already fired. When the edge is still in fog,
	-- let the returning Dire spirit provide vision instead of cycling
	-- through equally blind corners. The normal exit handler moves it out.
	local closer=t.inspected and not t.center_checked and close and now-t.last_move>=0.6
	if not core and Entity.GetTeamNum(me)==3 and elapsed>=0.5 and elapsed<7.1 and (not t.inspected or closer)
		and (close or H.dist2d(c.pos,p)<675) then
		local a=math.atan(p.y-c.pos.y,p.x-c.pos.x)
		local radius=closer and 135 or 255
		for _,turn in ipairs({0,0.42,-0.42,0.85,-0.85}) do
			local x,y=c.pos.x+math.cos(a+turn)*radius,c.pos.y+math.sin(a+turn)*radius
			local probe=Vector(x,y,H.ground_z(x,y,c.pos.z))
			if H.fstack_open(probe,48) and H.dist2d(p,probe)<(7.8-elapsed)*H.forge_speed(f) then
				H.fstack_order(player,f,Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION,nil,probe)
				t.center_checked=closer
				t.inspected,t.dst,t.last_move=true,probe,now
				H.fstack_dbg("inspect"..c.key,string.format("camp %d checking spawn from inside fog",t.k))
				return false
			end
		end
	end
	if change and (t.changes or 0)<2 then
		t.avoid,t.dst,t.changes=t.dst,nil,(t.changes or 0)+1
	end
	if not t.dst or (not close and now-t.last_move>0.42 and (stalled or not NPC.IsRunning(f))) then
		local dst=t.dst or H.wait_outside(c,p,t.avoid,true)
		if dst and not H.fstack_in_box(c,dst) then
			H.fstack_order(player,f,Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION,nil,dst)
			t.dst,t.last_move=dst,now
			H.fstack_dbg("verify"..c.key,string.format("camp %d returning to verify (%.0f,%.0f), known=%d",t.k,dst.x,dst.y,t.before))
		end
	end
	return false
end

-- Keep a separate snapshot per assignment across the minute rollover.
function H.trace_pulls(me, now)
	local fs = state.fstack
	local traces = state.pull_traces
	if not (fs and fs.confirmed) and not next(traces) then return end
	local clock = H.dota_clock(now)
	if fs and fs.confirmed and fs.spawn > clock and fs.spawn - clock <= 12 then
		for f,k in pairs(fs.assign) do
			local st = fs.fst[f]
			if fs.camps[k] then
				local c = fs.camps[k]
				local id = c.key
				local t = traces[id]
				if not t or t.spawn ~= fs.spawn then
					t = {spawn=fs.spawn, c=c, k=k, next_at=0, shown=0, known={},before=0}
					traces[id] = t
				end
				t.unit, t.st = f, st
				if not t.sample or now-t.sample>=0.18 then
					t.sample=now
					for u,rec in pairs(fs.cobs) do
						if rec.camp==k and not t.known[u] then
							t.known[u],t.before=true,t.before+1
						end
					end
				end
			end
		end
	end
	if not next(traces) then return end
	for id,t in pairs(traces) do
		local left = t.spawn - clock
		local redirected = fs and fs.spawn==t.spawn and fs.assign[t.unit] and fs.camps[fs.assign[t.unit]].key ~= id
		if redirected or left > 12 then
			if state.check_units[t.unit]==t then state.check_units[t.unit]=nil end
			traces[id] = nil
		elseif left <= 0 then
			if state.check_enabled and not t.counted and t.st then
				t.counted=true
				local s=state.stack_summary
				if not s or s.spawn~=t.spawn then
					s={spawn=t.spawn,deadline=now+8.25,until_at=now+9.75}
					state.stack_summary=s
				end
				s[t.k]=(t.st.launched_at or t.st.aggro_at) and t.before>0 and "pending" or "unsure"
			end
			if state.check_enabled and t.st and t.st.blind and not t.st.aggro_at
				and not t.st.launched_at and t.before==0 and H.is_my_forge(me,t.unit)
				and not select(2,H.farm_camp_visibility(t.c.pos,t.c.box)) then
				H.camp_record(t.c,clock).blind_route=true
				state.check_note={key="ivp_fs_fog_route",k=t.k,until_at=now+2.6}
				H.fstack_dbg("fogroute"..id,string.format("camp %d (%.0f,%.0f) no sight, prefer another route for one minute",
					t.k,t.c.pos.x,t.c.pos.y))
			end
			if H.verify_spawn(me,t,clock,now) then
				if state.check_units[t.unit]==t then state.check_units[t.unit]=nil end
				traces[id]=nil
			end
		elseif now >= t.next_at or left < 0.22 then
			t.next_at = now + 0.14
			local stage = left <= 0.13 and 3 or (left <= 1.65 and 2 or (left <= 3.4 and 1 or 0))
			if stage > t.shown then
				t.shown = stage
				local c, unit = t.c, nil
				for _,f in ipairs(state.my_summons.forges or {}) do
					if f == t.unit and H.is_my_forge(me, f) then unit = f break end
				end
				local info = "unavailable"
				if unit then
					local p = Entity.GetAbsOrigin(unit)
					local mode = fs and fs.assign[unit] and (t.st and t.st.mode or "waiting") or "released"
					info = string.format("%s hp=%.0f dist=%.0f run=%s stun=%s forge_in_box=%s", mode, Entity.GetHealth(unit),
						H.dist2d(c.pos, p), tostring(NPC.IsRunning(unit)), tostring(NPC.IsStunned(unit)),tostring(H.fstack_in_box(c,p)))
				end
				local n, out, back = 0,0,0
				local late,returned,example,remaining=0,0,nil,0
				local g=fs and fs.spawn==t.spawn and fs.geo[t.k]
				for _,u in ipairs(H.neutrals(c.pos, 1750, Entity.GetTeamNum(me))) do
					local rec = fs and fs.cobs[u]
					local p = Entity.GetAbsOrigin(u)
					if (rec and rec.camp == t.k) or (not rec and H.fstack_in_box(c, p) and H.belongs_to_camp(u,c)) then
						if H.farm_point_in_box(p,c.box,0) or (not c.box and H.fstack_in_box(c,p)) then
							n=n+1
							if stage==3 and rec and rec.camp==t.k and t.known[u] then
								if rec.back or (rec.return_at and now-rec.return_at<1.3) then
									returned=returned+1
								elseif g and rec.tow_at and now-rec.tow_at<1.0 then
									late=late+1
									local dist=H.fstack_box_exit(c,p.x,p.y,g.dx,g.dy)
									local speed=H.clamp(NPC.GetMoveSpeed(u) or 300,180,480)
									remaining=math.max(remaining,dist/speed-left)
								end
								example=example or NPC.GetUnitName(u)
							end
						else out=out+1 end
						if rec and rec.back then back=back+1 end
					end
				end
				H.fstack_dbg("trace"..id, string.format("camp %d (%.0f,%.0f) %s order=%s in=%d out=%d returning=%d, %.2fs to spawn",
					t.k,c.pos.x,c.pos.y,info,t.st and t.st.target and "attack" or "none",n,out,back,left),0.15)
				-- Learn only from observed blockers on an active pull. Hidden
				-- units, a dead spirit and manual takeovers give no timing cue.
				local st=t.st
				if stage==3 and unit and st and st.pack and st.aggro_at and n>0 and g
					and fs.assign[unit]==t.k and ui.adapt:Get() then
					local fix=0
					if late>0 and returned==0 then fix=H.clamp(remaining,0.18,0.55)
					elseif returned>0 and late==0 then fix=-math.min(0.36,0.16+0.04*returned) end
					if fix~=0 then
						fix=H.clamp(st.adjust+fix,-0.36,0.60)
						state.pull_timing[id]={spawn=t.spawn,dx=g.dx,dy=g.dy,count=st.pack,adjust=fix,
							partial=st.partial,seen=st.seen}
					end
					H.fstack_dbg("blocker"..id,string.format(
						"camp %d blocker=%s trailing=%d returned=%d next correction=%+.2f",
						t.k,example or "unknown",late,returned,fix),0.2)
				end
			end
		end
	end
end

-- ===================== callbacks =====================
local function update()
	local me = Heroes.GetLocal()
	if not H.sync_forge_bind(me) then
		if state.me then reset_state() end
		return
	end
	if state.me ~= me then
		reset_state()
		state.me = me
	end
	local now = GameRules.GetGameTime()
	if now - (R.lang_at or -99) >= 1.0 or now < (R.lang_at or 0) then
		R.lang_at = now
		local lc = lang_code()
		if lc ~= R.lang then
			R.lang = lc
			relocalize()
			Up.localize()
		end
	end
	if GameRules.IsPaused() then return end
	if #history>0 and H.dota_clock(now)%60<48 then flush_history() end
	if state.now and state.now > now + 0.5 then reset_state() state.me = me end
	state.now = now
	H.scout_camps(me,now)
	local dead = not Entity.IsAlive(me)
	if dead then
		state.invoke_q, state.fstack_note = nil, nil
		state.check_enabled,state.check_units=false,{}
		local fs = state.fstack
		if not fs or not fs.confirmed or not next(fs.assign) then
			state.pull_traces={}
			state.fstack = nil
			H.tick_exits(me,now)
			return
		end
		if not fs.dead_seen then
			fs.dead_seen = true
			H.fstack_dbg("dead", "Invoker dead, finishing assigned spirits only")
		end
	else
		state.orb_lv = H.orb_levels(me)
	end
	local in_combo = dead or H.ivp_in_combo()
	H.refresh_my_summons(me, now)
	H.tick_forge_stack(me, in_combo, now, dead)
	H.tick_exits(me,now)
	H.trace_pulls(me, now)
	if dead then return end
	if state.invoke_q then
		if not state.fstack or H.is_hero_channelling(me) or H.hero_disabled(me) then state.invoke_q = nil
		else H.tick_invoke(me, now) end
	end
	if not in_combo and not H.ext_farm_active(now) then H.deny_forges(me, now) end
end

function script.OnUpdate()
	local now = GameRules.GetGameTime()
	local ok, err = pcall(update)
	if not ok and now - (R.err_at or -99) > 5 then
		R.err_at = now
		Log.Write("[ivp_forge_stacker] error: " .. tostring(err))
	end
end

function script.OnProjectile(data)
	local fs = state.fstack
	if not fs or not data or not data.isAttack then return end
	local st = fs.fst[data.source]
	if st and st.ord_at and st.target == data.target and not st.launched_at then
		st.launched_at = GameRules.GetGameTime()
		local k = fs.assign[data.source]
		if k then H.fstack_dbg("shot" .. k, string.format("camp %d projectile after %.2fs",
			k, st.launched_at - st.ord_at), 0.4) end
	end
end

-- Invoker Pro combo and Last Hit Helper can submit their own orders to
-- summons. Only protect an individually assigned, still owned spirit.
local function allow_helper_order(data)
	local fs, f = state.fstack, data.npc
	local exit=f and state.exits and state.exits[f]
	local assigned = f and fs and fs.confirmed and not fs.released and fs.assign[f]
	local checking=f and state.check_units[f]
	if not f or (not state.manual_focus[f] and not exit and not assigned and not checking) then return true end
	if data.orderIssuer == Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_HERO_ONLY then return true end
	local me = Heroes.GetLocal()
	if not me or me ~= state.me or NPC.GetUnitName(me) ~= K.HERO_NAME or not H.is_my_forge(me, f) then return true end
	local now = GameRules.GetGameTime()
	if focus_active(f,now) then
		H.fstack_dbg("focus", "manual hero attack kept during "..tostring(data.identifier).." order", 2)
		return false
	end
	if exit then return exit.safe_at~=nil or H.dota_clock(now)>=exit.spawn end
	if checking and now<=(state.reserved[f] or -99) then return false end
	if not assigned or now > (state.reserved[f] or -99) or H.dota_clock(now) >= fs.spawn then return true end
	local k = fs.assign[f]
	H.fstack_dbg("helper"..k, "camp "..k.." retained spirit during "..tostring(data.identifier).." order", 3)
	return false
end

local function player_order(data, attacks_only)
	if not data then return true end
	local me = state.me
	if not me then return true end
	-- our own orders: flagged while we issue them (the callback runs inside the order call), or the same unit
	-- ordered by us a moment ago, or carrying our identifier
	if R.issuing then return true end
	local id = data.identifier and tostring(data.identifier) or ""
	if id:sub(1, #K.ID) == K.ID then return true end
	if id == "lasthit" or id == "ivp_unit" then return allow_helper_order(data) end
	if data.player and data.player ~= Players.GetLocal() then return true end
	local focus
	if id == "" and data.order == Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET and data.target then
		local ok, enemy = pcall(enemy_hero, me, data.target)
		if ok and enemy then focus = data.target end
	end
	if attacks_only and not focus then return true end
	local now = GameRules.GetGameTime()
	H.note_invis(data, me, now)
	if not focus and data.npc and R.sent_at[data.npc] and now - R.sent_at[data.npc] < 0.05 and now >= R.sent_at[data.npc] and id == "" then
		local check=state.check_units[data.npc]
		if not check or (data.order==Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION and data.position and check.dst
			and H.dist2d(data.position,check.dst)<15) then return true end
	end
	if data.npc == me or (data.ability and not data.npc)
		or data.orderIssuer == Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_HERO_ONLY then
		state.hero_order_at = now
		if id == "" and data.ability then
			state.invoke_q = nil
			state.ext_busy_until = now + 0.85
		end
	end
	if id:sub(1, 4) == "ivp_" then
		if id == "ivp_farm" or id == "ivp_wall" or id == "ivp_turn" then
			state.ext_farm_at = now
		end
		if data.npc == me or id == "ivp_orb" or id == "ivp_inv" then
			-- Invoker Pro is working the hero (orbs, invoke, casts): do not start an invoke of ours now
			state.ext_busy_until = math.max(state.ext_busy_until or -99, now + 0.6)
			if state.invoke_q and not state.invoke_q.sent_at then state.invoke_q = nil end
		end
		return true
	end
	-- Training, shopping and hero casts can report the whole selection. They do
	-- not order a spirit, even with Ctrl down. Only unit commands take it over.
	local o, U = data.order, Enum.UnitOrder
	if not o or data.orderIssuer == Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_HERO_ONLY then return true end
	if o ~= U.DOTA_UNIT_ORDER_MOVE_TO_POSITION and o ~= U.DOTA_UNIT_ORDER_MOVE_TO_TARGET
		and o ~= U.DOTA_UNIT_ORDER_ATTACK_MOVE and o ~= U.DOTA_UNIT_ORDER_ATTACK_TARGET
		and o ~= U.DOTA_UNIT_ORDER_HOLD_POSITION and o ~= U.DOTA_UNIT_ORDER_STOP
		and o ~= U.DOTA_UNIT_ORDER_MOVE_TO_DIRECTION and o ~= U.DOTA_UNIT_ORDER_MOVE_RELATIVE
		and o ~= U.DOTA_UNIT_ORDER_CONTINUE then return true end
	local forges = {}
	local seen = {}
	local function add(u)
		if u and not seen[u] and H.is_my_forge(me, u) then
			seen[u] = true
			forges[#forges + 1] = u
		end
	end
	add(data.npc)
	local hero_too = data.npc == me
	local pl = data.player or Players.GetLocal()
	if data.orderIssuer == Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_SELECTED_UNITS or not data.npc then
		for _, u in ipairs((pl and Player.GetSelectedUnits(pl)) or {}) do
			if u == me then hero_too = true else add(u) end
		end
	end
	if hero_too then state.hero_order_at = now end
	-- A hero move can carry the selection or a held modifier. Neither is
	-- evidence that the player singled out every summoned unit. Never
	-- cancel the hero order. Refresh the assigned route on the next tick.
	local moving = o == U.DOTA_UNIT_ORDER_MOVE_TO_POSITION or o == U.DOTA_UNIT_ORDER_MOVE_TO_TARGET
		or o == U.DOTA_UNIT_ORDER_MOVE_TO_DIRECTION or o == U.DOTA_UNIT_ORDER_MOVE_RELATIVE
	if moving and hero_too and (not data.npc or data.npc == me) then
		local fs = state.fstack
		if fs and fs.confirmed then
			local ctrl = Input.IsKeyDown(Enum.ButtonCode.KEY_LCONTROL)
			for f, k in pairs(fs.assign) do
				if ctrl or seen[f] then
					fs.ord_at[f] = nil
					H.fstack_dbg("shared"..k, string.format("camp %d kept on hero move, issuer=%s selected=%s ctrl=%s",
						k, tostring(data.orderIssuer),tostring(seen[f] == true),tostring(ctrl)), 3)
				end
			end
		end
		return true
	end
	if #forges > 0 and (not hero_too or id == "") then
		for _, u in ipairs(forges) do
			state.fstack_user_at[u] = now
			for key,t in pairs(state.pull_traces) do
				if t.unit==u then state.pull_traces[key]=nil end
			end
			state.check_units[u]=nil
			state.manual_focus[u] = focus and {target=focus, until_at=now+8} or nil
			state.reserved[u] = nil
			if state.exits[u] then
				state.manual_until[u]=now+math.max(0,state.exits[u].spawn-H.dota_clock(now))+0.85
				state.exits[u]=nil
			end
			local fs = state.fstack
			if fs then
				if fs.assign[u] then
					state.manual_until[u] = now + math.max(0,fs.spawn - H.dota_clock(now)) + 0.85
				end
				fs.assign[u], fs.fst[u], fs.ord_at[u] = nil, nil, nil
			end
		end
		if state.fstack or focus then
			H.fstack_dbg("user", string.format("player order on %d forge(s) (order %s, id '%s', issuer=%s hero=%s direct=%s)",
				#forges,tostring(o),id,tostring(data.orderIssuer),tostring(hero_too),tostring(seen[data.npc] == true)), 2)
		end
	end
	return true
end

function script.OnPrepareUnitOrders(data)
	return player_order(data)
end

-- Some orders arrive only in the per-unit callbacks. Ignore tagged
-- attacks and our own attacks on neutral creeps, even without a tag.
local function observe_attack(data)
	if R.issuing or not state.me or not data.target or data.order~=Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET
		or (data.identifier and data.identifier~="") then return end
	player_order(data, true)
end

function script.OnAddUnitOrder(data)
	if not data then return true end
	if data.identifier == "ivp_unit" or data.identifier == "lasthit" then return allow_helper_order(data) end
	observe_attack(data)
	return true
end

-- Observe main-script casts even if the script did not request OnPrepareUnitOrders.
function script.OnUnitOrderAdded(data)
	if not data or not state.me or R.issuing then return end
	observe_attack(data)
	H.note_invis(data, state.me, GameRules.GetGameTime())
	local id = tostring(data.identifier or "")
	if id == "ivp_farm" or id == "ivp_farm_orb" or id == "ivp_wall" or id == "ivp_turn" then
		state.ext_farm_at = GameRules.GetGameTime()
	end
	if id == "ivp_inv" or id == "ivp_orb" or id == "ivp_ss" or id == "ivp_cast" then
		state.ext_busy_until = GameRules.GetGameTime() + 0.55
		state.invoke_q = nil
	end
end

function script.OnFrame()
	if Up.busy or Up.status=="deferred" then Up.tick() end
end

function script.OnDraw()
	if Up.busy or Up.status=="deferred" then Up.tick() end
	local me = Heroes.GetLocal()
	if not H.sync_forge_bind(me) or me ~= state.me then return end
	local fs = state.fstack
	local st = H.status_line()
	H.publish_binds_panel_status()
	if not st or not ui.fstack_show:Get() then return end
	if not (state.fstack_on or fs or ui.fstack_auto:Get()) then return end
	if not Entity.IsAlive(me) then return end
	local mp = Entity.GetAbsOrigin(me)
	if not mp then return end
	local sp, vis = Render.WorldToScreen(mp)
	if not vis or not sp then return end
	R.font = R.font or Render.LoadFont("MuseoSansEx", Enum.FontCreate.FONTFLAG_ANTIALIAS, 500)
	local sz = 15
	local ts = Render.TextSize(R.font, sz, st)
	local x, y = math.floor(sp.x - ts.x * 0.5 + 0.5), math.floor(sp.y + 28)
	Render.FilledRect(Vec2(x - 6, y - 3), Vec2(x + ts.x + 6, y + ts.y + 3), Color(12, 14, 18, 170), 4, Enum.DrawFlags.RoundCornersAll)
	Render.Text(R.font, sz, st, Vec2(x, y), Color(255, 196, 120, 255))
end

function script.OnGameEnd()
	flush_history()
	H.clear_binds_panel_status()
	H.sync_forge_bind(nil)
	reset_state()
end

function script.OnScriptsLoaded()
	R.bind_hero = nil
	H.clear_binds_panel_status()
	H.sync_forge_bind(Heroes.GetLocal())
	if Up.mode then Up.run(Up.mode:Get()==1,true) end
	if Log and Log.Write then
		local pages=R.general and "General + Heroes" or (R.generalOnly and "General" or (R.shortcut and "General shortcut + Heroes" or "Heroes"))
		Log.Write(string.format("[Forge Stacker] loaded v%s, enemy radius %.0f, tabs=%s", K.VERSION, ui.fstack_auto_enemy:Get(),pages))
	end
end

return script
