extends RefCounted
## Player-facing guidance for the manor map: the current objective line and the
## short notices shown after a map action. Presentation copy only; story order
## stays in raven_slice_director.gd and state changes stay in the reducer.

## Keyed by raven_gameplay_host.current_activity().id. An activity that opens a
## VN or Match-3 screen has no entry here and uses RESUME_OBJECTIVE instead.
const OBJECTIVES := {
	"access": {
		"ru": "Пройдите в коридор и осмотрите дверь спальни.",
		"be": "Прайдзіце ў калідор і агледзьце дзверы спальні.",
		"en": "Go to the corridor and inspect the bedroom door."},
	"travel-bedroom": {
		"ru": "Проход свободен. Войдите в спальню и разберите вещи.",
		"be": "Праход вольны. Увайдзіце ў спальню і разбярыце рэчы.",
		"en": "The way is clear. Enter the bedroom and sort the belongings."},
	"restore1": {
		"ru": "Обустройте спальню, чтобы в ней можно было жить.",
		"be": "Абуладкуйце спальню, каб у ёй можна было жыць.",
		"en": "Restore the bedroom so it can be lived in."},
	"restore2": {
		"ru": "Всё готово к приходу сантехника. Подойдите к ванной в коридоре.",
		"be": "Усё гатова да прыходу сантэхніка. Падыдзіце да ваннай у калідоры.",
		"en": "Everything is ready for the plumber. Go to the bathroom in the corridor."},
	"clue": {
		"ru": "Вернитесь в спальню и осмотрите вещь из детства.",
		"be": "Вярніцеся ў спальню і агледзьце рэч з дзяцінства.",
		"en": "Return to the bedroom and inspect the childhood keepsake."},
	"tea": {
		"ru": "Утро. Ада приготовила чай в холле.",
		"be": "Раніца. Ада прыгатавала гарбату ў холе.",
		"en": "Morning. Ada has made tea in the hall."},
	"rowan": {
		"ru": "У парадной двери ждёт Роуэн. Подойдите к нему.",
		"be": "Каля парадных дзвярэй чакае Роўэн. Падыдзіце да яго.",
		"en": "Rowan is waiting by the front door. Go and meet him."},
	"travel-level4": {
		"ru": "Кухня заставлена коробками. Войдите и разберите стол.",
		"be": "Кухня застаўлена скрынямі. Увайдзіце і разбярыце стол.",
		"en": "The kitchen is full of boxes. Go in and clear the table."},
	"ledger": {
		"ru": "На столе лежит хозяйственная книга. Осмотрите её.",
		"be": "На стале ляжыць гаспадарчая кніга. Агледзьце яе.",
		"en": "A household ledger lies on the table. Look at it."},
	"electrician": {
		"ru": "Пришёл электрик. Проводите его к щитку на кухне.",
		"be": "Прыйшоў электрык. Правядзіце яго да шчытка на кухні.",
		"en": "The electrician is here. Take him to the kitchen fuse box."},
	"lunch": {
		"ru": "На кухне снова есть свет. Ада ждёт у стола.",
		"be": "На кухні зноў ёсць святло. Ада чакае каля стала.",
		"en": "The kitchen has light again. Ada is waiting by the table."},
	"library": {
		"ru": "Вечер. Лукас ждёт у двери библиотеки.",
		"be": "Вечар. Лукас чакае каля дзвярэй бібліятэкі.",
		"en": "Evening. Lucas is waiting by the library door."},
	"travel-level5": {
		"ru": "Стол в библиотеке завален бумагами. Войдите и разберите его.",
		"be": "Стол у бібліятэцы завалены паперамі. Увайдзіце і разбярыце яго.",
		"en": "The library desk is buried in papers. Go in and clear it."},
	"shelf": {
		"ru": "Пришёл столяр. Покажите ему покосившуюся полку.",
		"be": "Прыйшоў сталяр. Пакажыце яму пахіленую паліцу.",
		"en": "The carpenter is here. Show them the leaning shelf."},
	"album": {
		"ru": "На столе лежит семейный альбом. Откройте его.",
		"be": "На стале ляжыць сямейны альбом. Адкрыйце яго.",
		"en": "The family album is on the desk. Open it."},
	"postcards": {
		"ru": "На столе остались открытки из альбома. Рассмотрите их.",
		"be": "На стале засталіся паштоўкі з альбома. Разгледзьце іх.",
		"en": "The postcards from the album are still on the desk. Look at them."},
	"lucas": {
		"ru": "Лукас ещё в библиотеке. Поговорите с ним.",
		"be": "Лукас яшчэ ў бібліятэцы. Пагаварыце з ім.",
		"en": "Lucas is still in the library. Talk to him."},
	"drawer": {
		"ru": "Утро. Проверьте ящик письменного стола.",
		"be": "Раніца. Праверце шуфляду пісьмовага стала.",
		"en": "Morning. Check the drawer of the writing desk."},
	"garden": {
		"ru": "Роуэн чинит ограждение в саду. Дверь в сад в коридоре.",
		"be": "Роўэн рамантуе агароджу ў садзе. Дзверы ў сад у калідоры.",
		"en": "Rowan is mending the fence in the garden. The garden door is in the corridor."},
	"travel-level6": {
		"ru": "Подход к оранжерее зарос. Выйдите в сад и расчистите его.",
		"be": "Падыход да аранжарэі зарос. Выйдзіце ў сад і расчысціце яго.",
		"en": "The way to the conservatory is overgrown. Go out and clear it."},
	"glazier": {
		"ru": "Пришёл стекольщик. Покажите ему оранжерею.",
		"be": "Прыйшоў шкляр. Пакажыце яму аранжарэю.",
		"en": "The glazier is here. Show them the conservatory."},
	"conservatory": {
		"ru": "Стёкла закреплены. Роуэн ждёт в оранжерее.",
		"be": "Шкло замацавана. Роўэн чакае ў аранжарэі.",
		"en": "The glass is secure. Rowan is waiting in the conservatory."},
	"box": {
		"ru": "Под скамьёй в оранжерее стоит старая коробка. Загляните в неё.",
		"be": "Пад лавай у аранжарэі стаіць старая скрынка. Зазірніце ў яе.",
		"en": "There is an old box under the conservatory bench. Look inside."},
	"child-map": {
		"ru": "На скамье осталась детская карта дома. Рассмотрите её.",
		"be": "На лаве засталася дзіцячая карта дома. Разгледзьце яе.",
		"en": "The child's map of the house is still on the bench. Look at it."},
	"evening": {
		"ru": "Вечер, по стеклу стучит дождь. Роуэн ещё в оранжерее.",
		"be": "Вечар, па шкле стукае дождж. Роўэн яшчэ ў аранжарэі.",
		"en": "Evening, and rain taps on the glass. Rowan is still in the conservatory."},
	"storm": {
		"ru": "Началась буря. Ада с фонарём ждёт в холле.",
		"be": "Пачалася бура. Ада з ліхтаром чакае ў холе.",
		"en": "The storm is here. Ada is waiting in the hall with a lantern."},
	"travel-level7": {
		"ru": "Проверьте, что можно сделать в холле, пока бушует буря.",
		"be": "Праверце, што можна зрабіць у холе, пакуль бушуе бура.",
		"en": "See what can be done in the hall while the storm lasts."},
	"wet-letters": {
		"ru": "В библиотеке потекло окно, у стены папки с письмами. Скорее туда.",
		"be": "У бібліятэцы пацякло акно, каля сцяны папкі з лістамі. Хутчэй туды.",
		"en": "The library window is leaking, and there are folders of letters beside it. Hurry."},
	"travel-level8": {
		"ru": "В библиотеке нужно подготовить место для мокрых бумаг.",
		"be": "У бібліятэцы трэба падрыхтаваць месца для мокрых папер.",
		"en": "The wet papers in the library need a place to dry."},
	"old-letters": {
		"ru": "Ада оставила на столе связку старых писем. Прочитайте их.",
		"be": "Ада пакінула на стале звязак старых лістоў. Прачытайце іх.",
		"en": "Ada left a bundle of old letters on the desk. Read them."},
	"other-story": {
		"ru": "В письмах совсем не то, что помнит Эвелин. Поговорите с Адой.",
		"be": "У лістах зусім не тое, што памятае Эвелін. Пагаварыце з Адай.",
		"en": "The letters do not match what Evelyn remembers. Talk to Ada."},
	"storm-morning": {
		"ru": "Утро, буря стихла. В холле хлопнула входная дверь.",
		"be": "Раніца, бура сціхла. У холе бразнулі ўваходныя дзверы.",
		"en": "Morning, and the storm has passed. The front door has just banged in the hall."},
	"window-frame": {
		"ru": "Пришёл столяр. Покажите ему окно в библиотеке.",
		"be": "Прыйшоў сталяр. Пакажыце яму акно ў бібліятэцы.",
		"en": "The carpenter is here. Show them the library window."},
	"papers": {
		"ru": "Вечер. Лукас привёз бумаги и ждёт в библиотеке.",
		"be": "Вечар. Лукас прывёз паперы і чакае ў бібліятэцы.",
		"en": "Evening. Lucas has brought the papers and is waiting in the library."},
	"travel-level9": {
		"ru": "Бумаги в библиотеке ждут, чтобы их разложили.",
		"be": "Паперы ў бібліятэцы чакаюць, каб іх расклалі.",
		"en": "The papers in the library are waiting to be put away."},
	"archive": {
		"ru": "Уберите письма и бумаги в шкаф у двери библиотеки.",
		"be": "Прыбярыце лісты і паперы ў шафу каля дзвярэй бібліятэкі.",
		"en": "Put the letters and papers into the cabinet by the library door."},
	"house-keys": {
		"ru": "Новый день. Ада и Роуэн разложили план дома в холле.",
		"be": "Новы дзень. Ада і Роўэн расклалі план дома ў холе.",
		"en": "A new day. Ada and Rowan have spread the plan of the house in the hall."},
	"restoration-plan": {
		"ru": "План остался на столе в холле. Посмотрите, что впереди.",
		"be": "План застаўся на стале ў холе. Паглядзіце, што наперадзе.",
		"en": "The plan is still on the hall table. See what lies ahead."},
	"diary": {
		"ru": "Ночь. В спальне на столе лежит дневник.",
		"be": "Ноч. У спальні на стале ляжыць дзённік.",
		"en": "Night. The diary is on the bedroom desk."},
	"after-credits": {
		"ru": "Сезон завершён. А в библиотеке осталась нетронутая чашка.",
		"be": "Сезон завершаны. А ў бібліятэцы застаўся некрануты кубак.",
		"en": "The season is complete. But there is an untouched cup in the library."},
	"season-end": {
		"ru": "Первый сезон завершён. По дому можно гулять дальше.",
		"be": "Першы сезон завершаны. Па доме можна гуляць далей.",
		"en": "Season one is complete. You can keep walking around the house."},
}
const RESUME_OBJECTIVE := {
	"ru": "История ждёт. Нажмите «Сцена», чтобы продолжить.",
	"be": "Гісторыя чакае. Націсніце «Сцэна», каб працягнуць.",
	"en": "The story is waiting. Press “Scene” to continue."}

