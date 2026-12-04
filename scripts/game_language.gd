extends RefCounted

const GameSettings = preload("res://scripts/game_settings.gd")
const CODES := ["ru", "en", "es", "pt", "fr", "de", "tr", "id"]
const NAMES := ["Русский", "English", "Español", "Português", "Français", "Deutsch", "Türkçe", "Bahasa Indonesia"]

# The entries in each row follow CODES.
const TEXT := {
	"pause": ["Пауза", "Pause", "Pausa", "Pausa", "Pause", "Pause", "Duraklat", "Jeda"],
	"resume": ["Продолжить", "Resume", "Continuar", "Continuar", "Reprendre", "Fortsetzen", "Devam et", "Lanjut"],
	"settings": ["Настройки", "Settings", "Ajustes", "Configurações", "Paramètres", "Einstellungen", "Ayarlar", "Pengaturan"],
	"help": ["Как играть", "How to play", "Cómo jugar", "Como jogar", "Comment jouer", "Spielanleitung", "Nasıl oynanır", "Cara bermain"],
	"language": ["Язык игры", "Game language", "Idioma del juego", "Idioma do jogo", "Langue du jeu", "Spielsprache", "Oyun dili", "Bahasa permainan"],
	"graphics": ["Графика", "Graphics", "Gráficos", "Gráficos", "Graphismes", "Grafik", "Grafik", "Grafis"],
	"performance": ["Производительность", "Performance", "Rendimiento", "Desempenho", "Performances", "Leistung", "Performans", "Performa"],
	"quality": ["Качество", "Quality", "Calidad", "Qualidade", "Qualité", "Qualität", "Kalite", "Kualitas"],
	"back": ["Назад", "Back", "Atrás", "Voltar", "Retour", "Zurück", "Geri", "Kembali"],
	"controls": ["Управление", "Controls", "Controles", "Controles", "Commandes", "Steuerung", "Kontroller", "Kontrol"],
	"hide": ["Скрыть", "Hide", "Ocultar", "Ocultar", "Masquer", "Ausblenden", "Gizle", "Sembunyikan"],
	"aim": ["Прицел", "Aim", "Apuntar", "Mira", "Viser", "Zielen", "Nişan al", "Bidik"],
	"kick": ["Удар (зажать)", "Kick (hold)", "Tirar (mantén)", "Chutar (segure)", "Tir (maintenir)", "Schuss (halten)", "Şut (basılı tut)", "Tendang (tahan)"],
	"center": ["Центр", "Center", "Centro", "Centro", "Centre", "Mitte", "Merkez", "Tengah"],
	"keys": ["A/D · Пробел", "A/D · Space", "A/D · Espacio", "A/D · Espaço", "A/D · Espace", "A/D · Leertaste", "A/D · Boşluk", "A/D · Spasi"],
	"rotate": ["Поверните экран", "Rotate your screen", "Gira la pantalla", "Gire a tela", "Tournez votre écran", "Bildschirm drehen", "Ekranı döndür", "Putar layar"],
	"landscape": ["Игра продолжится в альбомном режиме", "Play resumes in landscape", "El juego continúa en horizontal", "O jogo continua na horizontal", "Le jeu reprend en mode paysage", "Im Querformat geht es weiter", "Oyun yatay modda devam eder", "Permainan berlanjut dalam mode lanskap"],
	"distance": ["%.0f м", "%.0f m", "%.0f m", "%.0f m", "%.0f m", "%.0f m", "%.0f m", "%.0f m"],
	"wall": ["Стенка %d", "Wall %d", "Barrera %d", "Barreira %d", "Mur %d", "Mauer %d", "Baraj %d", "Pagar %d"],
	"wind": ["Ветер", "Wind", "Viento", "Vento", "Vent", "Wind", "Rüzgâr", "Angin"],
	"calm": ["Штиль", "Calm", "Sin viento", "Sem vento", "Sans vent", "Windstill", "Rüzgâr yok", "Tanpa angin"],
	"top_corner": ["ГОЛ В ДЕВЯТКУ! ★★★", "TOP CORNER! ★★★", "¡A LA ESCUADRA! ★★★", "NO ÂNGULO! ★★★", "EN LUCARNE ! ★★★", "IN DEN WINKEL! ★★★", "DOKSANA! ★★★", "POJOK ATAS! ★★★"],
	"goal": ["ГОЛ! ★★", "GOAL! ★★", "¡GOL! ★★", "GOL! ★★", "BUT ! ★★", "TOR! ★★", "GOL! ★★", "GOL! ★★"],
	"miss": ["МИМО!", "WIDE!", "¡FUERA!", "FORA!", "À CÔTÉ !", "DANEBEN!", "AUT!", "MELESET!"],
	"save": ["СЕЙВ!", "SAVED!", "¡ATAJADA!", "DEFESA!", "ARRÊT !", "GEHALTEN!", "KURTARDI!", "DITEPIS!"],
	"high": ["ВЫШЕ ВОРОТ!", "OVER THE BAR!", "¡POR ENCIMA!", "POR CIMA!", "AU-DESSUS !", "DRÜBER!", "ÜSTTEN AUT!", "DI ATAS MISTAR!"],
	"power": ["Сила удара", "Shot power", "Potencia", "Força do chute", "Puissance du tir", "Schusskraft", "Şut gücü", "Kekuatan tendangan"],
	"spin": ["Точка удара", "Contact point", "Punto de golpeo", "Ponto de contato", "Point de frappe", "Treffpunkt am Ball", "Vuruş noktası", "Titik sentuh"],
	"aim_help": [
		"Нажимайте A/D или стрелки влево и вправо. На сенсорном экране используйте кнопки прицела. Стрелка у мяча показывает направление.",
		"Use A/D or the left/right arrow keys. On a touchscreen, use the aim buttons. The arrow by the ball shows your direction.",
		"Usa A/D o las flechas izquierda/derecha. En una pantalla táctil, usa los botones de apuntar. La flecha junto al balón indica la dirección.",
		"Use A/D ou as setas esquerda/direita. Na tela sensível ao toque, use os botões de mira. A seta junto à bola indica a direção.",
		"Utilisez A/D ou les flèches gauche/droite. Sur écran tactile, utilisez les boutons de visée. La flèche près du ballon indique la direction.",
		"Nutze A/D oder die Pfeiltasten links/rechts. Auf dem Touchscreen helfen die Zieltasten. Der Pfeil am Ball zeigt die Richtung.",
		"A/D veya sol/sağ ok tuşlarını kullan. Dokunmatik ekranda nişan düğmelerini kullan. Topun yanındaki ok yönü gösterir.",
		"Gunakan A/D atau tombol panah kiri/kanan. Di layar sentuh, gunakan tombol bidik. Panah di dekat bola menunjukkan arah.",
	],
	"power_help": [
		"Зажмите пробел или кнопку удара. Следите за шкалой силы и пунктирной траекторией. Отпустите, чтобы ударить.",
		"Hold Space or the kick button. Watch the power bar and dotted trajectory. Release to shoot.",
		"Mantén pulsado Espacio o el botón de tiro. Mira la barra de potencia y la trayectoria punteada. Suelta para tirar.",
		"Segure Espaço ou o botão de chute. Observe a barra de força e a trajetória pontilhada. Solte para chutar.",
		"Maintenez Espace ou le bouton de tir. Regardez la jauge et la trajectoire en pointillés. Relâchez pour tirer.",
		"Halte die Leertaste oder die Schusstaste. Beobachte Kraftanzeige und Flugkurve. Lass zum Schießen los.",
		"Boşluk tuşunu veya şut düğmesini basılı tut. Güç çubuğunu ve kesikli çizgiyi izle. Şut çekmek için bırak.",
		"Tahan Spasi atau tombol tendang. Perhatikan bilah kekuatan dan lintasan putus-putus. Lepas untuk menendang.",
	],
	"spin_help": [
		"Откройте «Управление». Перетащите точку на мяче справа, чтобы подкрутить удар. «Центр» сбрасывает точку.",
		"Open Controls. Drag the dot on the ball to the right to add spin. Use Center to reset the dot.",
		"Abre Controles. Arrastra el punto del balón de la derecha para dar efecto. Pulsa Centro para restablecerlo.",
		"Abra Controles. Arraste o ponto na bola à direita para dar efeito. Use Centro para redefinir o ponto.",
		"Ouvrez Commandes. Déplacez le point sur le ballon à droite pour donner de l’effet. Centre réinitialise le point.",
		"Öffne Steuerung. Ziehe den Punkt auf dem Ball rechts, um dem Schuss Drall zu geben. Mitte setzt den Punkt zurück.",
		"Kontrolleri aç. Falso vermek için sağdaki topun üzerindeki noktayı sürükle. Merkez noktayı sıfırlar.",
		"Buka Kontrol. Geser titik pada bola di sisi kanan untuk memberi putaran. Pilih Tengah untuk mengatur ulang.",
	],
}

var index := 0

func load_setting() -> void:
	index = maxi(0, CODES.find(GameSettings.read("language", OS.get_locale_language())))

func select(new_index: int) -> void:
	index = new_index
	GameSettings.write("language", CODES[index])

func phrase(key: String) -> String:
	return TEXT[key][index]
