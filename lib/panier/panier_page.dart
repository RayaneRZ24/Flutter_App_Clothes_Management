import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import '../catalogue/photo_vetement.dart';
import '../catalogue/vetement.dart';

class PanierPage extends StatefulWidget {
  const PanierPage({
    super.key,
    required this.catalogue,
    required this.articles,
    required this.retirer,
  });

  final AsyncSnapshot<List<Vetement>> catalogue;
  final Stream<List<String>> articles;
  final Future<void> Function(String) retirer;

  @override
  State<PanierPage> createState() => _PanierPageState();
}

class _PanierPageState extends State<PanierPage> {
  final _retraitsEnCours = <String>{};

  Future<void> _retirer(String id) async {
    if (_retraitsEnCours.contains(id)) return;
    setState(() => _retraitsEnCours.add(id));

    try {
      await widget.retirer(id);
    } on FirebaseException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de retirer cet article. Réessaie.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _retraitsEnCours.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StreamBuilder<List<String>>(
      stream: widget.articles,
      builder: (context, panier) {
        if (panier.hasError) {
          final message = switch (panier.error) {
            FirebaseException(code: 'permission-denied') =>
              'L’accès au panier est refusé.',
            _ => 'Impossible de charger le panier.',
          };
          return Center(child: Text(message, textAlign: TextAlign.center));
        }
        if (panier.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final ids = panier.data ?? const <String>[];
        final catalogue = widget.catalogue;
        if (ids.isNotEmpty) {
          if (catalogue.hasError) {
            return const Center(
              child: Text('Impossible de charger les vêtements du panier.'),
            );
          }
          if (catalogue.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
        }

        final vetementsParId = {
          for (final vetement in catalogue.data ?? const <Vetement>[])
            vetement.id: vetement,
        };
        final total = ids.fold<num>(
          0,
          (somme, id) => somme + (vetementsParId[id]?.prix ?? 0),
        );

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ids.isEmpty
                      ? const Center(child: Text('Ton panier est vide.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: ids.length,
                          itemBuilder: (context, index) {
                            final id = ids[index];
                            final vetement = vetementsParId[id];
                            return _ArticlePanier(
                              key: ValueKey(id),
                              vetement: vetement,
                              retirer: _retraitsEnCours.contains(id)
                                  ? null
                                  : () => _retirer(id),
                            );
                          },
                        ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      Text('Total général', style: theme.textTheme.titleMedium),
                      Text(
                        formaterPrix(total),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ArticlePanier extends StatelessWidget {
  const _ArticlePanier({
    super.key,
    required this.vetement,
    required this.retirer,
  });

  final Vetement? vetement;
  final VoidCallback? retirer;

  @override
  Widget build(BuildContext context) {
    final article = vetement;
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 72,
              child: article == null
                  ? const Icon(Icons.checkroom_outlined)
                  : PhotoVetement(vetement: article),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article?.titre ?? 'Vêtement indisponible',
                    style: theme.textTheme.titleMedium,
                  ),
                  if (article != null) ...[
                    Text('Taille ${article.taille}'),
                    Text(article.prixAffiche),
                  ],
                ],
              ),
            ),
            IconButton(
              onPressed: retirer,
              tooltip: article == null
                  ? 'Retirer le vêtement indisponible'
                  : 'Retirer ${article.titre}',
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}
