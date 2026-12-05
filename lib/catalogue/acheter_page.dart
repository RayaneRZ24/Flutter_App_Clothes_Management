import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import '../panier/ligne_panier.dart';
import 'photo_vetement.dart';
import 'vetement.dart';

class AcheterPage extends StatelessWidget {
  const AcheterPage({
    super.key,
    required this.catalogue,
    required this.ajouterAuPanier,
  });

  final AsyncSnapshot<List<Vetement>> catalogue;
  final Future<bool> Function(Vetement, String, int) ajouterAuPanier;

  @override
  Widget build(BuildContext context) {
    if (catalogue.hasError) {
      final erreur = catalogue.error;
      final message = switch (erreur) {
        FirebaseException(code: 'permission-denied') =>
          'L’accès au catalogue est refusé.',
        FormatException() => 'Un vêtement du catalogue est mal renseigné.',
        _ => 'Impossible de charger les vêtements.',
      };
      return Center(child: Text(message, textAlign: TextAlign.center));
    }

    if (catalogue.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }

    final articles = catalogue.data ?? const <Vetement>[];
    if (articles.isEmpty) {
      return const Center(child: Text('Aucun vêtement disponible.'));
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: articles.length,
          itemBuilder: (context, index) {
            final vetement = articles[index];
            return _CarteVetement(
              key: ValueKey(vetement.id),
              vetement: vetement,
              ouvrir: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (context) => _DetailVetement(
                    vetement: vetement,
                    ajouterAuPanier: (taille, quantite) =>
                        ajouterAuPanier(vetement, taille, quantite),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CarteVetement extends StatelessWidget {
  const _CarteVetement({
    super.key,
    required this.vetement,
    required this.ouvrir,
  });

  final Vetement vetement;
  final VoidCallback ouvrir;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: ouvrir,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: PhotoVetement(vetement: vetement),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(vetement.titre, style: theme.textTheme.titleMedium),
                    Text('Taille ${vetement.taille}'),
                    const SizedBox(height: 4),
                    Text(
                      vetement.prixAffiche,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailVetement extends StatefulWidget {
  const _DetailVetement({
    required this.vetement,
    required this.ajouterAuPanier,
  });

  final Vetement vetement;
  final Future<bool> Function(String, int) ajouterAuPanier;

  @override
  State<_DetailVetement> createState() => _DetailVetementState();
}

class _DetailVetementState extends State<_DetailVetement> {
  late String _taille = LignePanier.tailles.contains(widget.vetement.taille)
      ? widget.vetement.taille
      : 'M';
  int _quantite = 1;
  bool _ajoutEnCours = false;

  Future<void> _ajouterAuPanier() async {
    if (_ajoutEnCours) return;
    setState(() => _ajoutEnCours = true);

    String message;
    try {
      final ajoute = await widget.ajouterAuPanier(_taille, _quantite);
      message = ajoute
          ? 'Article ajouté au panier.'
          : 'La quantité maximale pour cette taille est atteinte.';
    } on FirebaseException {
      message = 'Impossible d’ajouter cet article. Réessaie.';
    } finally {
      if (mounted) setState(() => _ajoutEnCours = false);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final vetement = widget.vetement;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Détail du vêtement')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SizedBox(
                height: 360,
                child: PhotoVetement(
                  vetement: vetement,
                  ajustement: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 16),
              Text(vetement.titre, style: theme.textTheme.headlineSmall),
              Text(vetement.prixAffiche, style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              if (vetement.categorie != null)
                Text('Catégorie : ${vetement.categorie}'),
              if (vetement.marque != null) Text('Marque : ${vetement.marque}'),
              const SizedBox(height: 16),
              const Text('Taille'),
              Wrap(
                spacing: 8,
                children: [
                  for (final taille in LignePanier.tailles)
                    ChoiceChip(
                      label: Text(taille),
                      selected: _taille == taille,
                      onSelected: _ajoutEnCours
                          ? null
                          : (_) => setState(() => _taille = taille),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Quantité'),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Diminuer la quantité',
                    onPressed: _ajoutEnCours || _quantite == 1
                        ? null
                        : () => setState(() => _quantite--),
                    icon: const Icon(Icons.remove),
                  ),
                  SizedBox(
                    width: 36,
                    child: Text('$_quantite', textAlign: TextAlign.center),
                  ),
                  IconButton(
                    tooltip: 'Augmenter la quantité',
                    onPressed:
                        _ajoutEnCours || _quantite == LignePanier.quantiteMax
                        ? null
                        : () => setState(() => _quantite++),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              Text(
                'Sous-total : ${formaterPrix(vetement.prix * _quantite)}',
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _ajoutEnCours ? null : _ajouterAuPanier,
                icon: const Icon(Icons.add_shopping_cart),
                label: Text(
                  _ajoutEnCours ? 'Ajout en cours…' : 'Ajouter au panier',
                ),
              ),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Retour'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
