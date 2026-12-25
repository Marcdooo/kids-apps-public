#!/usr/bin/env python3
"""Writes assets/i18n/<lang>.json for the seven languages (en fr de es it pt ja).

    python3 tools/make_i18n.py

Screen texts are written here, shared texts in common_texts.py.
Machine translations, not checked by native speakers.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
OUT = os.path.join(HERE, "..", "assets", "i18n")

from common_texts import COMMON  # noqa: E402

LANGS = ["en", "fr", "de", "es", "it", "pt", "ja"]

UI = {
 "en": {
  "app_title": "Tiny Transit: Metro Lines",
  "home_subtitle": "Draw lines, connect stations, keep everyone moving.",
  "play": "Play",
  "play_sub": "Build a new city",
  "best_score": "Best: {n} passengers",
  "home_hint": "Touch: drag from station to station. Remote: arrows and Select.",
  "how_title": "How to play",
  "how_text": "Stations appear on the map and passengers wait there. Each passenger wants to go to a station with a certain shape, shown by the small shape above the station.\n\nDrag from one station to another to draw a line, or tap one station and then another. Drag from the end of a line to make it longer. A train starts running on every new line, picks up passengers and drops them at the right shape. Passengers change trains where lines meet.\n\nWith a remote: the arrows move the frame between stations, Select starts a link and Select on another station finishes it, and Menu pauses. In the pause menu you can remove a line to draw it again.\n\nDo not let a station get too crowded: a red ring fills up when it is overflowing, and when it is full the game is over. Every week you can choose a reward: a new train, a new line or bigger trains.",
  "privacy_text": "This app has no ads, no accounts and does not use the internet. It only saves your language and your best score on this device.",
  "hint_draw": "Drag from one station to another to draw a line.",
  "hint_no_line": "All your lines are in use. Make one longer from its end, or remove one in the pause menu.",
  "score": "Delivered",
  "best": "Best",
  "week": "Week {n}",
  "pause": "Pause",
  "resume": "Resume",
  "fast": "Faster",
  "paused": "Paused",
  "home": "Home",
  "remove_line": "Remove line {n}",
  "game_over": "Station overflowing!",
  "delivered": "{n} passengers delivered",
  "new_best": "New best score!",
  "play_again": "Play again",
  "week_done": "Week {n} complete",
  "pick_upgrade": "Choose a reward:",
  "upg_train": "New train",
  "upg_train_sub": "One more train on your busiest line.",
  "upg_line": "New line",
  "upg_line_sub": "One more line to draw.",
  "upg_seats": "Bigger trains",
  "upg_seats_sub": "Two more seats on every train."
 },
 "fr": {
  "app_title": "Tiny Transit : Lignes de métro",
  "home_subtitle": "Trace des lignes, relie les stations, fais circuler tout le monde.",
  "play": "Jouer",
  "play_sub": "Construire une nouvelle ville",
  "best_score": "Record : {n} passagers",
  "home_hint": "Tactile : glisse d'une station à l'autre. Télécommande : flèches et Sélection.",
  "how_title": "Comment jouer",
  "how_text": "Des stations apparaissent sur la carte et des passagers y attendent. Chaque passager veut aller à une station d'une certaine forme, indiquée par la petite forme au-dessus de la station.\n\nGlisse d'une station à une autre pour tracer une ligne, ou touche une station puis une autre. Glisse depuis le bout d'une ligne pour l'allonger. Un train circule sur chaque nouvelle ligne, prend des passagers et les dépose à la bonne forme. Les passagers changent de train là où les lignes se croisent.\n\nAvec une télécommande : les flèches déplacent le cadre entre les stations, Sélection commence un lien et Sélection sur une autre station le termine, et Menu met en pause. Dans le menu pause, tu peux supprimer une ligne pour la retracer.\n\nNe laisse pas une station se remplir trop : un anneau rouge se remplit quand elle déborde, et quand il est plein, la partie est finie. Chaque semaine, tu choisis une récompense : un nouveau train, une nouvelle ligne ou des trains plus grands.",
  "privacy_text": "Cette appli n'a ni publicité ni compte et n'utilise pas internet. Elle enregistre seulement ta langue et ton record sur cet appareil.",
  "hint_draw": "Glisse d'une station à une autre pour tracer une ligne.",
  "hint_no_line": "Toutes vos lignes sont utilisées. Prolongez-en une depuis son terminus, ou supprimez-en une dans le menu pause.",
  "score": "Livrés",
  "best": "Record",
  "week": "Semaine {n}",
  "pause": "Pause",
  "resume": "Reprendre",
  "fast": "Plus vite",
  "paused": "Pause",
  "home": "Accueil",
  "remove_line": "Supprimer la ligne {n}",
  "game_over": "Station débordée !",
  "delivered": "{n} passagers transportés",
  "new_best": "Nouveau record !",
  "play_again": "Rejouer",
  "week_done": "Semaine {n} terminée",
  "pick_upgrade": "Choisis une récompense :",
  "upg_train": "Nouveau train",
  "upg_train_sub": "Un train de plus sur ta ligne la plus chargée.",
  "upg_line": "Nouvelle ligne",
  "upg_line_sub": "Une ligne de plus à tracer.",
  "upg_seats": "Trains plus grands",
  "upg_seats_sub": "Deux places de plus dans chaque train."
 },
 "de": {
  "app_title": "Tiny Transit: Metro-Linien",
  "home_subtitle": "Zeichne Linien, verbinde Stationen, halte alle in Bewegung.",
  "play": "Spielen",
  "play_sub": "Eine neue Stadt bauen",
  "best_score": "Bestwert: {n} Fahrgäste",
  "home_hint": "Touch: von Station zu Station ziehen. Fernbedienung: Pfeile und Auswahl.",
  "how_title": "So wird gespielt",
  "how_text": "Auf der Karte erscheinen Stationen, an denen Fahrgäste warten. Jeder Fahrgast will zu einer Station mit einer bestimmten Form, die als kleine Form über der Station zu sehen ist.\n\nZiehe von einer Station zur anderen, um eine Linie zu zeichnen, oder tippe erst eine Station an und dann eine andere. Ziehe vom Ende einer Linie, um sie zu verlängern. Auf jeder neuen Linie fährt ein Zug, nimmt Fahrgäste mit und setzt sie bei der richtigen Form ab. Wo sich Linien treffen, steigen Fahrgäste um.\n\nMit der Fernbedienung: Die Pfeile bewegen den Rahmen zwischen den Stationen, Auswahl startet eine Verbindung und Auswahl auf einer anderen Station beendet sie, Menü pausiert. Im Pausenmenü kannst du eine Linie entfernen, um sie neu zu zeichnen.\n\nLass keine Station zu voll werden: Ein roter Ring füllt sich, wenn sie überläuft, und ist er voll, ist das Spiel vorbei. Jede Woche wählst du eine Belohnung: einen neuen Zug, eine neue Linie oder größere Züge.",
  "privacy_text": "Diese App hat keine Werbung, keine Konten und nutzt kein Internet. Sie speichert nur deine Sprache und deinen Bestwert auf diesem Gerät.",
  "hint_draw": "Ziehe von einer Station zur anderen, um eine Linie zu zeichnen.",
  "hint_no_line": "Alle Linien sind im Einsatz. Verlängere eine an ihrem Ende oder entferne eine im Pausenmenü.",
  "score": "Befördert",
  "best": "Best",
  "week": "Woche {n}",
  "pause": "Pause",
  "resume": "Weiter",
  "fast": "Schneller",
  "paused": "Pause",
  "home": "Start",
  "remove_line": "Linie {n} entfernen",
  "game_over": "Station überfüllt!",
  "delivered": "{n} Fahrgäste befördert",
  "new_best": "Neuer Bestwert!",
  "play_again": "Nochmal",
  "week_done": "Woche {n} geschafft",
  "pick_upgrade": "Wähle eine Belohnung:",
  "upg_train": "Neuer Zug",
  "upg_train_sub": "Ein weiterer Zug auf deiner vollsten Linie.",
  "upg_line": "Neue Linie",
  "upg_line_sub": "Eine weitere Linie zum Zeichnen.",
  "upg_seats": "Größere Züge",
  "upg_seats_sub": "Zwei Sitze mehr in jedem Zug."
 },
 "es": {
  "app_title": "Tiny Transit: Líneas de metro",
  "home_subtitle": "Dibuja líneas, conecta estaciones y mantén a todos en marcha.",
  "play": "Jugar",
  "play_sub": "Construir una ciudad nueva",
  "best_score": "Récord: {n} pasajeros",
  "home_hint": "Táctil: arrastra de estación a estación. Mando: flechas y Seleccionar.",
  "how_title": "Cómo se juega",
  "how_text": "En el mapa aparecen estaciones donde esperan pasajeros. Cada pasajero quiere ir a una estación con una forma concreta, que se ve como una forma pequeña sobre la estación.\n\nArrastra de una estación a otra para dibujar una línea, o toca una estación y luego otra. Arrastra desde el final de una línea para alargarla. En cada línea nueva empieza a circular un tren que recoge pasajeros y los deja en la forma correcta. Los pasajeros cambian de tren donde se cruzan las líneas.\n\nCon mando a distancia: las flechas mueven el marco entre estaciones, Seleccionar empieza un enlace y Seleccionar en otra estación lo termina, y Menú pausa. En el menú de pausa puedes quitar una línea para dibujarla de nuevo.\n\nNo dejes que una estación se llene demasiado: un anillo rojo se va llenando cuando se desborda, y cuando se completa, se acaba la partida. Cada semana eliges un premio: un tren nuevo, una línea nueva o trenes más grandes.",
  "privacy_text": "Esta app no tiene anuncios ni cuentas y no usa internet. Solo guarda tu idioma y tu récord en este dispositivo.",
  "hint_draw": "Arrastra de una estación a otra para dibujar una línea.",
  "hint_no_line": "Todas tus líneas están en uso. Alarga una desde su extremo o quita una en el menú de pausa.",
  "score": "Llevados",
  "best": "Récord",
  "week": "Semana {n}",
  "pause": "Pausa",
  "resume": "Seguir",
  "fast": "Más rápido",
  "paused": "Pausa",
  "home": "Inicio",
  "remove_line": "Quitar la línea {n}",
  "game_over": "¡Estación desbordada!",
  "delivered": "{n} pasajeros llevados",
  "new_best": "¡Nuevo récord!",
  "play_again": "Jugar otra vez",
  "week_done": "Semana {n} completada",
  "pick_upgrade": "Elige un premio:",
  "upg_train": "Tren nuevo",
  "upg_train_sub": "Un tren más en tu línea más cargada.",
  "upg_line": "Línea nueva",
  "upg_line_sub": "Una línea más para dibujar.",
  "upg_seats": "Trenes más grandes",
  "upg_seats_sub": "Dos asientos más en cada tren."
 },
 "it": {
  "app_title": "Tiny Transit: Linee metro",
  "home_subtitle": "Disegna linee, collega le stazioni, fai muovere tutti.",
  "play": "Gioca",
  "play_sub": "Costruisci una nuova città",
  "best_score": "Record: {n} passeggeri",
  "home_hint": "Touch: trascina da stazione a stazione. Telecomando: frecce e Seleziona.",
  "how_title": "Come si gioca",
  "how_text": "Sulla mappa compaiono stazioni dove aspettano i passeggeri. Ogni passeggero vuole andare a una stazione con una certa forma, indicata dalla piccola forma sopra la stazione.\n\nTrascina da una stazione all'altra per disegnare una linea, oppure tocca una stazione e poi un'altra. Trascina dalla fine di una linea per allungarla. Su ogni nuova linea parte un treno che carica i passeggeri e li lascia alla forma giusta. I passeggeri cambiano treno dove le linee si incontrano.\n\nCon il telecomando: le frecce spostano il riquadro tra le stazioni, Seleziona avvia un collegamento e Seleziona su un'altra stazione lo conclude, Menu mette in pausa. Nel menu di pausa puoi togliere una linea per ridisegnarla.\n\nNon lasciare che una stazione si affolli troppo: un anello rosso si riempie quando è sovraffollata e, quando è pieno, la partita è finita. Ogni settimana scegli un premio: un nuovo treno, una nuova linea o treni più grandi.",
  "privacy_text": "Questa app non ha pubblicità né account e non usa internet. Salva solo la lingua e il record su questo dispositivo.",
  "hint_draw": "Trascina da una stazione all'altra per disegnare una linea.",
  "hint_no_line": "Tutte le linee sono in uso. Allungane una dal capolinea o rimuovine una nel menu di pausa.",
  "score": "Trasportati",
  "best": "Record",
  "week": "Settimana {n}",
  "pause": "Pausa",
  "resume": "Riprendi",
  "fast": "Più veloce",
  "paused": "Pausa",
  "home": "Home",
  "remove_line": "Togli la linea {n}",
  "game_over": "Stazione sovraffollata!",
  "delivered": "{n} passeggeri trasportati",
  "new_best": "Nuovo record!",
  "play_again": "Gioca ancora",
  "week_done": "Settimana {n} completata",
  "pick_upgrade": "Scegli un premio:",
  "upg_train": "Nuovo treno",
  "upg_train_sub": "Un treno in più sulla linea più affollata.",
  "upg_line": "Nuova linea",
  "upg_line_sub": "Una linea in più da disegnare.",
  "upg_seats": "Treni più grandi",
  "upg_seats_sub": "Due posti in più su ogni treno."
 },
 "pt": {
  "app_title": "Tiny Transit: Linhas de metrô",
  "home_subtitle": "Desenhe linhas, ligue estações e mantenha todos em movimento.",
  "play": "Jogar",
  "play_sub": "Construir uma nova cidade",
  "best_score": "Recorde: {n} passageiros",
  "home_hint": "Toque: arraste de estação em estação. Controle: setas e Selecionar.",
  "how_title": "Como jogar",
  "how_text": "Estações aparecem no mapa e os passageiros esperam nelas. Cada passageiro quer ir a uma estação com certa forma, mostrada pela forminha acima da estação.\n\nArraste de uma estação a outra para desenhar uma linha, ou toque numa estação e depois em outra. Arraste a partir da ponta de uma linha para alongá-la. Em cada linha nova começa a andar um trem que pega passageiros e os deixa na forma certa. Os passageiros trocam de trem onde as linhas se cruzam.\n\nCom controle remoto: as setas movem o quadro entre as estações, Selecionar começa uma ligação e Selecionar em outra estação a termina, e Menu pausa. No menu de pausa você pode remover uma linha para desenhá-la de novo.\n\nNão deixe uma estação lotar: um anel vermelho vai enchendo quando ela transborda e, quando fica cheio, o jogo acaba. Toda semana você escolhe um prêmio: um trem novo, uma linha nova ou trens maiores.",
  "privacy_text": "Este app não tem anúncios nem contas e não usa a internet. Ele só guarda seu idioma e seu recorde neste aparelho.",
  "hint_draw": "Arraste de uma estação a outra para desenhar uma linha.",
  "hint_no_line": "Todas as suas linhas estão em uso. Prolongue uma a partir da ponta ou remova uma no menu de pausa.",
  "score": "Levados",
  "best": "Recorde",
  "week": "Semana {n}",
  "pause": "Pausar",
  "resume": "Continuar",
  "fast": "Mais rápido",
  "paused": "Pausado",
  "home": "Início",
  "remove_line": "Remover a linha {n}",
  "game_over": "Estação lotada!",
  "delivered": "{n} passageiros levados",
  "new_best": "Novo recorde!",
  "play_again": "Jogar de novo",
  "week_done": "Semana {n} concluída",
  "pick_upgrade": "Escolha um prêmio:",
  "upg_train": "Trem novo",
  "upg_train_sub": "Mais um trem na sua linha mais cheia.",
  "upg_line": "Linha nova",
  "upg_line_sub": "Mais uma linha para desenhar.",
  "upg_seats": "Trens maiores",
  "upg_seats_sub": "Dois assentos a mais em cada trem."
 },
 "ja": {
  "app_title": "Tiny Transit: 路線をつなごう",
  "home_subtitle": "線をひいて駅をつなぎ、みんなを運ぼう。",
  "play": "あそぶ",
  "play_sub": "新しい町をつくる",
  "best_score": "ベスト: {n}人",
  "home_hint": "タッチ: 駅から駅へドラッグ。リモコン: 矢印と決定。",
  "how_title": "あそびかた",
  "how_text": "地図に駅があらわれ、そこでお客さんが待っています。お客さんは、駅の上にある小さな形と同じ形の駅に行きたがっています。\n\n駅から駅へドラッグして線をひきます。駅を1つ押してから、ほかの駅を押してもかまいません。線の終わりからドラッグすると、線をのばせます。新しい線にはすぐ電車が走り、お客さんをのせて、正しい形の駅でおろします。線が交わる駅では、お客さんは電車をのりかえます。\n\nリモコンでは、矢印で駅のあいだにわくを動かし、決定でつなぎはじめ、別の駅で決定を押すとつながります。メニューで一時停止します。一時停止のメニューで、線を消して引きなおせます。\n\n駅にお客さんがたまりすぎないようにしましょう。あふれると赤いわが育ち、いっぱいになるとゲームオーバーです。毎週ごほうびを1つえらべます。新しい電車、新しい線、大きな電車のどれかです。",
  "privacy_text": "このアプリには広告もアカウントもなく、インターネットも使いません。言語とベストスコアだけをこの端末に保存します。",
  "hint_draw": "駅から駅へドラッグして線をひこう。",
  "hint_no_line": "路線はすべて使用中です。端の駅から延ばすか、一時停止メニューで路線を消してください。",
  "score": "運んだ人",
  "best": "ベスト",
  "week": "第{n}週",
  "pause": "一時停止",
  "resume": "つづける",
  "fast": "はやく",
  "paused": "一時停止中",
  "home": "ホーム",
  "remove_line": "{n}番の線を消す",
  "game_over": "駅があふれた！",
  "delivered": "{n}人を運びました",
  "new_best": "ベスト更新！",
  "play_again": "もういちど",
  "week_done": "第{n}週クリア",
  "pick_upgrade": "ごほうびをえらぼう:",
  "upg_train": "新しい電車",
  "upg_train_sub": "いちばん混んでいる線に電車を1台ふやします。",
  "upg_line": "新しい線",
  "upg_line_sub": "ひける線が1本ふえます。",
  "upg_seats": "大きな電車",
  "upg_seats_sub": "すべての電車の席が2つふえます。"
 }
}


def build(lang):
    table = dict(UI[lang])
    table.update(COMMON[lang])
    return table


def main():
    os.makedirs(OUT, exist_ok=True)
    for lang in LANGS:
        table = build(lang)
        with open(os.path.join(OUT, lang + ".json"), "w", encoding="utf-8") as f:
            json.dump(table, f, ensure_ascii=False, indent=1)
            f.write("\n")
    print("wrote", len(LANGS), "languages,", len(build("en")), "keys each")


if __name__ == "__main__":
    main()
