import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class NouveauVetement {
  const NouveauVetement({
    required this.titre,
    required this.taille,
    required this.marque,
    required this.prix,
    required this.categorie,
    required this.photo,
  });

  static const categories = ['Pantalon', 'Short', 'Haut'];
  static const tailleMaxPhoto = 350000;

  final String titre;
  final String taille;
  final String marque;
  final int prix;
  final String categorie;
  final Uint8List photo;
}

class AjoutVetementPage extends StatefulWidget {
  const AjoutVetementPage({
    super.key,
    required this.choisirPhoto,
    required this.enregistrer,
    required this.classerPhoto,
  });

  final Future<Uint8List?> Function() choisirPhoto;
  final Future<void> Function(NouveauVetement) enregistrer;
  final Future<String> Function(Uint8List) classerPhoto;

  @override
  State<AjoutVetementPage> createState() => _AjoutVetementPageState();
}

class _AjoutVetementPageState extends State<AjoutVetementPage> {
  final _formulaire = GlobalKey<FormState>();
  final _titre = TextEditingController();
  final _taille = TextEditingController();
  final _marque = TextEditingController();
  final _prix = TextEditingController();
  final _categorie = TextEditingController();
  Uint8List? _photo;
  bool _actionEnCours = false;
  String? _message;

  @override
  void dispose() {
    _titre.dispose();
    _taille.dispose();
    _marque.dispose();
    _prix.dispose();
    _categorie.dispose();
    super.dispose();
  }

  Future<void> _importerPhoto() async {
    if (_actionEnCours) return;
    setState(() => _actionEnCours = true);

    try {
      final photo = await widget.choisirPhoto();
      if (!mounted || photo == null) return;
      if (photo.isEmpty || photo.length > NouveauVetement.tailleMaxPhoto) {
        throw const FormatException('Choisis une photo plus légère.');
      }

      setState(() {
        _photo = photo;
        _categorie.clear();
        _message = null;
      });
      await _classerPhoto(photo);
    } on FormatException catch (erreur) {
      if (mounted) setState(() => _message = erreur.message);
    } on Exception {
      if (mounted) setState(() => _message = 'Impossible de traiter la photo.');
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  Future<void> _classerPhoto(Uint8List photo) async {
    setState(() => _message = 'Chargement du modèle et analyse de la photo…');

    try {
      final categorie = await widget.classerPhoto(photo);
      if (!NouveauVetement.categories.contains(categorie)) {
        throw const FormatException('La catégorie n’a pas pu être déterminée.');
      }
      if (!mounted) return;
      setState(() {
        _categorie.text = categorie;
        _message = null;
      });
    } on FormatException catch (erreur) {
      if (mounted) setState(() => _message = erreur.message);
    } on Exception {
      if (mounted) setState(() => _message = 'Impossible d’analyser la photo.');
    }
  }

  Future<void> _relancerAnalyse() async {
    final photo = _photo;
    if (_actionEnCours || photo == null) return;
    setState(() => _actionEnCours = true);
    try {
      await _classerPhoto(photo);
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  Future<void> _enregistrer() async {
    final photo = _photo;
    if (_actionEnCours || photo == null || _categorie.text.isEmpty) return;
    if (!_formulaire.currentState!.validate()) return;
    setState(() {
      _actionEnCours = true;
      _message = null;
    });

    try {
      await widget.enregistrer(
        NouveauVetement(
          titre: _titre.text.trim(),
          taille: _taille.text.trim(),
          marque: _marque.text.trim(),
          prix: int.parse(_prix.text),
          categorie: _categorie.text,
          photo: photo,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on FirebaseException {
      if (mounted) {
        setState(() => _message = 'Impossible d’enregistrer le vêtement.');
      }
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter un vêtement')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Form(
            key: _formulaire,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (photo != null)
                  Image.memory(photo, height: 180, fit: BoxFit.contain),
                OutlinedButton.icon(
                  onPressed: _actionEnCours ? null : _importerPhoto,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(
                    photo == null ? 'Importer une photo' : 'Changer la photo',
                  ),
                ),
                if (_message case final message?) ...[
                  const SizedBox(height: 8),
                  Semantics(liveRegion: true, child: Text(message)),
                ],
                if (photo != null && _categorie.text.isEmpty && !_actionEnCours)
                  TextButton(
                    onPressed: _relancerAnalyse,
                    child: const Text('Relancer l’analyse'),
                  ),
                const SizedBox(height: 12),
                _champ('Titre', _titre, 80),
                TextFormField(
                  controller: _categorie,
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Catégorie'),
                ),
                _champ('Taille', _taille, 20),
                _champ('Marque', _marque, 60),
                TextFormField(
                  controller: _prix,
                  enabled: !_actionEnCours,
                  decoration: const InputDecoration(labelText: 'Prix (DH)'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(7),
                  ],
                  validator: (valeur) => int.tryParse(valeur ?? '') == null
                      ? 'Saisis un prix.'
                      : null,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _actionEnCours || _categorie.text.isEmpty
                      ? null
                      : _enregistrer,
                  child: const Text('Valider'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _champ(String label, TextEditingController controleur, int longueur) {
    return TextFormField(
      controller: controleur,
      enabled: !_actionEnCours,
      decoration: InputDecoration(labelText: label),
      inputFormatters: [LengthLimitingTextInputFormatter(longueur)],
      validator: (valeur) => valeur?.trim().isNotEmpty == true
          ? null
          : 'Ce champ est obligatoire.',
    );
  }
}
