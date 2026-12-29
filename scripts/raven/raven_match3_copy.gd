extends RefCounted
## Player-facing Match-3 words in RU/BE/EN: board messages, item names, level
## titles and goals. Presentation copy only: rules, targets and rewards stay in
## the level data and the reducer. Item names describe the tile art on screen.
const TILE_NAMES := {
	"ru": {"raven": "летучие мыши", "key": "ключи", "rose": "розы", "candle": "свечи", "book": "свитки", "cup": "чашки", "brooch": "кристаллы", "quill": "перья"},
	"be": {"raven": "кажаны", "key": "ключы", "rose": "ружы", "candle": "свечкі", "book": "скруткі", "cup": "кубкі", "brooch": "крышталі", "quill": "пёры"},
	"en": {"raven": "bats", "key": "keys", "rose": "roses", "candle": "candles", "book": "scrolls", "cup": "cups", "brooch": "crystals", "quill": "quills"},
}
const SPECIAL_NAMES := {
	"ru": {"flash-row": "убирает ряд", "flash-column": "убирает столбец", "evidence": "убирает клетки вокруг", "lead": "убирает крест и нужный предмет", "insight": "убирает все предметы одного вида"},
	"be": {"flash-row": "прыбірае рад", "flash-column": "прыбірае слупок", "evidence": "прыбірае клеткі вакол", "lead": "прыбірае крыж і патрэбны прадмет", "insight": "прыбірае ўсе прадметы аднаго віду"},
	"en": {"flash-row": "clears a row", "flash-column": "clears a column", "evidence": "clears the cells around it", "lead": "clears a cross and a goal item", "insight": "clears all items of one kind"},
}
const GOALS := {
	"ru": {"collect": "Собрать", "clearBlockers": "Убрать паутину", "drop": "Опустить вниз"},
	"be": {"collect": "Сабраць", "clearBlockers": "Прыбраць павуцінне", "drop": "Апусціць уніз"},
	"en": {"collect": "Collect", "clearBlockers": "Clear cobwebs", "drop": "Bring down"},
}
## The story levels have their own titles. Optional levels share one.
const LEVELS := {
	"RM-LVL-001": {
		"ru": ["Разобрать спальню", "Освободить комнату и отделить нужные вещи от мусора."],
		"be": ["Разабраць спальню", "Вызваліць пакой і аддзяліць патрэбныя рэчы ад смецця."],
		"en": ["Clear out the bedroom", "Free up the room and separate useful things from rubbish."]},
	"RM-LVL-002": {
		"ru": ["Найти источник протечки", "Осмотреть ванную и понять, куда нужно пустить мастера."],
		"be": ["Знайсці крыніцу працечкі", "Агледзець ванную і зразумець, куды трэба пусціць майстра."],
		"en": ["Find the source of the leak", "Look over the bathroom and see where the plumber needs access."]},
	"RM-LVL-003": {
		"ru": ["Подготовить ванную", "Расчистить доступ к трубам и собрать всё, что пригодится сантехнику."],
		"be": ["Падрыхтаваць ванную", "Расчысціць доступ да труб і сабраць усё, што спатрэбіцца сантэхніку."],
		"en": ["Prepare the bathroom", "Clear the way to the pipes and gather what the plumber will need."]},
	"RM-LVL-004": {
		"ru": ["Разобрать кухонный стол", "Снять паутину, собрать посуду и освободить место для электрика."],
		"be": ["Разабраць кухонны стол", "Зняць павуцінне, сабраць посуд і вызваліць месца для электрыка."],
		"en": ["Clear the kitchen table", "Take down cobwebs, gather the crockery and make room for the electrician."]},
	"RM-LVL-005": {
		"ru": ["Стол в библиотеке", "Снять паутину, собрать свитки и найти место для альбома."],
		"be": ["Стол у бібліятэцы", "Зняць павуцінне, сабраць скруткі і знайсці месца для альбома."],
		"en": ["The library desk", "Take down cobwebs, gather the scrolls and make room for the album."]},
	"RM-LVL-006": {
		"ru": ["Дорожка к оранжерее", "Снять паутину, собрать розы и освободить место для стекольщика."],
		"be": ["Дарожка да аранжарэі", "Зняць павуцінне, сабраць ружы і вызваліць месца для шкляра."],
		"en": ["The conservatory path", "Take down cobwebs, gather the roses and make room for the glazier."]},
	"RM-LVL-007": {
		"ru": ["Подготовиться к буре", "Снять паутину с фонарей и собрать свечи, чтобы в доме был свет."],
		"be": ["Падрыхтавацца да буры", "Зняць павуцінне з ліхтароў і сабраць свечкі, каб у доме было святло."],
		"en": ["Ready for the storm", "Take cobwebs off the lanterns and gather candles, so the house has light."]},
	"RM-LVL-008": {
		"ru": ["Спасти архив", "Снять паутину с сухих полок и собрать свитки, чтобы разложить их для сушки."],
		"be": ["Уратаваць архіў", "Зняць павуцінне з сухіх паліц і сабраць скруткі, каб раскласці іх для сушкі."],
		"en": ["Save the archive", "Take cobwebs off the dry shelves and gather the scrolls, so they can be laid out to dry."]},
	"RM-LVL-009": {
		"ru": ["Разложить архив", "Снять паутину с ящиков и собрать перья, чтобы разложить бумаги по местам."],
		"be": ["Раскласці архіў", "Зняць павуцінне са скрынь і сабраць пёры, каб раскласці паперы па месцах."],
		"en": ["Sort the archive", "Take cobwebs off the drawers and gather the quills, so the papers can be put away."]},
}
const OPTIONAL_LEVEL := {
	"ru": ["Подготовка имущества", "Осмотр и подготовка вещей в поместье."],
	"be": ["Падрыхтоўка маёмасці", "Агляд і падрыхтоўка рэчаў у маёнтку."],
	"en": ["Preparing the estate", "Looking over and preparing things around the manor."],
}
## What Evelyn says about a move. Her own dry voice, one or two short sentences.
const REMARKS := {
	"ru": {
		"chain": ["Одно потянуло за собой другое. Тем лучше.", "Дальше дело пошло само."],
		"special": ["Так гораздо быстрее.", "Вот теперь стало свободнее."],
		"blocker": ["Этой паутине лет больше, чем мне.", "Ещё один угол чист."],
		"delivered": ["Вот это стоит сохранить."],
		"low": ["Ходов почти не осталось. Спешить нельзя."],
		"lost": ["Не сошлось. Начну с другого угла."],
		"won": ["Готово. Здесь снова можно дышать."],
	},
	"be": {
		"chain": ["Адно пацягнула за сабой другое. Тым лепш.", "Далей справа пайшла сама."],
		"special": ["Так значна хутчэй.", "Вось цяпер стала вальней."],
		"blocker": ["Гэтаму павуцінню больш гадоў, чым мне.", "Яшчэ адзін кут чысты."],
		"delivered": ["Вось гэта варта захаваць."],
		"low": ["Хадоў амаль не засталося. Спяшацца нельга."],
		"lost": ["Не сышлося. Пачну з іншага кута."],
		"won": ["Гатова. Тут зноў можна дыхаць."],
	},
	"en": {
		"chain": ["One thing pulled the next along. All the better.", "The rest took care of itself."],
		"special": ["Much faster this way.", "Now there is room to move."],
		"blocker": ["This cobweb is older than I am.", "One more corner is clean."],
		"delivered": ["This one is worth keeping."],
		"low": ["Hardly any moves left. No rushing now."],
		"lost": ["It did not work out. I will start from another corner."],
		"won": ["Done. The room can breathe again."],
	},
}
const BOARD := {
	"ru": {
		"moves": "Ходы:",
		"hint": "Показать возможный ход",
		"hint_message": "Подсвечен возможный ход",
		"no_hint": "Нет доступных ходов",
		"invalid": "Комбинации не будет. Попробуйте другой ход",
		"matched": "Комбинация!",
		"chain": "Цепочка",
		"special_impact": "Особая комбинация!",
		"reshuffle": "Поле перемешано",
		"won": "Готово!",
		"lost": "Ходы закончились. Попробуйте ещё раз",
		"retry": "Попробовать снова",
		"retry_message": "Новая попытка",
		"help_button": "Как играть",
		"help_title": "Как играть",
		"help_intro": "Меняйте местами соседние предметы, чтобы собрать три или больше одинаковых. Можно провести пальцем или нажать на два предмета по очереди. Подсказка не тратит ход.",
		"help_blockers": "Паутина держит предмет на месте. Соберите комбинацию рядом, чтобы её снять. Число показывает, сколько слоёв осталось.",
		"help_specials": "За большие комбинации появляются особые предметы. Золотая стрела с сапфиром убирает целый ряд или столбец, витражная роза убирает клетки вокруг, крест с рубином убирает крест и один нужный предмет, звезда убирает все предметы одного вида. Нажмите на такой предмет дважды или поменяйте его с соседним.",
		"help_goal": "Предмет в золотой рамке нужно опустить до нижнего края поля. Цели и оставшиеся ходы показаны над полем. Если ходы закончатся, уровень можно начать заново.",
		"help_close": "Понятно",
		"motion_on": "Анимация: вкл.",
		"motion_off": "Анимация: выкл.",
		"invalid_blocked": "Сначала уберите паутину",
		"invalid_adjacent": "Менять можно только соседние предметы",
		"blocker": "паутина, слоёв: %d",
	},
	"be": {
		"moves": "Хады:",
		"hint": "Паказаць магчымы ход",
		"hint_message": "Падсвечаны магчымы ход",
		"no_hint": "Няма даступных хадоў",
		"invalid": "Камбінацыі не будзе. Паспрабуйце іншы ход",
		"matched": "Камбінацыя!",
		"chain": "Ланцужок",
		"special_impact": "Асаблівая камбінацыя!",
		"reshuffle": "Поле перамяшана",
		"won": "Гатова!",
		"lost": "Хады скончыліся. Паспрабуйце яшчэ раз",
		"retry": "Паспрабаваць зноў",
		"retry_message": "Новая спроба",
		"help_button": "Як гуляць",
		"help_title": "Як гуляць",
		"help_intro": "Мяняйце месцамі суседнія прадметы, каб сабраць тры ці больш аднолькавых. Можна правесці пальцам або націснуць на два прадметы па чарзе. Падказка не траціць ход.",
		"help_blockers": "Павуцінне трымае прадмет на месцы. Збярыце камбінацыю побач, каб яго зняць. Лік паказвае, колькі слаёў засталося.",
		"help_specials": "За вялікія камбінацыі з'яўляюцца асаблівыя прадметы. Залатая страла з сапфірам прыбірае цэлы рад ці слупок, вітражная ружа прыбірае клеткі вакол, крыж з рубінам прыбірае крыж і адзін патрэбны прадмет, зорка прыбірае ўсе прадметы аднаго віду. Націсніце на такі прадмет двойчы або памяняйце яго з суседнім.",
		"help_goal": "Прадмет у залатой рамцы трэба апусціць да ніжняга краю поля. Мэты і рэшта хадоў паказаны над полем. Калі хады скончацца, узровень можна пачаць зноў.",
		"help_close": "Зразумела",
		"motion_on": "Анімацыя: укл.",
		"motion_off": "Анімацыя: выкл.",
		"invalid_blocked": "Спачатку прыбярыце павуцінне",
		"invalid_adjacent": "Мяняць можна толькі суседнія прадметы",
		"blocker": "павуцінне, слаёў: %d",
	},
	"en": {
		"moves": "Moves:",
		"hint": "Show a possible move",
		"hint_message": "A possible move is highlighted",
		"no_hint": "No moves available",
		"invalid": "No match there. Try another move",
		"matched": "Match!",
		"chain": "Chain",
		"special_impact": "Special match!",
		"reshuffle": "The board was shuffled",
		"won": "Done!",
		"lost": "Out of moves. Try again",
		"retry": "Try again",
		"retry_message": "New attempt",
		"help_button": "How to play",
		"help_title": "How to play",
		"help_intro": "Swap neighbouring items to match three or more of a kind. Swipe an item, or tap two items one after the other. A hint does not cost a move.",
		"help_blockers": "A cobweb holds an item in place. Make a match next to it to clear it. The number shows how many layers are left.",
		"help_specials": "Bigger matches create special items. The gold arrow with a sapphire clears a whole row or column, the rose window clears the cells around it, the ruby cross clears a cross and one goal item, and the star clears every item of one kind. Tap a special item twice or swap it with a neighbour.",
		"help_goal": "Bring an item in a gold frame down to the bottom edge. Goals and moves left are shown above the board. If you run out of moves, you can start the level again.",
		"help_close": "Got it",
		"motion_on": "Animation: on",
		"motion_off": "Animation: off",
		"invalid_blocked": "Clear the cobweb first",
		"invalid_adjacent": "Only neighbouring items can be swapped",
		"blocker": "cobweb, layers: %d",
	},
}


