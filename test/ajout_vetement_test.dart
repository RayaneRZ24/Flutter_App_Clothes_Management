import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tp2_vetements/catalogue/ajout_vetement_page.dart';
import 'package:tp2_vetements/catalogue/photo_vetement.dart';
import 'package:tp2_vetements/catalogue/vetement.dart';

Finder champ(String libelle) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == libelle,
);

void main() {
  testWidgets(
    'Une photo classée peut être enregistrée avec les champs saisis',
    (tester) async {
      final photo = File('photos_test_us6/pantalon-jean.jpg').readAsBytesSync();
      NouveauVetement? enregistre;
      var tentatives = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: AjoutVetementPage(
            choisirPhoto: () async => photo,
            classerPhoto: (bytes) async {
              expect(bytes, photo);
              if (++tentatives == 1) {
                throw const FormatException('TinyCLIP est indisponible.');
              }
              return 'Pantalon';
            },
            enregistrer: (vetement) async => enregistre = vetement,
          ),
        ),
      );
      await tester.tap(find.text('Importer une photo'));
      await tester.pumpAndSettle();
      expect(find.text('TinyCLIP est indisponible.'), findsOneWidget);
      await tester.tap(find.text('Relancer l’analyse'));
      await tester.pumpAndSettle();

      final categorie = tester.widget<TextField>(champ('Catégorie'));
      expect(categorie.readOnly, isTrue);
      expect(categorie.controller!.text, 'Pantalon');
      expect(find.byType(Image), findsOneWidget);
      await tester.enterText(champ('Titre'), ' Jean bleu ');
      await tester.enterText(champ('Taille'), 'M');
      await tester.enterText(champ('Marque'), 'Vestiaire');
      await tester.enterText(champ('Prix (DH)'), '24a9');
      final valider = find.text('Valider');
      await tester.scrollUntilVisible(
        valider,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(valider);
      await tester.pumpAndSettle();

      expect(enregistre?.titre, 'Jean bleu');
      expect(enregistre?.taille, 'M');
      expect(enregistre?.marque, 'Vestiaire');
      expect(enregistre?.prix, 249);
      expect(enregistre?.categorie, 'Pantalon');
      expect(enregistre?.photo, photo);
    },
  );

  testWidgets('Une photo non reconnue ne peut pas être enregistrée', (
    tester,
  ) async {
    final photo = await rootBundle.load('assets/catalogue/short-sable.jpg');
    await tester.pumpWidget(
      MaterialApp(
        home: AjoutVetementPage(
          choisirPhoto: () async => Uint8List.sublistView(photo),
          classerPhoto: (_) async =>
              throw const FormatException('Aucune catégorie reconnue.'),
          enregistrer: (_) async => fail('Ce vêtement n’a pas de catégorie.'),
        ),
      ),
    );
    await tester.tap(find.text('Importer une photo'));
    await tester.pumpAndSettle();
    expect(find.text('Aucune catégorie reconnue.'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    final valider = find.widgetWithText(FilledButton, 'Valider');
    await tester.scrollUntilVisible(
      valider,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.widget<FilledButton>(valider).onPressed, isNull);
  });

  testWidgets('Une photo stockée dans Firestore se lit dans le catalogue', (
    tester,
  ) async {
    final photo = Uint8List.sublistView(
      await rootBundle.load('assets/catalogue/tshirt-blanc.jpg'),
    );
    final vetement = Vetement.depuisDocument('tshirt', {
      'titre': 'T-shirt blanc',
      'taille': 'M',
      'prix': 129,
      'categorie': 'Haut',
      'imageBytes': Blob(photo),
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PhotoVetement(vetement: vetement)),
      ),
    );
    await tester.pumpAndSettle();
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<MemoryImage>());
    expect((image.image as MemoryImage).bytes, photo);
  });
}