## Keyed by the story hotspot whose arrival has just been saved, plus the
## end of the chapter. Values are [title, text].
const NOTICES := {
	"RM-HS-003": {
		"ru": ["Ванная", "Сантехник закончил работу. Ванной снова можно пользоваться."],
		"be": ["Ванная", "Сантэхнік скончыў працу. Ваннай зноў можна карыстацца."],
		"en": ["Bathroom", "The plumber has finished. The bathroom can be used again."]},
	"RM-HS-004": {
		"ru": ["Вещь из детства", "Кажется, я её помню. Но откуда?"],
		"be": ["Рэч з дзяцінства", "Здаецца, я яе памятаю. Але адкуль?"],
		"en": ["A childhood keepsake", "I think I remember this. But from where?"]},
	"chapter-complete": {
		"ru": ["Конец первой главы", "Спальня и ванная снова пригодны для жизни. Впереди кухня и заросший сад, а память о доме возвращается сама собой. Прогресс сохранён."],
		"be": ["Канец першай главы", "Спальня і ванная зноў прыдатныя для жыцця. Наперадзе кухня і зарослы сад, а памяць пра дом вяртаецца сама сабой. Прагрэс захаваны."],
		"en": ["End of chapter one", "The bedroom and bathroom are fit to live in again. The kitchen and the overgrown garden come next, and memories of the house keep returning. Your progress is saved."]},
	"RM-HS-KITCHEN-SAFETY": {
		"ru": ["Кухня", "Электрик включил только безопасные цепи. Горит свет, гудит холодильник. Плиту проверит другой мастер."],
		"be": ["Кухня", "Электрык уключыў толькі бяспечныя ланцугі. Гарыць святло, гудзе халадзільнік. Пліту праверыць іншы майстар."],
		"en": ["Kitchen", "The electrician switched on only the safe circuits. The light is on and the fridge hums. Another specialist will check the stove."]},
	"chapter-two-complete": {
		"ru": ["Конец второй главы", "На кухне есть свет и чай. Завтра вечером приедет Лукас, и ему понадобится библиотека. Прогресс сохранён."],
		"be": ["Канец другой главы", "На кухні ёсць святло і гарбата. Заўтра ўвечары прыедзе Лукас, і яму спатрэбіцца бібліятэка. Прагрэс захаваны."],
		"en": ["End of chapter two", "The kitchen has light and tea. Lucas arrives tomorrow evening and will need the library. Your progress is saved."]},
	"RM-HS-LIBRARY-SHELF": {
		"ru": ["Библиотека", "Столяр закрепил полку. Теперь к книгам можно подойти."],
		"be": ["Бібліятэка", "Сталяр замацаваў паліцу. Цяпер да кніг можна падысці."],
		"en": ["Library", "The carpenter has secured the shelf. It is safe to come near the books now."]},
	"RM-HS-POSTCARDS": {
		"ru": ["Неотправленные открытки", "Все адресованы мне. Ни марок, ни почтовых отметок. Кто-то писал мне, но так и не отправил."],
		"be": ["Неадпраўленыя паштоўкі", "Усе адрасаваныя мне. Ні марак, ні паштовых адзнак. Нехта пісаў мне, але так і не адправіў."],
		"en": ["Unsent postcards", "All addressed to me. No stamps, no postmarks. Someone wrote to me and never sent them."]},
	"chapter-three-complete": {
		"ru": ["Конец третьей главы", "Библиотека снова открыта. В ней нашлись открытки и письмо без подписи, но кто их писал, пока неизвестно. Может быть, помнит Роуэн. Прогресс сохранён."],
		"be": ["Канец трэцяй главы", "Бібліятэка зноў адкрытая. У ёй знайшліся паштоўкі і ліст без подпісу, але хто іх пісаў, пакуль невядома. Можа, памятае Роўэн. Прагрэс захаваны."],
		"en": ["End of chapter three", "The library is open again. It held postcards and an unsigned letter, but who wrote them is still unknown. Rowan may remember. Your progress is saved."]},
	"RM-HS-CONSERVATORY-GLASS": {
		"ru": ["Оранжерея", "Стекольщик заменил битые стёкла и закрепил рамы. Внутрь можно войти."],
		"be": ["Аранжарэя", "Шкляр замяніў бітае шкло і замацаваў рамы. Унутр можна ўвайсці."],
		"en": ["Conservatory", "The glazier has replaced the broken panes and secured the frames. It is safe to go in."]},
	"RM-HS-CHILD-MAP": {
		"ru": ["Детская карта", "Библиотека, сад и проход в старую служебную часть. На обороте: «Чтобы не забыть дорогу». Туда пока нельзя, перекрытия опасны."],
		"be": ["Дзіцячая карта", "Бібліятэка, сад і праход у старую службовую частку. На адвароце: «Каб не забыць дарогу». Туды пакуль нельга, перакрыцці небяспечныя."],
		"en": ["A child's map", "The library, the garden and a passage to the old service wing. On the back: \"So I won't forget the way.\" It is closed for now, the floors are unsafe."]},
	"RM-HS-OLD-LETTERS": {
		"ru": ["Старая переписка", "Письма о моём отъезде. Подписей нет, и всё в них не так, как я помню. Надо спросить Аду."],
		"be": ["Старая перапіска", "Лісты пра мой ад’езд. Подпісаў няма, і ўсё ў іх не так, як я памятаю. Трэба спытаць Аду."],
		"en": ["Old correspondence", "Letters about the time I left. They are not signed, and nothing in them is the way I remember it. I should ask Ada."]},
	"RM-HS-WINDOW-FRAME": {
		"ru": ["Окно в библиотеке", "Столяр поставил новую раму и заменил стекло. Письма высохли и вернулись в папки."],
		"be": ["Акно ў бібліятэцы", "Сталяр паставіў новую раму і замяніў шкло. Лісты высахлі і вярнуліся ў папкі."],
		"en": ["Library window", "The carpenter has fitted a new frame and new glass. The letters are dry and back in their folders."]},
	"chapter-four-complete": {
		"ru": ["Конец четвёртой главы", "Оранжерея снова под целым стеклом, а в старой коробке нашлась детская карта дома. Ночью обещают бурю. Прогресс сохранён."],
		"be": ["Канец чацвёртай главы", "Аранжарэя зноў пад цэлым шклом, а ў старой скрынцы знайшлася дзіцячая карта дома. Уначы абяцаюць буру. Прагрэс захаваны."],
		"en": ["End of chapter four", "The conservatory is under whole glass again, and an old box held a child's map of the house. A storm is forecast tonight. Your progress is saved."]},
	"RM-HS-ARCHIVE-CABINET": {
		"ru": ["Архив", "Письма, открытки и бумаги разложены по годам. Теперь здесь можно что-то найти."],
		"be": ["Архіў", "Лісты, паштоўкі і паперы раскладзены па гадах. Цяпер тут можна нешта знайсці."],
		"en": ["Archive", "The letters, postcards and papers are sorted by year. Now things can be found here."]},
	"RM-HS-RESTORATION-PLAN": {
		"ru": ["Что впереди", "Оранжерея: ещё один визит стекольщика. Крыша: течёт в нескольких местах. Лестница: заменить ступени. Западное крыло: сначала инженер. До тех пор там закрыто."],
		"be": ["Што наперадзе", "Аранжарэя: яшчэ адзін візіт шкляра. Дах: працякае ў некалькіх месцах. Лесвіца: замяніць прыступкі. Заходняе крыло: спачатку інжынер. Да таго часу там зачынена."],
		"en": ["What lies ahead", "Conservatory: one more visit from the glazier. Roof: leaks in several places. Stairs: new steps. West wing: an engineer first. Until then it stays closed."]},
	"chapter-five-complete": {
		"ru": ["Конец пятой главы", "Дом пережил бурю, письма спасены. Об отъезде Эвелин они рассказывают иначе, чем она помнит. Кто их писал, пока неизвестно. Прогресс сохранён."],
		"be": ["Канец пятай главы", "Дом перажыў буру, лісты ўратаваныя. Пра ад’езд Эвелін яны расказваюць інакш, чым яна памятае. Хто іх пісаў, пакуль невядома. Прагрэс захаваны."],
		"en": ["End of chapter five", "The house has come through the storm and the letters are safe. They tell the story of Evelyn leaving differently from the way she remembers it. Who wrote them is still unknown. Your progress is saved."]},
	"season-one-complete": {
		"ru": ["Конец первого сезона", "Эвелин остаётся в поместье. Чей голос она вспомнила, пока неизвестно. Спасибо, что прошли этот путь вместе с ней. Прогресс сохранён."],
		"be": ["Канец першага сезона", "Эвелін застаецца ў маёнтку. Чый голас яна ўспомніла, пакуль невядома. Дзякуй, што прайшлі гэты шлях разам з ёй. Прагрэс захаваны."],
		"en": ["End of season one", "Evelyn is staying at the manor. Whose voice she remembered is still unknown. Thank you for walking this way with her. Your progress is saved."]},
}
const NOTICE_ACTIONS := {
	"continue": {"ru": "Дальше", "be": "Далей", "en": "Continue"},
	"stay": {"ru": "Остаться в поместье", "be": "Застацца ў маёнтку", "en": "Stay in the manor"},
	"close": {"ru": "Понятно", "be": "Зразумела", "en": "Got it"},
	"try": {"ru": "Попробовать", "be": "Паспрабаваць", "en": "Try it"},
	"later": {"ru": "Потом", "be": "Потым", "en": "Later"},
	"menu": {"ru": "В главное меню", "be": "У галоўнае меню", "en": "Main menu"},
}


static func objective(activity: Dictionary, locale: String) -> String:
	if str(activity.get("kind", "")) in ["vn", "vn_production", "match3"]:
		return _localized(RESUME_OBJECTIVE, locale)
	var entry: Dictionary = OBJECTIVES.get(str(activity.get("id", "")), {})
	return "" if entry.is_empty() else str(_localized(entry, locale))


static func notice(id: String, locale: String) -> Array:
	return _localized(NOTICES[id], locale) if NOTICES.has(id) else []


static func action(id: String, locale: String) -> String:
	return str(_localized(NOTICE_ACTIONS[id], locale))


static func _localized(entry: Dictionary, locale: String) -> Variant:
	return entry.get(locale, entry["ru"])
