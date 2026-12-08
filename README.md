# Mega Tycoon 💰

Un tycoon Roblox complet, 100 % généré par le code : aucun modèle à importer.

**Dans le jeu :** 6 parcelles, 10 achats en progression (droppers, lasers x2/x3, tapis turbo, murs), rebirth avec multiplicateur permanent, sauvegarde automatique, top 10 mondial au spawn, bonus +20 % par ami dans le serveur, game pass x2 Cash.

**v2 (rétention) :** flèche-guide vers le prochain achat, récompense quotidienne avec série de 7 jours, gains hors ligne (8 h max), événements automatiques (week-end x2, Happy Hour x3 chaque jour) avec compte à rebours, codes promo, bouton Inviter.

## 1. Installer (une seule fois)

1. Installe **Roblox Studio**.
2. Installe **Aftman** (https://github.com/LPGhatguy/aftman/releases), puis dans le dossier du projet : `aftman install` (ça installe Rojo et Selene).
3. Dans Studio, installe le plugin **Rojo** depuis la boutique de plugins.
4. Ou plus simple : installe l'extension **Rojo** dans VS Code, elle fait tout.

## 2. Tester dans Studio

1. Studio → nouveau place **Baseplate**.
2. Terminal dans le dossier du projet : `rojo serve`
3. Studio → onglet Plugins → Rojo → **Connect**.
4. Game Settings → Security → coche **Enable Studio Access to API Services** (sauvegarde + classement).
5. Clique **Play**. Les boutons verts achètent, le collecteur jaune encaisse.

Chaque fichier modifié sur GitHub/VS Code se met à jour en direct dans Studio.

## 3. Publier

- **À la main :** File → Publish to Roblox, puis Game Settings → Max Players = **6**.
- **Automatique :** onglet Actions de GitHub → *Publier sur Roblox* (voir les réglages en haut de `.github/workflows/publish.yml`).

## 4. Personnaliser

Tout est dans `src/shared/Config.lua` : prix, gains, coût du rebirth, bonus amis, ID du game pass.
Ajouter un dropper = ajouter une ligne dans `Config.Items`.

## 5. Lancer le jeu pour qu'il trouve des joueurs

Roblox met en avant les jeux sur la page d'accueil selon ces signaux, du plus au moins important :
taux de clic sur la miniature, **départs dans la 1re minute** (signal négatif), nombre de jours où les joueurs reviennent (jour 1, jours 2-7, jours 8-28), temps de jeu, puis jeu entre amis et achats.
Seuls les joueurs venus de la page d'accueil comptent pour ce classement.

**Obligatoire avant tout :**
- **Une miniature personnalisée.** Sans elle, le jeu n'apparaît pas du tout dans les recommandations. Elle doit montrer le vrai jeu (ta base, les droppers, le tapis), pas une promesse.
- **Un titre et une description honnêtes**, par ex. « Mega Tycoon » + « Construis ta base, achète des droppers, fais Rebirth ». Les titres qui promettent des récompenses sont moins montrés.
- **Max Players = 6.**

**Semaine de lancement :**
1. Fais tester 5 à 10 amis et regarde-les jouer : s'ils hésitent dans la 1re minute, c'est à corriger d'abord.
2. Lance une petite pub dans Ads Manager (objectif *Maximize Plays*) pour avoir un premier groupe de joueurs. Coupe-la si le temps de jeu ne monte pas après 3 à 5 jours.
3. Crée un **Experience Event** chaque week-end dans le Creator Hub pour le Week-end x2 : les joueurs reçoivent une notification.
4. Publie les codes promo (`Config.Codes`) sur TikTok / Discord avec une vidéo du méga dropper ou d'un rebirth.

**Ensuite, chaque semaine :** une mise à jour (nouveaux droppers, nouvel événement, nouveau code) et un coup d'œil à Creator Hub > Analytics : rétention jour 1, départs avant 60 s, temps de jeu. Améliore le pire des trois.
