# Neon Rush 3D

Version **3D** de Neon Rush créée avec **Godot 4.8**, avec une direction **cyberpunk néon crédible** inspirée de **Blade Runner 2049** : nuit bleu-violet, néons localisés, matériaux PBR, brouillard et étalonnage cinéma. Le gameplay, les commandes et les règles sont conservés. La version 2D dans le dossier `Godot` est séparée et inchangée.

Aucun modèle, texture ou police téléchargé n’est nécessaire : la géométrie, les textures, le ciel et le bruit sont procéduraux. Les textes japonais et l’interface utilisent `SystemFont`.

## Véhicules

La voiture du joueur est une **sportive basse et large bleu pétrole `#1598B0`**, avec capot long et affiné, habitacle compact, diffuseur, aileron discret, jantes à cinq rayons et liserés cyan sobres. Sa peinture utilise un clearcoat PBR.

Le trafic comprend cinq catégories visuelles, construites avec des cubes et cylindres simples :

| Catégorie | Signature visuelle |
|---|---|
| **Berline** | Châssis bas, capot et coffre, habitacle central ; graphite, bleu acier ou argent. |
| **SUV** | Habitacle haut et vertical, capot court, barres de toit et roues plus grandes ; gris-vert, sable sombre ou anthracite. |
| **Camionnette** | Cabine avant et caisse de chargement arrière ; bleu-gris, ocre ou gris. |
| **Taxi** | Base de berline bicolore ambre/noir avec petite enseigne de toit illuminée. |
| **Ancienne** | Long capot, habitacle étroit, ailes cylindriques, phares ronds et pare-chocs chromés ; bordeaux, crème ou turquoise patiné. |

`scripts/vehicles/vehicle_factory.gd` centralise ces modèles. Les roues, rayons, phares et détails répétés utilisent des géométries unitaires partagées et des `MultiMeshInstance3D`. Les teintes sont randomisées par un **RNG visuel séparé** (`visual_rng` / `visual_seed`), qui ne consomme jamais le RNG du gameplay.

**Aucune mécanique ne change** : conduite, déplacement du trafic, apparition, collisions, score, vies, nitro, cœurs et commandes sont conservés. Toutes les catégories utilisent la **même hitbox fixe** qu’auparavant ; seules leur apparence et leurs proportions visuelles varient.

## Rendu technique

| Élément | Implémentation |
|---|---|
| **Renderer** | **Forward+ / Vulkan**, indispensable pour le fog volumétrique et le HDR. |
| **Instancing GPU** | `scripts/shared/instance_batch.gd` regroupe les trottoirs, lampadaires, tours, fenêtres, greebles et détails de véhicules dans des `MultiMeshInstance3D` avec géométries unitaires partagées. |
| **Greebles** | `scripts/world/greebles.gd` et `scripts/vehicles/vehicle_factory.gd` ajoutent des détails mécaniques modérés aux façades, bords de route et véhicules, dans des batches dédiés. |
| **Matériaux PBR** | Asphalte rugueux et fissuré, métal brossé, verre réfléchissant, peinture métallique avec clearcoat ; textures de rugosité et normales procédurales. |
| **IBL** | `scripts/rendering/cyber_sky.gd` et `shaders/cyber_sky.gdshader` alimentent le fond, la lumière ambiante et les reflets avec le même ciel. |
| **Nébuleuse** | Filaments violet/bleu en bruit de Perlin, plus un `FogVolume` localisé avec `FogMaterial` et `NoiseTexture3D`. `fog_sky_affect = 0` évite que le brouillard de profondeur masque le ciel. |
| **Ombres** | En Élevé : lumière directionnelle à **4 splits**, flou **2,0**, distance **120**, atlas **4096** ; phares du joueur avec shadow maps et atlas positionnel **2048**. |
| **Néons HDR** | Matériau `neon` réservé aux phares, feux, enseignes japonaises et quelques liserés. Les anciens matériaux émissifs non ciblés restent mats. |
| **Bloom** | En Élevé : glow HDR subtil, seuil **1,0**, intensité **0,42**, bloom **0,04**, niveaux limités et blending `Screen`. |
| **Étalonnage** | `scripts/rendering/color_grade.gd` et `shaders/color_grade.gdshader` : ombres bleu-violet, hautes lumières magenta/cyan, noirs profonds, exposition **1,18**, gamma **0,88**, contraste **1,06**. |
| **HUD** | La passe d’étalonnage est sur le **CanvasLayer 5**, sous le HUD du **CanvasLayer 10**, qui reste net. |

