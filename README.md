# Vestiaire – TP2 Flutter

## Objectif du TP

Vestiaire est une application de vente de vêtements. Le but du TP était de réaliser une première version qui couvre le parcours d’un client, de la connexion jusqu’à la vérification du panier. L’application permet aussi à un utilisateur connecté de mettre un vêtement dans le catalogue. C’est pendant cet ajout que l’IA intervient pour reconnaître la catégorie à partir de la photo.

J’ai gardé une présentation proche d’une application mobile, avec une liste verticale et trois onglets en bas de l’écran, **Acheter**, **Panier** et **Profil**. La version de rendu se lance dans Chrome.

## Lancer l’application

Il faut Flutter avec une version de Dart compatible avec `^3.14.0`, Chrome et une connexion Internet. Depuis le dossier du projet, lancer les commandes suivantes.

```powershell
flutter pub get
flutter run -d chrome
```

La configuration Firebase est déjà incluse dans le projet. La connexion Internet sert à accéder à Firebase et à télécharger le modèle lors du premier essai de la classification.

## Comptes de test

Les identifiants des deux comptes sont fournis dans la copie du README jointe au mail de rendu.

## Fonctionnalités réalisées

### US1 – Connexion

L’utilisateur saisit son adresse mail et son mot de passe. Le champ du mot de passe est masqué et le formulaire vérifie que les champs nécessaires sont remplis. Firebase Authentication valide les identifiants. Si la connexion réussit, l’application ouvre l’onglet **Acheter**. En cas d’erreur, un message s’affiche et l’utilisateur peut réessayer.

### US2 – Catalogue

L’onglet **Acheter** affiche les vêtements lus depuis Firestore. Dans la liste, on voit la photo, le titre, la taille et le prix de chaque article. Un clic sur un vêtement ouvre sa fiche. La liste se met à jour quand un vêtement est ajouté à la base.

### US3 – Détail d’un vêtement

La fiche présente aussi la catégorie et la marque. J’ai ajouté le choix de la taille, de S à XL, et de la quantité avant l’ajout au panier. Le sous-total de l’article change quand on modifie la quantité. Si on ajoute de nouveau le même vêtement dans la même taille, les quantités s’additionnent. Si on choisit une autre taille, elle apparaît sur une ligne séparée.

### US4 – Panier

Le panier est associé au compte connecté. Chaque ligne affiche notamment la taille choisie et la quantité. Le total général correspond à la somme du prix de chaque article multiplié par sa quantité. La croix à droite d’une ligne permet de la retirer et le total est recalculé. Le parcours s’arrête à la vérification du panier, comme prévu dans le sujet.

### US5 – Profil

Le profil affiche l’adresse de connexion en lecture seule. La date de naissance, l’adresse, le code postal et la ville peuvent être modifiés puis enregistrés avec **Valider**. Le champ du code postal accepte les chiffres. Le profil permet aussi de changer le mot de passe et de revenir à l’écran de connexion avec **Se déconnecter**.

### US6 – Ajouter un vêtement avec l’IA

On ouvre **Ajouter un vêtement** depuis le profil, puis on choisit une photo. La catégorie se remplit après l’analyse et reste en lecture seule. Il reste à saisir le titre, la taille, la marque et le prix en chiffres. Le bouton **Valider** enregistre le vêtement et sa photo dans Firestore. On peut ensuite le retrouver dans **Acheter**.

## Comment les données sont organisées

J’ai utilisé Firebase Authentication pour savoir qui est connecté et Cloud Firestore pour les données de l’application.

| Données | Emplacement dans Firestore | Utilisation |
| --- | --- | --- |
| Vêtements | `vetements/{id}` | Catalogue commun aux comptes connectés |
| Panier | `users/{uid}/panier/{ligne}` | Articles, tailles et quantités du compte connecté |
| Profil | `users/{uid}/profil/coordonnees` | Coordonnées modifiables du compte connecté |

L’`uid` est l’identifiant que Firebase attribue à chaque compte. Il sert à retrouver le panier et le profil du bon utilisateur. Les règles Firestore limitent l’accès à ces données à leur propriétaire. Les écrans sont rangés par fonctionnalité dans `lib`. Le fichier `main.dart` initialise Firebase, suit la session et relie les écrans aux données.

## Comment la photo est classée

Pour la classification, j’ai utilisé [TinyCLIP](https://huggingface.co/onnx-community/TinyCLIP-ViT-39M-16-Text-19M-YFCC15M-ONNX). À l’import, le modèle compare la photo à des descriptions comme « jean », « short cargo » ou « t-shirt ». La description qui correspond le mieux donne l’une des trois catégories du formulaire, **Pantalon**, **Short** ou **Haut**. Si la meilleure correspondance fait partie des exemples hors catégorie, comme une chaussure, le formulaire demande de choisir une autre photo.

L’analyse s’exécute dans Chrome, dans un Web Worker, sans clé API à renseigner. Au premier import, le navigateur doit télécharger le modèle (environ 85 Mo). La photo du vêtement est enregistrée dans Firestore quand on valide le formulaire.

## Vérifier le résultat

1. Se connecter avec le premier compte. Ouvrir un vêtement et ajouter deux exemplaires en taille M, puis un en taille L. Le panier doit afficher deux lignes et additionner les trois exemplaires dans le total.
2. Retirer une ligne, puis se connecter avec le deuxième compte. Le total doit changer après le retrait et le deuxième compte doit retrouver son propre panier.
3. Modifier une coordonnée dans **Profil**, valider, puis rouvrir l’onglet pour vérifier la valeur enregistrée.
4. Depuis **Ajouter un vêtement**, essayer une photo du tableau ci-dessous. Vérifier la catégorie affichée, compléter le formulaire, valider, puis retrouver l’article dans le catalogue.

Les tests Flutter couvrent entre autres la navigation, la validation des formulaires, le panier et le comportement du formulaire d’ajout quand une photo est reconnue ou refusée. On peut les lancer avec `flutter test`.

## Photos pour tester l’IA

Les quatre photos du dossier [photos_test_us6](photos_test_us6) sont distinctes de celles du catalogue. Elles ont été redimensionnées ou réencodées en JPEG.

| Photo | Catégorie attendue | Crédit et licence |
| --- | --- | --- |
| [pantalon-jean.jpg](photos_test_us6/pantalon-jean.jpg) | Pantalon | [The Metropolitan Museum of Art via Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Jeans_MET_1978.175.2_B.jpg), [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |
| [short-cargo.jpg](photos_test_us6/short-cargo.jpg) | Short | [Punker1999 via Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Cargo_shorts.jpg), [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |
| [short-cargo-carreaux.jpg](photos_test_us6/short-cargo-carreaux.jpg) | Short | [Whoisjohngalt via Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Cargo_Shorts_2018.jpg), [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |
| [haut-tshirt.jpg](photos_test_us6/haut-tshirt.jpg) | Haut | [Lateiner via Wikimedia Commons](https://commons.wikimedia.org/wiki/File:T-shirt.jpg), [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |

Les sources des photos du catalogue sont dans [les crédits du catalogue](assets/catalogue/credits.md).
