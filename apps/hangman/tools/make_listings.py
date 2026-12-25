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
  "short": "Guess the word before the balloons pop. 1 or 2 players, 7 languages. No ads.",
  "bullets": [
   "The classic word guessing game in a friendly version: every wrong letter pops one of 7 balloons, nobody gets hurt",
   "6 topics (animals, food, nature, home, sports, travel), everyday words, or everything mixed: about 940 words",
   "2 players: one types a secret word and passes the device, the other guesses. Swap roles every round",
   "Hints, a streak counter and big colorful letters. Play with touch, a keyboard or a Fire TV remote",
   "7 languages, no ads, no internet, no data collected. Pay once"
  ],
  "keywords": "hangman, word game, word guess, letters, balloons, spelling, vocabulary, two player, kids, family, offline, Fire TV",
  "intro": "Hangman: Balloon Word Game is the classic word guessing game with a friendly look. A child holds seven balloons. Pick a letter: if it is in the secret word, it appears in its box; if not, one balloon pops. Find the whole word before the last balloon is gone! Choose a topic (animals, food, nature, home, sports or travel), play with everyday words, or mix everything: there are about 940 words in every language. Stuck? The Hint button shows one letter for the price of a balloon. Two players can play on one device: the first player types a secret word, passes the device on, and the second player tries to guess it. The roles swap every round and the score is kept for you. The app counts the words you won and your best streak. Big colorful letter keys are easy to hit with small fingers, and a real keyboard or a Fire TV remote works too.",
  "inside": "What is inside",
  "items": [
   "One player: a random word from the topic you choose",
   "Two players: type a secret word, pass the device, guess, swap roles, with a score",
   "About 940 words per language: 6 topics with 24 words each and 800 everyday words",
   "Seven balloons, a hint button, a streak counter and a best-streak record",
   "Big letter keys, a physical keyboard, and Fire TV remote support (arrows move, select picks)",
   "Seven languages with the right letters for each: English, French, German, Spanish, Italian, Portuguese and Japanese",
   "Your statistics are remembered on the device"
  ],
  "outro": "The app does not collect or share any personal data and works completely offline. It shows no ads and has no in-app purchases."
 },
 "fr": {
  "head": "Store listing: Français",
  "short": "Devine le mot avant que les ballons n’éclatent. 1 ou 2 joueurs. Sans pub.",
  "bullets": [
   "Le jeu du pendu en version douce : chaque erreur fait éclater un des 7 ballons, personne n’est pendu",
   "6 thèmes (animaux, nourriture, nature, maison, sports, voyage), mots courants ou tout mélangé : près de 940 mots",
   "2 joueurs : l’un tape un mot secret et passe l’appareil, l’autre devine. On échange les rôles à chaque manche",
   "Indices, série de victoires et grosses lettres colorées. Au toucher, au clavier ou à la télécommande Fire TV",
   "7 langues, sans pub, sans internet, aucune donnée collectée. On paie une fois"
  ],
  "keywords": "pendu, jeu de mots, deviner le mot, lettres, ballons, orthographe, vocabulaire, deux joueurs, enfants, famille, hors ligne, Fire TV",
  "intro": "Pendu Ballons : Jeu de mots est le jeu du pendu dans une version douce et colorée. Un enfant tient sept ballons. Choisis une lettre : si elle est dans le mot secret, elle apparaît dans sa case ; sinon, un ballon éclate. Trouve tout le mot avant que le dernier ballon ne disparaisse ! Choisis un thème (animaux, nourriture, nature, maison, sports ou voyage), joue avec des mots courants ou mélange tout : il y a près de 940 mots dans chaque langue. Un blocage ? Le bouton Indice montre une lettre en échange d’un ballon. À deux, on joue sur le même appareil : le premier joueur tape un mot secret, passe l’appareil, et le second essaie de le deviner. Les rôles changent à chaque manche et le score est tenu pour vous. L’appli compte les mots trouvés et ta meilleure série. De grosses touches colorées sont faciles à viser pour les petits doigts, et un vrai clavier ou une télécommande Fire TV fonctionnent aussi.",
  "inside": "Au programme",
  "items": [
   "Un joueur : un mot au hasard dans le thème choisi",
   "Deux joueurs : tape un mot secret, passe l’appareil, devine, échange les rôles, avec un score",
   "Près de 940 mots par langue : 6 thèmes de 24 mots et 800 mots courants",
   "Sept ballons, un bouton Indice, une série en cours et un record de série",
   "Grosses touches, clavier physique et télécommande Fire TV (les flèches déplacent, OK choisit)",
   "Sept langues avec les bonnes lettres pour chacune : anglais, français, allemand, espagnol, italien, portugais et japonais",
   "Tes statistiques sont mémorisées sur l’appareil"
  ],
  "outro": "L’application ne collecte ni ne partage aucune donnée personnelle et fonctionne entièrement hors ligne. Elle n’affiche aucune publicité et n’a pas d’achats intégrés."
 },
 "de": {
  "head": "Store listing: Deutsch",
  "short": "Errate das Wort, bevor die Ballons platzen. 1 oder 2 Spieler. Keine Werbung.",
  "bullets": [
   "Das klassische Galgenmännchen, aber freundlich: Jeder Fehler lässt einen von 7 Ballons platzen",
   "6 Themen (Tiere, Essen, Natur, Zuhause, Sport, Reisen), Alltagswörter oder alles gemischt: rund 940 Wörter",
   "2 Spieler: Einer tippt ein geheimes Wort und gibt das Gerät weiter, der andere rät. Jede Runde Rollentausch",
   "Tipps, Serienzähler und große bunte Buchstaben. Mit Touch, Tastatur oder Fire-TV-Fernbedienung",
   "7 Sprachen, keine Werbung, kein Internet, keine Daten. Einmal zahlen"
  ],
  "keywords": "Galgenmännchen, Wortspiel, Wörter raten, Buchstaben, Ballons, Rechtschreibung, Wortschatz, zwei Spieler, Kinder, Familie, offline, Fire TV",
  "intro": "Galgenmännchen: Ballonspiel ist das klassische Wörterraten in einer freundlichen Version. Ein Kind hält sieben Ballons. Wähle einen Buchstaben: Kommt er im geheimen Wort vor, erscheint er in seinem Feld; wenn nicht, platzt ein Ballon. Finde das ganze Wort, bevor der letzte Ballon weg ist! Wähle ein Thema (Tiere, Essen, Natur, Zuhause, Sport oder Reisen), spiele mit Alltagswörtern oder mische alles: In jeder Sprache gibt es rund 940 Wörter. Du kommst nicht weiter? Der Knopf Tipp zeigt einen Buchstaben, dafür platzt ein Ballon. Zu zweit spielt ihr auf einem Gerät: Der erste Spieler tippt ein geheimes Wort, gibt das Gerät weiter, und der zweite versucht es zu erraten. Die Rollen wechseln jede Runde, und der Punktestand wird für euch geführt. Die App zählt die gelösten Wörter und deine beste Serie. Große bunte Buchstabentasten sind leicht zu treffen, auch für kleine Finger, und eine echte Tastatur oder eine Fire-TV-Fernbedienung funktionieren ebenfalls.",
  "inside": "Das ist drin",
  "items": [
   "Ein Spieler: ein zufälliges Wort aus dem gewählten Thema",
   "Zwei Spieler: geheimes Wort tippen, Gerät weitergeben, raten, Rollen tauschen, mit Punktestand",
   "Rund 940 Wörter pro Sprache: 6 Themen mit je 24 Wörtern und 800 Alltagswörter",
   "Sieben Ballons, ein Tipp-Knopf, ein Serienzähler und ein Rekord für die beste Serie",
   "Große Buchstabentasten, echte Tastatur und Fire-TV-Fernbedienung (Pfeiltasten bewegen, Auswahl wählt)",
   "Sieben Sprachen mit den passenden Buchstaben: Englisch, Französisch, Deutsch, Spanisch, Italienisch, Portugiesisch und Japanisch",
   "Deine Statistik wird auf dem Gerät gespeichert"
  ],
  "outro": "Die App sammelt und teilt keine persönlichen Daten und funktioniert komplett offline. Sie zeigt keine Werbung und hat keine In-App-Käufe."
 },
 "es": {
  "head": "Store listing: Español",
  "short": "Adivina la palabra antes de que estallen los globos. 1 o 2 jugadores.",
  "bullets": [
   "El clásico ahorcado en versión amable: cada error revienta uno de 7 globos y nadie sufre",
   "6 temas (animales, comida, naturaleza, hogar, deportes, viajes), palabras cotidianas o todo mezclado: unas 940 palabras",
   "2 jugadores: uno escribe una palabra secreta y pasa el dispositivo; el otro adivina. Se cambian los papeles cada ronda",
   "Pistas, contador de racha y letras grandes de colores. Con pantalla táctil, teclado o mando de Fire TV",
   "7 idiomas, sin anuncios, sin internet, sin recopilar datos. Se paga una vez"
  ],
  "keywords": "ahorcado, juego de palabras, adivinar palabras, letras, globos, ortografía, vocabulario, dos jugadores, niños, familia, sin conexión, Fire TV",
  "intro": "Ahorcado: Juego de Globos es el clásico juego de adivinar palabras en una versión amable. Un niño sostiene siete globos. Elige una letra: si está en la palabra secreta, aparece en su casilla; si no, revienta un globo. ¡Encuentra la palabra completa antes de que desaparezca el último globo! Elige un tema (animales, comida, naturaleza, hogar, deportes o viajes), juega con palabras cotidianas o mezcla todo: hay unas 940 palabras en cada idioma. ¿Atascado? El botón Pista muestra una letra a cambio de un globo. Dos jugadores pueden jugar en un solo dispositivo: el primero escribe una palabra secreta, pasa el dispositivo y el segundo intenta adivinarla. Los papeles cambian en cada ronda y la puntuación se anota por ti. La aplicación cuenta las palabras acertadas y tu mejor racha. Las teclas grandes y coloridas son fáciles de pulsar para dedos pequeños, y también funcionan un teclado real o un mando de Fire TV.",
  "inside": "Qué incluye",
  "items": [
   "Un jugador: una palabra al azar del tema elegido",
   "Dos jugadores: escribir una palabra secreta, pasar el dispositivo, adivinar y cambiar de papel, con marcador",
   "Unas 940 palabras por idioma: 6 temas de 24 palabras y 800 palabras cotidianas",
   "Siete globos, un botón de pista, un contador de racha y un récord de mejor racha",
   "Teclas grandes, teclado físico y mando de Fire TV (las flechas mueven, seleccionar elige)",
   "Siete idiomas con las letras de cada uno: inglés, francés, alemán, español, italiano, portugués y japonés",
   "Tus estadísticas se guardan en el dispositivo"
  ],
  "outro": "La aplicación no recopila ni comparte datos personales y funciona totalmente sin conexión. No muestra anuncios y no tiene compras integradas."
 },
 "it": {
  "head": "Store listing: Italiano",
  "short": "Indovina la parola prima che i palloncini scoppino. 1 o 2 giocatori.",
  "bullets": [
   "L’impiccato in versione gentile: ogni errore fa scoppiare uno dei 7 palloncini e nessuno si fa male",
   "6 temi (animali, cibo, natura, casa, sport, viaggi), parole comuni o tutto mescolato: circa 940 parole",
   "2 giocatori: uno scrive una parola segreta e passa il dispositivo, l’altro indovina. Ruoli scambiati a ogni round",
   "Aiuti, contatore di serie e grandi lettere colorate. Con touch, tastiera o telecomando Fire TV",
   "7 lingue, senza pubblicità, senza internet, nessun dato raccolto. Si paga una volta"
  ],
  "keywords": "impiccato, gioco di parole, indovina la parola, lettere, palloncini, ortografia, vocabolario, due giocatori, bambini, famiglia, offline, Fire TV",
  "intro": "Impiccato: Parole e Palloncini è il classico gioco di indovinare le parole in una versione gentile. Un bambino tiene sette palloncini. Scegli una lettera: se è nella parola segreta, appare nella sua casella; altrimenti scoppia un palloncino. Trova l’intera parola prima che sparisca l’ultimo palloncino! Scegli un tema (animali, cibo, natura, casa, sport o viaggi), gioca con parole comuni o mescola tutto: in ogni lingua ci sono circa 940 parole. Sei bloccato? Il tasto Aiuto mostra una lettera al prezzo di un palloncino. In due si gioca su un solo dispositivo: il primo giocatore scrive una parola segreta, passa il dispositivo e il secondo prova a indovinarla. I ruoli si scambiano a ogni round e il punteggio viene tenuto per voi. L’app conta le parole indovinate e la tua serie migliore. I grandi tasti colorati sono facili da premere anche con le dita piccole, e funzionano anche una vera tastiera o un telecomando Fire TV.",
  "inside": "Cosa contiene",
  "items": [
   "Un giocatore: una parola a caso dal tema scelto",
   "Due giocatori: scrivi una parola segreta, passa il dispositivo, indovina, scambia i ruoli, con punteggio",
   "Circa 940 parole per lingua: 6 temi da 24 parole e 800 parole comuni",
   "Sette palloncini, un tasto Aiuto, un contatore di serie e un record della serie migliore",
   "Grandi tasti con le lettere, tastiera fisica e telecomando Fire TV (le frecce spostano, seleziona sceglie)",
   "Sette lingue con le lettere giuste per ciascuna: inglese, francese, tedesco, spagnolo, italiano, portoghese e giapponese",
   "Le tue statistiche vengono ricordate sul dispositivo"
  ],
  "outro": "L’app non raccoglie né condivide dati personali e funziona completamente offline. Non mostra pubblicità e non ha acquisti in-app."
 },
 "pt": {
  "head": "Store listing: Português",
  "short": "Adivinhe a palavra antes que os balões estourem. 1 ou 2 jogadores. Sem anúncios.",
  "bullets": [
   "A forca em versão amigável: cada erro estoura um dos 7 balões e ninguém se machuca",
   "6 temas (animais, comida, natureza, casa, esportes, viagens), palavras comuns ou tudo misturado: cerca de 940 palavras",
   "2 jogadores: um digita uma palavra secreta e passa o aparelho; o outro adivinha. Os papéis trocam a cada rodada",
   "Dicas, contador de sequência e letras grandes e coloridas. Com toque, teclado ou controle da Fire TV",
   "7 idiomas, sem anúncios, sem internet, sem coletar dados. Pague uma vez"
  ],
  "keywords": "forca, jogo de palavras, adivinhar palavras, letras, balões, ortografia, vocabulário, dois jogadores, crianças, família, offline, Fire TV",
  "intro": "Forca: Jogo dos Balões é o clássico jogo de adivinhar palavras em uma versão amigável. Uma criança segura sete balões. Escolha uma letra: se ela estiver na palavra secreta, aparece na sua casinha; se não, um balão estoura. Descubra a palavra inteira antes que o último balão desapareça! Escolha um tema (animais, comida, natureza, casa, esportes ou viagens), jogue com palavras comuns ou misture tudo: há cerca de 940 palavras em cada idioma. Travou? O botão Dica mostra uma letra pelo preço de um balão. Dois jogadores podem jogar em um só aparelho: o primeiro digita uma palavra secreta, passa o aparelho e o segundo tenta adivinhar. Os papéis trocam a cada rodada e a pontuação é anotada para vocês. O app conta as palavras acertadas e a sua melhor sequência. As teclas grandes e coloridas são fáceis de tocar com dedinhos, e um teclado de verdade ou um controle da Fire TV também funcionam.",
  "inside": "O que tem dentro",
  "items": [
   "Um jogador: uma palavra aleatória do tema escolhido",
   "Dois jogadores: digitar uma palavra secreta, passar o aparelho, adivinhar e trocar de papel, com placar",
   "Cerca de 940 palavras por idioma: 6 temas com 24 palavras e 800 palavras comuns",
   "Sete balões, um botão de dica, um contador de sequência e um recorde de melhor sequência",
   "Teclas grandes, teclado físico e controle da Fire TV (as setas movem, selecionar escolhe)",
   "Sete idiomas com as letras certas de cada um: inglês, francês, alemão, espanhol, italiano, português e japonês",
   "Suas estatísticas ficam guardadas no aparelho"
  ],
  "outro": "O app não coleta nem compartilha dados pessoais e funciona totalmente offline. Não mostra anúncios e não tem compras no app."
 },
 "ja": {
  "head": "Store listing: 日本語",
  "short": "ふうせんが われる まえに ことばを あてよう。1〜2にん。広告なし。",
  "bullets": [
   "まちがえると 7この ふうせんが ひとつずつ われる、やさしい ハングマン。だれも こまりません",
   "6つの テーマ（どうぶつ、たべもの、しぜん、いえ、スポーツ、りょこう）、ふつうの ことば、ぜんぶ まぜ：やく940ご",
   "ふたりで あそべる：ひとりが ひみつの ことばを いれて わたし、もうひとりが あてる。ラウンドごとに こうたい",
   "ヒント、れんぞく きろく、おおきな カラフルな もじ。タッチ、キーボード、Fire TVの リモコンに たいおう",
   "7つの げんご、広告なし、通信なし、データ収集なし。買い切り"
  ],
  "keywords": "ハングマン, ことばあそび, ことば あて, もじ, ふうせん, たんご, ボキャブラリー, ふたりで, 子ども, 家族, オフライン, Fire TV",
  "intro": "「ハングマン：ふうせん ことばあそび」は、ことばを あてる クラシックな ゲームを やさしく した バージョンです。こどもが 7この ふうせんを もっています。もじを えらんで、ひみつの ことばに あれば その マスに でて、なければ ふうせんが ひとつ われます。さいごの ふうせんが きえる まえに、ことばを ぜんぶ あてよう！テーマ（どうぶつ、たべもの、しぜん、いえ、スポーツ、りょこう）を えらんだり、ふつうの ことばで あそんだり、ぜんぶ まぜたり できます。ことばは どの げんごでも やく940ご あります。こまったら「ヒント」ボタン。ふうせん ひとつと ひきかえに、もじを ひとつ おしえてくれます。ふたりなら ひとつの たんまつで あそべます：ひとりめが ひみつの ことばを いれて たんまつを わたし、ふたりめが あてます。ラウンドごとに やくわりが かわり、とくてんは じどうで きろくされます。かった ことばの かずと さいこうの れんぞくも かぞえます。おおきな カラフルな キーは ちいさな ゆびでも おしやすく、キーボードや Fire TVの リモコンでも あそべます。",
  "inside": "ないよう",
  "items": [
   "ひとりで：えらんだ テーマから ランダムな ことば",
   "ふたりで：ひみつの ことばを いれて、わたして、あてて、こうたい。とくてんつき",
   "げんごごとに やく940ご：6つの テーマ（24ごずつ）と ふつうの ことば800ご",
   "7この ふうせん、ヒントボタン、れんぞくの カウンター、さいこうきろく",
   "おおきな もじキー、キーボード、Fire TVの リモコン（やじるしで うごき、けっていで えらぶ）",
   "7つの げんご、それぞれの もじに たいおう：えいご、フランスご、ドイツご、スペインご、イタリアご、ポルトガルご、にほんご",
   "きろくは たんまつに ほぞんされます"
  ],
  "outro": "このアプリは 個人データを 収集も 共有も せず、完全に オフラインで うごきます。広告は ありません。アプリ内課金も ありません。"
 },
}

for lang in LANGS:
    d = T[lang]
    title = json.load(open(os.path.join(I18N, lang + ".json"), encoding="utf-8"))["app_title"]
    assert len(title) <= 30, (lang, len(title))
    assert len(d["short"]) <= 80, (lang, len(d["short"]))
    assert len(d["bullets"]) == 5
    assert all(len(b) <= 120 for b in d["bullets"]), (lang, [len(b) for b in d["bullets"]])
    lines = [f"# {d['head']}", "",
             "Package id: com.marcdooo.hangman. Price: $0.99 (paid upfront).", ""]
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
