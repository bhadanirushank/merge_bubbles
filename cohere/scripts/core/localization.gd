class_name Localization
extends RefCounted

## Complete 9-language UI localization registry backed by Godot TranslationServer.
## Gameplay bubble word sets remain independent in LevelRepository so puzzle rules
## and category sets stay intact across every UI language.

const LANGUAGE_ENTRIES: Array[Dictionary] = [
	{"name": "English", "locale": "en"},
	{"name": "Türkçe", "locale": "tr"},
	{"name": "Español", "locale": "es"},
	{"name": "日本語", "locale": "ja"},
	{"name": "Deutsch", "locale": "de"},
	{"name": "Français", "locale": "fr"},
	{"name": "Português", "locale": "pt"},
	{"name": "Русский", "locale": "ru"},
	{"name": "한국어", "locale": "ko"},
]

const TRANSLATIONS := {
	"en": {
		"Theme": "Theme",
		"Settings": "Settings",
		"Languages": "Languages",
		"Privacy": "Privacy",
		"Terms": "Terms",
		"Copy User-Id": "Copy User-Id",
		"Support": "Support",
		"Complete\n%d levels": "Complete\n%d levels",
		"Complete %d levels to unlock %s!": "Complete %d levels to unlock %s!",
		"User-Id copied: %s": "User-Id copied: %s",
		"Privacy Policy": "Privacy Policy",
		"Terms of Use": "Terms of Use",
		"Privacy Notice": "This app saves your progression, theme choices, and preferences locally on your device.\n\nNo personal data is sold or sent to external servers, and no external Privacy Policy URL is configured in this build.",
		"Terms Notice": "This app is provided for personal offline puzzle entertainment.\n\nNo external Terms of Use URL is configured in this build.",
		"Support Notice": "Need help? Your local Player ID is:\n%s\n\nNo external support email or helpdesk URL is configured in this build.",
		"Close": "Close",
		"Gallery": "Gallery",
		"Rank": "Rank",
		"Hub": "Hub",
		"Lvl %d": "Lvl %d",
		"Level %d": "Level %d",
		"Full": "Full",
		"MOVES": "MOVES",
		"THEMES": "THEMES",
		"Quit Level": "Quit Level",
		"Quit Level?": "Quit Level?",
		"You will lose 1 Life!": "You will lose 1 Life!",
		"Quit": "Quit",
		"Level failed!": "Level failed!",
		"Retry": "Retry",
		"Loading...": "Loading...",
		"Reach level 21 to unlock\nLeaderboard": "Reach level 21 to unlock\nLeaderboard",
	},
	"tr": {
		"Theme": "Tema",
		"Settings": "Ayarlar",
		"Languages": "Diller",
		"Privacy": "Gizlilik",
		"Terms": "Koşullar",
		"Copy User-Id": "Kullanıcı Kimliğini Kopyala",
		"Support": "Destek",
		"Complete\n%d levels": "%d seviye\ntamamla",
		"Complete %d levels to unlock %s!": "%2$s kilidini açmak için %1$d seviye tamamla!",
		"User-Id copied: %s": "Kullanıcı Kimliği kopyalandı: %s",
		"Privacy Policy": "Gizlilik Politikası",
		"Terms of Use": "Kullanım Koşulları",
		"Privacy Notice": "Bu uygulama ilerlemenizi, tema seçimlerinizi ve ayarlarınızı yalnızca cihazınızda yerel olarak saklar.\n\nBu sürümde harici bir Gizlilik Politikası bağlantısı yapılandırılmamıştır.",
		"Terms Notice": "Bu uygulama kişisel çevrimdışı bulmaca eğlencesi için sunulmaktadır.\n\nBu sürümde harici bir Kullanım Koşulları bağlantısı yapılandırılmamıştır.",
		"Support Notice": "Yardıma mı ihtiyacınız var? Yerel Oyuncu Kimliğiniz:\n%s\n\nBu sürümde harici bir destek e-postası veya yardım adresi yapılandırılmamıştır.",
		"Close": "Kapat",
		"Gallery": "Galeri",
		"Rank": "Sıra",
		"Hub": "Merkez",
		"Lvl %d": "Sev %d",
		"Level %d": "Seviye %d",
		"Full": "Dolu",
		"MOVES": "HAMLE",
		"THEMES": "TEMALAR",
		"Quit Level": "Bölümden Çık",
		"Quit Level?": "Bölümden Çık?",
		"You will lose 1 Life!": "1 Can kaybedeceksin!",
		"Quit": "Çık",
		"Level failed!": "Bölüm başarısız!",
		"Retry": "Tekrar",
		"Loading...": "Yükleniyor...",
		"Reach level 21 to unlock\nLeaderboard": "Lider tablosunu açmak için\n21. seviyeye ulaş",
	},
	"es": {
		"Theme": "Temas",
		"Settings": "Ajustes",
		"Languages": "Idiomas",
		"Privacy": "Privacidad",
		"Terms": "Términos",
		"Copy User-Id": "Copiar ID de Usuario",
		"Support": "Soporte",
		"Complete\n%d levels": "Completa\n%d niveles",
		"Complete %d levels to unlock %s!": "¡Completa %d niveles para desbloquear %s!",
		"User-Id copied: %s": "ID de usuario copiado: %s",
		"Privacy Policy": "Política de Privacidad",
		"Terms of Use": "Términos de Uso",
		"Privacy Notice": "Esta aplicación guarda tu progreso, temas y preferencias localmente en tu dispositivo.\n\nNo se envían datos personales a servidores externos y esta versión no tiene URL de privacidad configurada.",
		"Terms Notice": "Esta aplicación se ofrece para entretenimiento personal sin conexión.\n\nEsta versión no tiene una URL externa de Términos de Uso configurada.",
		"Support Notice": "¿Necesitas ayuda? Tu ID local de jugador es:\n%s\n\nEsta versión no tiene correo ni enlace externo de soporte configurado.",
		"Close": "Cerrar",
		"Gallery": "Galería",
		"Rank": "Rango",
		"Hub": "Perfil",
		"Lvl %d": "Niv %d",
		"Level %d": "Nivel %d",
		"Full": "Lleno",
		"MOVES": "MOVS",
		"THEMES": "TEMAS",
		"Quit Level": "Salir del nivel",
		"Quit Level?": "¿Salir del nivel?",
		"You will lose 1 Life!": "¡Perderás 1 vida!",
		"Quit": "Salir",
		"Level failed!": "¡Nivel fallido!",
		"Retry": "Reintentar",
		"Loading...": "Cargando...",
		"Reach level 21 to unlock\nLeaderboard": "Llega al nivel 21 para\ndesbloquear la clasificación",
	},
	"ja": {
		"Theme": "テーマ",
		"Settings": "設定",
		"Languages": "言語",
		"Privacy": "プライバシー",
		"Terms": "利用規約",
		"Copy User-Id": "ユーザーIDをコピー",
		"Support": "サポート",
		"Complete\n%d levels": "%dレベル\nクリア",
		"Complete %d levels to unlock %s!": "%2$sを解放するには%1$dレベルクリアしよう！",
		"User-Id copied: %s": "ユーザーIDをコピーしました: %s",
		"Privacy Policy": "プライバシーポリシー",
		"Terms of Use": "利用規約",
		"Privacy Notice": "このアプリは進行状況、テーマ設定、環境設定をお使いの端末内にのみ保存します。\n\nこのビルドには外部のプライバシーポリシーURLは設定されていません。",
		"Terms Notice": "このアプリはオフライン向けのパズルゲームとして提供されています。\n\nこのビルドには外部の利用規約URLは設定されていません。",
		"Support Notice": "お困りですか？現在のローカルプレイヤーID:\n%s\n\nこのビルドには外部のサポート連絡先URLは設定されていません。",
		"Close": "閉じる",
		"Gallery": "ギャラリー",
		"Rank": "ランク",
		"Hub": "ハブ",
		"Lvl %d": "Lv %d",
		"Level %d": "レベル %d",
		"Full": "満タン",
		"MOVES": "手数",
		"THEMES": "テーマ",
		"Quit Level": "レベル終了",
		"Quit Level?": "終了しますか？",
		"You will lose 1 Life!": "ライフを1つ失います！",
		"Quit": "終了",
		"Level failed!": "クリア失敗！",
		"Retry": "リトライ",
		"Loading...": "読み込み中...",
		"Reach level 21 to unlock\nLeaderboard": "レベル21に到達すると\nランキングが解放されます",
	},
	"de": {
		"Theme": "Thema",
		"Settings": "Einstellungen",
		"Languages": "Sprachen",
		"Privacy": "Datenschutz",
		"Terms": "Nutzung",
		"Copy User-Id": "Benutzer-ID kopieren",
		"Support": "Support",
		"Complete\n%d levels": "%d Level\nabschließen",
		"Complete %d levels to unlock %s!": "Schließe %d Level ab, um %s freizuschalten!",
		"User-Id copied: %s": "Benutzer-ID kopiert: %s",
		"Privacy Policy": "Datenschutz",
		"Terms of Use": "Nutzungsbedingungen",
		"Privacy Notice": "Diese App speichert Spielfortschritt, Themen und Einstellungen lokal auf deinem Gerät.\n\nIn diesem Build ist keine externe Datenschutz-URL konfiguriert.",
		"Terms Notice": "Diese App wird für persönliche Offline-Rätselunterhaltung bereitgestellt.\n\nIn diesem Build ist keine externe Nutzungsbedingungen-URL konfiguriert.",
		"Support Notice": "Brauchst du Hilfe? Deine lokale Spieler-ID lautet:\n%s\n\nIn diesem Build ist keine externe Support-Adresse konfiguriert.",
		"Close": "Schließen",
		"Gallery": "Galerie",
		"Rank": "Rang",
		"Hub": "Profil",
		"Lvl %d": "Lvl %d",
		"Level %d": "Level %d",
		"Full": "Voll",
		"MOVES": "ZÜGE",
		"THEMES": "THEMEN",
		"Quit Level": "Level beenden",
		"Quit Level?": "Level beenden?",
		"You will lose 1 Life!": "Du verlierst 1 Leben!",
		"Quit": "Beenden",
		"Level failed!": "Level gescheitert!",
		"Retry": "Erneut",
		"Loading...": "Laden...",
		"Reach level 21 to unlock\nLeaderboard": "Erreiche Level 21 für die\nBestenliste",
	},
	"fr": {
		"Theme": "Thème",
		"Settings": "Paramètres",
		"Languages": "Langues",
		"Privacy": "Confidentialité",
		"Terms": "Conditions",
		"Copy User-Id": "Copier l'ID utilisateur",
		"Support": "Support",
		"Complete\n%d levels": "Terminez\n%d niveaux",
		"Complete %d levels to unlock %s!": "Terminez %d niveaux pour débloquer %s !",
		"User-Id copied: %s": "ID utilisateur copié : %s",
		"Privacy Policy": "Confidentialité",
		"Terms of Use": "Conditions d'utilisation",
		"Privacy Notice": "Cette application enregistre votre progression, vos thèmes et vos préférences localement sur votre appareil.\n\nAucune URL externe de confidentialité n'est configurée dans cette version.",
		"Terms Notice": "Cette application est fournie pour votre divertissement personnel hors ligne.\n\nAucune URL externe de conditions d'utilisation n'est configurée dans cette version.",
		"Support Notice": "Besoin d'aide ? Votre identifiant local est :\n%s\n\nAucune adresse de support externe n'est configurée dans cette version.",
		"Close": "Fermer",
		"Gallery": "Galerie",
		"Rank": "Rang",
		"Hub": "Profil",
		"Lvl %d": "Niv %d",
		"Level %d": "Niveau %d",
		"Full": "Plein",
		"MOVES": "COUPS",
		"THEMES": "THÈMES",
		"Quit Level": "Quitter le niveau",
		"Quit Level?": "Quitter le niveau ?",
		"You will lose 1 Life!": "Vous perdrez 1 vie !",
		"Quit": "Quitter",
		"Level failed!": "Niveau échoué !",
		"Retry": "Réessayer",
		"Loading...": "Chargement...",
		"Reach level 21 to unlock\nLeaderboard": "Atteignez le niveau 21 pour\ndébloquer le classement",
	},
	"pt": {
		"Theme": "Tema",
		"Settings": "Ajustes",
		"Languages": "Idiomas",
		"Privacy": "Privacidade",
		"Terms": "Termos",
		"Copy User-Id": "Copiar ID de Usuário",
		"Support": "Suporte",
		"Complete\n%d levels": "Conclua\n%d níveis",
		"Complete %d levels to unlock %s!": "Conclua %d níveis para desbloquear %s!",
		"User-Id copied: %s": "ID de usuário copiado: %s",
		"Privacy Policy": "Política de Privacidade",
		"Terms of Use": "Termos de Uso",
		"Privacy Notice": "Este aplicativo salva seu progresso, temas e preferências localmente no dispositivo.\n\nNenhuma URL externa de privacidade está configurada nesta versão.",
		"Terms Notice": "Este aplicativo é fornecido para entretenimento pessoal offline.\n\nNenhuma URL externa de Termos de Uso está configurada nesta versão.",
		"Support Notice": "Precisa de ajuda? Seu ID local de jogador é:\n%s\n\nNenhum e-mail ou link de suporte externo está configurado nesta versão.",
		"Close": "Fechar",
		"Gallery": "Galeria",
		"Rank": "Ranking",
		"Hub": "Perfil",
		"Lvl %d": "Nív %d",
		"Level %d": "Nível %d",
		"Full": "Cheio",
		"MOVES": "JOGADAS",
		"THEMES": "TEMAS",
		"Quit Level": "Sair do nível",
		"Quit Level?": "Sair do nível?",
		"You will lose 1 Life!": "Você perderá 1 vida!",
		"Quit": "Sair",
		"Level failed!": "Nível falhou!",
		"Retry": "Repetir",
		"Loading...": "Carregando...",
		"Reach level 21 to unlock\nLeaderboard": "Alcance o nível 21 para\ndesbloquear o ranking",
	},
	"ru": {
		"Theme": "Темы",
		"Settings": "Настройки",
		"Languages": "Языки",
		"Privacy": "Приватность",
		"Terms": "Условия",
		"Copy User-Id": "Копировать User-Id",
		"Support": "Поддержка",
		"Complete\n%d levels": "Пройдите\n%d ур.",
		"Complete %d levels to unlock %s!": "Пройдите %d ур., чтобы открыть %s!",
		"User-Id copied: %s": "User-Id скопирован: %s",
		"Privacy Policy": "Конфиденциальность",
		"Terms of Use": "Условия использования",
		"Privacy Notice": "Это приложение хранит ваш прогресс, выбранную тему и настройки локально на устройстве.\n\nВнешний адрес политики конфиденциальности в этой сборке не настроен.",
		"Terms Notice": "Это приложение предназначено для личной офлайн-игры.\n\nВнешний адрес условий использования в этой сборке не настроен.",
		"Support Notice": "Нужна помощь? Ваш локальный ID игрока:\n%s\n\nВнешний адрес поддержки в этой сборке не настроен.",
		"Close": "Закрыть",
		"Gallery": "Галерея",
		"Rank": "Ранг",
		"Hub": "Профиль",
		"Lvl %d": "Ур %d",
		"Level %d": "Уровень %d",
		"Full": "Макс",
		"MOVES": "ХОДЫ",
		"THEMES": "ТЕМЫ",
		"Quit Level": "Выйти из уровня",
		"Quit Level?": "Выйти?",
		"You will lose 1 Life!": "Вы потеряете 1 жизнь!",
		"Quit": "Выйти",
		"Level failed!": "Уровень провален!",
		"Retry": "Повтор",
		"Loading...": "Загрузка...",
		"Reach level 21 to unlock\nLeaderboard": "Достигните 21 уровня, чтобы\nоткрыть таблицу лидеров",
	},
	"ko": {
		"Theme": "테마",
		"Settings": "설정",
		"Languages": "언어",
		"Privacy": "개인정보",
		"Terms": "이용약관",
		"Copy User-Id": "사용자 ID 복사",
		"Support": "고객지원",
		"Complete\n%d levels": "%d레벨\n완료",
		"Complete %d levels to unlock %s!": "%2$s 해금을 위해 %1$d레벨을 완료하세요!",
		"User-Id copied: %s": "사용자 ID 복사됨: %s",
		"Privacy Policy": "개인정보 처리방침",
		"Terms of Use": "이용약관",
		"Privacy Notice": "이 앱은 진행 상황, 테마 및 설정을 기기에만 로컬 저장합니다.\n\n이 빌드에는 외부 개인정보 처리방침 URL이 설정되어 있지 않습니다.",
		"Terms Notice": "이 앱은 개인 오프라인 퍼즐 플레이용으로 제공됩니다.\n\n이 빌드에는 외부 이용약관 URL이 설정되어 있지 않습니다.",
		"Support Notice": "도움이 필요하신가요? 로컬 플레이어 ID:\n%s\n\n이 빌드에는 외부 고객지원 연락처가 설정되어 있지 않습니다.",
		"Close": "닫기",
		"Gallery": "갤러리",
		"Rank": "순위",
		"Hub": "허브",
		"Lvl %d": "레벨 %d",
		"Level %d": "레벨 %d",
		"Full": "가득",
		"MOVES": "이동",
		"THEMES": "테마",
		"Quit Level": "레벨 종료",
		"Quit Level?": "나갈까요?",
		"You will lose 1 Life!": "하트 1개를 잃게 됩니다!",
		"Quit": "나가기",
		"Level failed!": "레벨 실패!",
		"Retry": "다시하기",
		"Loading...": "불러오는 중...",
		"Reach level 21 to unlock\nLeaderboard": "레벨 21 달성 시\n순위표가 해금됩니다",
	},
}

