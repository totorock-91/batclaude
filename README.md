# batclaude

« Ouvrir Claude Code ici » dans le menu contextuel du gestionnaire de
fichiers : un clic droit sur un dossier — ou **Ctrl + Meta + C** dans Dolphin —
ouvre un terminal dans ce dossier et y lance `claude`.

C'est tout ce que fait ce projet. Il n'y a ni service, ni démon, ni fenêtre à
lui : un script et une entrée de menu.

## Où ça marche

| système | menu | raccourci | terminal par défaut | vérifié |
|---|---|---|---|---|
| Bazzite KDE (Plasma 6.8, Dolphin 26.08 et 26.12) | Dolphin | Ctrl+Meta+C | Konsole | oui, à l'écran avec Dolphin 26.08 ; avec 26.12, vrais Dolphin et Konsole sur un écran virtuel |
| Kubuntu 26.10 (Dolphin 26.08) | Dolphin | Ctrl+Meta+C | Konsole | en conteneur : vrais Dolphin et Konsole sur un écran virtuel |
| Kubuntu 26.04 LTS (Dolphin 25.12) | Dolphin | non | Konsole | en conteneur, scripts seuls |
| Kubuntu 24.04 LTS (Plasma 5.27, Dolphin 23.08) | Dolphin | non | Konsole | en conteneur, scripts seuls |
| Ubuntu 24.04, 26.04, 26.10 (GNOME) | Nautilus → Scripts | non | Ptyxis, sinon gnome-terminal | en conteneur, scripts seuls ; sur 26.10, vrais Nautilus et terminaux sur un écran virtuel |
| Bazzite GNOME | Nautilus → Scripts | non | Ptyxis | non |

« En conteneur, scripts seuls » : l'installation, la désinstallation et la
commande lancée ont été jouées dans des conteneurs Ubuntu 24.04, 26.04 et
26.10 (et la branche de développement de la future 27.04), avec de faux
terminaux qui enregistrent ce qu'ils reçoivent ; aucune fenêtre ne s'y ouvre.
Sur Ubuntu 26.10, les paquets d'Ubuntu ont en plus tourné sur un écran virtuel
(Xvfb), pilotés par une souris et un clavier simulés : le clic droit dans
Dolphin et dans Nautilus, l'entrée de menu, le raccourci, puis la vraie Konsole,
le vrai Ptyxis et les autres terminaux, qui ouvrent `claude` dans le bon
dossier. Sur Bazzite, Dolphin 26.12 et Konsole ont été pilotés de même, sous un
KWin Wayland sans écran. Ce n'est pas une session de bureau complète : ni
Plasma, ni GNOME Shell.

Le raccourci demande Dolphin 26.04 ou plus récent, compilé avec KIO 6.24 ou
plus ; ailleurs, l'entrée de menu marche seule.

