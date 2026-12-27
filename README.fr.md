# Wanted PvP

Le PvP sauvage pour toute ta faction, pas seulement ta guilde : qui tu as tué, qui t'a tué et combien de fois, un
classement public et des kill orders avec primes, partagés entre tous les joueurs de ta faction qui ont l'addon.
Pour World of Warcraft: Forever (interface 16001).

Basé sur **[Grudgekeeper](https://github.com/vBaustad/Grudgekeeper) de vebjorn** (licence MIT). Anciennement
« Grudgekeeper Public ».

## Installation

Mets **les deux dossiers** du téléchargement dans `World of Warcraft\_forever_\Interface\AddOns\` :
- `WantedPvP` : l'addon ;
- `GrudgekeeperPublic` : uniquement tes anciennes données de Grudgekeeper Public. Wanted PvP les reprend à ta première
  connexion et le dit dans le chat. Ensuite, tu peux supprimer ce dossier.

Tu avais Grudgekeeper Public ? Supprime d'abord son ancien dossier `GrudgekeeperPublic`, puis installe le
téléchargement. L'application CurseForge fait tout ça toute seule.

## Ce qu'il ajoute à Grudgekeeper

- **Public, pas guilde** : tout passe par un canal caché, rejoint automatiquement et invisible dans le chat.
- **Grudges : Faction et Guild** : notre faction contre l'autre (totaux, meilleur tueur de chaque camp, derniers
  combats) et la guilde ennemie que tu suis (choix personnel).
- **Fair-play des kill orders** : une seule kill order ouverte par joueur (on ajoute de l'or à son pot) ; un jour de
  répit après une kill order accomplie sur quelqu'un ; pas de kill order sur un joueur de plus de 10 niveaux en dessous
  de toi (au-dessus, toujours) ; trois nouvelles par jour ; les automatiques durent un jour. Tous les clients rejettent
  celles qui enfreignent ces règles. Masquer les kill orders sur un joueur : clic droit, ou `/wpvp hide <nom>`.
- **Primes sur plusieurs kills** : jusqu'au nombre de fois où la cible a tué un même joueur ; chaque kill paie sa part à celui qui le réussit, partagée avec les membres de son groupe présents qui ont Wanted PvP (3 gold pour 3 kills : 2 kills, 2 gold). Les kills d'un chasseur ne comptent qu'une fois toutes les 10 minutes.
- **Primes sur la confiance** : la fiche d'une kill order montre comment son auteur a payé ses primes récemment. Une
  prime due depuis trois jours bloque tes nouvelles kill orders et tes ajouts d'or tant qu'elle n'est ni payée ni
  contestée. Payée veut dire : l'or est parti par courrier ou par échange depuis le personnage qui la doit, ou le
  chasseur a dit l'avoir reçu. La marquer comme payée ne suffit pas. Tu ne crois
  pas à un kill ? « I won't pay » sur sa fiche ou « Won't pay » à la boîte aux lettres : ça compte sur ton historique et sur celui du chasseur, et refuser plus
  de la moitié de tes primes sur 7 jours (au moins 3) bloque un temps tes kill orders et tes ajouts d'or.
- **Les règles sur une seule fiche** (Kill orders, Rules, ou `/wpvp rules`).
- **Contrôle de niveau** : un joueur dont le niveau est impossible, ou dont le score ne peut pas venir de ses kills,
  est masqué automatiquement. Settings, Public channel, Hidden players (ou `/wpvp hidden`) liste tous les joueurs
  masqués, avec un bouton pour les réafficher.
- **La War Map de toute ta faction** : Mine montre les zones que tu as gagnées ; Faction montre qui, dans ta
  faction, tient chaque zone, en comptant tous ceux qui ont Wanted PvP, actif dès l'installation (`/wpvp map`).
- **Le classement complet** : tous ceux qui ont marqué des points y sont, page par page, avec ta propre ligne
  toujours visible (Grudgekeeper s'arrête au top 100).
- **Notes Shame et Kudos personnelles** par défaut (partage au choix : Settings, Sharing).
- **Volume propre à l'addon** : un curseur pour tous les sons (Settings, Sound), et un bouton ▶ à côté de chaque son pour l'écouter.
- **Anti-spam** : 30 messages par joueur et par 10 secondes ; `/wpvp ignore <nom>`.
- **Communautés privées** : `/wpvp channel <nom>`.

## Commandes

- `/wpvp` : ouvrir la fenêtre. `/wpvp map` : la War Map. `/wpvp options` : paramètres. `/wpvp help` : toutes les commandes.
- `/wpvp channel`, `/wpvp channel <nom>`, `/wpvp channel default`
- `/wpvp ignore <nom>`, `/wpvp unignore <nom>`, `/wpvp ignored`
- `/wpvp hide <nom>`, `/wpvp unhide <nom>`, `/wpvp hidden`
- `/wpvp rules`
