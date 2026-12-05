class LignePanier {
  const LignePanier({
    required this.id,
    required this.vetementId,
    this.taille,
    this.quantite = 1,
  });

  static const tailles = ['S', 'M', 'L', 'XL'];
  static const quantiteMax = 99;

  final String id;
  final String vetementId;
  final String? taille;
  final int quantite;

  factory LignePanier.depuisDocument(String id, Map<String, dynamic> donnees) {
    return LignePanier(
      id: id,
      vetementId: donnees['vetementId'] as String? ?? id,
      taille: donnees['taille'] as String?,
      quantite: donnees['quantite'] as int? ?? 1,
    );
  }
}
