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
        "short": "Tour 24 tables, meet eight rivals and use power cards. Offline, no ads.",
        "bullets": [
            "A tour of 24 tables at four stops: harbor, forest, desert and city lights, each table with its own rules",
            "Eight animal rivals with their own way of playing, one to three of them at every table",
            "Four power cards: 2 makes the next player take cards, queen skips, ace turns the direction, 7 swaps hands",
            "Set up your own table: 2 to 4 players, points, number of cards and the powers you like",
            "Touch or Fire TV remote, saves your game, no ads, no accounts, no internet needed",
        ],
        "keywords": "crazy eights, crazy 8s, eights, card game, power cards, tour, four players, against computer, offline, family, Fire TV",
        "intro": "Take the card game Crazy Eights on tour. Travel from the harbor through the forest and the desert to the lights of the city, and win stars at 24 tables. Every table is different: other rivals, another number of cards and other power cards. Match the suit or the number, play an 8 to name the next suit and get rid of your cards before Pip, Bruno, Luna and the others do.",
        "inside": "What is inside",
        "items": [
            "24 tour tables that open one after the other, with up to three stars each",
            "Eight rivals: some play whatever fits, some get rid of high cards first, the sly ones save their power cards for the right moment",
            "Power cards with a clear sign on the card: 2 (take two, and they add up), queen (miss a turn), ace (other direction), 7 (swap hands)",
            "New powers arrive step by step, and every table explains its rules before you start",
            "Your own table: 2, 3 or 4 players, 50, 100 or 150 points, 5, 7 or 9 cards, and any mix of powers, or none for the classic game",
            "Four hand-drawn sceneries, a hint button and an optional four-color deck",
            "Works with touch and with the Fire TV remote",
            "In English, French, German, Spanish, Italian, Portuguese and Japanese",
            "Pay once. No ads, no in-app purchases, no accounts",
        ],
        "outro": "The app does not collect or share any personal data and works completely offline.",
    },
    "fr": {
        "head": "Fiche boutique : français",
        "short": "24 tables, huit rivaux et des cartes spéciales. Hors ligne, sans pub.",
        "bullets": [
            "Une tournée de 24 tables en quatre étapes : port, forêt, désert et ville de nuit, chaque table avec ses règles",
            "Huit animaux rivaux avec chacun sa façon de jouer, d'un à trois à chaque table",
            "Quatre cartes spéciales : le 2 fait prendre des cartes, la dame fait passer, l'as change le sens, le 7 échange les mains",
            "Créez votre table : 2 à 4 joueurs, points, nombre de cartes et cartes spéciales au choix",
            "Tactile ou télécommande Fire TV, partie enregistrée, sans publicité, sans compte, sans Internet",
        ],
        "keywords": "crazy eights, huit américain, jeu de cartes, cartes spéciales, tournée, quatre joueurs, contre ordinateur, hors ligne, famille, Fire TV",
        "intro": "Emmenez le jeu de cartes Crazy Eights (huit américain) en tournée. Voyagez du port à la ville de nuit, en passant par la forêt et le désert, et gagnez des étoiles à 24 tables. Chaque table est différente : d'autres rivaux, un autre nombre de cartes et d'autres cartes spéciales. Jouez la même couleur ou la même valeur, posez un 8 pour choisir la couleur suivante et débarrassez-vous de vos cartes avant Pip, Bruno, Luna et les autres.",
        "inside": "Au programme",
        "items": [
            "24 tables de tournée qui s'ouvrent l'une après l'autre, avec jusqu'à trois étoiles chacune",
            "Huit rivaux : certains jouent ce qui convient, d'autres se débarrassent d'abord des grosses cartes, les rusés gardent leurs cartes spéciales pour le bon moment",
            "Cartes spéciales signalées par un symbole clair : 2 (prendre deux cartes, et elles s'additionnent), dame (passer son tour), as (changer de sens), 7 (échanger les mains)",
            "Les cartes spéciales arrivent peu à peu, et chaque table explique ses règles avant de commencer",
            "Votre table : 2, 3 ou 4 joueurs, 50, 100 ou 150 points, 5, 7 ou 9 cartes et toutes les combinaisons de cartes spéciales, ou aucune pour le jeu classique",
            "Quatre décors dessinés, un bouton indice et un jeu à quatre couleurs en option",
            "Fonctionne au toucher et avec la télécommande Fire TV",
            "En anglais, français, allemand, espagnol, italien, portugais et japonais",
            "Un seul paiement. Sans publicité, sans achats intégrés, sans compte",
        ],
        "outro": "L'application ne collecte et ne partage aucune donnée personnelle et fonctionne entièrement hors ligne.",
    },
    "de": {
        "head": "Store-Eintrag: Deutsch",
        "short": "24 Tische, acht Gegner und Aktionskarten. Offline, ohne Werbung.",
        "bullets": [
            "Eine Tour über 24 Tische an vier Stationen: Hafen, Wald, Wüste und Stadtlichter, jeder Tisch mit eigenen Regeln",
            "Acht tierische Gegner mit eigener Spielweise, ein bis drei davon an jedem Tisch",
            "Vier Aktionskarten: 2 lässt Karten nehmen, Dame lässt aussetzen, Ass dreht die Richtung um, 7 tauscht die Hände",
            "Dein eigener Tisch: 2 bis 4 Spieler, Punkte, Kartenzahl und Aktionen nach Wahl",
            "Touch oder Fire-TV-Fernbedienung, Spielstand wird gespeichert, ohne Werbung, Konto und Internet",
        ],
        "keywords": "crazy eights, achten, kartenspiel, aktionskarten, tour, vier spieler, gegen computer, offline, familienspiel, Fire TV",
        "intro": "Geh mit dem Kartenspiel Crazy Eights auf Tour. Reise vom Hafen durch Wald und Wüste bis zu den Lichtern der Stadt und hole Sterne an 24 Tischen. Jeder Tisch ist anders: andere Gegner, eine andere Kartenzahl und andere Aktionskarten. Bediene Farbe oder Wert, bestimme mit einer 8 die nächste Farbe und werde deine Karten los, bevor Pip, Bruno, Luna und die anderen es schaffen.",
        "inside": "Das steckt drin",
        "items": [
            "24 Tour-Tische, die nacheinander aufgehen, mit bis zu drei Sternen",
            "Acht Gegner: Manche legen, was passt, manche werden zuerst hohe Karten los, die Schlauen heben ihre Aktionskarten für den richtigen Moment auf",
            "Aktionskarten mit deutlichem Zeichen: 2 (zwei nehmen, und sie zählen zusammen), Dame (aussetzen), Ass (Richtungswechsel), 7 (Hände tauschen)",
            "Neue Aktionen kommen Schritt für Schritt dazu, und jeder Tisch erklärt vorher seine Regeln",
            "Dein eigener Tisch: 2, 3 oder 4 Spieler, 50, 100 oder 150 Punkte, 5, 7 oder 9 Karten und jede Mischung von Aktionen, oder keine für das klassische Spiel",
            "Vier gezeichnete Kulissen, ein Tipp-Knopf und ein Blatt mit vier Farben, wenn du möchtest",
            "Funktioniert mit Touch und mit der Fire-TV-Fernbedienung",
            "In Englisch, Französisch, Deutsch, Spanisch, Italienisch, Portugiesisch und Japanisch",
            "Einmal bezahlen. Ohne Werbung, ohne In-App-Käufe, ohne Konto",
        ],
        "outro": "Die App sammelt oder teilt keine persönlichen Daten und funktioniert komplett offline.",
    },
    "es": {
        "head": "Ficha de la tienda: español",
        "short": "24 mesas, ocho rivales y cartas especiales. Sin conexión ni anuncios.",
        "bullets": [
            "Una gira de 24 mesas en cuatro paradas: puerto, bosque, desierto y ciudad de noche, cada mesa con sus reglas",
            "Ocho rivales animales con su propia forma de jugar, de uno a tres en cada mesa",
            "Cuatro cartas especiales: el 2 hace robar, la reina quita el turno, el as cambia el sentido, el 7 cambia las manos",
            "Crea tu mesa: de 2 a 4 jugadores, puntos, número de cartas y las cartas especiales que quieras",
            "Táctil o mando de Fire TV, guarda tu partida, sin anuncios, sin cuentas y sin internet",
        ],
        "keywords": "crazy eights, ochos locos, juego de cartas, cartas especiales, gira, cuatro jugadores, contra ordenador, sin conexión, familia, Fire TV",
        "intro": "Lleva el juego de cartas Crazy Eights (ochos locos) de gira. Viaja del puerto a la ciudad de noche, pasando por el bosque y el desierto, y gana estrellas en 24 mesas. Cada mesa es distinta: otros rivales, otro número de cartas y otras cartas especiales. Juega el mismo palo o número, usa un 8 para elegir el palo siguiente y quédate sin cartas antes que Pip, Bruno, Luna y los demás.",
        "inside": "Qué incluye",
        "items": [
            "24 mesas de gira que se abren una tras otra, con hasta tres estrellas cada una",
            "Ocho rivales: unos juegan lo que encaja, otros sueltan primero las cartas altas y los astutos guardan sus cartas especiales para el momento justo",
            "Cartas especiales con un símbolo claro: 2 (robar dos, y se acumulan), reina (perder el turno), as (cambio de sentido), 7 (cambiar las manos)",
            "Las cartas especiales llegan poco a poco, y cada mesa explica sus reglas antes de empezar",
            "Tu mesa: 2, 3 o 4 jugadores, 50, 100 o 150 puntos, 5, 7 o 9 cartas y cualquier mezcla de cartas especiales, o ninguna para el juego clásico",
            "Cuatro paisajes dibujados, un botón de pista y una baraja opcional de cuatro colores",
            "Funciona con pantalla táctil y con el mando de Fire TV",
            "En inglés, francés, alemán, español, italiano, portugués y japonés",
            "Un solo pago. Sin anuncios, sin compras dentro de la app, sin cuentas",
        ],
        "outro": "La aplicación no recopila ni comparte datos personales y funciona totalmente sin conexión.",
    },
    "it": {
        "head": "Scheda dello store: italiano",
        "short": "24 tavoli, otto rivali e carte speciali. Offline, senza pubblicità.",
        "bullets": [
            "Un tour di 24 tavoli in quattro tappe: porto, bosco, deserto e città di notte, ogni tavolo con le sue regole",
            "Otto rivali animali, ognuno con il suo modo di giocare, da uno a tre per tavolo",
            "Quattro carte speciali: il 2 fa prendere carte, la regina fa saltare il turno, l'asso inverte il senso, il 7 scambia le mani",
            "Crea il tuo tavolo: da 2 a 4 giocatori, punti, numero di carte e carte speciali a scelta",
            "Touch o telecomando Fire TV, salva la partita, senza pubblicità, senza account e senza internet",
        ],
        "keywords": "crazy eights, otto pazzi, gioco di carte, carte speciali, tour, quattro giocatori, contro computer, offline, famiglia, Fire TV",
        "intro": "Porta in tour il gioco di carte Crazy Eights. Viaggia dal porto alla città di notte, passando per il bosco e il deserto, e conquista stelle in 24 tavoli. Ogni tavolo è diverso: altri rivali, un altro numero di carte e altre carte speciali. Gioca lo stesso seme o numero, usa un 8 per scegliere il seme successivo e finisci le carte prima di Pip, Bruno, Luna e degli altri.",
        "inside": "Cosa contiene",
        "items": [
            "24 tavoli del tour che si aprono uno dopo l'altro, con un massimo di tre stelle ciascuno",
            "Otto rivali: alcuni giocano quello che va bene, altri si liberano prima delle carte alte, i furbi tengono le carte speciali per il momento giusto",
            "Carte speciali con un simbolo chiaro: 2 (prendi due carte, e si sommano), regina (salta il turno), asso (cambio di direzione), 7 (scambio delle mani)",
            "Le carte speciali arrivano un po' alla volta, e ogni tavolo spiega le regole prima di iniziare",
            "Il tuo tavolo: 2, 3 o 4 giocatori, 50, 100 o 150 punti, 5, 7 o 9 carte e qualsiasi combinazione di carte speciali, o nessuna per il gioco classico",
            "Quattro scenari disegnati, un pulsante per i suggerimenti e un mazzo opzionale a quattro colori",
            "Funziona con il touch e con il telecomando Fire TV",
            "In inglese, francese, tedesco, spagnolo, italiano, portoghese e giapponese",
            "Paghi una volta sola. Senza pubblicità, senza acquisti in-app, senza account",
        ],
        "outro": "L'app non raccoglie né condivide dati personali e funziona completamente offline.",
    },
    "pt": {
        "head": "Ficha da loja: português",
        "short": "24 mesas, oito rivais e cartas especiais. Offline, sem anúncios.",
        "bullets": [
            "Uma turnê de 24 mesas em quatro paradas: porto, floresta, deserto e cidade à noite, cada mesa com suas regras",
            "Oito rivais animais, cada um com seu jeito de jogar, de um a três em cada mesa",
            "Quatro cartas especiais: o 2 faz comprar cartas, a dama tira a vez, o ás inverte o sentido, o 7 troca as mãos",
            "Monte sua mesa: de 2 a 4 jogadores, pontos, número de cartas e as cartas especiais que quiser",
            "Toque ou controle remoto do Fire TV, salva seu jogo, sem anúncios, sem contas e sem internet",
        ],
        "keywords": "crazy eights, oito maluco, jogo de cartas, cartas especiais, turnê, quatro jogadores, contra computador, offline, família, Fire TV",
        "intro": "Leve o jogo de cartas Crazy Eights para uma turnê. Viaje do porto até a cidade à noite, passando pela floresta e pelo deserto, e ganhe estrelas em 24 mesas. Cada mesa é diferente: outros rivais, outro número de cartas e outras cartas especiais. Jogue o mesmo naipe ou número, use um 8 para escolher o naipe seguinte e fique sem cartas antes de Pip, Bruno, Luna e os outros.",
        "inside": "O que tem dentro",
        "items": [
            "24 mesas da turnê que se abrem uma após a outra, com até três estrelas cada",
            "Oito rivais: alguns jogam o que serve, outros se livram primeiro das cartas altas, e os espertos guardam as cartas especiais para a hora certa",
            "Cartas especiais com um símbolo claro: 2 (comprar duas, e elas se somam), dama (perder a vez), ás (mudança de sentido), 7 (trocar as mãos)",
            "As cartas especiais chegam aos poucos, e cada mesa explica as regras antes de começar",
            "Sua mesa: 2, 3 ou 4 jogadores, 50, 100 ou 150 pontos, 5, 7 ou 9 cartas e qualquer mistura de cartas especiais, ou nenhuma para o jogo clássico",
            "Quatro cenários desenhados, um botão de dica e um baralho opcional de quatro cores",
            "Funciona com toque e com o controle remoto do Fire TV",
            "Em inglês, francês, alemão, espanhol, italiano, português e japonês",
            "Pague uma vez. Sem anúncios, sem compras no aplicativo, sem contas",
        ],
        "outro": "O aplicativo não coleta nem compartilha dados pessoais e funciona totalmente offline.",
    },
    "ja": {
        "head": "Store listing: 日本語",
        "short": "24のテーブル、8人のライバル、特殊カード。オフライン、広告なし。",
        "bullets": [
            "港、森、砂漠、夜の街の4か所で24のテーブルを巡るツアー。ルールはテーブルごとに違います",
            "遊び方の違う8人の動物ライバル。1つのテーブルに1〜3人が登場",
            "4種類の特殊カード: 2は次の人が引く、Qは1回休み、Aは逆回り、7は手札の交換",
            "自由テーブルでは人数(2〜4人)、点数、手札の枚数、特殊カードを自分で決められます",
            "タッチでもFire TVのリモコンでも遊べて自動保存。広告、アカウント、インターネットは不要",
        ],
        "keywords": "クレイジーエイト, カードゲーム, トランプ, 特殊カード, ツアー, 4人, コンピューター対戦, オフライン, 家族, Fire TV",
        "intro": "カードゲーム「クレイジーエイト」でツアーに出かけましょう。港から森と砂漠を通って夜の街まで、24のテーブルで星を集めます。ライバルも、手札の枚数も、特殊カードもテーブルごとに違います。同じマークか同じ数字のカードを出し、8で次のマークを選び、Pip、Bruno、Lunaたちより先に手札をなくしましょう。",
        "inside": "内容",
        "items": [
            "順番に開く24のツアーテーブル。それぞれ星は最大3個",
            "8人のライバル: 出せるカードを何でも出す人、大きいカードから出す人、特殊カードをここぞという時まで取っておく人",
            "印でひと目でわかる特殊カード: 2(2枚引く、加算あり)、Q(1回休み)、A(逆回り)、7(手札の交換)",
            "特殊カードは少しずつ増え、始める前にテーブルごとのルールを説明します",
            "自由テーブル: 2・3・4人、50・100・150点、手札5・7・9枚、特殊カードは自由に組み合わせ可能。なしにすれば定番ルール",
            "4つの風景、ヒントボタン、選べる4色のトランプ",
            "タッチとFire TVのリモコンに対応",
            "英語・フランス語・ドイツ語・スペイン語・イタリア語・ポルトガル語・日本語に対応",
            "一度の購入だけ。広告なし、アプリ内課金なし、アカウントなし",
        ],
        "outro": "このアプリは個人情報を収集・共有せず、完全にオフラインで動作します。",
    },
}

for lang in LANGS:
    d = T[lang]
    title = json.load(open(os.path.join(I18N, lang + ".json"), encoding="utf-8"))["app_title"]
    assert len(title) <= 30, (lang, len(title))
    assert len(d["short"]) <= 80, (lang, len(d["short"]))
    assert len(d["bullets"]) == 5
    lines = [f"# {d['head']}", "",
             "Package id: com.marcdooo.crazyeights. Price: $0.99 (paid upfront).", ""]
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