La caméra conserve un FOV de **62°** et une profondeur de champ lointaine légère : distance **80**, transition **60**, intensité **0,025**.

## Qualité, réglages et performances

### Utilisation

Le menu **Qualité** est accessible depuis le menu principal, la pause et l’écran de fin. Il propose :

- trois préréglages **Bas**, **Moyen** et **Élevé** ;
- **25 paramètres avancés** regroupés dans une page défilante ;
- un compteur **FPS** discret, actualisé quatre fois par seconde avec `Performance.TIME_FPS` ;
- une fermeture par bouton, `Échap` ou `P`, sans reprendre automatiquement la course.

Le choix est sauvegardé dans `user://neon_rush_3d_settings.cfg`, séparément du record dans `user://neon_rush_3d.cfg`, puis rechargé à la session suivante. Chaque préréglage est un jeu de valeurs appliqué par le même code, pas une implémentation de rendu séparée.

### Valeurs des préréglages

| Paramètre | Bas | Moyen | Élevé |
|---|---:|---:|---:|
| Render scale | 0,70 | 0,85 | 1,00 |
| MSAA | Désactivé | 2× | 2× |
| Ombres directionnelles | Désactivées | Activées | Activées |
| Mode directionnel | 2 splits (ombres désactivées) | 2 splits | 4 splits |
| Distance des ombres | 70 m | 70 m | 120 m |
| Atlas directionnel | 1024 | 2048 | 4096 |
| Ombres des spots | Désactivées | Activées | Activées |
| Atlas positionnel | 512 | 1024 | 2048 |
| Petits casters / route | Désactivés | Désactivés | Valeurs d’origine |
| Bloom | Activé | Activé | Activé |
| Intensité du bloom | 0,18 | 0,30 | 0,42 |
| Quantité de bloom | 0,00 | 0,02 | 0,04 |
| Seuil HDR | 1,20 | 1,10 | 1,00 |
| Volume de nébuleuse | Désactivé | Activé | Activé |
| Densité de nébuleuse | 0,004 | 0,004 | 0,008 |
| Bruit de nébuleuse | 24×16×24 | 24×16×24 | 48×32×48 |
| Octaves du ciel | 2 | 4 | 4 |
| Densité des greebles | 25 % | 50 % | 100 % |
| Distance caméra | 320 m | 480 m | 1200 m |
| Multiplicateur des distances LOD | 0,55 | 0,75 | 1,00 |
| LOD de modèles des décors | Activé | Activé | Désactivé / original |
| Distance véhicule détaillé | 35 m | 70 m | 230 m |
| Distance véhicule simplifié | 80 m | 140 m | 260 m |
| Budget de lumières dynamiques | 4 | 8 | 0 = illimité / actuel |
| Compteur FPS | Visible | Visible | Visible |

Le nombre de véhicules logiques, leur apparition, leur déplacement et leurs collisions sont **identiques dans les trois préréglages**. Seuls les modèles visuels, les détails et le budget de lumières changent. Les contrôleurs de LOD des décors sont créés paresseusement seulement lorsque le LOD de modèles est activé, puis réévalués à **5 Hz** ; le retour à Élevé les supprime et restaure les enfants d’origine. Les LOD des véhicules sont réévalués lors des déplacements de caméra pour éviter tout modèle obsolète après un changement de zone.

Élevé conserve les valeurs et les modèles du rendu validé précédemment. Les comparaisons déterministes restent dans le bruit temporel propre à Godot entre deux exécutions ; elles ne sont pas présentées comme des comparaisons pixel par pixel nulles.

### Protocole de mesure

Machine de validation : **Intel Core i7-13620H**, **NVIDIA GeForce RTX 4070 Laptop GPU**, **Godot 4.8.stable**, **Vulkan 1.4.341 / Forward+**.

- Graines gameplay et visuelle fixées à `12345`.
- Quinze véhicules de contrôle : 4 taxis, 5 berlines, 2 camionnettes, 2 anciennes et 2 SUV.
- 90 images de chauffe et au moins 2 secondes, puis **5 secondes réelles par zone**.
- Temps mesuré avec `Time.get_ticks_usec()` et `RenderingServer.frame_post_draw`.
- Mesures diagnostics sans VSync pour observer la marge de rendu ; le VSync du jeu n’est pas modifié.
- L’écran de test est limité à environ **47,984 Hz** : avec VSync, un résultat proche de 48 FPS indique donc la limite d’affichage, pas nécessairement la limite du GPU.