static var _registered := false


static func ensure_registered() -> void:
	if _registered:
		return
	_registered = true
	var ark_map: Dictionary = {}
	if FileAccess.file_exists("res://ark/data/localization_ark.json"):
		var raw_ark := FileAccess.get_file_as_string("res://ark/data/localization_ark.json")
		var parsed: Variant = JSON.parse_string(raw_ark)
		if parsed is Dictionary:
			ark_map = parsed as Dictionary
	for entry in LANGUAGE_ENTRIES:
		var loc: String = str(entry["locale"])
		var dict: Dictionary = TRANSLATIONS.get(loc, {})
		var tr_obj := Translation.new()
		tr_obj.locale = loc
		for k in dict.keys():
			tr_obj.add_message(str(k), str(dict[k]))
		var ark_dict: Variant = ark_map.get(loc, {})
		if ark_dict is Dictionary:
			for ak in (ark_dict as Dictionary).keys():
				tr_obj.add_message(str(ak), str((ark_dict as Dictionary)[ak]))
		TranslationServer.add_translation(tr_obj)


static func supported_languages() -> Array[String]:
	var out: Array[String] = []
	for entry in LANGUAGE_ENTRIES:
		out.append(str(entry["name"]))
	return out


static func normalize_language_name(lang_name: String) -> String:
	for entry in LANGUAGE_ENTRIES:
		if str(entry["name"]) == lang_name or str(entry["locale"]) == lang_name:
			return str(entry["name"])
	return "English"


static func language_to_locale(lang_name: String) -> String:
	for entry in LANGUAGE_ENTRIES:
		if str(entry["name"]) == lang_name or str(entry["locale"]) == lang_name:
			return str(entry["locale"])
	return "en"


static func apply_language(lang_name: String) -> String:
	ensure_registered()
	var norm: String = normalize_language_name(lang_name)
	var loc: String = language_to_locale(norm)
	TranslationServer.set_locale(loc)
	return norm
