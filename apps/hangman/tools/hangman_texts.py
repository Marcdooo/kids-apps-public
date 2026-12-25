# -*- coding: utf-8 -*-
"""All texts of the app in seven languages (the "Our apps" and rate texts come from the repo tools)."""
import os, sys

LANGS = ["en", "fr", "de", "es", "it", "pt", "ja"]

# texts that every app of this repo has in the same words (copied from the Lie Detector app)
_SHARED = ["settings", "how_title", "reset_title", "reset_button", "reset_confirm_title",
           "cancel", "ok", "language", "privacy_title"]

_ROWS = {
 "app_title": ("Hangman: Balloon Word Game", "Pendu Ballons : Jeu de mots", "Galgenmännchen: Ballonspiel", "Ahorcado: Juego de Globos", "Impiccato: Parole e Palloncini", "Forca: Jogo dos Balões", "ハングマン：ふうせん ことばあそび"),
 "play_solo": ("1 Player", "1 joueur", "1 Spieler", "1 jugador", "1 giocatore", "1 jogador", "ひとりで"),
 "play_duo": ("2 Players", "2 joueurs", "2 Spieler", "2 jugadores", "2 giocatori", "2 jogadores", "ふたりで"),
 "topic_title": ("Choose a topic", "Choisis un thème", "Wähle ein Thema", "Elige un tema", "Scegli un tema", "Escolha um tema", "テーマを えらんでね"),
 "cat_animals": ("Animals", "Animaux", "Tiere", "Animales", "Animali", "Animais", "どうぶつ"),
 "cat_food": ("Food", "Nourriture", "Essen", "Comida", "Cibo", "Comida", "たべもの"),
 "cat_nature": ("Nature", "Nature", "Natur", "Naturaleza", "Natura", "Natureza", "しぜん"),
 "cat_home": ("Home", "Maison", "Zuhause", "Hogar", "Casa", "Casa", "いえ"),
 "cat_sports": ("Sports", "Sports", "Sport", "Deportes", "Sport", "Esportes", "スポーツ"),
 "cat_travel": ("Travel", "Voyage", "Reisen", "Viajes", "Viaggi", "Viagens", "りょこう"),
 "cat_everyday": ("Everyday", "Courants", "Alltag", "Cotidianas", "Comuni", "Comuns", "ふつうの ことば"),
 "cat_mix": ("All mixed", "Tout", "Alles", "Todo", "Tutto", "Tudo", "ぜんぶ"),
 "hint": ("Hint", "Indice", "Tipp", "Pista", "Aiuto", "Dica", "ヒント"),
 "next": ("Next word", "Mot suivant", "Nächstes Wort", "Siguiente palabra", "Parola successiva", "Próxima palavra", "つぎの ことば"),
 "next_round": ("Next round", "Manche suivante", "Nächste Runde", "Siguiente ronda", "Round successivo", "Próxima rodada", "つぎの ラウンド"),
 "win": ("You got it!", "Bravo, trouvé !", "Geschafft!", "¡Lo lograste!", "Ce l’hai fatta!", "Você acertou!", "せいかい！"),
 "lose": ("No more balloons!", "Plus de ballons !", "Keine Ballons mehr!", "¡Sin globos!", "Niente più palloncini!", "Acabaram os balões!", "ふうせんが なくなった！"),
 "word_was": ("The word was {word}", "Le mot était {word}", "Das Wort war {word}", "La palabra era {word}", "La parola era {word}", "A palavra era {word}", "こたえは {word}"),
 "player": ("Player {n}", "Joueur {n}", "Spieler {n}", "Jugador {n}", "Giocatore {n}", "Jogador {n}", "プレイヤー{n}"),
 "secret_title": ("{name}: type a secret word", "{name} : tape un mot secret", "{name}: Tippe ein geheimes Wort", "{name}: escribe una palabra secreta", "{name}: scrivi una parola segreta", "{name}: digite uma palavra secreta", "{name}：ひみつの ことばを いれてね"),
 "pass_title": ("Pass the device to {name}", "Passe l’appareil à {name}", "Gib das Gerät an {name}", "Pasa el dispositivo a {name}", "Passa il dispositivo a {name}", "Passe o aparelho para {name}", "{name}に わたしてね"),
 "pass_text": ("Get ready to guess the secret word. No peeking!", "Prépare-toi à deviner le mot secret. Pas de triche !", "Mach dich bereit, das geheime Wort zu erraten. Nicht schummeln!", "Prepárate para adivinar la palabra secreta. ¡Sin mirar!", "Preparati a indovinare la parola segreta. Niente sbirciatine!", "Prepare-se para adivinhar a palavra secreta. Sem espiar!", "ひみつの ことばを あてよう。のぞいちゃ だめ！"),
 "start": ("Start", "Commencer", "Los", "Empezar", "Inizia", "Começar", "スタート"),
 "score_line": ("{a}: {x}   {b}: {y}",) * 7,
 "stats_line": ("Words won: {wins}   Best streak: {best}", "Mots trouvés : {wins}   Meilleure série : {best}", "Gelöste Wörter: {wins}   Beste Serie: {best}", "Palabras acertadas: {wins}   Mejor racha: {best}", "Parole indovinate: {wins}   Serie migliore: {best}", "Palavras acertadas: {wins}   Melhor sequência: {best}", "せいかい：{wins}   れんぞく きろく：{best}"),
 "streak": ("Streak: {n}", "Série : {n}", "Serie: {n}", "Racha: {n}", "Serie: {n}", "Sequência: {n}", "れんぞく：{n}"),
 "delete": ("Delete", "Effacer", "Löschen", "Borrar", "Cancella", "Apagar", "けす"),
 "menu": ("Menu", "Menu", "Menü", "Menú", "Menu", "Menu", "メニュー"),
 "how_text": (
  "Guess the secret word before all 7 balloons pop. Press a letter: if it is in the word, it appears in its box; if not, a balloon pops. Press Hint to show one letter; it costs a balloon, and it is not possible on the last balloon. Choose a topic on the first screen: animals, food, nature, home, sports, travel, everyday words, or everything mixed. 2 Players: the first player types a secret word (3 to 12 letters) and passes the device on, then the second player guesses. In every round the players swap roles, and whoever wins the round scores a point. With a keyboard you can type the letters directly. With the Fire TV remote, use the arrow keys to move over the letters and press select to choose one.",
  "Devine le mot secret avant que les 7 ballons n’éclatent. Appuie sur une lettre : si elle est dans le mot, elle apparaît dans sa case ; sinon, un ballon éclate. Le bouton Indice montre une lettre ; il coûte un ballon et n’est pas possible sur le dernier. Choisis un thème sur le premier écran : animaux, nourriture, nature, maison, sports, voyage, mots courants ou tout mélangé. 2 joueurs : le premier joueur tape un mot secret (de 3 à 12 lettres) et passe l’appareil, puis le second joueur devine. À chaque manche, les joueurs échangent leurs rôles, et celui qui gagne la manche marque un point. Avec un clavier, tu peux taper les lettres directement. Avec la télécommande Fire TV, les flèches se déplacent sur les lettres et OK en choisit une.",
  "Errate das geheime Wort, bevor alle 7 Ballons platzen. Tippe auf einen Buchstaben: Ist er im Wort, erscheint er in seinem Feld; wenn nicht, platzt ein Ballon. Der Knopf Tipp zeigt einen Buchstaben; er kostet einen Ballon und geht beim letzten Ballon nicht. Wähle auf dem ersten Bildschirm ein Thema: Tiere, Essen, Natur, Zuhause, Sport, Reisen, Alltagswörter oder alles gemischt. 2 Spieler: Der erste Spieler tippt ein geheimes Wort (3 bis 12 Buchstaben) und gibt das Gerät weiter, dann rät der zweite. In jeder Runde tauschen die Spieler die Rollen, und wer die Runde gewinnt, bekommt einen Punkt. Mit einer Tastatur kannst du die Buchstaben direkt tippen. Mit der Fire-TV-Fernbedienung bewegst du dich mit den Pfeiltasten über die Buchstaben und wählst mit Auswahl einen aus.",
  "Adivina la palabra secreta antes de que revienten los 7 globos. Pulsa una letra: si está en la palabra, aparece en su casilla; si no, revienta un globo. El botón Pista muestra una letra; cuesta un globo y no se puede usar con el último. Elige un tema en la primera pantalla: animales, comida, naturaleza, hogar, deportes, viajes, palabras cotidianas o todo mezclado. 2 jugadores: el primer jugador escribe una palabra secreta (de 3 a 12 letras) y pasa el dispositivo; después adivina el segundo. En cada ronda los jugadores cambian de papel, y quien gana la ronda suma un punto. Con un teclado puedes escribir las letras directamente. Con el mando de Fire TV, las flechas se mueven por las letras y seleccionar elige una.",
  "Indovina la parola segreta prima che scoppino tutti e 7 i palloncini. Tocca una lettera: se è nella parola, appare nella sua casella; altrimenti scoppia un palloncino. Il tasto Aiuto mostra una lettera; costa un palloncino e non si può usare con l’ultimo. Scegli un tema nella prima schermata: animali, cibo, natura, casa, sport, viaggi, parole comuni o tutto mescolato. 2 giocatori: il primo giocatore scrive una parola segreta (da 3 a 12 lettere) e passa il dispositivo, poi indovina il secondo. A ogni round i giocatori si scambiano i ruoli, e chi vince il round ottiene un punto. Con una tastiera puoi scrivere le lettere direttamente. Con il telecomando Fire TV, le frecce si spostano sulle lettere e seleziona ne sceglie una.",
  "Adivinhe a palavra secreta antes que os 7 balões estourem. Toque em uma letra: se ela estiver na palavra, aparece na sua casinha; se não, um balão estoura. O botão Dica mostra uma letra; custa um balão e não é possível no último. Escolha um tema na primeira tela: animais, comida, natureza, casa, esportes, viagens, palavras comuns ou tudo misturado. 2 jogadores: o primeiro jogador digita uma palavra secreta (de 3 a 12 letras) e passa o aparelho; depois o segundo adivinha. A cada rodada os jogadores trocam de papel, e quem vence a rodada ganha um ponto. Com um teclado você pode digitar as letras diretamente. Com o controle da Fire TV, as setas se movem pelas letras e selecionar escolhe uma.",
  "7つの ふうせんが ぜんぶ われる まえに、ひみつの ことばを あてよう。もじを おして、ことばに あれば その マスに でて、なければ ふうせんが ひとつ われます。「ヒント」は もじを ひとつ みせますが、ふうせんを ひとつ つかい、さいごの ひとつの ときは つかえません。さいしょの がめんで テーマを えらびます：どうぶつ、たべもの、しぜん、いえ、スポーツ、りょこう、ふつうの ことば、ぜんぶ。「ふたりで」では、ひとりめが ひみつの ことば（3〜12もじ）を いれて きかいを わたし、ふたりめが あてます。ラウンドごとに やくわりを こうたいし、かった ほうが 1てん もらいます。キーボードなら もじを そのまま うてます。Fire TVの リモコンでは、やじるしで もじの うえを うごき、けっていで えらびます。"),
 "reset_text": ("Resets your statistics and the chosen topic.", "Remet à zéro tes statistiques et le thème choisi.", "Setzt deine Statistik und das gewählte Thema zurück.", "Restablece tus estadísticas y el tema elegido.", "Reimposta le tue statistiche e il tema scelto.", "Redefine suas estatísticas e o tema escolhido.", "きろくと えらんだ テーマを もとに もどします。"),
 "reset_confirm_text": ("Your statistics will be reset.", "Tes statistiques seront réinitialisées.", "Deine Statistik wird zurückgesetzt.", "Tus estadísticas se restablecerán.", "Le tue statistiche verranno reimpostate.", "Suas estatísticas serão redefinidas.", "きろくが もとに もどります。"),
 "privacy_text": ("This app does not collect or share any data. It needs no internet and shows no ads.", "Cette application ne collecte et ne partage aucune donnée. Elle n'a pas besoin d'internet et n'affiche aucune publicité.", "Diese App sammelt und teilt keine Daten. Sie braucht kein Internet und zeigt keine Werbung.", "Esta aplicación no recopila ni comparte datos. No necesita internet y no muestra anuncios.", "Questa app non raccoglie né condivide dati. Non richiede internet e non mostra pubblicità.", "Este app não coleta nem compartilha dados. Não precisa de internet e não mostra anúncios.", "このアプリは データを あつめたり きょうゆう したりしません。インターネットは いらず、こうこくも ありません。"),
}

T = {lang: {} for lang in LANGS}
for key, values in _ROWS.items():
    assert len(values) == len(LANGS), key
    for lang, value in zip(LANGS, values):
        T[lang][key] = value

# shared texts from the Lie Detector app (same folder level in the repo)
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "liedetector", "tools"))
from lie_texts import T as _LIE
for lang in LANGS:
    for key in _SHARED:
        T[lang][key] = _LIE[lang][key]