La mesure initiale avant les optimisations donnait, sans VSync :

| Zone | FPS initiaux | Draw calls initiaux |
|---|---:|---:|
| Ville | 449,97 | 1996,64 |
| Lac | 589,46 | 1629,93 |
| Village | 428,77 | 2225,08 |
| Industrie | 414,77 | 2385,71 |
| Désert | 670,51 | 1308,71 |
| Forêt | 436,17 | 2268,60 |

Les fréquences GPU, la charge système et la compilation de shaders font varier les valeurs absolues entre séries exécutées à des moments différents. Les gains ci-dessous sont donc calculés **uniquement contre des témoins de la même série** ; les chiffres initiaux et finaux de séries séparées ne sont pas soustraits pour revendiquer un gain artificiel.

### Résultats finaux des trois préréglages — sans VSync

| Zone | Élevé FPS | Moyen FPS | Gain Moyen | Bas FPS | Gain Bas |
|---|---:|---:|---:|---:|---:|
| Ville | 315,1 | 552,5 | **+75,3 %** | 783,6 | **+148,7 %** |
| Lac | 490,5 | 609,5 | **+24,3 %** | 822,3 | **+67,6 %** |
| Village | 308,1 | 502,5 | **+63,1 %** | 757,3 | **+145,8 %** |
| Industrie | 332,2 | 469,3 | **+41,3 %** | 746,3 | **+124,7 %** |
| Désert | 536,4 | 646,6 | **+20,5 %** | 821,7 | **+53,2 %** |
| Forêt | 370,8 | 603,3 | **+62,7 %** | 857,2 | **+131,2 %** |

Draw calls mesurés dans cette même série finale :

| Zone | Élevé | Moyen | Réduction Moyenne | Bas | Réduction Basse |
|---|---:|---:|---:|---:|---:|
| Ville | 1998 | 927 | 53,6 % | 630 | 68,5 % |
| Lac | 1630 | 887 | 45,6 % | 600 | 63,2 % |
| Village | 2224 | 972 | 56,3 % | 678 | 69,5 % |
| Industrie | 2387 | 1001 | 58,1 % | 682 | 71,4 % |
| Désert | 1309 | 661 | 49,5 % | 501 | 61,7 % |
| Forêt | 2268 | 767 | 66,2 % | 585 | 74,2 % |

### Résultats finaux avec VSync

| Zone | Élevé FPS | Moyen FPS | Bas FPS |
|---|---:|---:|---:|
| Ville | 47,981 | 48,001 | 47,973 |
| Lac | 48,001 | 47,966 | 46,512 |
| Village | 47,984 | 48,008 | 47,775 |
| Industrie | 47,983 | 47,999 | 47,958 |
| Désert | 47,980 | 47,965 | 47,981 |
| Forêt | 47,977 | 47,978 | 47,989 |

Le minimum final avec VSync est **46,512 FPS** : le seuil demandé de **40 FPS** reste respecté dans les six zones.

### Impact des A/B unitaires et groupés

Gain en FPS par rapport au témoin Élevé de la même série ; **médiane [minimum, maximum]** des gains sur Ville, Village, Industrie et Forêt. Une valeur négative signifie que le groupe testé a mesuré moins de FPS que son témoin. Chaque A/B part d’Élevé et ne modifie que le groupe nommé ; les valeurs complètes des préréglages sont dans le tableau précédent.

| Groupe testé | Bas | Moyen | Lecture |
|---|---:|---:|---|
| Render scale | +1,3 % [-3,0 ; +9,9] | +2,9 % [+1,9 ; +10,1] | Faible et variable |
| Ombres (directionnelles, spots, atlas et petits casters) | **+40,2 % [+33,1 ; +64,0]** | **+26,8 % [+24,4 ; +28,7]** | Gain net |
| Bloom | -4,4 % [-12,5 ; -3,3] | -2,3 % [-4,6 ; +3,6] | Gain non démontré |
| Nébuleuse | +0,1 % [-2,0 ; +13,1] | -2,4 % [-8,7 ; +2,1] | Gain non démontré |
| Greebles | -8,8 % [-10,6 ; +9,0] | -1,1 % [-3,7 ; +2,6] | Gain non cohérent |
| Distance caméra + ranges LOD | **+17,4 % [+9,6 ; +23,5]** | **+7,4 % [+5,2 ; +15,7]** | Gain net |
| Lumières | -2,5 % [-5,8 ; +6,3] | -2,9 % [-12,6 ; -2,1] | Gain non démontré |
| LOD véhicules | +4,4 % [-12,1 ; +13,5] | -8,5 % [-19,5 ; -0,1] | Non concluant |
| LOD décors + ranges LOD, code final | **+39,7 % [+35,9 ; +56,9]** | **+21,1 % [+17,4 ; +41,1]** | Gain mesuré, témoins variables |