static func level_title(level: Dictionary, locale: String) -> String:
	return str(_level_entry(level, locale)[0])


static func level_fiction(level: Dictionary, locale: String) -> String:
	return str(_level_entry(level, locale)[1])


static func _level_entry(level: Dictionary, locale: String) -> Array:
	return _localized(LEVELS.get(str(level.get("id", "")), OPTIONAL_LEVEL), locale)


## One goal line: what to do and which item to look for on the board.
static func goal(objective: Dictionary, locale: String) -> String:
	var words: Dictionary = _localized(GOALS, locale)
	var kind := str(objective.get("kind", ""))
	if kind == "clearBlockers":
		return str(words.clearBlockers)
	var names: Dictionary = _localized(TILE_NAMES, locale)
	var items: Array[String] = []
	for item in goal_items(objective):
		items.append(str(names.get(item, item)))
	return "%s: %s" % [str(words.collect if kind == "collect" else words.drop), ", ".join(items)]


static func goal_items(objective: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for item in objective.get("ingredients", [objective.get("tile", objective.get("ingredient", ""))]):
		if not str(item).is_empty() and not result.has(str(item)):
			result.append(str(item))
	return result


static func _localized(entry: Dictionary, locale: String) -> Variant:
	return entry.get(locale, entry["ru"])
