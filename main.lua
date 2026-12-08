-- Obsidian Patches: small fixes for the game, each one an option in Obsidian, in five groups (Skips,
-- Quality of Life, Window Fixes, Gameplay Fixes, Accessibility). Every option but the two that act only
-- at launch (Skip intro, Skip login screen) is also on the pause menu's Mods page (Obsidian API 1.16 and
-- newer), bound to the same option and under the same group where the API has groups (1.58): a change
-- there applies at once and reaches Obsidian's mod details. Every hook is always installed and checks
-- the option each time, so a change from the page needs no restart.
local has_api, api = pcall(function() return obsidian.import("obsidian.api") end)
if not has_api then api = nil end

local on = {
	skip_intro = false, skip_login = false, skip_war_briefs = false, skip_planet_scanning = false,
	auto_skip_mission_end = "off", manual_skip_mission_end = true, solo_pause = true, aim_cursor = false, toggle_map = false, widescreen = true,
	recoil_fix = true, dive_sprint_fix = true, rumbler_echo_fix = true, sticky_laser_beams = true, borderless_fix = true,
	single_fire_patriot_missile = false, all_local_players = false, edge_sprint = false, edge_fire = false, one_stick_drive = false, right_stick_stratagems = false,
	face_button_stratagems = false, reload_when_empty = "off",
}
for id in pairs(on) do
	local ok, v = pcall(obsidian.settings.get, id)
	if ok and v ~= nil then on[id] = v end
end
local changed = {}

-- The groups of the pause menu page, as in obsidian.json (option_groups).
local GROUPS = {
	skips = { en = "Skips", ["pt-BR"] = "Pulos", ["zh-CN"] = "跳过", fr = "Passages", es = "Omisiones", ru = "Пропуски" },
	quality_of_life = { en = "Quality of Life", ["pt-BR"] = "Qualidade de vida", ["zh-CN"] = "便利功能", fr = "Confort", es = "Comodidad", ru = "Удобство" },
	window_fixes = { en = "Window Fixes", ["pt-BR"] = "Correções de janela", ["zh-CN"] = "窗口修正", fr = "Correctifs de fenêtre", es = "Arreglos de ventana", ru = "Исправления окна" },
	gameplay_fixes = { en = "Gameplay Fixes", ["pt-BR"] = "Correções de jogabilidade", ["zh-CN"] = "玩法修正", fr = "Correctifs de jeu", es = "Arreglos de juego", ru = "Исправления игры" },
	accessibility = { en = "Accessibility", ["pt-BR"] = "Acessibilidade", ["zh-CN"] = "辅助功能", fr = "Accessibilité", es = "Accesibilidad", ru = "Доступность" },
}

