import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'vetement.dart';

class AcheterPage extends StatelessWidget {
  const AcheterPage({super.key, required this.vetements});

  final Stream<List<Vetement>> vetements;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Vetement>>(
      stream: vetements,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final erreur = snapshot.error;
          final message = switch (erreur) {
            FirebaseException(code: 'permission-denied') =>
              'L’accès au catalogue est refusé.',
            FormatException() => 'Un vêtement du catalogue est mal renseigné.',
            _ => 'Impossible de charger les vêtements.',
          };
          return Center(child: Text(message, textAlign: TextAlign.center));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final articles = snapshot.data ?? const <Vetement>[];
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
                      builder: (context) => _DetailVetement(vetement: vetement),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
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
                child: _PhotoVetement(vetement: vetement),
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

class _DetailVetement extends StatelessWidget {
  const _DetailVetement({required this.vetement});

  final Vetement vetement;

  @override
  Widget build(BuildContext context) {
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
                child: _PhotoVetement(
                  vetement: vetement,
                  ajustement: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 16),
              Text(vetement.titre, style: theme.textTheme.headlineSmall),
              Text(vetement.prixAffiche, style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              Text('Taille : ${vetement.taille}'),
              if (vetement.categorie != null)
                Text('Catégorie : ${vetement.categorie}'),
              if (vetement.marque != null) Text('Marque : ${vetement.marque}'),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoVetement extends StatelessWidget {
  const _PhotoVetement({
    required this.vetement,
    this.ajustement = BoxFit.cover,
  });

  final Vetement vetement;
  final BoxFit ajustement;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(vetement.imageUrl ?? '');
    final imageParDefaut = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.checkroom, size: 32)),
    );

    final photoDistante =
        uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? Image.network(
            uri.toString(),
            fit: ajustement,
            excludeFromSemantics: true,
            errorBuilder: (context, error, stackTrace) => imageParDefaut,
          )
        : imageParDefaut;
    final asset = vetement.imageAsset;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: const Color(0xFFEDE5D9),
        child: asset == null
            ? photoDistante
            : Image.asset(
                asset,
                fit: ajustement,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stackTrace) => photoDistante,
              ),
      ),
    );
  }
}
