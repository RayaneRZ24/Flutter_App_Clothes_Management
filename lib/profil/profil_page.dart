import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'coordonnees_profil.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({
    super.key,
    required this.login,
    required this.charger,
    required this.enregistrer,
    required this.changerMotDePasse,
    required this.deconnecter,
    this.ouvrirAjoutVetement,
  });

  final String login;
  final Future<CoordonneesProfil> Function() charger;
  final Future<void> Function(CoordonneesProfil) enregistrer;
  final Future<void> Function(String nouveau, {String? actuel})
  changerMotDePasse;
  final Future<void> Function() deconnecter;
  final VoidCallback? ouvrirAjoutVetement;

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  final _formulaire = GlobalKey<FormState>();
  final _anniversaire = TextEditingController();
  final _adresse = TextEditingController();
  final _codePostal = TextEditingController();
  final _ville = TextEditingController();
  final _motDePasse = TextEditingController();
  late Future<void> _chargement = _charger();
  bool _actionEnCours = false;

  @override
  void dispose() {
    _anniversaire.dispose();
    _adresse.dispose();
    _codePostal.dispose();
    _ville.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    final profil = await widget.charger();
    if (!mounted) return;
    _anniversaire.text = profil.anniversaire;
    _adresse.text = profil.adresse;
    _codePostal.text = profil.codePostal;
    _ville.text = profil.ville;
  }

  Future<void> _enregistrer() async {
    if (_actionEnCours || !_formulaire.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _actionEnCours = true);

    try {
      await widget.enregistrer(
        CoordonneesProfil(
          anniversaire: _anniversaire.text.trim(),
          adresse: _adresse.text.trim(),
          codePostal: _codePostal.text,
          ville: _ville.text.trim(),
        ),
      );
      _afficherMessage('Profil enregistré.');
    } on FirebaseException {
      _afficherMessage('Impossible d’enregistrer le profil. Réessaie.');
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  Future<void> _changerMotDePasse() async {
    if (_actionEnCours) return;
    final nouveau = _motDePasse.text;
    if (nouveau.isEmpty) {
      _afficherMessage('Saisis un nouveau mot de passe.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _actionEnCours = true);

    try {
      try {
        await widget.changerMotDePasse(nouveau);
      } on FirebaseAuthException catch (erreur) {
        if (erreur.code != 'requires-recent-login') rethrow;
        if (!mounted) return;
        final actuel = await _demanderMotDePasseActuel();
        if (!mounted || actuel == null) return;
        await widget.changerMotDePasse(nouveau, actuel: actuel);
      }
      if (!mounted) return;
      _motDePasse.clear();
      _afficherMessage('Mot de passe modifié.');
    } on FirebaseAuthException catch (erreur) {
      final message = switch (erreur.code) {
        'weak-password' || 'password-does-not-meet-requirements' =>
          'Choisis un mot de passe plus fort.',
        'invalid-credential' ||
        'wrong-password' => 'Le mot de passe actuel est incorrect.',
        'too-many-requests' => 'Trop de tentatives. Réessaie plus tard.',
        _ => 'Impossible de modifier le mot de passe. Réessaie.',
      };
      _afficherMessage(message);
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  Future<String?> _demanderMotDePasseActuel() {
    final formulaire = GlobalKey<FormState>();
    var motDePasseActuel = '';
    return showDialog<String>(
      context: context,
      builder: (contexteDialogue) => AlertDialog(
        title: const Text('Confirmer ton identité'),
        content: Form(
          key: formulaire,
          child: TextFormField(
            autofocus: true,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Mot de passe actuel'),
            onChanged: (valeur) => motDePasseActuel = valeur,
            validator: (valeur) => valeur == null || valeur.isEmpty
                ? 'Saisis ton mot de passe actuel.'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexteDialogue).pop(),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (formulaire.currentState!.validate()) {
                Navigator.of(contexteDialogue).pop(motDePasseActuel);
              }
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }

  Future<void> _deconnecter() async {
    if (_actionEnCours) return;
    setState(() => _actionEnCours = true);
    try {
      await widget.deconnecter();
    } on FirebaseAuthException {
      _afficherMessage('La déconnexion a échoué. Réessaie.');
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  void _afficherMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String? _validerAnniversaire(String? valeur) {
    final texte = valeur?.trim() ?? '';
    if (texte.isEmpty) return null;
    final format = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(texte);
    if (format == null) return 'Utilise le format JJ/MM/AAAA.';

    final jour = int.parse(format[1]!);
    final mois = int.parse(format[2]!);
    final annee = int.parse(format[3]!);
    final date = DateTime(annee, mois, jour);
    if (annee == 0 || date.month != mois || date.day != jour) {
      return 'Saisis une date valide.';
    }
    return date.isAfter(DateTime.now()) ? 'La date est dans le futur.' : null;
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextFormField(
              initialValue: widget.login,
              readOnly: true,
              decoration: const InputDecoration(labelText: 'Login'),
            ),
            const SizedBox(height: 16),
            FutureBuilder<void>(
              future: _chargement,
              builder: (context, chargement) {
                if (chargement.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (chargement.hasError) {
                  return Column(
                    children: [
                      const Text('Impossible de charger le profil.'),
                      TextButton(
                        onPressed: () =>
                            setState(() => _chargement = _charger()),
                        child: const Text('Réessayer'),
                      ),
                    ],
                  );
                }
                return _champsDuProfil();
              },
            ),
            const SizedBox(height: 20),
            if (widget.ouvrirAjoutVetement != null) ...[
              OutlinedButton.icon(
                onPressed: _actionEnCours ? null : widget.ouvrirAjoutVetement,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un vêtement'),
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton(
              onPressed: _actionEnCours ? null : _deconnecter,
              child: const Text('Se déconnecter'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _champsDuProfil() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Form(
          key: _formulaire,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _anniversaire,
                enabled: !_actionEnCours,
                keyboardType: TextInputType.datetime,
                decoration: const InputDecoration(
                  labelText: 'Anniversaire',
                  hintText: 'JJ/MM/AAAA',
                ),
                validator: _validerAnniversaire,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _adresse,
                enabled: !_actionEnCours,
                decoration: const InputDecoration(labelText: 'Adresse'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _codePostal,
                enabled: !_actionEnCours,
                decoration: const InputDecoration(labelText: 'Code postal'),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ville,
                enabled: !_actionEnCours,
                decoration: const InputDecoration(labelText: 'Ville'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _actionEnCours ? null : _enregistrer,
                child: const Text('Valider'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Divider(),
        TextFormField(
          controller: _motDePasse,
          enabled: !_actionEnCours,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Nouveau mot de passe'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _actionEnCours ? null : _changerMotDePasse,
          child: const Text('Modifier le mot de passe'),
        ),
      ],
    );
  }
}