-- The pause menu rows, by language: every option of obsidian.json, in the same order and groups, but the
-- two that act only at launch (skip_intro, skip_login). test_api.lua holds the two lists together.
local PAGE = {
	{ id = "skip_war_briefs", group = "skips",
		label = { en = "Skip war briefs", ["pt-BR"] = "Pular resumos da guerra", ["zh-CN"] = "跳过战争简报", fr = "Passer les bilans de guerre", es = "Saltar los resúmenes de guerra", ru = "Пропустить сводки войны" },
		info = { en = "Hides the war briefs on the ship and the galaxy map, at login and as the war moves. The end of a war still plays.", ["pt-BR"] = "Esconde os resumos da guerra na nave e no mapa galáctico, no login e quando a guerra avança. O fim de uma guerra continua aparecendo.", ["zh-CN"] = "隐藏飞船上和星系地图上的战争简报，包括登录时和战局变化时。战争结束的画面仍会播放。", fr = "Masque les bilans de guerre sur le vaisseau et sur la carte galactique, à la connexion et quand la guerre évolue. La fin d'une guerre reste affichée.", es = "Oculta los resúmenes de guerra en la nave y en el mapa galáctico, al iniciar sesión y cuando la guerra avanza. El final de una guerra se sigue mostrando.", ru = "Скрывает сводки войны на корабле и на карте галактики, при входе и по ходу войны. Конец войны по-прежнему показывается." } },
	{ id = "skip_planet_scanning", group = "skips",
		label = { en = "Skip planet scanning", ["pt-BR"] = "Pular varredura de planetas", ["zh-CN"] = "跳过行星扫描", fr = "Passer le balayage des planètes", es = "Saltar el escaneo de planetas", ru = "Пропустить сканирование планет" },
		info = { en = "No planet discovery animation after a liberation or a new sector.", ["pt-BR"] = "Sem animação de descoberta de planetas após uma libertação ou um novo setor.", ["zh-CN"] = "解放行星或进入新星区后不显示行星发现动画。", fr = "Pas d'animation de découverte de planètes après une libération ou un nouveau secteur.", es = "Sin animación de descubrimiento de planetas tras una liberación o un sector nuevo.", ru = "Без анимации открытия планет после освобождения или нового сектора." } },
	{ id = "auto_skip_mission_end", group = "skips",
		label = { en = "Auto-skip mission end", ["pt-BR"] = "Pular fim da missão automaticamente", ["zh-CN"] = "自动跳过任务结算", fr = "Passer la fin de mission automatiquement", es = "Saltar el final de la misión automáticamente", ru = "Автопропуск конца миссии" },
		info = { en = "2 second phases gives each results screen about two seconds. Instant skips to the last one. Rewards are saved either way.", ["pt-BR"] = "Fases de 2 segundos dá cerca de dois segundos a cada tela de resultados. Instantâneo pula para a última. As recompensas são salvas nos dois casos.", ["zh-CN"] = "每阶段 2 秒：每个结算画面约显示两秒。立即：跳到最后一个画面。两种方式都会保存奖励。", fr = "Étapes de 2 secondes affiche chaque écran de résultats environ deux secondes. Instantané passe au dernier. Les récompenses sont enregistrées dans les deux cas.", es = "Fases de 2 segundos deja cada pantalla de resultados unos dos segundos. Instantáneo salta a la última. Las recompensas se guardan en ambos casos.", ru = "Этапы по 2 секунды показывают каждый экран результатов около двух секунд. Мгновенно переходит сразу к последнему. Награды сохраняются в обоих случаях." },
		choices = {
			{ id = "off", label = { en = "Off", ["pt-BR"] = "Desligado", ["zh-CN"] = "关闭", fr = "Désactivé", es = "Desactivado", ru = "Выкл." } },
			{ id = "phases", label = { en = "2 second phases", ["pt-BR"] = "Fases de 2 segundos", ["zh-CN"] = "每阶段 2 秒", fr = "Étapes de 2 secondes", es = "Fases de 2 segundos", ru = "Этапы по 2 секунды" } },
			{ id = "instant", label = { en = "Instant", ["pt-BR"] = "Instantâneo", ["zh-CN"] = "立即", fr = "Instantané", es = "Instantáneo", ru = "Мгновенно" } },
		} },
	{ id = "manual_skip_mission_end", group = "skips",
		label = { en = "Manually skip mission end", ["pt-BR"] = "Pular fim da missão manualmente", ["zh-CN"] = "手动跳过任务结算", fr = "Passer la fin de mission manuellement", es = "Saltar el final de la misión manualmente", ru = "Ручной пропуск конца миссии" },
		info = { en = "Pressing interact (E) or dive (Space) ends the current results screen at once, on keyboards and gamepads. Rewards are saved either way.", ["pt-BR"] = "Apertar interagir (E) ou mergulhar (Espaço) encerra na hora a tela de resultados atual, no teclado e no controle. As recompensas são salvas mesmo assim.", ["zh-CN"] = "按交互键（E）或扑倒键（空格）立即结束当前结算画面，键盘和手柄均可。奖励照常保存。", fr = "Appuyer sur interagir (E) ou plonger (Espace) termine aussitôt l'écran de résultats en cours, au clavier comme à la manette. Les récompenses sont tout de même enregistrées.", es = "Pulsar interactuar (E) o lanzarse (Espacio) termina al momento la pantalla de resultados actual, con teclado o mando. Las recompensas se guardan igualmente.", ru = "Нажатие взаимодействия (E) или прыжка (пробел) сразу завершает текущий экран результатов, на клавиатуре и геймпаде. Награды всё равно сохраняются." } },
	{ id = "solo_pause", group = "quality_of_life",
		label = { en = "Dynamic solo pause", ["pt-BR"] = "Pausa dinâmica solo", ["zh-CN"] = "单人动态暂停", fr = "Pause dynamique en solo", es = "Pausa dinámica en solitario", ru = "Динамическая пауза в одиночку" },
		info = { en = "With a single player in the mission, the pause menu freezes the game, even in a public or friends-only lobby. The game resumes as soon as someone joins.", ["pt-BR"] = "Com um único jogador na missão, o menu de pausa congela o jogo, mesmo num lobby público ou só para amigos. O jogo continua assim que alguém entra.", ["zh-CN"] = "只有一名玩家在任务中时，暂停菜单会冻结游戏，即使大厅设为公开或仅限好友。一旦有人加入，游戏就会继续。", fr = "Avec un seul joueur dans la mission, le menu pause fige le jeu, même dans un lobby public ou réservé aux amis. Le jeu reprend dès que quelqu'un rejoint.", es = "Con un solo jugador en la misión, el menú de pausa congela el juego, incluso en un lobby público o solo para amigos. El juego sigue en cuanto alguien se une.", ru = "Когда в миссии один игрок, меню паузы останавливает игру, даже в публичном лобби или лобби только для друзей. Игра продолжается, как только кто-то присоединится." } },
	{ id = "aim_cursor", group = "quality_of_life",
		label = { en = "Aim cursor always visible", ["pt-BR"] = "Cursor de mira sempre visível", ["zh-CN"] = "瞄准光标始终显示", fr = "Curseur de visée toujours visible", es = "Cursor de apuntado siempre visible", ru = "Прицел всегда виден" },
		info = { en = "On PC, the cursor keeps the aiming look at all times, instead of dimming between shots.", ["pt-BR"] = "No PC, o cursor fica sempre com a aparência de mira, em vez de esmaecer entre os tiros.", ["zh-CN"] = "在 PC 上，光标始终保持瞄准样式，而不会在射击间隙变暗。", fr = "Sur PC, le curseur garde toujours l'aspect de visée au lieu de s'estomper entre les tirs.", es = "En PC, el cursor mantiene siempre el aspecto de apuntado en vez de atenuarse entre disparos.", ru = "На ПК курсор всегда выглядит как прицел, а не тускнеет между выстрелами." } },
	{ id = "toggle_map", group = "quality_of_life",
		label = { en = "Toggle minimap", ["pt-BR"] = "Alternar minimapa", ["zh-CN"] = "切换小地图", fr = "Basculer la mini-carte", es = "Alternar minimapa", ru = "Переключаемая миникарта" },
		info = { en = "The map key opens the minimap and keeps it open until pressed again, instead of only while held.", ["pt-BR"] = "A tecla do mapa abre o minimapa e o mantém aberto até ser pressionada de novo, em vez de só enquanto está pressionada.", ["zh-CN"] = "地图键按一下打开小地图，再按一下才关闭，而不是只在按住时显示。", fr = "La touche de la carte ouvre la mini-carte et la garde ouverte jusqu'au prochain appui, au lieu de seulement pendant qu'elle est maintenue.", es = "La tecla del mapa abre el minimapa y lo mantiene abierto hasta volver a pulsarla, en vez de solo mientras se mantiene pulsada.", ru = "Клавиша карты открывает миникарту и держит её открытой до следующего нажатия, а не только пока клавиша зажата." } },
	{ id = "widescreen", group = "window_fixes",
		label = { en = "Widescreen fixes", ["pt-BR"] = "Correções para tela larga", ["zh-CN"] = "宽屏修正", fr = "Corrections grand écran", es = "Arreglos de pantalla ancha", ru = "Исправления для широких экранов" },
		info = { en = "No black bars on screens wider than 16:9, dialogue boxes and galaxy map panels at the real edges of the screen, and the objective list halfway out toward the right edge.", ["pt-BR"] = "Sem barras pretas em telas mais largas que 16:9, caixas de diálogo e painéis do mapa galáctico nas bordas reais da tela, e a lista de objetivos no meio do caminho até a borda direita.", ["zh-CN"] = "在宽于 16:9 的屏幕上不显示黑边，对话框和银河地图面板位于屏幕真正的边缘，任务目标列表移到中间与右边缘之间的位置。", fr = "Pas de bandes noires sur les écrans plus larges que 16:9, les boîtes de dialogue et les panneaux de la carte galactique aux vrais bords de l'écran, et la liste des objectifs à mi-chemin du bord droit.", es = "Sin barras negras en pantallas más anchas que 16:9, los cuadros de diálogo y los paneles del mapa galáctico en los bordes reales de la pantalla, y la lista de objetivos a medio camino del borde derecho.", ru = "Без чёрных полос на экранах шире 16:9, окна диалогов и панели галактической карты у настоящих краёв экрана, а список целей на полпути к правому краю." } },
	{ id = "borderless_fix", group = "window_fixes",
		label = { en = "Borderless white frame fix", ["pt-BR"] = "Correção da moldura branca sem bordas", ["zh-CN"] = "无边框白框修正", fr = "Correction du cadre blanc en plein écran fenêtré", es = "Arreglo del marco blanco sin bordes", ru = "Исправление белой рамки в режиме без рамки" },
		info = { en = "In borderless fullscreen, the thin white line around the screen goes, and the picture fills the whole screen.", ["pt-BR"] = "Em tela cheia sem bordas, a fina linha branca em volta da tela some, e a imagem preenche a tela inteira.", ["zh-CN"] = "在无边框全屏模式下，屏幕四周的细白线消失，画面填满整个屏幕。", fr = "En plein écran fenêtré, la fine ligne blanche autour de l'écran disparaît et l'image remplit tout l'écran.", es = "En pantalla completa sin bordes, la fina línea blanca alrededor de la pantalla desaparece y la imagen ocupa toda la pantalla.", ru = "В полноэкранном режиме без рамки тонкая белая линия по краям экрана исчезает, а изображение заполняет весь экран." } },
	{ id = "recoil_fix", group = "gameplay_fixes",
		label = { en = "Weapon recoil animation fix", ["pt-BR"] = "Correção da animação de recuo da arma", ["zh-CN"] = "武器后坐力动画修正", fr = "Correction de l'animation de recul de l'arme", es = "Arreglo de la animación de retroceso del arma", ru = "Исправление анимации отдачи оружия" },
		info = { en = "Every weapon taken in hand plays the matching recoil animation, whatever was in hand before.", ["pt-BR"] = "Toda arma posta na mão faz a animação de recuo certa, seja qual for a arma que estava na mão antes.", ["zh-CN"] = "每把拿在手中的武器都会播放对应的后坐力动画，无论之前手中拿的是什么武器。", fr = "Chaque arme prise en main joue l'animation de recul qui lui correspond, quelle que soit l'arme tenue avant.", es = "Cada arma que se toma en la mano reproduce la animación de retroceso que le corresponde, sin importar el arma que había antes en la mano.", ru = "Каждое оружие, взятое в руки, проигрывает свою анимацию отдачи, что бы ни было в руках до этого." } },
	{ id = "dive_sprint_fix", group = "gameplay_fixes",
		label = { en = "Sprint pose fix", ["pt-BR"] = "Correção da pose de corrida", ["zh-CN"] = "冲刺姿势修正", fr = "Correction de la posture de sprint", es = "Arreglo de la postura de sprint", ru = "Исправление позы спринта" },
		info = { en = "Sprinting right after getting up from a dive shows the normal running pose, instead of an upper body stuck until the sprint starts over.", ["pt-BR"] = "Correr logo depois de levantar de um mergulho mostra a pose normal de corrida, em vez do tronco travado até a corrida recomeçar.", ["zh-CN"] = "扑倒起身后立即冲刺时显示正常的奔跑姿势，而不是上半身卡住、直到重新冲刺才恢复。", fr = "Sprinter juste après s'être relevé d'un plongeon montre la posture de course normale, au lieu d'un buste figé jusqu'à la reprise du sprint.", es = "Esprintar justo después de levantarse de un salto muestra la postura normal de carrera, en vez del torso atascado hasta volver a esprintar.", ru = "Спринт сразу после того, как игрок встал из прыжка, показывает обычную позу бега, а не застывший торс до нового начала спринта." } },
	{ id = "rumbler_echo_fix", group = "gameplay_fixes",
		label = { en = "Rumbler echo fix", ["pt-BR"] = "Correção do eco do Rumbler", ["zh-CN"] = "Rumbler 回声修正", fr = "Correction de l'écho du Rumbler", es = "Arreglo del eco del Rumbler", ru = "Исправление эха Rumbler" },
		info = { en = "A Rumbler burst plays the firing sound and flash once, without a second shot with no shell about a second later.", ["pt-BR"] = "Uma rajada do Rumbler toca o som e o clarão do disparo uma vez, sem um segundo disparo sem projétil cerca de um segundo depois.", ["zh-CN"] = "Rumbler 的一轮齐射只播放一次开火声音和闪光，大约一秒后不再出现没有炮弹的第二次射击。", fr = "Une salve du Rumbler joue le son et l'éclair de tir une seule fois, sans second tir sans obus environ une seconde plus tard.", es = "Una ráfaga del Rumbler reproduce el sonido y el destello del disparo una sola vez, sin un segundo disparo sin proyectil alrededor de un segundo después.", ru = "Залп Rumbler проигрывает звук и вспышку выстрела один раз, без второго выстрела без снаряда примерно через секунду." } },
	{ id = "sticky_laser_beams", group = "gameplay_fixes",
		label = { en = "Sticky laser beams", ["pt-BR"] = "Feixes de laser presos", ["zh-CN"] = "激光束跟随", fr = "Rayons laser attachés", es = "Rayos láser pegados", ru = "Лучи лазера у ствола" },
		info = { en = "The beams of the LAS-16 Sickle and LAS-13 Trident start at the barrel while the shooter moves, instead of hanging in the air where the shot left.", ["pt-BR"] = "Os feixes da LAS-16 Sickle e da LAS-13 Trident saem do cano enquanto o atirador se move, em vez de ficarem no ar onde o tiro saiu.", ["zh-CN"] = "射手移动时，LAS-16 Sickle 和 LAS-13 Trident 的光束从枪管发出，而不是悬停在开火的位置。", fr = "Les rayons du LAS-16 Sickle et du LAS-13 Trident partent du canon pendant que le tireur bouge, au lieu de rester en l'air à l'endroit du tir.", es = "Los rayos del LAS-16 Sickle y del LAS-13 Trident salen del cañón mientras el tirador se mueve, en vez de quedarse en el aire donde salió el disparo.", ru = "Лучи LAS-16 Sickle и LAS-13 Trident идут от ствола, пока стрелок движется, а не висят в воздухе там, где был выстрел." } },
	{ id = "single_fire_patriot_missile", group = "gameplay_fixes",
		label = { en = "Single-fire Patriot missile", ["pt-BR"] = "Míssil do Patriot um por vez", ["zh-CN"] = "Patriot 导弹单发", fr = "Missile du Patriot au coup par coup", es = "Misil del Patriot de uno en uno", ru = "Ракеты Patriot по одной" },
		info = { en = "In the Patriot exosuit, each press of the missile button fires one missile, instead of the whole pod while held.", ["pt-BR"] = "No exotraje Patriot, cada toque no botão de mísseis dispara um míssil, em vez do lançador inteiro enquanto segurado.", ["zh-CN"] = "在 Patriot 外骨骼中，每按一次导弹键发射一枚导弹，而不是按住时打光整个发射舱。", fr = "Dans l'exosquelette Patriot, chaque appui sur le bouton des missiles tire un missile, au lieu de vider tout le lanceur tant qu'il est maintenu.", es = "En el exotraje Patriot, cada pulsación del botón de misiles dispara un misil, en vez de vaciar todo el lanzador mientras se mantiene.", ru = "В экзоскелете Patriot каждое нажатие кнопки ракет выпускает одну ракету, а не всю кассету, пока кнопка зажата." } },
	{ id = "all_local_players", group = "accessibility",
		label = { en = "Apply to all local players", ["pt-BR"] = "Aplicar a todos os jogadores locais", ["zh-CN"] = "应用于所有本地玩家", fr = "Appliquer à tous les joueurs locaux", es = "Aplicar a todos los jugadores locales", ru = "Для всех локальных игроков" },
		info = { en = "When on, the options below apply to every local player on a gamepad. When off, only to player 1.", ["pt-BR"] = "Ligado, as opções abaixo valem para todos os jogadores locais com controle. Desligado, só para o jogador 1.", ["zh-CN"] = "开启时，下方选项对所有使用手柄的本地玩家生效。关闭时，仅对 1 号玩家生效。", fr = "Activé, les options ci-dessous s'appliquent à chaque joueur local sur manette. Désactivé, au joueur 1 seulement.", es = "Activado, las opciones de abajo se aplican a cada jugador local con mando. Desactivado, solo al jugador 1.", ru = "Если включено, параметры ниже действуют для каждого локального игрока с геймпадом. Если выключено, только для игрока 1." } },
	{ id = "edge_sprint", group = "accessibility",
		label = { en = "Left stick edge sprint", ["pt-BR"] = "Corrida na borda do analógico esquerdo", ["zh-CN"] = "左摇杆推到底冲刺", fr = "Sprint au bord du stick gauche", es = "Sprint al borde del stick izquierdo", ru = "Бег левым стиком до упора" },
		info = { en = "On gamepads, the left stick pushed all the way sprints. Easing off stops the sprint.", ["pt-BR"] = "No controle, o analógico esquerdo empurrado até o fim faz correr. Soltar um pouco para a corrida.", ["zh-CN"] = "使用手柄时，将左摇杆推到底即可冲刺。稍微松开即停止冲刺。", fr = "À la manette, le stick gauche poussé à fond fait sprinter. Relâcher un peu arrête le sprint.", es = "Con mando, el stick izquierdo empujado del todo hace sprint. Aflojarlo detiene el sprint.", ru = "На геймпаде левый стик, отклонённый до упора, включает бег. Если ослабить нажим, бег прекращается." } },
	{ id = "edge_fire", group = "accessibility",
		label = { en = "Right stick edge fire", ["pt-BR"] = "Tiro na borda do analógico direito", ["zh-CN"] = "右摇杆推到底开火", fr = "Tir au bord du stick droit", es = "Disparo al borde del stick derecho", ru = "Огонь правым стиком до упора" },
		info = { en = "On gamepads, the right stick pushed all the way holds fire: on foot, at vehicle guns, and in the Bastion with One stick driving on. In exosuits, the Obsidian fires both autocannons, the Lumberer fires the flamethrower from 70% of a full tilt and the cannon at the edge, and the Patriot fires the minigun, plus one missile for each quick flick to the edge and back. Off on the ship, and while Eyes of Liberty steers the view.", ["pt-BR"] = "No controle, o analógico direito empurrado até o fim mantém o tiro: a pé, nas armas de veículos e no Bastion com Direção com um analógico ligada. Nos exotrajes, o Obsidian dispara os dois canhões automáticos, o Lumberer dispara o lança-chamas a partir de 70% da inclinação e o canhão na borda, e o Patriot dispara a metralhadora giratória, mais um míssil a cada toque rápido até a borda e de volta. Desligado na nave e enquanto o Eyes of Liberty controla a câmera.", ["zh-CN"] = "使用手柄时，将右摇杆推到底即持续开火：步行时、在载具武器上，以及开启单摇杆驾驶时的 Bastion 中。外骨骼中，Obsidian 同时发射两门自动炮，Lumberer 在推动 70% 起喷射火焰、推到底时开炮，Patriot 发射转管机枪，每次快速推到底再回弹则额外发射一枚导弹。在飞船上以及 Eyes of Liberty 控制视角时不生效。", fr = "À la manette, le stick droit poussé à fond maintient le tir : à pied, aux armes des véhicules, et dans le Bastion avec Conduite à un stick activée. Dans les exosquelettes, l'Obsidian tire avec ses deux canons automatiques, le Lumberer tire au lance-flammes dès 70 % d'inclinaison et au canon au bord, et le Patriot tire à la minigun, plus un missile à chaque aller-retour rapide jusqu'au bord. Inactif sur le vaisseau et quand Eyes of Liberty dirige la vue.", es = "Con mando, el stick derecho empujado del todo mantiene el disparo: a pie, en las armas de vehículos y en el Bastion con Conducción con un stick activada. En los exotrajes, el Obsidian dispara los dos cañones automáticos, el Lumberer dispara el lanzallamas desde el 70 % de inclinación y el cañón en el borde, y el Patriot dispara la minigun, más un misil por cada toque rápido hasta el borde y de vuelta. Desactivado en la nave y mientras Eyes of Liberty controla la vista.", ru = "На геймпаде правый стик, отклонённый до упора, держит огонь: пешком, у орудий техники и в Bastion при включённом Вождении одним стиком. В экзоскелетах Obsidian стреляет из обеих автопушек, Lumberer стреляет из огнемёта с 70 % наклона и из пушки у края, а Patriot стреляет из минигана и выпускает ракету при каждом быстром рывке до края и обратно. Не действует на корабле и пока Eyes of Liberty управляет камерой." } },
	{ id = "one_stick_drive", group = "accessibility",
		label = { en = "One stick driving", ["pt-BR"] = "Direção com um analógico", ["zh-CN"] = "单摇杆驾驶", fr = "Conduite à un stick", es = "Conducción con un stick", ru = "Вождение одним стиком" },
		info = { en = "On gamepads, the left stick drives the APC, HAV, Hammer and Bastion: pushed anywhere in the upper half it drives ahead and anywhere in the lower half it reverses, turning toward the side it leans to.", ["pt-BR"] = "No controle, o analógico esquerdo dirige o APC, o HAV, a Hammer e o Bastion: em qualquer direção da metade de cima anda para a frente, em qualquer direção da metade de baixo dá ré, e vira para o lado em que pende.", ["zh-CN"] = "使用手柄时，左摇杆驾驶 APC、HAV、Hammer 和 Bastion：推向上半圈任意方向前进，推向下半圈任意方向倒车，并朝摇杆偏向的一侧转向。", fr = "À la manette, le stick gauche conduit l'APC, le HAV, la Hammer et le Bastion : n'importe où dans la moitié haute pour avancer, n'importe où dans la moitié basse pour reculer, en tournant du côté où il penche.", es = "Con mando, el stick izquierdo conduce el APC, el HAV, la Hammer y el Bastion: en cualquier dirección de la mitad superior para avanzar, en cualquier dirección de la mitad inferior para retroceder, girando hacia el lado al que se inclina.", ru = "На геймпаде левый стик ведёт APC, HAV, Hammer и Bastion: в любую сторону верхней половины для движения вперёд, в любую сторону нижней половины для заднего хода, с поворотом туда, куда он наклонён." } },
	{ id = "right_stick_stratagems", group = "accessibility",
		label = { en = "Right stick stratagems", ["pt-BR"] = "Estratagemas no analógico direito", ["zh-CN"] = "右摇杆输入战略配备", fr = "Stratagèmes au stick droit", es = "Estratagemas con el stick derecho", ru = "Стратагемы правым стиком" },
		info = { en = "On gamepads, while the stratagem button is held, each flick of the right stick enters one arrow of the code. Off while Eyes of Liberty steers the view.", ["pt-BR"] = "No controle, com o botão de estratagemas pressionado, cada toque do analógico direito insere uma seta do código. Desligado enquanto o Eyes of Liberty controla a câmera.", ["zh-CN"] = "使用手柄时，按住战略配备键期间，右摇杆每拨动一次输入代码的一个箭头。Eyes of Liberty 控制视角时不生效。", fr = "À la manette, tant que le bouton des stratagèmes est maintenu, chaque coup de stick droit entre une flèche du code. Inactif quand Eyes of Liberty dirige la vue.", es = "Con mando, mientras se mantiene el botón de estratagemas, cada toque del stick derecho introduce una flecha del código. Desactivado mientras Eyes of Liberty controla la vista.", ru = "На геймпаде, пока зажата кнопка стратагем, каждый рывок правого стика вводит одну стрелку кода. Не действует, пока Eyes of Liberty управляет камерой." } },
	{ id = "face_button_stratagems", group = "accessibility",
		label = { en = "Face button stratagems", ["pt-BR"] = "Estratagemas nos botões de ação", ["zh-CN"] = "动作键输入战略配备", fr = "Stratagèmes aux boutons d'action", es = "Estratagemas con los botones de acción", ru = "Стратагемы кнопками действий" },
		info = { en = "On gamepads, while the stratagem button is held, the four face buttons enter the code: Y or Triangle up, A or Cross down, X or Square left, B or Circle right.", ["pt-BR"] = "No controle, com o botão de estratagemas pressionado, os quatro botões de ação inserem o código: Y ou Triângulo para cima, A ou Cruz para baixo, X ou Quadrado para a esquerda, B ou Círculo para a direita.", ["zh-CN"] = "使用手柄时，按住战略配备键期间，四个动作键输入代码：Y 或三角键为上，A 或叉键为下，X 或方块键为左，B 或圆圈键为右。", fr = "À la manette, tant que le bouton des stratagèmes est maintenu, les quatre boutons d'action entrent le code : Y ou Triangle en haut, A ou Croix en bas, X ou Carré à gauche, B ou Rond à droite.", es = "Con mando, mientras se mantiene el botón de estratagemas, los cuatro botones de acción introducen el código: Y o Triángulo arriba, A o Cruz abajo, X o Cuadrado a la izquierda, B o Círculo a la derecha.", ru = "На геймпаде, пока зажата кнопка стратагем, четыре кнопки действий вводят код: Y или треугольник вверх, A или крестик вниз, X или квадрат влево, B или кружок вправо." } },
	{ id = "reload_when_empty", group = "accessibility",
		label = { en = "Reload when empty", ["pt-BR"] = "Recarregar ao esvaziar", ["zh-CN"] = "打空时装填", fr = "Recharger à vide", es = "Recargar al vaciar", ru = "Перезарядка при пустом магазине" },
		info = { en = "Reloads the weapon in hand once the magazine runs out. One Round reloads guns that keep a round in the chamber with one round left, so the magazine ends up one round fuller. An interrupted reload is not tried again.", ["pt-BR"] = "Recarrega a arma na mão quando o pente acaba. Uma bala recarrega as armas que guardam uma bala na câmara quando resta uma, e o pente fica com uma bala a mais. Uma recarga interrompida não é tentada de novo.", ["zh-CN"] = "弹匣打空时为手中武器装填一次。剩一发：膛内留弹的枪在剩一发时装填，弹匣因此多一发。装填被打断后不会再次尝试。", fr = "Recharge l'arme en main quand le chargeur est vide. Une balle recharge les armes qui gardent une balle chambrée quand il en reste une, et le chargeur compte une balle de plus. Un rechargement interrompu n'est pas retenté.", es = "Recarga el arma en la mano cuando se vacía el cargador. Una bala recarga las armas que guardan una bala en la recámara cuando queda una, y el cargador queda con una bala más. Una recarga interrumpida no se vuelve a intentar.", ru = "Перезаряжает оружие в руках, когда магазин пуст. Один патрон перезаряжает оружие с патроном в патроннике, когда остаётся один патрон, и в магазине становится на патрон больше. Прерванная перезарядка не повторяется." },
		choices = {
			{ id = "off", label = { en = "Off", ["pt-BR"] = "Desligado", ["zh-CN"] = "关闭", fr = "Désactivé", es = "Desactivado", ru = "Выкл." } },
			{ id = "one_round", label = { en = "One Round", ["pt-BR"] = "Uma bala", ["zh-CN"] = "剩一发", fr = "Une balle", es = "Una bala", ru = "Один патрон" } },
			{ id = "empty", label = { en = "Full Empty", ["pt-BR"] = "Vazio", ["zh-CN"] = "打空", fr = "À vide", es = "Vacío", ru = "Пустой" } },
		} },
}

