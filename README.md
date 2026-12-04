# tp2_vetements

A new Flutter project.

## Tester l’US6 sur Chrome

Depuis la racine du dépôt, lance l’application dans Chrome.

```powershell
flutter pub get
flutter run -d chrome
```

Chrome télécharge [TinyCLIP 39M](https://huggingface.co/onnx-community/TinyCLIP-ViT-39M-16-Text-19M-YFCC15M-ONNX)
au premier import. Les poids quantifiés font environ 85 Mo. Une connexion
Internet est nécessaire pour télécharger le modèle et accéder à Firebase.
TinyCLIP compare l’image aux descriptions des catégories dans le navigateur.
L’analyse ne demande ni clé API ni serveur à lancer.

Ouvrir **Profil → Ajouter un vêtement**, importer une photo du tableau et
vérifier que la catégorie s’affiche. Compléter le titre, la taille, la marque
et le prix en chiffres. Après **Valider**, ouvrir **Acheter** pour retrouver
le nouveau vêtement. Firestore sauvegarde la photo au clic sur **Valider**.

Ces quatre photos, regroupées dans `photos_test_us6`, sont distinctes des
articles du catalogue initial. Les images ont été redimensionnées ou
réencodées en JPEG.

| Photo | Catégorie attendue | Crédit et licence |
| --- | --- | --- |
| `pantalon-jean.jpg` | Pantalon | [The Metropolitan Museum of Art via Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Jeans_MET_1978.175.2_B.jpg), [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `short-cargo.jpg` | Short | [Punker1999 via Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Cargo_shorts.jpg), [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `short-cargo-carreaux.jpg` | Short | [Whoisjohngalt via Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Cargo_Shorts_2018.jpg), [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |
| `haut-tshirt.jpg` | Haut | [Lateiner via Wikimedia Commons](https://commons.wikimedia.org/wiki/File:T-shirt.jpg), [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