**Il faut :** `bash` et Claude Code. `python3` est facultatif (il est présent
d'office sur Ubuntu et Bazzite) : sans lui, le raccourci Dolphin ne peut pas
être posé, le reste marche.

## Installer

```sh
git clone https://github.com/totorock-91/batclaude.git
cd batclaude
./install.sh
```

Ou, sans git, avec l'archive de la dernière
[release](https://github.com/totorock-91/batclaude/releases/latest) : l'extraire,
puis `./install.sh` dans son dossier.

Les options :

```sh
./install.sh                          # entrée sur les dossiers + raccourci Ctrl+Meta+C
./install.sh --with-files             # KDE : + entrée sur les fichiers (ouvre leur dossier)
./install.sh --without-files          # enlever cette entrée-là
./install.sh --shortcut 'Ctrl+Alt+Y'  # un autre raccourci
./install.sh --shortcut none          # retirer le raccourci
./install.sh --no-shortcut            # ne pas toucher aux raccourcis de Dolphin
```

Depuis un zip, si l'outil de décompression a perdu les droits d'exécution
(« Permission non accordée »), `bash install.sh` fait la même chose. Garder le
dossier `batclaude` : c'est lui qui porte `uninstall.sh`.

**Mettre à jour :** `git pull` puis `./install.sh` (ou l'archive de la nouvelle
release, et son `./install.sh`), Dolphin fermé. Les réglages, le raccourci et
l'entrée sur les fichiers restent comme ils sont, tant qu'aucune option ne dit
autre chose.

**Venant de totoclaude** (le nom du projet jusqu'à 1.1.2) : lancer d'abord
le `./uninstall.sh` de totoclaude, Dolphin fermé, puis `./install.sh` ici. Les
réglages se récupèrent avec `mv ~/.config/totoclaude ~/.config/batclaude`.

L'installateur regarde ce qui est présent : l'entrée KDE n'est posée que si
Dolphin ou Plasma est là, l'entrée Nautilus que si Nautilus est là, les deux si
les deux le sont. Sans aucun des deux, seule la commande `claude-here` est
installée.

Rien n'est écrit hors de `$HOME`, et rien ne demande `root` ; `sudo
./install.sh` est même refusé, puisque tout partirait dans le dossier de root
(`sudo ./uninstall.sh` aussi, depuis 2.1.3) :

| ce qui est posé | où |
|---|---|
| le lanceur | `~/.local/bin/claude-here` |
| l'entrée de menu KDE | `~/.local/share/kio/servicemenus/batclaude-open-here.desktop` |
| l'entrée KDE sur les fichiers (option) | `~/.local/share/kio/servicemenus/batclaude-open-parent.desktop` |
| l'icône Claude de l'entrée KDE | `~/.local/share/icons/hicolor/scalable/apps/batclaude.svg` |
| le raccourci clavier (Dolphin) | `~/.local/share/kxmlgui5/dolphin/dolphinui.rc` |
| la copie du `dolphinui.rc` d'avant, s'il existait (une seule fois) | `~/.local/share/kxmlgui5/dolphin/dolphinui.rc.before-batclaude` |
| l'entrée Nautilus | `~/.local/share/nautilus/scripts/Ouvrir Claude Code ici` (ou `Open Claude Code here` hors français) |
| les réglages | `~/.config/batclaude/config` |

**Fermer toutes les fenêtres de Dolphin avant d'installer, et en rouvrir une
après.** Dolphin lit les entrées de menu et leurs raccourcis une seule fois, au
démarrage ; et un Dolphin déjà lancé peut réécrire son `dolphinui.rc` par-dessus
le raccourci qui vient d'être posé.

## Utiliser

**KDE.** Clic droit sur un dossier dans Dolphin (ou sur une icône de dossier du
bureau) → **Ouvrir Claude Code ici**. L'entrée porte l'icône de Claude et, à
droite, son raccourci clavier, comme les entrées de Dolphin lui-même. Avec
plusieurs dossiers sélectionnés, chacun a sa fenêtre, jusqu'à cinq ; au-delà,
l'entrée n'apparaît pas.

**GNOME.** Clic droit sur un dossier dans Nautilus → **Scripts** → **Ouvrir
Claude Code ici**. Sur un fichier, c'est son dossier qui s'ouvre. Si le
sous-menu *Scripts* n'apparaît pas, quitter Nautilus avec `nautilus -q` et le
rouvrir. Avec plusieurs éléments sélectionnés, seul le premier est ouvert.
Nautilus donne au script un seul nom, donc une seule langue : celle de
la session au moment de l'installation. Le clic droit dans le vide d'un
dossier n'a pas de sous-menu *Scripts* (vu avec Nautilus 51) : sélectionner le
dossier depuis son parent, ou un fichier qu'il contient.

Ou, dans Dolphin, **Ctrl + Meta + C** (Meta = la touche Windows) :

| ce qui est sélectionné | ce qui s'ouvre |
|---|---|
| rien | le dossier affiché, si Dolphin l'a donné à l'entrée, ce qu'il ne fait pas toujours (voir « Ce qu'il faut savoir ») ; un clic droit dans le dossier, lui, marche à tous les coups |
| un dossier | ce dossier |
| deux à cinq dossiers | une fenêtre par dossier |
| plus de cinq dossiers | rien |
| un fichier, même parmi des dossiers | rien : Dolphin ne déclenche l'entrée que sur des dossiers |

En ligne de commande, le même lanceur marche aussi :

```sh
claude-here                      # le dossier courant
claude-here ~/Documents/projet   # un dossier
claude-here fichier.py           # le dossier qui contient le fichier
claude-here . --continue         # les arguments en trop vont à claude
```

Sans écran où ouvrir une fenêtre (par SSH, dans une console), il ne lance rien
et donne la commande à taper.

## À quoi ça ressemble

Captures faites sous Bazzite KDE avec un compte et un projet de démonstration.

| | |
|---|---|
| ![l'entrée dans le menu contextuel](docs/menu-contextuel.png) | l'entrée, ici sur le fond de vue d'un dossier : l'icône de Claude et, à droite, son raccourci, comme pour « Ouvrir un terminal ici » |
| ![la Konsole qui s'ouvre](docs/konsole-invite-de-confiance.png) | la Konsole s'ouvre sur le dossier et `claude` demande la confiance |
| ![la session en route](docs/session-claude.png) | la session, dans le bon dossier |

## Le raccourci clavier

Il appartient à **Dolphin**, pas au bureau : hors d'une fenêtre de Dolphin il ne
fait rien. C'est voulu — voir « Ce qu'il faut savoir » plus bas.

```sh
claude-here --shortcut                 # dire lequel est posé
claude-here --shortcut 'Ctrl+Alt+Y'    # en poser un autre
claude-here --shortcut none            # l'enlever
```

Il se change aussi à la main dans Dolphin : **Configuration → Configurer les
raccourcis de clavier**, catégorie *Actions de menu contextuel*, entrée *Ouvrir
Claude Code ici*. Dans les deux cas le changement ne prend effet qu'au prochain
démarrage de Dolphin, ce que la commande rappelle si Dolphin tourne.

Les touches s'écrivent avec leurs noms anglais, `Ctrl`, `Shift`, `Alt` et
`Meta`, même si Dolphin affiche *Maj* ; de même pour les touches : `Del`,
`PgUp`, `Return`, `F5`… Un autre nom est refusé : Dolphin laisserait tomber
toute la combinaison, que le menu afficherait quand même. Les touches
multimédias se règlent dans la fenêtre de Dolphin.

Des touches que Dolphin utilise déjà sont refusées aussi : avec `Ctrl+Alt+C`,
par exemple, ni l'entrée ni son « Copier l'emplacement » ne marcheraient plus.
Pour les prendre quand même, les libérer d'abord dans la fenêtre des raccourcis
de Dolphin.

Sur un Dolphin plus ancien que 26.04, `claude-here --shortcut TOUCHES` refuse :
Dolphin n'en ferait rien, et le menu afficherait quand même les touches.

**Les touches affichées dans le menu sont écrites dans le libellé de l'entrée**,
pas lues dans Dolphin : le menu contextuel est construit à partir d'une copie de
l'action qui ne porte pas le raccourci, donc Dolphin ne l'afficherait pas de
lui-même. `claude-here --shortcut` met le libellé à jour en même temps que le
raccourci ; un changement fait dans la fenêtre de Dolphin, lui, laisse les
anciennes touches affichées. `claude-here --doctor` repère l'écart et donne la
commande qui le corrige. Pour la même raison, la fenêtre *Configurer les
raccourcis clavier* montre les touches à la suite du nom de l'action.

## Réglages

`~/.config/batclaude/config` est lu comme du bash, donc les tableaux y
fonctionnent. Il est créé à la première installation et n'est jamais réécrit
ensuite.

| réglage | défaut | ce qu'il fait |
|---|---|---|
| `TERMINAL` | vide | vide = sous KDE, celui de *Configuration du système → Applications par défaut* s'il est de cette liste ; sinon le premier trouvé : Konsole sous KDE ; Ptyxis, gnome-terminal ou kgx sous GNOME ; puis xfce4-terminal, alacritty, kitty, foot, x-terminal-emulator, xterm, Ghostty. Un autre terminal reçoit `-e commande` |
| `TERMINAL_ARGS` | `()` | options du terminal, par exemple `(--profile Claude)` ; écrites pour un terminal, elles écartent celui des *Applications par défaut* de KDE quand `TERMINAL` est vide |
| `CLAUDE_BIN` | vide | chemin absolu de `claude` ; vide = recherche automatique |
| `CLAUDE_ARGS` | `()` | options toujours passées à `claude` |
| `HOLD` | `error` | garder la fenêtre après la sortie : `always`, `error`, `never` |

Une valeur vide vaut le défaut, pour chaque réglage : `CLAUDE_ARGS=`, écrit
comme `CLAUDE_BIN=`, ne passe pas d'argument vide à `claude`. Seul ce fichier
compte : une variable `TERMINAL` ou `HOLD` exportée par la session n'est pas
lue, et `claude` la reçoit telle quelle.

Un fichier que bash refuse (une parenthèse ou un guillemet non fermé) est
ignoré en entier : les valeurs par défaut s'appliquent, et `claude-here
--doctor` montre l'erreur.

`HOLD=error` est le défaut parce que les deux besoins s'opposent : une session
terminée normalement n'a rien à montrer de plus, alors qu'un échec au démarrage
— `claude` introuvable, dossier illisible — n'a aucun autre endroit où
s'afficher, l'entrée de menu n'ayant pas de terminal derrière elle.

## Vérifier

```sh
claude-here --doctor
claude-here --version
```

Il dit d'un coup le terminal trouvé (et, sous KDE, pourquoi celui des
*Applications par défaut* ne l'est pas), le `claude` trouvé et sa version, le
bureau, les versions de Plasma, Dolphin et Nautilus (sans session graphique,
Plasma et Nautilus ne sont pas interrogés : ils ne répondent pas sans écran),
les entrées de menu
installées — avec leur bit exécutable, sans lequel ni KIO ni Nautilus ne les
montrent — l'icône, le raccourci clavier posé (et s'il diffère de celui que
montre le menu), et la commande exacte qui serait lancée pour le dossier
courant, avec les options données à `claude` par `CLAUDE_ARGS`. Chaque
argument y est écrit tel que le terminal le recevra : une espace précédée
d'un `\` trahit une chaîne là où il fallait un tableau
(`TERMINAL_ARGS="--profile Claude"` au lieu de `(--profile Claude)`). Une
valeur de `HOLD` inconnue y est signalée. Il ne fait que lire.

### Les tests

```sh
./tests/run.sh             # tout, en quelques secondes
./tests/run.sh shortcut    # un seul groupe
```

Ils jouent `install.sh`, `uninstall.sh` et le lanceur dans des dossiers
personnels jetables, avec de faux Dolphin, terminaux et `claude` qui notent ce
qu'ils reçoivent : ni le vrai dossier personnel ni le bureau ne sont touchés.
GitHub les lance à chaque changement, sur Ubuntu 24.04 et 26.04, avec
`shellcheck`. Ce que font un vrai Dolphin ou un vrai terminal, eux ne le disent
pas.

## Désinstaller

```sh
./uninstall.sh            # garde ~/.config/batclaude/config
./uninstall.sh --purge    # l'enlève aussi
```

Comme pour l'installation, **fermer toutes les fenêtres de Dolphin avant, et en
rouvrir une après** : un Dolphin déjà lancé garde l'entrée dans son menu, et peut
réécrire le raccourci dans `dolphinui.rc`. `uninstall.sh` prévient s'il en
trouve un.

L'entrée Nautilus n'est retirée que si elle porte la marque `# batclaude` :
un script à vous qui porterait le même nom reste en place. Depuis 2.1.4,
`install.sh` suit la même règle : il ne remplace ni n'efface un tel script,
et dit alors qu'il n'a pas posé l'entrée.

Le raccourci est retiré de `dolphinui.rc` sans toucher au reste du fichier : les
menus, la barre d'outils et les raccourcis que vous y avez mis restent en place,
et, depuis 2.1.2, son en-tête aussi : le fichier revient octet pour octet tel que
Dolphin l'avait écrit. La copie `dolphinui.rc.before-batclaude` reste : c'est
l'état de Dolphin d'avant batclaude, à reprendre à la main au besoin.

L'historique des éléments récents de KDE (`~/.local/share/recently-used.xbel`)
garde la trace des dossiers ouverts par l'entrée, comme pour toute application
lancée depuis Dolphin : c'est KIO qui l'écrit, et il n'est pas touché.

## Ce qu'il faut savoir

- **Plasma 6 / KDE Frameworks 6.** L'entrée est un fichier `.desktop` au format
  `Type=Application`, lu directement dans `kio/servicemenus`. KIO ignore un
  fichier non exécutable : `install.sh` met le bit lui-même.
- **Plasma 5 (Kubuntu 24.04) lit le même fichier.** KIO 5 charge
  `kio/servicemenus` depuis KDE Frameworks 5.85 et n'y regarde que `Actions` et
  `MimeType`, pas le `Type` : c'est ce que dit sa source (KIO 5.115,
  `kfileitemactions.cpp`), pas un essai à l'écran.
- **Le raccourci demande Dolphin 26.04 ou plus récent.** C'est la première
  version qui inscrit les entrées de servicemenu dans sa propre collection
  d'actions, sous le nom `servicemenu_<fichier>.desktop::<clé d'action>` — ici
  `servicemenu_batclaude-open-here.desktop::openClaudeHere`. En dessous,
  `install.sh` le dit et n'installe que l'entrée de menu. Il faut aussi que
  ce Dolphin ait été compilé avec KIO 6.24 ou plus (c'est dans sa source) ;
  `install.sh` ne sait pas le vérifier.
- **Le raccourci n'est pas global, et ne peut pas l'être utilement.** Dolphin
  n'expose aucun moyen de lui demander le dossier qu'il affiche : son interface
  D-Bus sait ouvrir un dossier, ou dire si un dossier donné est ouvert, jamais
  lequel est à l'écran. Un raccourci de bureau n'aurait donc aucun dossier sur
  lequel s'ouvrir. Passer par Dolphin, c'est le laisser répondre à la question à
  notre place.
- **Le raccourci ne fait rien quand un fichier est sélectionné.** Au moment
  de l'appui, KIO compare la sélection au type que déclare l'entrée — des
  dossiers — et ne lance rien si un seul élément n'en est pas un.
  Désélectionner, et il ouvre le dossier affiché.
- **Rien de sélectionné : le raccourci dépend de ce qui a précédé.** Dolphin
  ne donne le dossier affiché à ses entrées de menu que lorsque la sélection
  change ou que son menu contextuel s'ouvre (vu avec Dolphin 26.12, et dans sa
  source). Un dossier sélectionné marche donc toujours, le clic droit aussi ;
  mais sans rien de sélectionné :
  - dans une fenêtre qui vient de s'ouvrir, ou juste après être entré dans un
    dossier, les touches ne font rien, sans un mot : KIO n'a aucun dossier à
    donner et ne lance même pas batclaude ;
  - après un clic sur un élément puis dans le vide, ou un clic droit, elles
    ouvrent le dossier affiché ;
  - si l'on passe ensuite à un autre dossier, un autre onglet ou l'autre volet,
    Dolphin donne encore celui d'avant. Depuis 2.1.5, batclaude le voit et
    demande confirmation ; il ouvrait jusque-là `claude` dans ce mauvais
    dossier, sans rien dire.

  Pour le voir, il interroge Dolphin par D-Bus (`busctl`, qui vient avec
  systemd ; sans lui, pas de contrôle). Avec plusieurs onglets ou volets, seul
  le titre de la fenêtre dit lequel sert : la question peut alors venir à tort
  pour un dossier affiché sous un autre nom que le sien, comme *Dossier
  Personnel* ; *Continuer* l'ouvre.
- **L'entrée sur les fichiers ne reçoit pas le raccourci.** Deux actions portant
  les mêmes touches dans la même fenêtre sont ambiguës pour Qt, qui n'en
  déclenche alors aucune. Elle ne vaut d'ailleurs que pour un fichier à la
  fois : avec `%f`, KIO lance une fenêtre par fichier sélectionné, et dix
  fichiers d'un même dossier l'ouvriraient dix fois.
- **Cinq dossiers au plus.** Pour la même raison, chaque dossier sélectionné
  a sa fenêtre et sa session `claude` ; au-delà de cinq (un Ctrl+A dans un
  dossier de projets), l'entrée disparaît du menu et le raccourci ne fait
  rien. C'est le seuil où l'« Ouvrir un terminal ici » de Dolphin demande
  confirmation.
- **Décocher l'entrée dans Configuration → Configurer Dolphin → Menu contextuel
  tue le raccourci** : l'action n'est plus créée du tout. `--doctor` le signale.
- **Le lanceur ne dépend pas du shell.** Une entrée de menu est lancée par le
  gestionnaire de fichiers avec l'environnement de la session, pas avec un
  shell de connexion : `claude` est donc cherché par chemin absolu —
  `~/.local/bin`, `~/.npm-global`, nvm (la version de Node la plus récente),
  volta, bun, Homebrew — et son dossier est mis en tête du `PATH` de la session
  ouverte, pour qu'un `claude` installé par npm sous nvm trouve son `node`.
- **Konsole exporte `KONSOLE_DBUS_*`** dans la session lancée par `-e`, donc un
  hook Claude Code `SessionStart` qui s'en sert fonctionne dans une fenêtre
  ouverte par le menu comme dans une Konsole ouverte à la main.
- **L'icône est le symbole de Claude**, repris de
  [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Claude_AI_symbol.svg)
  avec sa couleur écrite en hexadécimal (Qt ne lit pas `hsl()`). C'est une
  marque d'Anthropic. Elle est posée dans le thème `hicolor`, celui vers lequel
  tous les thèmes d'icônes se replient, sous le nom `batclaude` pour ne pas
  prendre la place d'une icône `claude` qu'une application officielle poserait
  un jour. Nautilus ne montre pas d'icône pour un script : sous GNOME l'entrée
  reste sans.
- **Les dossiers distants passent par kio-fuse quand il est là.** Pour un
  dossier non local (`sftp://`, `smb://`, l'intérieur d'une archive…), KIO
  monte d'abord l'emplacement sous `/run/user/<uid>/kio-fuse-…/` et l'entrée
  reçoit ce chemin local : Claude Code s'ouvre alors sur le montage, à la
  vitesse du réseau. kio-fuse est une dépendance de Plasma sous Fedora, donc
  présent sur Bazzite KDE. Vérifié avec un dossier dans une archive `tar`, pas
  avec un vrai serveur ; ce que reçoit l'entrée sans kio-fuse, ou depuis
  Nautilus, n'a pas été vu.
- **Une URL qui arrive telle quelle est refusée** (`sftp://…`, `mtp://…`, ou
  un `file://` d'une autre machine, donnée à la main ou par le gestionnaire de
  fichiers ; `file:///…` et, depuis 2.1.3, `file://localhost/…` passent) :
  une boîte de dialogue le dit (kdialog, sinon zenity, sinon une
  notification) au lieu d'ouvrir un terminal sur rien. De même pour un
  dossier où l'on n'a pas le droit d'entrer (`/root`, le dossier d'un autre
  utilisateur).
- **Un `$` dans un nom de dossier passe encodé.** Konsole remplace `$NOM`
  par la variable d'environnement du même nom dans ce qu'on lui donne à
  lancer, sans moyen de l'en empêcher : avec Konsole 26.08, un dossier
  `zz$BCX` ouvrait `claude` dans un autre dossier, et `a$HOME` ne
  l'ouvrait pas du tout. Depuis 2.0.7, quand le dossier ou un argument
  contient un `$`, le lanceur les transmet encodés (`%24`) et les décode
  dans le terminal : la fenêtre s'ouvre sur un dossier au-dessus, et
  `claude` démarre dans le bon. Les autres noms passent tels quels, comme avant.
- **Sous KDE, le terminal des *Applications par défaut* passe en premier**
  (depuis 2.1.0) : celui que *Configuration du système → Applications par
  défaut → Émulateur de terminal* désigne, et qu'ouvre « Ouvrir un terminal »
  dans Dolphin. Il est lu dans `kdeglobals` (`TerminalApplication`), par
  `kreadconfig6` (`kreadconfig5` sous Plasma 5), comme KDE le lit. S'il
  n'est pas de ceux que batclaude connaît (un terminal installé en Flatpak,
  WezTerm…), s'il manque, ou si `TERMINAL_ARGS` est réglé (des options
  écrites pour Konsole empêcheraient un autre terminal de démarrer, sans un
  mot), l'ordre habituel s'applique et `claude-here --doctor` dit pourquoi ;
  `TERMINAL` dans les réglages passe avant lui. Pour revenir à Konsole quoi
  que dise KDE : `TERMINAL=konsole`.
