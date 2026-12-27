# Organisation du projet Neon Rush 3D

## Règle permanente de compartimentation

Conserver les scripts dans leur catégorie métier. Ne pas remettre de fichiers à plat dans `scripts/` et ne pas mélanger logique de jeu, modèles visuels, rendu et interface.

| Dossier | Responsabilité |
|---|---|
| `scripts/core/` | Orchestration de la course, état principal et règles de découpage des biomes. |
| `scripts/gameplay/` | Conduite, trafic logique, collisions et cœurs. |
| `scripts/vehicles/` | Modèles visuels des véhicules et leurs niveaux de détail. |
| `scripts/world/` | Décors procéduraux, routes secondaires et vie ambiante. |
| `scripts/rendering/` | Ciel, nébuleuse, atmosphère et étalonnage. |
| `scripts/shared/` | Primitives, matériaux PBR, géométries et instancing réutilisables. |
| `scripts/quality/` | Préréglages de qualité, paramètres visuels et LOD des décors. |
| `scripts/ui/` | HUD, menus et réglages affichés à l’utilisateur. |
| `tests/integration/` | Tests transverses du jeu complet. |
| `tests/quality/` | Tests des préréglages, de la persistance et des LOD. |
| `tests/rendering/` | Tests visuels et dégagement de la caméra. |

## Règles pour toute modification

- Placer chaque nouveau fichier dans la catégorie correspondant à sa responsabilité ; créer une catégorie seulement si aucun dossier existant ne convient, puis documenter ce choix ici et dans `README.md`.
- Garder `scripts/shared/` indépendant des catégories métier. Les modèles de `vehicles/` et les décors de `world/` peuvent utiliser `shared/`, pas l’inverse.
- Ne pas déplacer la logique de gameplay dans les modèles visuels, les shaders, l’interface ou le gestionnaire de qualité.
- Lors de tout déplacement ou renommage, mettre à jour tous les `preload`/`load` en `res://`, les scènes, les tests, les commandes et la documentation dans le même changement.
- Déplacer les fichiers `.gd.uid` avec leur script et ne pas modifier leur contenu.
- Ne pas changer l’ordre des appels RNG, les collisions, le score, les vies, le nitro, les cœurs ou le nombre de véhicules logiques lors d’une réorganisation.
- Après un déplacement, exécuter les trois suites ci-dessous et inspecter les journaux : Godot peut retourner le code 0 malgré une erreur de script.

```bash
godot --headless --path . --script res://tests/integration/smoke_test.gd
godot --headless --path . --script res://tests/quality/quality_test.gd
godot --headless --path . --script res://tests/rendering/camera_clearance.gd
```
