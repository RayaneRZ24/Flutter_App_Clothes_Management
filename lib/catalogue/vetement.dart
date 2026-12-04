import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

class Vetement {
  const Vetement({
    required this.id,
    required this.titre,
    required this.taille,
    required this.prix,
    this.categorie,
    this.marque,
    this.imageUrl,
    this.imageAsset,
    this.imageBytes,
  });

  final String id;
  final String titre;
  final String taille;
  final num prix;
  final String? categorie;
  final String? marque;
  final String? imageUrl;
  final String? imageAsset;
  final Uint8List? imageBytes;

  factory Vetement.depuisDocument(String id, Map<String, dynamic> donnees) {
    final titre = _texte(donnees['titre']);
    final taille = _texte(donnees['taille']);
    final prix = donnees['prix'];

    if (titre == null ||
        taille == null ||
        prix is! num ||
        !prix.isFinite ||
        prix < 0) {
      throw FormatException('Document vêtement incomplet ou invalide : $id');
    }

    return Vetement(
      id: id,
      titre: titre,
      taille: taille,
      prix: prix,
      categorie: _texte(donnees['categorie']),
      marque: _texte(donnees['marque']),
      imageUrl: _texte(donnees['imageUrl']),
      imageAsset: _texte(donnees['imageAsset']),
      imageBytes: switch (donnees['imageBytes']) {
        Blob(:final bytes) when bytes.isNotEmpty => bytes,
        _ => null,
      },
    );
  }

  String get prixAffiche => formaterPrix(prix);

  static String? _texte(Object? valeur) {
    if (valeur is! String) return null;
    final texte = valeur.trim();
    return texte.isEmpty ? null : texte;
  }
}

String formaterPrix(num prix) {
  final decimales = prix % 1 == 0 ? 0 : 2;
  return '${prix.toStringAsFixed(decimales).replaceFirst('.', ',')} DH';
}