- **Les terminaux autres que Konsole** reçoivent chacun leurs propres options,
  relevées dans leur `--help`. Sur Ubuntu 26.10, sur un écran virtuel, Ptyxis
  50.1 (au premier lancement comme avec une fenêtre déjà ouverte),
  gnome-terminal 3.58, kgx 50, xfce4-terminal 1.2, alacritty 0.16, kitty 0.48,
  xterm, `x-terminal-emulator` et Ghostty 1.3 (par `-e`, comme xterm) ont
  ouvert leur fenêtre et lancé `claude` dans le bon dossier, avec ses
  arguments. foot 1.28, qui ne tourne que sous Wayland, a fait de même sur
  Bazzite, sous un KWin sans écran. Konsole a été vue à l'écran sur Bazzite.

## Versions

Le numéro est dans `src/bin/claude-here` (`claude-here --version`) ; chaque
version a son étiquette git (`v2.1.6`) et, depuis la 2.1.4, sa release GitHub.

| version | date | ce qui a changé |
|---|---|---|
| **2.1.6** | 2026-12-26 | Relancer `./install.sh` pour mettre à jour garde le raccourci choisi (ou retiré) et l'entrée sur les fichiers, que `--without-files` enlève. `--shortcut` refuse les touches que Dolphin ne connaît pas (`Ctrl+Suppr`, `off`) et celles qu'il utilise déjà, comme `Ctrl+Alt+C`, que ce README donnait en exemple : ni l'entrée ni « Copier l'emplacement » ne marchaient plus. `--doctor` signale un tel raccourci déjà posé, et un `CLAUDE_BIN` qui est un dossier. Un `dolphinui.rc` abîmé donne une phrase, plus une trace Python. Des tests, joués aussi par GitHub. |
| 2.1.5 | 2026-12-25 | Dans Dolphin, sans rien de sélectionné, les touches pouvaient ouvrir `claude` dans le dossier affiché avant, pas dans celui à l'écran : batclaude le voit et demande confirmation. Une variable de la session du même nom qu'un réglage ou qu'une variable du lanceur (`TERMINAL=kitty`…) n'arrive plus changée dans `claude`. Sans écran, `claude-here` le dit au lieu de ne rien faire en silence. `--shortcut` refuse les noms que Dolphin ne connaît pas (`Maj`). Un `dolphinui.rc` qui est un lien le reste. `LICENSE` ne contient plus que la licence MIT, que GitHub reconnaît ainsi ; la réserve sur le symbole Claude est dans le fichier de l'icône et plus bas. |
| 2.1.4 | 2026-12-23 | `install.sh` n'écrase plus et n'efface plus un script Nautilus à vous qui porterait le nom de l'entrée : il reste en place, et l'installeur dit que la sienne n'est pas posée. `--shortcut none` n'annonce plus le raccourci retiré quand le retrait a échoué. `uninstall.sh` signale un raccourci resté dans `dolphinui.rc`. |
| 2.1.3 | 2026-12-20 | `install.sh` n'annonce que les touches vraiment posées : sans `python3`, ou avec un Dolphin d'avant 26.04, il annonçait Ctrl+Meta+C quand même. `sudo ./uninstall.sh` est refusé, comme `sudo ./install.sh` : il pouvait laisser à root un `dolphinui.rc` que Dolphin ne peut plus écrire. `file://serveur/partage` est refusé (il pouvait ouvrir un dossier `serveur/partage` du dossier courant), `file://localhost/…` accepté. |
| 2.1.2 | 2026-11-29 | Retirer ou changer le raccourci ne recolle plus l'en-tête de `dolphinui.rc` sur une seule ligne : le fichier revient octet pour octet. |

Avant, l'historique n'a pas été gardé ; restent la 2.1.0, qui fait passer en
premier le terminal des *Applications par défaut* de KDE, et la 2.0.7, qui
encode les `$` des noms de dossiers (« Ce qu'il faut savoir », ci-dessus).

## Licence

MIT, voir `LICENSE`. Le symbole Claude (`src/icons/batclaude.svg`) n'en fait
pas partie : c'est une marque d'Anthropic, reprise seulement pour marquer
l'entrée de menu. Ce projet n'a pas de lien avec Anthropic.
