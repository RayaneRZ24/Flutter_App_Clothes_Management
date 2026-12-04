import 'dart:js_interop';
import 'dart:typed_data';

@JS('classerPhotoTinyClip')
external JSPromise<_ResultatTinyClip> _classer(JSUint8Array photo);

extension type _ResultatTinyClip(JSObject _) implements JSObject {
  external String? get categorie;
  external String? get erreur;
}

Future<String> classerPhoto(Uint8List photo) async {
  final _ResultatTinyClip resultat;
  try {
    resultat = await _classer(photo.toJS).toDart;
  } on Object {
    throw const FormatException(
      'TinyCLIP est indisponible. Relance l’analyse.',
    );
  }

  if (resultat.erreur != null) {
    throw const FormatException(
      'TinyCLIP n’a pas pu analyser la photo. Vérifie ta connexion et réessaie.',
    );
  }
  final categorie = resultat.categorie;
  if (categorie == null) {
    throw const FormatException(
      'Choisis une photo cadrée sur un pantalon, un short ou un haut.',
    );
  }
  return categorie;
}
