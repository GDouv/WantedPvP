# Grudgekeeper Public

**Grudgekeeper for everyone, not only your guild.** An unofficial fork of
[Grudgekeeper](https://github.com/vBaustad/Grudgekeeper) by **vebjorn**, used under its MIT license,
for World of Warcraft: Forever (interface 16001). It shares the leaderboard, kill orders, bounties and
notes on a hidden public channel instead of the guild addon channel.

All credit for the addon itself goes to the original author. What this fork changes is listed in
[CHANGELOG.md](CHANGELOG.md) (the "Grudgekeeper Public" entries) and in the French section below.
The main new file is `Core/Public.lua`.

Download: CurseForge (Grudgekeeper Public). Install: put the `GrudgekeeperPublic` folder in
`World of Warcraft\_forever_\Interface\AddOns\`.

License: MIT, see [LICENSE](LICENSE) (the original copyright notice is kept).

---

# Grudgekeeper Public

Un fork de **Grudgekeeper** (par vebjorn, licence MIT) pour WoW: Forever, qui partage tout sur un
**canal public caché** au lieu du canal de guilde. La « guilde » de l'original devient la communauté :
tous les joueurs de ta faction qui ont Grudgekeeper Public installé.

Basé sur Grudgekeeper 1.14.0. Interface 16001.

## Installation

Copie le dossier `GrudgekeeperPublic` dans `World of Warcraft\_forever_\Interface\AddOns\`.
Il peut cohabiter avec l'addon Grudgekeeper d'origine : noms, sauvegardes, préfixes réseau et commandes
sont tous différents (mais les deux comptent les mêmes kills chacun de leur côté).

## Ce qui change par rapport à Grudgekeeper

| | Grudgekeeper | Grudgekeeper Public |
|---|---|---|
| Partage | canal addon de guilde | canal caché `GrudgekeeperPub`, rejoint automatiquement ~15 s après la connexion, masqué de toutes les fenêtres de chat |
| Classement, kill orders, primes, notes, Shame/Kudos, « Killed us » | ta guilde | tous les joueurs qui ont l'addon |
| Onglet Grudges |  Killed me, Killed us, Versus | Killed me, Killed us, **Faction** (notre faction contre l'autre : totaux, meilleur tueur de chaque camp, derniers combats), **Guild** (la guilde ennemie suivie, ex-Versus) |
| Guilde ennemie surveillée | choisie par les officiers, partagée | choix personnel, jamais envoyé ni accepté depuis le canal (personne n'est officier d'un canal public) |
| Kill order automatique « rampage » | 3 d'entre nous tués en 2 h | 5 d'entre nous (le « nous » est bien plus grand) |
| Commandes | `/grudge`, `/grudgekeeper`, `/gg` | `/pgrudge`, `/grudgepublic` |
| Sauvegardes | `GrudgekeeperDB` | `GrudgekeeperPublicDB` (pas de reprise des données de l'original) |

Le message « Tell the guild » d'une kill order accomplie va toujours dans le chat de **ta** guilde si tu en as une.

## Paramètres propres à la version publique

- **Public channel** (page) : rejoindre le canal ou non, son nom, son état, joueurs entendus récemment, joueurs ignorés.
- **Community** (notifications) : « Only when they are in my zone » activé par défaut, et « Only from my guild and my friends ».
- **Sharing** : « Answer profile requests » remplace « Share my profile outside the guild ».

## Nouvelles commandes

- `/pgrudge channel` : état du canal (rejoint ou non, trafic de la session)
- `/pgrudge channel <nom>` : utiliser un autre canal, donc une communauté à part (entre amis par exemple) ; `default` pour revenir au canal commun. Tous les membres doivent choisir le même nom.
- `/pgrudge ignore <nom>` (ou en ciblant le joueur) : ignorer ses messages et effacer ce qu'il a partagé (score, kill orders, notes, lignes de classement relayées par lui)
- `/pgrudge unignore <nom>`, `/pgrudge ignored`

## Protections ajoutées

Sur un canal public n'importe qui peut envoyer des données :

- chaque émetteur est limité à 30 messages par 10 secondes et par préfixe, le reste est jeté ;
- les messages reçus sont validés comme dans l'original (chaque joueur n'envoie que ses propres données, l'auteur d'un enregistrement est toujours l'émetteur) ;
- les lignes de classement relayées ne remplacent jamais ce qu'un joueur a dit lui-même, et sont effacées si on ignore celui qui les a relayées ;
- liste d'ignorés personnelle.

## Limites connues

- Pas encore testé en jeu : la logique a été vérifiée dans un environnement WoW simulé (voir le message de livraison).
- L'onglet Grudgekeeper dans la fenêtre de guilde du jeu n'est visible que si tu es dans une guilde ; tout le reste est dans la fenêtre principale (`/pgrudge`).
- Sur un gros serveur, le classement et les kill orders peuvent devenir très remplis ; les plafonds de l'original s'appliquent (1200 lignes de classement, 1000 kill orders ouvertes).