Ces A/B ne sont **pas additifs**. Les groupes « Distance caméra + ranges LOD » et « LOD décors + ranges LOD » modifient tous deux `lod_scale` : leurs gains ne doivent pas être additionnés ni attribués à un seul paramètre. Dans le A/B des décors, la distance caméra reste à 1200 m. Les LOD de décors ont été revérifiés sur le code final avec deux témoins Élevé ; leurs FPS témoins varient fortement, donc leur gain doit être lu avec cette dispersion. Les LOD de véhicules ne démontrent pas de gain fiable isolément. Les résultats de référence restent les mesures complètes des trois préréglages ci-dessus.

Une fusion supplémentaire des MultiMesh de la forêt en Élevé a été essayée puis **rejetée** : elle modifiait le culling et l’éclairage. Elle n’est pas incluse. Le projet conserve l’instancing existant, mais ne revendique pas une fusion de tous les objets répétés.

## Interface « Essentiel discret »

- Petit score en haut à gauche, typographie **14 px**.
- Trois fines marques pour les vies, sans gros cœurs ni pulsation.
- Vitesse en bas à droite, typographie **18 px**.
- Nitro représenté par un trait fin uniquement pendant son utilisation.
- Compteur FPS et nom du préréglage en petite typographie.
- Menus sobres, sans grand panneau arcade, texte de bonus ou effet de flash.

## Univers procédural

La course traverse six zones de **360 unités**, avec **30 emplacements** de décors espacés de **16 unités**, recyclés autour du joueur :

| Zone | Décors |
|---|---|
| **Mégapole** | Tours, fenêtres encadrées, entrées, antennes, câbles, greebles et néons ciblés |
| **Canal & pont** | Eau sombre, guard-rails, piliers, câbles et portiques ajourés surélevés |
| **Habitat péripérique** | Maisons principales et arrière, routes secondaires, allées, passants, véhicules et enseignes japonaises |
| **Zone industrielle** | Usines principales et secondaires, routes de service, réservoirs, drones et tours de refroidissement |
| **Désert poussiéreux** | Dunes, cactus, rochers, panneaux solaires, pylônes et astre voilé |
| **Forêt morte** | Arbres dénudés, branches, racines, troncs couchés et champignons |

Les routes secondaires et les décors restent hors du couloir de caméra. Les portiques du lac et de l’industrie sont surélevés pour préserver la visibilité.

## Règles et gameplay inchangés

- Route élargie à **13,2 unités**, quatre voies et tracé avec courbes et relief.
- Maximum **3 vies** ; premier cœur après **160 unités**, puis tous les **260 à 380 unités**.
- Deux cœurs actifs au maximum ; un cœur restaure une vie sans dépasser le maximum.
- À vies pleines, le cœur donne **100 points et 12 de nitro**.
- Une **rasade** rapporte **50 points et 18 de nitro**.
- Une collision retire une vie et ralentit la voiture ; zéro vie termine la course.
- La distance alimente le score et le record est sauvegardé dans `user://neon_rush_3d.cfg`.

## Lancer le jeu

Sur le Bureau, double-cliquez sur **`Lancer Neon Rush 3D.bat`**. Le lanceur utilise `%~dp0Godot3D` : gardez-le à côté du dossier `Godot3D`.

Autre méthode :

1. Ouvrez **Godot 4.8**.
2. Importez le fichier `project.godot` de ce dossier.
3. Appuyez sur **F5**.

Le projet nécessite **Forward+ et Vulkan**. Validation effectuée avec **Godot 4.8.stable** sur une **NVIDIA GeForce RTX 4070 Laptop GPU**.

## Commandes

| Action | Touches |
|---|---|
| Accélérer | `Flèche haut`, `W` ou `Z` |
| Freiner | `Flèche bas` ou `S` |
| Diriger | `Flèches gauche/droite`, `Q`/`A` ou `D` |
| Nitro | `Maj` |
| Pause / reprendre | `P` ou `Échap` |
| Recommencer | `R` |
| Confirmer les menus | `Entrée` |

Les dispositions AZERTY et QWERTY sont prises en charge.

## Vérification

Avec Godot 4.8 dans le PATH :

