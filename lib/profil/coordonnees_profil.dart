class CoordonneesProfil {
  const CoordonneesProfil({
    this.anniversaire = '',
    this.adresse = '',
    this.codePostal = '',
    this.ville = '',
  });

  final String anniversaire;
  final String adresse;
  final String codePostal;
  final String ville;

  factory CoordonneesProfil.depuisDocument(Map<String, dynamic>? donnees) {
    return CoordonneesProfil(
      anniversaire: donnees?['anniversaire'] as String? ?? '',
      adresse: donnees?['adresse'] as String? ?? '',
      codePostal: donnees?['codePostal'] as String? ?? '',
      ville: donnees?['ville'] as String? ?? '',
    );
  }

  Map<String, String> versDocument() => {
    'anniversaire': anniversaire,
    'adresse': adresse,
    'codePostal': codePostal,
    'ville': ville,
  };
}
