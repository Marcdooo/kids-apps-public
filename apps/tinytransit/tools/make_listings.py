#!/usr/bin/env python3
"""Writes store/listing-<lang>.md for all seven languages from the table below."""
import json
import os

HERE = os.path.dirname(__file__)
OUT = os.path.join(HERE, "..", "store")
I18N = os.path.join(HERE, "..", "assets", "i18n")
LANGS = ["en", "fr", "de", "es", "it", "pt", "ja"]

T = {
 "en": {
  "head": "Store listing: English",
  "short": "Draw metro lines, connect the stations and keep the whole city moving.",
  "bullets": [
   "Draw your own metro map: drag from station to station to lay a line, or tap two stations. Trains start running at once",
   "Passengers wait at stations and want to reach a station with a certain shape. Link the right shapes before a station overflows",
   "Every week you pick a reward: a new train, a new line or bigger trains. The city keeps growing, so the map keeps changing",
   "Endless play with a best score to beat. A calm, colourful puzzle that anyone can start in seconds",
   "Made for Fire tablets and Fire TV: touch or use the remote. No ads, no accounts, no internet: pay once"
  ],
  "keywords": "metro, subway, train game, transit, line drawing, puzzle, strategy, city, relaxing, offline, Fire TV",
  "intro": "Tiny Transit is a calm, colourful puzzle about running a small metro. A few stations appear on the map: circles, triangles, squares and later diamonds and stars. Passengers wait at each station and every one of them wants to go to a station with a certain shape. Your job is to connect the stations with lines. Drag from one station to another, or tap two stations, and a line appears with a train running on it. Drag from the end of a line to make it longer. The train picks up passengers, takes them to a station with the right shape and lets them off. Where two lines meet, passengers can change trains, so a good map is one that shares the work. New stations keep appearing, and the city gets busier all the time. If a station stays too crowded for too long, a red ring fills up and the game is over. Each week brings a reward of your choice: one more train, one more line or bigger trains. You can pause at any time to take a line away and draw it again in a better way, and there is a fast-forward button for the quiet moments. Play as long as you can and try to beat your best score.",
  "inside": "What is inside",
  "items": [
   "A city that grows: new stations appear over time, with five shapes",
   "Up to six lines, each one with its own colour and its own trains",
   "Passengers who change trains where your lines meet",
   "Weekly rewards: a new train, a new line or bigger trains",
   "Pause, remove a line and redraw it, or speed the game up",
   "Touch controls for tablets and remote controls for Fire TV, with a highlighted frame you move between stations",
   "Seven languages: English, French, German, Spanish, Italian, Portuguese and Japanese"
  ],
  "outro": "The app does not collect or share any personal data and works fully offline. There is nothing to download."
 },
 "fr": {
  "head": "Fiche du store : français",
  "short": "Trace des lignes de métro, relie les stations et fais bouger toute la ville.",
  "bullets": [
   "Dessine ton propre plan de métro : glisse d'une station à l'autre pour tracer une ligne, ou touche deux stations. Les trains partent aussitôt",
   "Les passagers attendent en station et veulent rejoindre une station d'une certaine forme. Relie les bonnes formes avant qu'une station déborde",
   "Chaque semaine, choisis une récompense : un nouveau train, une nouvelle ligne ou des trains plus grands. La ville grandit et le plan change",
   "Partie sans fin avec un record à battre. Un casse-tête calme et coloré, qu'on lance en quelques secondes",
   "Pour tablettes Fire et Fire TV : tactile ou télécommande. Sans publicité, sans compte, sans internet : on paie une seule fois"
  ],
  "keywords": "métro, train, jeu de transport, lignes de métro, casse-tête, stratégie, ville, détente, hors ligne, Fire TV",
  "intro": "Tiny Transit est un casse-tête calme et coloré où tu gères un petit métro. Quelques stations apparaissent sur la carte : des ronds, des triangles, des carrés, puis des losanges et des étoiles. Des passagers attendent dans chaque station et chacun veut aller à une station d'une certaine forme. À toi de relier les stations par des lignes. Glisse d'une station à une autre, ou touche deux stations : une ligne apparaît avec un train qui roule dessus. Glisse depuis le bout d'une ligne pour l'allonger. Le train prend les passagers, les amène à une station de la bonne forme et les dépose. Quand deux lignes se croisent, les passagers peuvent changer de train : un bon plan est un plan qui partage le travail. De nouvelles stations apparaissent sans cesse et la ville devient de plus en plus animée. Si une station reste trop pleine trop longtemps, un anneau rouge se remplit et la partie est perdue. Chaque semaine apporte une récompense de ton choix : un train de plus, une ligne de plus ou des trains plus grands. Tu peux mettre en pause à tout moment pour retirer une ligne et la retracer autrement, et un bouton d'avance rapide aide dans les moments calmes. Joue le plus longtemps possible et bats ton record.",
  "inside": "Au programme",
  "items": [
   "Une ville qui grandit : de nouvelles stations apparaissent, avec cinq formes",
   "Jusqu'à six lignes, chacune avec sa couleur et ses trains",
   "Des passagers qui changent de train là où tes lignes se croisent",
   "Récompenses chaque semaine : nouveau train, nouvelle ligne ou trains plus grands",
   "Pause, suppression d'une ligne pour la retracer, ou accélération du jeu",
   "Commandes tactiles pour les tablettes et télécommande pour Fire TV, avec un cadre à déplacer entre les stations",
   "Sept langues : anglais, français, allemand, espagnol, italien, portugais et japonais"
  ],
  "outro": "L'appli ne collecte ni ne partage aucune donnée personnelle et fonctionne entièrement hors ligne. Il n'y a rien à télécharger."
 },
 "de": {
  "head": "Store-Eintrag: Deutsch",
  "short": "Zeichne Metro-Linien, verbinde die Stationen und halte die Stadt in Bewegung.",
  "bullets": [
   "Zeichne deinen eigenen Metro-Plan: Ziehe von Station zu Station, um eine Linie zu legen, oder tippe zwei Stationen an. Sofort fährt ein Zug",
   "Fahrgäste warten an den Stationen und wollen zu einer Station mit einer bestimmten Form. Verbinde die richtigen Formen, bevor eine Station überläuft",
   "Jede Woche wählst du eine Belohnung: einen neuen Zug, eine neue Linie oder größere Züge. Die Stadt wächst, der Plan verändert sich",
   "Endloses Spiel mit einem Bestwert zum Überbieten. Ein ruhiges, buntes Rätsel, das jeder in Sekunden versteht",
   "Für Fire-Tablets und Fire TV: Touch oder Fernbedienung. Ohne Werbung, ohne Konto, ohne Internet: einmal zahlen"
  ],
  "keywords": "Metro, U-Bahn, Zugspiel, Linien zeichnen, Rätsel, Strategie, Stadt, entspannend, offline, Fire TV",
  "intro": "Tiny Transit ist ein ruhiges, buntes Rätsel, in dem du eine kleine U-Bahn betreibst. Auf der Karte erscheinen ein paar Stationen: Kreise, Dreiecke, Quadrate und später Rauten und Sterne. An jeder Station warten Fahrgäste, und jeder will zu einer Station mit einer bestimmten Form. Deine Aufgabe ist es, die Stationen mit Linien zu verbinden. Ziehe von einer Station zur anderen oder tippe zwei Stationen an, und schon entsteht eine Linie mit einem Zug darauf. Ziehe vom Ende einer Linie, um sie zu verlängern. Der Zug nimmt Fahrgäste mit, bringt sie zu einer Station mit der richtigen Form und lässt sie aussteigen. Wo sich zwei Linien treffen, können Fahrgäste umsteigen, ein guter Plan verteilt die Arbeit also gut. Immer neue Stationen entstehen, und die Stadt wird immer lebhafter. Bleibt eine Station zu lange zu voll, füllt sich ein roter Ring, und das Spiel ist vorbei. Jede Woche gibt es eine Belohnung nach Wahl: einen Zug mehr, eine Linie mehr oder größere Züge. Du kannst jederzeit pausieren, eine Linie entfernen und besser neu zeichnen, und in ruhigen Momenten hilft eine Schnellvorlauf-Taste. Spiele so lange du kannst und überbiete deinen Bestwert.",
  "inside": "Was drin ist",
  "items": [
   "Eine wachsende Stadt: neue Stationen mit fünf verschiedenen Formen",
   "Bis zu sechs Linien, jede mit eigener Farbe und eigenen Zügen",
   "Fahrgäste, die dort umsteigen, wo sich deine Linien treffen",
   "Wöchentliche Belohnungen: neuer Zug, neue Linie oder größere Züge",
   "Pause, eine Linie entfernen und neu zeichnen oder das Spiel beschleunigen",
   "Touch-Steuerung für Tablets und Fernbedienung für Fire TV, mit einem Rahmen, den du zwischen den Stationen bewegst",
   "Sieben Sprachen: Englisch, Französisch, Deutsch, Spanisch, Italienisch, Portugiesisch und Japanisch"
  ],
  "outro": "Die App sammelt und teilt keine persönlichen Daten und funktioniert komplett offline. Es muss nichts heruntergeladen werden."
 },
 "es": {
  "head": "Ficha de la tienda: español",
  "short": "Dibuja líneas de metro, conecta las estaciones y mantén la ciudad en marcha.",
  "bullets": [
   "Dibuja tu propio plano de metro: arrastra de estación a estación para trazar una línea, o toca dos estaciones. Los trenes salen enseguida",
   "Los pasajeros esperan en las estaciones y quieren llegar a una estación con una forma concreta. Conecta las formas correctas antes de que una estación se desborde",
   "Cada semana eliges un premio: un tren nuevo, una línea nueva o trenes más grandes. La ciudad crece y el plano cambia",
   "Partidas sin fin con un récord que superar. Un puzle tranquilo y colorido que se empieza en segundos",
   "Para tabletas Fire y Fire TV: táctil o mando a distancia. Sin anuncios, sin cuentas, sin internet: se paga una vez"
  ],
  "keywords": "metro, tren, juego de trenes, líneas de metro, puzle, estrategia, ciudad, relajante, sin conexión, Fire TV",
  "intro": "Tiny Transit es un puzle tranquilo y colorido en el que diriges un pequeño metro. En el mapa aparecen unas pocas estaciones: círculos, triángulos, cuadrados y, más tarde, rombos y estrellas. En cada estación esperan pasajeros y cada uno quiere ir a una estación con una forma concreta. Tu trabajo es unir las estaciones con líneas. Arrastra de una estación a otra, o toca dos estaciones, y aparece una línea con un tren circulando. Arrastra desde el final de una línea para alargarla. El tren recoge pasajeros, los lleva a una estación con la forma correcta y los deja bajar. Donde se cruzan dos líneas, los pasajeros pueden cambiar de tren, así que un buen plano reparte bien el trabajo. Siguen apareciendo estaciones nuevas y la ciudad está cada vez más animada. Si una estación está demasiado llena durante demasiado tiempo, se llena un anillo rojo y la partida termina. Cada semana trae un premio a tu elección: un tren más, una línea más o trenes más grandes. Puedes pausar en cualquier momento para quitar una línea y dibujarla mejor, y hay un botón de avance rápido para los momentos tranquilos. Juega todo lo que puedas e intenta superar tu récord.",
  "inside": "Qué incluye",
  "items": [
   "Una ciudad que crece: aparecen estaciones nuevas con cinco formas",
   "Hasta seis líneas, cada una con su color y sus trenes",
   "Pasajeros que cambian de tren donde se cruzan tus líneas",
   "Premios semanales: tren nuevo, línea nueva o trenes más grandes",
   "Pausa, quitar una línea y volver a dibujarla, o acelerar el juego",
   "Control táctil para tabletas y mando a distancia para Fire TV, con un marco que se mueve entre estaciones",
   "Siete idiomas: inglés, francés, alemán, español, italiano, portugués y japonés"
  ],
  "outro": "La app no recopila ni comparte datos personales y funciona totalmente sin conexión. No hay que descargar nada."
 },
 "it": {
  "head": "Scheda dello store: italiano",
  "short": "Disegna linee della metro, collega le stazioni e muovi tutta la città.",
  "bullets": [
   "Disegna la tua mappa della metro: trascina da stazione a stazione per tracciare una linea, oppure tocca due stazioni. I treni partono subito",
   "I passeggeri aspettano alle stazioni e vogliono raggiungere una stazione con una certa forma. Collega le forme giuste prima che una stazione trabocchi",
   "Ogni settimana scegli un premio: un nuovo treno, una nuova linea o treni più grandi. La città cresce e la mappa cambia",
   "Partite senza fine con un record da battere. Un rompicapo calmo e colorato che si inizia in pochi secondi",
   "Per tablet Fire e Fire TV: touch o telecomando. Senza pubblicità, senza account, senza internet: si paga una volta"
  ],
  "keywords": "metro, treno, gioco di treni, linee della metro, rompicapo, strategia, città, rilassante, offline, Fire TV",
  "intro": "Tiny Transit è un rompicapo calmo e colorato in cui gestisci una piccola metropolitana. Sulla mappa compaiono alcune stazioni: cerchi, triangoli, quadrati e, più avanti, rombi e stelle. Ad ogni stazione aspettano dei passeggeri e ognuno vuole andare a una stazione con una certa forma. Il tuo compito è collegare le stazioni con delle linee. Trascina da una stazione all'altra, oppure tocca due stazioni, e compare una linea con un treno che ci corre sopra. Trascina dalla fine di una linea per allungarla. Il treno carica i passeggeri, li porta a una stazione con la forma giusta e li fa scendere. Dove due linee si incontrano i passeggeri possono cambiare treno, quindi una buona mappa divide bene il lavoro. Continuano a comparire nuove stazioni e la città diventa sempre più animata. Se una stazione resta troppo affollata per troppo tempo, un anello rosso si riempie e la partita è finita. Ogni settimana porta un premio a scelta: un treno in più, una linea in più o treni più grandi. Puoi mettere in pausa in qualsiasi momento per togliere una linea e ridisegnarla meglio, e c'è un pulsante di avanzamento rapido per i momenti tranquilli. Gioca il più a lungo possibile e prova a battere il tuo record.",
  "inside": "Cosa c'è dentro",
  "items": [
   "Una città che cresce: compaiono nuove stazioni, con cinque forme",
   "Fino a sei linee, ciascuna con il suo colore e i suoi treni",
   "Passeggeri che cambiano treno dove le linee si incontrano",
   "Premi settimanali: nuovo treno, nuova linea o treni più grandi",
   "Pausa, rimozione di una linea per ridisegnarla, o gioco più veloce",
   "Comandi touch per i tablet e telecomando per Fire TV, con un riquadro da spostare tra le stazioni",
   "Sette lingue: inglese, francese, tedesco, spagnolo, italiano, portoghese e giapponese"
  ],
  "outro": "L'app non raccoglie né condivide dati personali e funziona completamente offline. Non c'è nulla da scaricare."
 },
 "pt": {
  "head": "Ficha da loja: português",
  "short": "Desenhe linhas de metrô, ligue as estações e mantenha a cidade em movimento.",
  "bullets": [
   "Desenhe seu próprio mapa de metrô: arraste de estação em estação para traçar uma linha, ou toque em duas estações. Os trens saem na hora",
   "Os passageiros esperam nas estações e querem chegar a uma estação com certa forma. Ligue as formas certas antes que uma estação lote",
   "Toda semana você escolhe um prêmio: um trem novo, uma linha nova ou trens maiores. A cidade cresce e o mapa muda",
   "Partidas sem fim com um recorde para superar. Um quebra-cabeça calmo e colorido que se começa em segundos",
   "Para tablets Fire e Fire TV: toque ou controle remoto. Sem anúncios, sem contas, sem internet: pague uma vez"
  ],
  "keywords": "metrô, trem, jogo de trem, linhas de metrô, quebra-cabeça, estratégia, cidade, relaxante, offline, Fire TV",
  "intro": "Tiny Transit é um quebra-cabeça calmo e colorido em que você cuida de um pequeno metrô. Algumas estações aparecem no mapa: círculos, triângulos, quadrados e, mais tarde, losangos e estrelas. Em cada estação há passageiros esperando e cada um quer ir a uma estação com certa forma. Seu trabalho é ligar as estações com linhas. Arraste de uma estação a outra, ou toque em duas estações, e surge uma linha com um trem andando nela. Arraste a partir da ponta de uma linha para alongá-la. O trem pega passageiros, leva até uma estação com a forma certa e deixa que desçam. Onde duas linhas se cruzam, os passageiros podem trocar de trem, então um bom mapa divide bem o trabalho. Novas estações não param de aparecer e a cidade fica cada vez mais movimentada. Se uma estação ficar lotada por tempo demais, um anel vermelho se enche e o jogo acaba. Cada semana traz um prêmio à sua escolha: mais um trem, mais uma linha ou trens maiores. Você pode pausar a qualquer momento para tirar uma linha e desenhá-la melhor, e há um botão de avanço rápido para os momentos calmos. Jogue o máximo que puder e tente superar seu recorde.",
  "inside": "O que tem dentro",
  "items": [
   "Uma cidade que cresce: aparecem novas estações, com cinco formas",
   "Até seis linhas, cada uma com sua cor e seus trens",
   "Passageiros que trocam de trem onde suas linhas se cruzam",
   "Prêmios semanais: trem novo, linha nova ou trens maiores",
   "Pausa, remover uma linha e desenhá-la de novo, ou acelerar o jogo",
   "Controles por toque para tablets e controle remoto para Fire TV, com uma moldura que você move entre as estações",
   "Sete idiomas: inglês, francês, alemão, espanhol, italiano, português e japonês"
  ],
  "outro": "O app não coleta nem compartilha dados pessoais e funciona totalmente offline. Não é preciso baixar nada."
 },
 "ja": {
  "head": "ストア掲載情報: 日本語",
  "short": "地下鉄の線をひいて駅をつなぎ、町じゅうの人を運ぼう。",
  "bullets": [
   "自分だけの路線図をつくろう: 駅から駅へドラッグして線をひくか、2つの駅をタップ。すぐに電車が走りだします",
   "駅ではお客さんが待っていて、決まった形の駅に行きたがっています。駅があふれる前に、正しい形の駅をつなぎましょう",
   "毎週ごほうびを選べます: 新しい電車、新しい線、大きな電車。町が育つにつれて路線図も変わります",
   "終わりのないゲームで、ベストスコアに挑戦。だれでもすぐに始められる、静かでカラフルなパズルです",
   "Fireタブレット・Fire TV対応: タッチまたはリモコンで操作。広告・アカウント・インターネット不要、1回の購入だけ"
  ],
  "keywords": "地下鉄, 電車ゲーム, 路線図, 線をひく, パズル, ストラテジー, 町づくり, リラックス, オフライン, Fire TV",
  "intro": "「Tiny Transit」は、小さな地下鉄を動かす、静かでカラフルなパズルです。地図には駅がいくつかあらわれます。丸、三角、四角、そしてあとからひし形と星。どの駅にもお客さんが待っていて、それぞれ決まった形の駅に行きたがっています。あなたの仕事は、駅を線でつなぐこと。駅から駅へドラッグするか、2つの駅をタップすると、電車が走る線があらわれます。線の終わりからドラッグすれば、線をのばせます。電車はお客さんをのせて、正しい形の駅まで運び、おろします。2つの線が交わる駅では、お客さんは電車をのりかえられるので、仕事を上手に分けられる路線図がいい路線図です。新しい駅は次々にふえ、町はどんどんにぎやかになります。ひとつの駅が長いあいだ混みすぎると、赤いわがいっぱいになってゲームオーバー。毎週、好きなごほうびを1つえらべます。電車を1台、線を1本、または大きな電車です。いつでも一時停止して、線を消して引きなおせます。ひまなときは早送りボタンも使えます。できるだけ長く運行して、ベストスコアをこえましょう。",
  "inside": "ないよう",
  "items": [
   "育っていく町: 5つの形の新しい駅が次々にふえます",
   "最大6本の線。それぞれ色と電車があります",
   "線が交わる駅でのりかえるお客さん",
   "毎週のごほうび: 新しい電車、新しい線、大きな電車",
   "一時停止、線を消して引きなおす、ゲームを早送り",
   "タブレット用のタッチ操作とFire TV用のリモコン操作(駅のあいだを動かすわく付き)",
   "7か国語に対応: 英語・フランス語・ドイツ語・スペイン語・イタリア語・ポルトガル語・日本語"
  ],
  "outro": "このアプリは個人情報を収集・共有せず、完全にオフラインで動作します。ダウンロードは不要です。"
 }
}

for lang in LANGS:
    d = T[lang]
    title = json.load(open(os.path.join(I18N, lang + ".json"), encoding="utf-8"))["app_title"]
    assert len(title) <= 30, (lang, len(title))
    assert len(d["short"]) <= 80, (lang, len(d["short"]))
    assert len(d["bullets"]) == 5
    lines = [f"# {d['head']}", "",
             "Package id: com.marcdooo.tinytransit. Price: $0.99 (paid upfront; same number in USD, GBP and EUR).", ""]
    if lang != "en":
        lines += ["Machine-written translation: have a native speaker read it before relying on it.", ""]
    lines += ["## Title (Google Play max 30 characters)", title, "",
              "## Short description (Google Play max 80 characters)", d["short"], "",
              "## Feature bullets (Amazon: 3 to 5)"] + ["- " + b for b in d["bullets"]] + [
              "", "## Keywords", d["keywords"], "",
              "## Full description", d["intro"], "", d["inside"] + ":"] + ["• " + i for i in d["items"]] + ["", d["outro"], ""]
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, f"listing-{lang}.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
print("wrote", len(LANGS), "listings")