```bash
godot --headless --path . --script res://tests/integration/smoke_test.gd
godot --headless --path . --script res://tests/quality/quality_test.gd
godot --headless --path . --script res://tests/rendering/camera_clearance.gd
```

Résultats de la validation finale :

- **119 contrôles gameplay + 44 contrôles qualité = 163 contrôles réussis**, sans erreur.
- Le test externe d’interaction du menu qualité réussit également **12 contrôles sur 12**.
- Dégagement caméra : **3,490230** dans le lac et **5,013556** dans l’industrie, avec **zéro contact**.
- Simulation continue de **2 200 images** sur la sauvegarde d’avant qualité et sur Bas, Moyen et Élevé : ligne strictement identique — distance **1904,833333**, biomes `[0, 1, 2, 3, 4, 5]`, **30 emplacements**, **6 cœurs vus**, maximum **1 cœur actif**, score **2142**, **3 vies**.
- Les tests qualité vérifient notamment la persistance, l’absence de consommation des RNG gameplay/visuel, le nombre logique de véhicules inchangé et la restauration complète des modèles en Élevé.

Les journaux, le rapport `analysis.md` / `analysis.json` et les captures de cette validation sont conservés dans le dossier de session `.performance-optimization`. Les captures finales utiles sont `menu_main.png`, `menu_settings_low.png`, `menu_settings_high_advanced.png`, `menu_gameplay_low.png`, `menu_gameplay_medium.png`, `menu_gameplay_high.png`, ainsi que les séries `final_high_*`, `final_medium_*`, `final_low_*` et `final_ab_decor_*`.

## Structure et compartimentation

Les responsabilités de chaque catégorie et les règles à suivre lors des prochaines modifications sont documentées dans `AGENTS.md`. Tout nouveau fichier doit rejoindre la catégorie correspondante ; tout déplacement doit mettre à jour les `preload`, les scènes, les tests et cette documentation dans le même changement.

```text
Godot3D/
├── AGENTS.md                         Règles permanentes de classement et validation
├── project.godot                     Configuration Godot 4.8 Forward+
├── README.md                         Guide du jeu et de son architecture
├── assets/
│   └── icon.svg                      Icône du projet
├── scenes/
│   └── main.tscn                     Scène Node3D principale
├── scripts/
│   ├── core/
│   │   ├── main.gd                   Orchestration de la course et de la caméra
│   │   └── world_style.gd            Règles et découpage des six biomes
│   ├── gameplay/
│   │   ├── player_car_3d.gd          Conduite et nitro
│   │   ├── traffic_car_3d.gd         Déplacement logique du trafic
│   │   └── heart_pickup.gd           Cœurs et ramassage
│   ├── vehicles/
│   │   ├── vehicle_factory.gd        Sportive et cinq catégories de trafic
│   │   └── vehicle_lod_factory.gd    Modèles simplifiés des véhicules
│   ├── world/
│   │   ├── biome_decor.gd            Décors des biomes et routes secondaires
│   │   ├── wild_decor.gd             Désert, forêt et équipements industriels
│   │   ├── greebles.gd               Détails mécaniques des décors
│   │   ├── billboard.gd              Enseignes japonaises
│   │   ├── ambient_drone.gd          Drones ambiants
│   │   ├── ambient_vehicle.gd        Véhicules décoratifs
│   │   └── ambient_walker.gd         Passants
│   ├── rendering/
│   │   ├── cyber_sky.gd              Ciel procédural et IBL
│   │   ├── nebula.gd                 Nébuleuse volumétrique
│   │   └── color_grade.gd            Étalonnage sous le HUD
│   ├── shared/
│   │   ├── car_factory.gd            Primitives et matériaux PBR réutilisables
│   │   └── instance_batch.gd         Instancing GPU et transforms partagés
│   ├── quality/
│   │   ├── quality_manager.gd        Préréglages, FPS et persistance
│   │   └── decor_lod_controller.gd   LOD groupés des décors
│   └── ui/
│       ├── hud.gd                    Interface Essentiel discret
│       └── settings_menu.gd          Menu Qualité et réglages avancés
├── shaders/
│   ├── cyber_sky.gdshader            Ciel Perlin et nébuleuse
│   └── color_grade.gdshader          Étalonnage cyberpunk
└── tests/
    ├── integration/
    │   └── smoke_test.gd             119 contrôles transverses
    ├── quality/
    │   └── quality_test.gd           44 contrôles qualité
    └── rendering/
        └── camera_clearance.gd       Dégagement réel de la caméra
```