-- Rows bound to options came with Obsidian API 1.16 (mod_settings.BINDS); an older one gets no page.
-- Groups (page:group, a row that opens a page of rows) came with 1.58; before, the rows stand on the
-- page in the same order.
if api and api.mod_settings and api.mod_settings.BINDS then
	local page = api.mod_settings.page("Obsidian Patches")
	for _, row in ipairs(PAGE) do
		local id = row.id
		local opts = { option = true, label = row.label, info = row.info, default = on[id], choices = row.choices,
			on_change = function(v)
				on[id] = v
				if changed[id] then changed[id](v) end
			end }
		local into = page
		if row.group and type(page.group) == "function" then into = page:group(GROUPS[row.group]) end
		on[id] = row.choices and into:choice(id, opts) or into:toggle(id, opts)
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

	-- A mod with a window fix of the same kind, on by default, would change the same window style and
	-- size once a second as this does: with it running, this fix stays off for the launch and says so in
	-- the log, checked once, on the first check of the window.
	local OTHERS = { "aisquad.ai-squad" }
	local other = nil
	local function find_other()
		for _, id in ipairs(OTHERS) do
			local ok, exports = pcall(obsidian.import, id)
			local found = ok and exports ~= nil and exports ~= false
			if not found and type(obsidian.info) == "function" then
				local known, info = pcall(obsidian.info, id)
				found = known and info ~= nil
			end
			if found then
				obsidian.log("borderless fix: off for this launch, " .. id .. " fixes the window")
				return id
			end
		end
		return false
	end

	local wait = 0
	obsidian.on_frame(function()
		if not on.borderless_fix then return end
		wait = wait - 1
		if wait > 0 then return end
		wait = 60
		if other == nil then other = find_other() end
		if other then return end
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

-- The LAS-16 Sickle and the LAS-13 Trident draw each shot as a particle effect (laser_effect_name:
-- wep_laser_rifle_02_beam, wep_laser_shotgun_beam). BeamweaponComponent.update_slaves creates it when
-- the weapon fires and keeps the id in laserbeam_particles, and the raycast callback of the shot
-- (WeaponUtility.shoot_beam_callback) moves the effect to the hit and sets the effect's variables:
-- "start" at the weapon's j_muzzle node as the ray came back, "end" at the hit. Neither weapon is
-- continuous, and destroy_laserbeam_particles only destroys the beams of a continuous one: for these two
-- it forgets the ids 0.04 s after the shot, and each beam plays out alone with the start where the
-- barrel was. A Helldiver who moves while it fades leaves the beam hanging in the air. Here the start of
-- each of these beams follows the j_muzzle node of the weapon that fired it, every frame while the
-- effect plays, for up to BEAM_LIFE seconds. Slaves are every weapon this machine draws, so it holds for
-- every Helldiver in the session, and only the drawing changes. Another mod that moves these beams does
-- it by watching every World.set_particles_variable and keeps a start only near where the shot left, so
-- the two would fight: with one running, this fix stays off for the launch and says so in the log,
-- checked once, the first time the game updates the beam weapons.
do
	local BEAMS = { ["effects/generated/wep_laser_rifle_02_beam"] = true, ["effects/generated/wep_laser_shotgun_beam"] = true }
	local OTHERS = { "mensk.sickle-laser-follow", "aisquad.ai-squad" }
	local BEAM_LIFE = 1
	local beams = {}
	local muzzles = setmetatable({}, { __mode = "k" })
	local other, broken = nil, false

	local function running(id)
		local ok, exports = pcall(obsidian.import, id)
		if ok and exports ~= nil and exports ~= false then return true end
		if type(obsidian.info) ~= "function" then return false end
		local known, info = pcall(obsidian.info, id)
		return known and info ~= nil
	end

	local function find_other()
		for _, id in ipairs(OTHERS) do
			if running(id) then
				obsidian.log("sticky laser beams: off for this launch, " .. id .. " moves the laser beams")
				return id
			end
		end
		return false
	end

	local function muzzle(units, weapon)
		local node = muzzles[weapon]
		if node == nil then
			node = units.has_node(weapon, "j_muzzle") and units.node(weapon, "j_muzzle") or false
			muzzles[weapon] = node
		end
		return node and units.world_position(weapon, node) or nil
	end

	local function follow(self, slaves, dt)
		-- A beam the weapon still lists is the shot of this frame or the one before: the time starts again.
		for weapon, ctx in pairs(slaves) do
			local st = type(ctx) == "table" and ctx.state or nil
			if type(st) == "table" and BEAMS[st.laser_effect_name] and type(st.laserbeam_particles) == "table" then
				for _, id in pairs(st.laserbeam_particles) do
					local b = beams[id]
					if not b then
						b = {}
						beams[id] = b
					end
					b.weapon, b.var, b.age = weapon, st.laserbeam_particle_start_variable, 0
				end
			end
		end
		if next(beams) == nil then return end
		local world, units, worlds = self.world_proxy:get_world(), rawget(_G, "Unit"), rawget(_G, "World")
		for id, b in pairs(beams) do
			b.age = b.age + dt
			local at = b.age <= BEAM_LIFE and b.var ~= nil and units.alive(b.weapon) and worlds.are_particles_playing(world, id)
				and muzzle(units, b.weapon) or nil
			if at then
				worlds.set_particles_variable(world, id, b.var, at)
			else
				beams[id] = nil
			end
		end
	end

	obsidian.hook("BeamweaponComponent", "update_slaves", function(original, self, slaves, dt, ...)
		local function pack(...) return { n = select("#", ...), ... } end
		local r = pack(original(self, slaves, dt, ...))
		if on.sticky_laser_beams and not broken and type(slaves) == "table" and type(dt) == "number" then
			if other == nil then other = find_other() end
			if not other then
				local ok, err = pcall(follow, self, slaves, dt)
				if not ok then
					broken = true
					beams = {}
					obsidian.log("sticky laser beams: stopped after an error: " .. tostring(err))
				end
			end
		end
		return unpack(r, 1, r.n)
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
-- Auto-skip, Instant: from waiting for data straight to Done, as the game's own debug skip does.
-- Auto-skip, 2 second phases: each result screen runs in about two seconds: steps listed in
-- sub_state_states are timed to fit, and a screen still showing after that runs ever faster until
-- it ends. Manual skip: interact or dive (StateMissionEnd.handle_input reads the same interfaces)
-- runs the screen at full speed to the end, and presses continue on the screens that wait for it.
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
	local PHASE = 2
	-- A skip press counts this long after a screen starts, so one press never skips two screens.
	local SETTLE = 0.25
	local TOP = 1000
	local phase = { elapsed = 0, speed = 1, pressed = false, skip = false }
	local held = {}

	local function current(self)
		for name in pairs(READY) do
			if self.current_state ~= nil and self.current_state == rawget(_G, name) then return name end
		end
	end

	-- Instant presses for all three screens at once: a host still showing one of them waits for
	-- this player's press there.
	local function press(self, all)
		local name = current(self)
		if not name or phase.pressed then return end
		phase.pressed = true
		for _, p in ipairs(self.players or {}) do
			local go = p.player_go
			if go and go:owned() then
				if all then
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
		local auto = on.auto_skip_mission_end
		phase.elapsed, phase.pressed, phase.speed, phase.skip = 0, false, 1, false
		if auto ~= "phases" and auto ~= "instant" then return original(self, sub, ...) end
		local done = rawget(_G, "MissionEndStateDone")
		if auto == "instant" and done and sub ~= nil and sub ~= done and sub ~= rawget(_G, "MissionEndStateWaitingForData") then
			sub = done
			obsidian.log("auto-skip mission end: results skipped")
		end
		if auto == "instant" and done and sub == done then
			pcall(stamp_point, self)
			-- Done draws the stars of a completed mission from the count that only the skipped
			-- MissionScore on_enter sets (objectives, extraction, deaths: three in every mission
			-- type); nil there ends each frame in an error.
			if self.total_stars == nil then self.total_stars = 3 end
		end
		local steps = self.sub_state_states
		local r = { original(self, sub, ...) }
		phase.speed = 2
		if self.sub_state_states ~= steps and type(self.sub_state_states) == "table" then
			local total = 0
			for _, step in ipairs(self.sub_state_states) do
				if type(step) == "table" and type(step.time) == "number" then total = total + step.time end
			end
			phase.speed = math.max(1, total / PHASE)
		end
		if auto == "instant" then press(self, true) end
		return unpack(r)
	end)

	-- The skip keys of the players of this machine: interact (E, or the pad button for it) on the
	-- frame it is pressed, dive (Space, or the pad button for it) on the frame it goes down. The
	-- interfaces are the ones the game reads continue from, so rebinds count.
	local function skip_pressed(self)
		local im, pm = rawget(_G, "InputManager"), rawget(_G, "PadManager")
		local kbm = rawget(_G, "KEYBOARD_MOUSE_PAD_NUMBER")
		local any = false
		for i, p in ipairs(self.players or {}) do
			local go = p.player_go
			if go and go:owned() then
				local out
				if p.pad_number == kbm then
					if im and self.input_interface_name_keyboard_mouse then
						out = im:get_interface_output(rawget(_G, "KEYBOARD_MOUSE_USER_NAME"), self.input_interface_name_keyboard_mouse)
					end
				elseif pm and self.input_interface_name and p.pad_number ~= nil then
					out = pm:get_inputs(self.input_interface_name, p.pad_number)
				end
				if type(out) == "table" then
					local dive = out.dodge_button and out.dodge_button ~= 0 or false
					if out.interact or (dive and not held[i]) then any = true end
					held[i] = dive
				end
			end
		end
		return any
	end

	obsidian.hook("StateMissionEnd", "handle_input", function(original, self, inputs, ...)
		local r = { original(self, inputs, ...) }
		if on.manual_skip_mission_end and inputs then
			local ok, pressed = pcall(skip_pressed, self)
			local name = self.current_state
			local waiting = name ~= nil and name == rawget(_G, "MissionEndStateWaitingForData")
			if ok and pressed and not phase.skip and not waiting and phase.elapsed >= SETTLE then
				phase.skip = true
				phase.speed = TOP
				press(self)
				obsidian.log("manual skip mission end: screen skipped")
			end
		end
		return unpack(r)
	end)

	obsidian.hook("StateMissionEnd", "update", function(original, self, dt, ...)
		if type(dt) == "number" then
			phase.elapsed = phase.elapsed + dt
			if on.auto_skip_mission_end == "phases" and not phase.skip and phase.elapsed > PHASE then
				phase.speed = math.min(phase.speed * 1.25, TOP)
				press(self)
			end
		end
		return original(self, dt, ...)
	end)
	for _, name in ipairs(SHOWN) do
		obsidian.hook(name, "update", function(original, self, dt, ...)
			if type(dt) == "number" and (phase.skip or on.auto_skip_mission_end == "phases") then dt = dt * phase.speed end
			return original(self, dt, ...)
		end)
	end
end

-- Accessibility: a gamepad made easier on touch screens and handhelds, for player 1 of this machine on
-- a gamepad, or with all_local_players for every player of this machine at a gamepad; never keyboard and
-- mouse or bots. Each frame InputComponent.update_masters reads the
-- controller of each local player (state.input_data, where move and aim are the two sticks as read,
-- up the screen being +y) and sends the character the "input" command with state.output_table:
-- movement and aim (the sticks turned into the world by CameraManager.follow_spin), sprint
-- (sprint_pressed, a toggle on L3), fire, fire_auto and fire_amount (the trigger past 0.05 and past
-- 0.9), throw_amount, map, stratagems (the stratagem button held) and stratagem_up, _down, _left and
-- _right (the d-pad, for the frame of each press). The game fills every one of them again each frame.
-- The adaptations add to that table on the way out; a vehicle reads the same table back from the
-- input state of the driver.
do
	-- A stick counts as pushed all the way from EDGE_ON of a full tilt, and keeps counting down to
	-- EDGE_OFF, so a thumb resting on the rim doesn't flicker between the two.
	local EDGE_ON, EDGE_OFF = 0.95, 0.85
	-- A flick: past FLICK_ON, then back under FLICK_OFF before the next one counts.
	local FLICK_ON, FLICK_OFF = 0.7, 0.3
	-- The Lumberer's two bands of the right stick: the flamethrower from FLAME_ON (and down to FLAME_OFF
	-- once burning) up to FLAME_TOP, the cannon from EDGE_ON (and down to FLAME_TOP once firing). Between
	-- FLAME_TOP and EDGE_ON the weapon of the frame before goes on.
	local FLAME_ON, FLAME_OFF, FLAME_TOP = 0.7, 0.65, 0.9
	-- The Patriot's missile flick: the stick at the rim and back within FLICK_TIME seconds. A missile asked
	-- for waits at most MISSILE_WAIT seconds for the pod (a reload, a cooldown).
	local FLICK_TIME, MISSILE_WAIT = 0.25, 1
	local ARROWS = { right = "stratagem_right", left = "stratagem_left", up = "stratagem_up", down = "stratagem_down" }
	-- The four face buttons by the names Pad.button_index takes (Xbox names; on PlayStation Triangle,
	-- Cross, Square and Circle), and the arrow each enters.
	local FACE = { y = "up", a = "down", x = "left", b = "right" }

	-- The pad of a pad number: PadManager.get_pad, else the engine's Pad<n>. nil without one that has
	-- buttons.
	local function pad_of(n)
		local pm = rawget(_G, "PadManager")
		if type(pm) == "table" and type(pm.get_pad) == "function" then
			local ok, p = pcall(pm.get_pad, pm, n)
			if ok and type(p) == "table" and type(p.button) == "function" and type(p.button_index) == "function" then return p end
		end
		local p = rawget(_G, "Pad" .. tostring(n))
		if type(p) == "table" and type(p.button) == "function" and type(p.button_index) == "function" then return p end
		return nil
	end

	-- How far a button of a pad is down, 0 to 1. Indices looked up once per pad.
	local indices = setmetatable({}, { __mode = "k" })
	local function level(pad, name)
		local known = indices[pad]
		if not known then
			known = {}
			indices[pad] = known
		end
		local i = known[name]
		if i == nil then
			local ok, got = pcall(pad.button_index, name)
			i = (ok and got) or false
			known[name] = i
		end
		if not i then return 0 end
		local ok, v = pcall(pad.button, i)
		return ok and tonumber(v) or 0
	end
	local held = setmetatable({}, { __mode = "k" })
	local warned = {}

	local function warn(what, err)
		if warned[what] then return end
		warned[what] = true
		obsidian.log(what .. ": " .. tostring(err))
	end

	local function xy(v)
		if v == nil then return 0, 0 end
		return tonumber(v.x) or 0, tonumber(v.y) or 0
	end

	local function size(v)
		local x, y = xy(v)
		return math.sqrt(x * x + y * y)
	end

	local function edge(was, s) return s >= (was and EDGE_OFF or EDGE_ON) end

	-- Whether Eyes of Liberty steers the view now (export.active of alomare.eyesofliberty). Its shoulder
	-- view turns with the right stick on a gamepad, so the options that read that stick step aside while
	-- it is on. Looked up again every few seconds until found: it may load after this mod.
	local eol, eol_next = nil, 0
	local function third_person()
		if eol == nil then
			local t = os.clock()
			if t < eol_next then return false end
			eol_next = t + 3
			local ok, ex = pcall(obsidian.import, "alomare.eyesofliberty")
			if not (ok and type(ex) == "table" and type(ex.active) == "function") then return false end
			eol = ex
		end
		local ok, active = pcall(eol.active)
		return ok and active == true
	end

	-- Whether the game runs a mission (the state machine of Boot in "game"): on the ship there is
	-- nothing to shoot.
	local function in_mission()
		local boot = rawget(_G, "Boot")
		local sm = type(boot) == "table" and boot.state_machine
		if not sm or type(sm.get_current_state_name) ~= "function" then return true end
		local ok, name = pcall(sm.get_current_state_name, sm)
		return not ok or name ~= "menu"
	end

	local noted = {}
	local function note(what)
		if noted[what] then return end
		noted[what] = true
		obsidian.log(what)
	end

	-- Seconds since the game started (Application.time_since_launch), else the process clock.
	local function now()
		local app = rawget(_G, "Application")
		if type(app) == "table" and type(app.time_since_launch) == "function" then return app.time_since_launch() end
		return os.clock()
	end

	-- Whether the unit is a bot of the Obsidian API (bots.all, each one's unit while alive).
	local function api_bot(unit)
		if not (api and api.bots and type(api.bots.all) == "function") then return false end
		for _, b in ipairs(api.bots.all()) do
			if b:unit() == unit then return true end
		end
		return false
	end

	-- The input state of a player of this machine at a gamepad. nil for keyboard and mouse and for a unit
	-- with no controller. Player 1 is the pad the game holds as the main one (GameSettings.get_main_pad_number,
	-- the controls that logged in). With all_local_players, any pad with a controller connected
	-- (PadManager.is_pad_active, the game's manager of the pads), less bots: the bots of the Obsidian API,
	-- and those of other mods made the same way, play on free pads with no controller and get input_data
	-- from the mod each frame.
	local function pad_input(unit)
		local input = rawget(_G, "EntityAux").state_master(unit, "input")
		if type(input) ~= "table" or input.pad_number == nil then return nil end
		if input.pad_number == rawget(_G, "KEYBOARD_MOUSE_PAD_NUMBER") then return nil end
		if not on.all_local_players then
			local settings = rawget(_G, "GameSettings")
			if type(settings) ~= "table" or type(settings.get_main_pad_number) ~= "function" then return nil end
			return input.pad_number == settings.get_main_pad_number() and input or nil
		end
		local pads = rawget(_G, "PadManager")
		if type(pads) ~= "table" or type(pads.is_pad_active) ~= "function" then return nil end
		local ok, active = pcall(pads.is_pad_active, pads, input.pad_number)
		if not (ok and active) then return nil end
		local checked, bot = pcall(api_bot, unit)
		if checked and bot then return nil end
		return input
	end

	-- The vehicle_info of a vehicle, upgrades included, as the input code reads it.
	local function vehicle_info(vehicle)
		local settings = rawget(_G, "LoadoutSettings").get_upgraded_settings(vehicle)
		return type(settings) == "table" and type(settings.vehicle_info) == "table" and settings.vehicle_info or {}
	end

	-- How a ground vehicle drives, by the two ways of VehicleComponent.update_masters for vehicle_type
	-- apc or bike: "tracks" for input_type tank, else "throttle". nil for an exosuit or a mounted turret.
	local function drive_of(info)
		if info.vehicle_type ~= "apc" and info.vehicle_type ~= "bike" then return nil end
		return info.input_type == "tank" and "tracks" or "throttle"
	end

	-- Where the player sits: nothing on foot, else the vehicle_info of the vehicle, whether the seat is
	-- the driver's (the first, which VehicleComponent reads), and the vehicle.
	local function seat(unit)
		local aux, units = rawget(_G, "EntityAux"), rawget(_G, "Unit")
		local character = aux.state(unit, "character")
		local vehicle = type(character) == "table" and character.current_seat_unit or nil
		if vehicle == nil or not units.alive(vehicle) then return nil end
		local seats = aux.state(vehicle, "seat")
		return vehicle_info(vehicle), type(seats) == "table" and type(seats.seated_units) == "table" and seats.seated_units[1] == unit, vehicle
	end

	-- Fire from the right stick: on foot, in an exosuit, at a mounted turret or a vehicle gun. Not for
	-- the driver of the APC, HAV or Hammer, whose trigger is the throttle, nor of the Bastion, whose right
	-- stick is the right track, unless one stick driving frees that stick (the Bastion's trigger fires the
	-- cannon, which belongs to the driver's seat).
	local function fires(info, driver)
		if info == nil or not driver then return true end
		local drive = drive_of(info)
		if drive == nil then return true end
		return drive == "tracks" and on.one_stick_drive
	end

	-- The missiles left in the pod of a Patriot (exosuit_inventory num_grenades), or nil.
	local function pod_left(vehicle)
		local pod = rawget(_G, "EntityAux").state_master(vehicle, "exosuit_inventory")
		return type(pod) == "table" and tonumber(pod.num_grenades) or nil
	end

	-- The exosuit by the weapons each trigger fires. The arms of the Obsidian and the Lumberer are
	-- stationary weapons that StationaryWeaponComponent fires from the driver's input (output_table), each
	-- by stationary_info.fire_input_field: the right arm by fire_auto (the right trigger), the left by
	-- throw (the left trigger). The Patriot fires the minigun by fire (ExosuitStateDefault) and the
	-- missiles by throw (has_grenade_launcher).
	-- - Obsidian (mechsuit_02): an autocannon on each arm.
	-- - Lumberer (mechsuit_03): the flamethrower on the right arm, the cannon on the left.
	-- - Patriot (mechsuit_01): the minigun, and a pod of missiles.
	local SUITS = { { "gameobjects/gameobject_mechsuit_02", "obsidian" }, { "gameobjects/gameobject_mechsuit_03", "lumberer" } }

	local function suit_of(vehicle, info)
		if info.has_grenade_launcher then return "patriot" end
		local units = rawget(_G, "Unit")
		for _, s in ipairs(SUITS) do
			local ok, is = pcall(units.is_a, vehicle, s[1])
			if ok and is then return s[2] end
		end
		return "exosuit"
	end

	local function hold_fire(data) data.fire, data.fire_auto, data.fire_amount = true, true, 1 end
	local function hold_throw(data) data.throw, data.throw_amount = true, 1 end

	-- The right stick in an exosuit, as Right stick edge fire has it for each one. aim is how far the stick
	-- is pushed, 0 to 1.
	local function exosuit_fire(h, suit, vehicle, aim, data)
		if suit == "lumberer" then
			local band = nil
			if aim >= EDGE_ON or (h.band == "cannon" and aim >= FLAME_TOP) then
				band = "cannon"
			elseif aim > FLAME_TOP then
				band = h.band == "flame" and "flame" or nil
			elseif aim >= FLAME_ON or (h.band == "flame" and aim >= FLAME_OFF) then
				band = "flame"
			end
			h.band = band
			if band == "flame" then hold_fire(data) elseif band == "cannon" then hold_throw(data) end
			return
		end
		if h.fire then
			hold_fire(data)
			if suit == "obsidian" then hold_throw(data) end
		end
		if suit ~= "patriot" then return end
		-- The Patriot: the rim held fires the minigun; the stick at the rim and back within FLICK_TIME
		-- asks for one missile, held on throw until the pod holds one fewer.
		local t = now()
		if h.fire then
			h.rim_at = h.rim_at or t
		elseif h.rim_at then
			local left = pod_left(vehicle)
			if t - h.rim_at <= FLICK_TIME and left and left > 0 then h.missile = { left = left, at = t } end
			h.rim_at = nil
		end
		if h.missile then
			local left = pod_left(vehicle)
			if left == nil or left < h.missile.left or t - h.missile.at > MISSILE_WAIT then
				h.missile = nil
			else
				hold_throw(data)
			end
		end
	end

	local function adapt(unit, data)
		local input = pad_input(unit)
		-- The input of the frame only (output_table): the empty one the game sends on a reset stays.
		if not input or data ~= input.output_table or type(input.input_data) ~= "table" then return end
		local raw = input.input_data
		local h = held[unit]
		if not h then
			h = { flick = true }
			held[unit] = h
		end
		local info, driver, vehicle = seat(unit)

		-- CharacterStateWalk starts a sprint while input.sprint is set, and CharacterSubstateSprint ends it
		-- once input.sprint goes, so the sprint stops as the stick leaves the rim. Not with the map open,
		-- where the stick moves the map, nor with the stratagem button held, where it may enter a code.
		h.sprint = on.edge_sprint and edge(h.sprint, size(raw.move))
		if h.sprint and info == nil and not data.map and not data.stratagems then data.sprint, data.sprint_amount = true, 1 end

		-- While Eyes of Liberty steers the view, the right stick turns it: neither fire nor codes come
		-- from that stick then.
		local third = (on.edge_fire or on.right_stick_stratagems) and third_person()
		if third then note("right stick options: off while Eyes of Liberty steers the view") end

		-- Stratagems on the right stick: while the stratagem button is held, the stick enters the code.
		local takes_codes = data.stratagems and (info == nil or info.vehicle_type == "exosuit")
		local codes = on.right_stick_stratagems and takes_codes and not third
		local aim = size(raw.aim)
		-- On the ship nothing fires, and a held fire only stopped the sprint.
		h.fire = on.edge_fire and not third and in_mission() and edge(h.fire, aim)
		local suit = on.edge_fire and info and driver and info.vehicle_type == "exosuit" and suit_of(vehicle, info) or nil
		if suit == nil or suit ~= h.suit then h.band, h.rim_at, h.missile = nil, nil, nil end
		h.suit = suit
		if not data.map and not codes then
			if suit then
				exosuit_fire(h, suit, vehicle, aim, data)
			elseif h.fire and fires(info, driver) then
				hold_fire(data)
			end
		end

		-- While the stratagem button is held, each flick of the right stick is one press of the arrow it
		-- points to. The left hand holds the button, so the thumb free for the code is the right one. The
		-- stick has to come back first, so a stick already pushed as the button goes down enters nothing. On foot (CharacterStateStratagems, the downed one too) and in an exosuit
		-- (ExosuitStateStratagems); the other vehicles take no stratagems.
		if codes then
			local s = size(raw.aim)
			if h.flick then
				if s < FLICK_OFF then h.flick = false end
			elseif s >= FLICK_ON then
				h.flick = true
				local x, y = xy(raw.aim)
				local arrow = math.abs(x) > math.abs(y) and (x > 0 and "right" or "left") or (y > 0 and "up" or "down")
				data[ARROWS[arrow]] = true
			end
		else
			h.flick = true
		end

		-- While the stratagem button is held, each press of one of the four face buttons is one press of
		-- an arrow: Y (Triangle) up, A (Cross) down, X (Square) left, B (Circle) right. The buttons are read
		-- from the pad itself, so the game's layout and the region's swap of the two lower buttons don't
		-- move them. What those buttons do in the game (dive, interact, melee, switch weapon) is held back
		-- while the stratagem button is down. A button already down as the stratagem button goes down
		-- enters nothing.
		if on.face_button_stratagems then
			local pad = pad_of(input.pad_number)
			local was, now_down = h.buttons or {}, {}
			for name, arrow in pairs(FACE) do
				local down = pad ~= nil and level(pad, name) > 0.5
				now_down[name] = down
				if down and not was[name] and takes_codes then data[ARROWS[arrow]] = true end
			end
			h.buttons = now_down
			if takes_codes then
				data.dodge, data.interact, data.interact_button, data.melee, data.switch_weapon = false, false, false, false, false
			end
		end
	end

	-- Reload when empty: the weapon in hand (the inventory weapon whose equipment state is wielded, with a
	-- firearm or a launcher) reloads by the input's reload, as the reload button does, once its rounds are
	-- down to the limit: 0, or 1 on One Round for a chambered gun (attributes.chambered: a reload with a
	-- round in the chamber keeps it, so the magazine holds one more). One try each time the rounds come down
	-- to the limit, and only once the weapon may reload (reloadable: magazines left, not reloading, not
	-- full) and has done firing (fire_timer): a reload that doesn't start, or stops, is not tried again
	-- until the weapon holds more than the limit. On foot, for the player of this machine at the keyboard
	-- or player 1's pad, or every local pad player with Apply to all local players.
	local tried = setmetatable({}, { __mode = "k" })
	local SLOTS = { "primary_weapon", "sidearm_weapon", "support_weapon" }
	local RELOADS = { "firearm", "launcher" }

	local function held_weapon(unit)
		local aux, units = rawget(_G, "EntityAux"), rawget(_G, "Unit")
		local inv = aux.state_master(unit, "inventory")
		if type(inv) ~= "table" then return nil end
		for _, slot in ipairs(SLOTS) do
			local w = inv[slot]
			if w ~= nil and units.alive(w) then
				local eq = aux.state(w, "equipment")
				if type(eq) == "table" and eq.wielded then
					for _, kind in ipairs(RELOADS) do
						local st = aux.state_master(w, kind)
						if type(st) == "table" then return w, st end
					end
					return nil
				end
			end
		end
	end

	local function auto_reload(unit, data)
		local input = rawget(_G, "EntityAux").state_master(unit, "input")
		if type(input) ~= "table" or data ~= input.output_table then return false end
		if input.pad_number ~= rawget(_G, "KEYBOARD_MOUSE_PAD_NUMBER") and not pad_input(unit) then return false end
		if seat(unit) ~= nil then return false end
		local w, st = held_weapon(unit)
		if not w then return false end
		local rounds = tonumber(st.rounds)
		if rounds == nil then return false end
		local limit = 0
		if on.reload_when_empty == "one_round" and type(st.attributes) == "table" and st.attributes.chambered then limit = 1 end
		if rounds > limit then
			tried[w] = nil
			return false
		end
		if tried[w] or st.is_reloading or st.reloadable ~= true or (tonumber(st.fire_timer) or 0) > 0 then return false end
		tried[w] = true
		data.reload = true
		return true
	end

	-- Single-fire Patriot missile, for every player of this machine. ExosuitStateDefault launches a
	-- missile (exosuit_inventory launch_grenade, 8 to a pod) on each frame the driver's input has throw set
	-- (the missile button past 0.1), at most one each 0.15 s, so the button held empties the pod in about a
	-- second. Only the Patriot has missiles (vehicle_info has_grenade_launcher). From the first frame of a
	-- press, throw stays as the game set it until the pod holds one missile fewer, and is then cleared
	-- until the button is let go.
	local presses = setmetatable({}, { __mode = "k" })

	local function one_missile(unit, data)
		local info, driver, vehicle = seat(unit)
		if not (data.throw and info and driver and info.vehicle_type == "exosuit" and info.has_grenade_launcher) then
			presses[unit] = nil
			return
		end
		local left = pod_left(vehicle)
		if left == nil then return end
		local press = presses[unit]
		if not press then
			presses[unit] = { left = left }
		elseif press.fired or left < press.left then
			press.fired = true
			data.throw = false
		end
	end

	obsidian.hook("InputComponent", "queue_command_master", function(original, self, unit, component, command, data, ...)
		if component == "character" and command == "input" and type(data) == "table" then
			if on.edge_sprint or on.edge_fire or on.right_stick_stratagems or on.face_button_stratagems then
				local ok, err = pcall(adapt, unit, data)
				if not ok then warn("adaptations", err) end
			end
			if on.single_fire_patriot_missile then
				local ok, err = pcall(one_missile, unit, data)
				if not ok then warn("single-fire patriot missile", err) end
			end
			-- Set before and after the call: another mod's hook on this call (Eyes of Liberty, while a pad
			-- aims with the left trigger) may clear reload on either side, by the order the mods loaded in.
			if on.reload_when_empty == "one_round" or on.reload_when_empty == "empty" then
				local ok, asked = pcall(auto_reload, unit, data)
				if not ok then warn("reload when empty", asked) end
				if ok and asked then
					local r = { original(self, unit, component, command, data, ...) }
					data.reload = true
					return unpack(r)
				end
			end
		end
		return original(self, unit, component, command, data, ...)
	end)

	-- One stick driving. VehicleComponent.update_masters drives each vehicle this machine runs from the
	-- input of the driver, read back from the input state of that player (output_table), in one of two
	-- ways:
	-- - throttle (vehicle_type apc or bike: the APC, the HAV, which is the APC with a cannon turret, and
	--   the Hammer): fire_amount less throw_amount (the two triggers) is the throttle, and the left stick
	--   across (the movement turned back by follow_spin, x) the turn, the other way while rolling back;
	-- - tracks (input_type tank: the Bastion): the left stick up and down (the movement turned back, y) is
	--   the left track, the right stick (the aim turned back, y) the right one. The speed is half the sum
	--   of the two tracks, the turn half the difference.
	-- For a driver on a gamepad the table changes while the vehicle reads it, and is put back right after,
	-- so the character's input stays as the game made it. The stick drives ahead anywhere in the top half
	-- and back anywhere in the bottom half (more than REVERSE across below level), as hard as it is pushed,
	-- so pushing across turns on the move either way. Throttle: that drive added to the triggers, and the round range of
	-- the stick stretched to a square, so a diagonal gives full throttle and full turn. Tracks: the left
	-- track the drive plus across, the right one the drive less across, both scaled down together to fit,
	-- and the turn the other way while pulling back, as the other vehicles have it.
	-- The vehicle turns the movement back by CameraManager.follow_spin as it stands when it reads it, which
	-- a camera mod may change for that read (Eyes of Liberty puts the yaw of the shoulder view there, and
	-- turned the movement by the view a moment before): a stick put into the world by any other turn left
	-- a bit of turn in a straight push, and the vehicle crept off the line. So the stick goes into the world
	-- by follow_spin itself, written once before the update, and again right before the read: the update
	-- calls EntityStateMachine.update for each vehicle just before it reads the input, inside every hook
	-- on update_masters, whichever order the mods loaded in.
	local NAMES = {
		{ "gameobjects/gameobject_infantryvehicle_cannon", "HAV" }, { "gameobjects/gameobject_infantryvehicle", "APC" },
		{ "gameobjects/gameobject_bike_01", "Hammer" }, { "gameobjects/gameobject_tankdestroyer_01", "Bastion" },
	}
	local named = setmetatable({}, { __mode = "k" })

	local function name_of(vehicle)
		local units = rawget(_G, "Unit")
		for _, n in ipairs(NAMES) do
			local ok, is = pcall(units.is_a, vehicle, n[1])
			if ok and is then return n[2] end
		end
		return "vehicle"
	end

	local function square(x, y)
		local m = math.max(math.abs(x), math.abs(y))
		if m <= 0 then return 0, 0 end
		local k = math.sqrt(x * x + y * y) / m
		return math.max(-1, math.min(1, x * k)), math.max(-1, math.min(1, y * k))
	end

	-- The stick counts as pulled back below this share of across under level (about 6 degrees), so a push
	-- across that dips a little does not flip from full ahead to full back.
	local REVERSE = 0.1

	-- How far ahead (or back, below zero) the stick drives.
	local function forward(x, y)
		if y < -REVERSE * math.abs(x) then return math.min(y, -math.abs(x)) end
		return math.max(y, math.abs(x))
	end

	local function tracks(x, y)
		y = forward(x, y)
		if y < 0 then x = -x end
		local left, right = y + x, y - x
		local n = math.max(1, math.abs(left), math.abs(right))
		return left / n, right / n
	end

	-- The turn the vehicle reads the input back with: cosine and sine of follow_spin (counterclockwise).
	local function spin()
		local cm = rawget(_G, "CameraManager")
		local s = type(cm) == "table" and tonumber(cm.follow_spin) or 0
		return math.cos(s), math.sin(s)
	end

	-- Writes what the stick asks of the vehicle into the output table, put into the world by follow_spin.
	local function apply(b)
		local out, mv = b.out, b.out.movement
		local c, n = spin()
		if b.drive == "throttle" then
			mv.x, mv.y = c * b.x - n * b.y, n * b.x + c * b.y
			out.fire_amount = math.max(tonumber(b.fire) or 0, b.ahead)
			out.throw_amount = math.max(tonumber(b.throw) or 0, -b.ahead)
		else
			mv.x, mv.y = -n * b.left, c * b.left
			b.aim_table.x, b.aim_table.y = -n * b.right, c * b.right
		end
	end

	-- What the stick asks of the vehicle, with what to put back; nil to leave the input alone.
	local function steer(out, raw, drive)
		local mv = out.movement
		if type(mv) ~= "table" or out.map then return nil end
		local mx, my = xy(mv)
		local m = math.sqrt(mx * mx + my * my)
		local sx, sy = xy(type(raw) == "table" and raw.move or nil)
		local s = math.sqrt(sx * sx + sy * sy)
		-- The stick at the strength the game gave the movement (its dead zone and curve).
		local x, y = 0, 0
		if m > 1e-4 then
			if s <= 1e-4 then return nil end
			x, y = sx / s * m, sy / s * m
		elseif drive == "throttle" then
			return nil
		end
		local b = { out = out, drive = drive, mx = mv.x, my = mv.y, fire = out.fire_amount, throw = out.throw_amount }
		if drive == "throttle" then
			b.x, b.y = square(x, y)
			b.ahead = forward(b.x, b.y)
		else
			b.left, b.right = tracks(x, y)
			local aim = out.aim
			if type(aim) ~= "table" then
				aim = { x = 0, y = 0, z = 0 }
				out.aim, b.made_aim = aim, true
			end
			b.aim_table, b.ax, b.ay = aim, aim.x, aim.y
		end
		apply(b)
		return b
	end

	local function put_back(b)
		local out = b.out
		out.movement.x, out.movement.y = b.mx, b.my
		out.fire_amount, out.throw_amount = b.fire, b.throw
		if b.made_aim then
			out.aim = nil
		elseif b.aim_table then
			b.aim_table.x, b.aim_table.y = b.ax, b.ay
		end
	end

	-- The vehicles of the update now running, with what each driver's stick asks of it.
	local steering = nil

	local function drive_all(masters, backs)
		local aux, units = rawget(_G, "EntityAux"), rawget(_G, "Unit")
		for vehicle, ctx in pairs(masters) do
			local st = type(ctx) == "table" and ctx.state or nil
			local seats = type(st) == "table" and st.seat_state or nil
			local driver = type(seats) == "table" and type(seats.seated_units) == "table" and seats.seated_units[1] or nil
			if driver and units.alive(driver) and aux.owned(driver) then
				local input = pad_input(driver)
				local out = input and input.output_table
				local drive = type(out) == "table" and drive_of(type(st.vehicle_info) == "table" and st.vehicle_info or vehicle_info(vehicle))
				if drive then
					local back = steer(out, input.input_data, drive)
					if back then
						backs[#backs + 1] = back
						backs[vehicle] = back
					end
					if not named[vehicle] then
						named[vehicle] = true
						obsidian.log("one stick driving: " .. name_of(vehicle) .. ", " .. drive)
					end
				end
			end
		end
	end

	obsidian.hook("VehicleComponent", "update_masters", function(original, self, masters, ...)
		if not on.one_stick_drive or type(masters) ~= "table" then return original(self, masters, ...) end
		local backs = {}
		local ok, err = pcall(drive_all, masters, backs)
		if not ok then warn("one stick driving", err) end
		local outer = steering
		steering = backs
		local function pack(...) return { n = select("#", ...), ... } end
		local r = pack(pcall(original, self, masters, ...))
		steering = outer
		for i = #backs, 1, -1 do
			local done, e = pcall(put_back, backs[i])
			if not done then warn("one stick driving", e) end
		end
		if not r[1] then error(r[2], 0) end
		return unpack(r, 2, r.n)
	end)

	obsidian.hook("EntityStateMachine", "update", function(original, unit, ...)
		local b = steering and steering[unit]
		if b then
			local ok, err = pcall(apply, b)
			if not ok then warn("one stick driving", err) end
		end
		return original(unit, ...)
	end)
end
