import 'package:material_ui/material_ui.dart';

import 'vetement.dart';

class PhotoVetement extends StatelessWidget {
  const PhotoVetement({
    super.key,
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
