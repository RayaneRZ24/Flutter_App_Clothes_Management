import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tp2_vetements/catalogue/vetement.dart';
import 'package:tp2_vetements/connexion/connexion_page.dart';
import 'package:tp2_vetements/main.dart';

void main() {
  testWidgets('Le catalogue affiche les vêtements et ouvre leur détail', (
    tester,
  ) async {
    final catalogue = StreamController<List<Vetement>>();
    addTearDown(catalogue.close);

    await tester.pumpWidget(
      MyApp(
        accueil: Accueil(
          vetements: catalogue.stream,
          ajouterAuPanier: (_) async => true,
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    catalogue.add([
      Vetement.depuisDocument('tshirt-1', {
        'titre': 'T-shirt blanc',
        'taille': 'M',
        'prix': 129.5,
        'categorie': 'Haut',
        'marque': 'Marque démo',
        'imageAsset': 'assets/catalogue/tshirt-blanc.jpg',
      }),
    ]);
    await tester.pumpAndSettle();

    final navigation = find.byType(BottomNavigationBar);
    expect(tester.widget<BottomNavigationBar>(navigation).currentIndex, 0);
    expect(find.text('T-shirt blanc'), findsOneWidget);
    expect(find.text('Taille M'), findsOneWidget);
    expect(find.text('129,50 DH'), findsOneWidget);
    final vignette = tester.widget<Image>(find.byType(Image));
    expect(
      vignette.image,
      const AssetImage('assets/catalogue/tshirt-blanc.jpg'),
    );

    await tester.tap(find.text('T-shirt blanc'));
    await tester.pumpAndSettle();
    expect(find.text('Détail du vêtement'), findsOneWidget);
    expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
    await tester.scrollUntilVisible(find.text('Marque : Marque démo'), 100);
    await tester.pumpAndSettle();
    expect(find.text('Catégorie : Haut'), findsOneWidget);
    expect(find.text('Marque : Marque démo'), findsOneWidget);

    await tester.tap(find.text('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('T-shirt blanc'), findsOneWidget);
  });

  testWidgets('La fiche confirme l’ajout et gère le doublon ou l’erreur', (
    tester,
  ) async {
    const article = Vetement(
      id: 'jean-1',
      titre: 'Jean bleu',
      taille: 'M',
      prix: 249,
    );
    final premierAjout = Completer<bool>();
    var tentatives = 0;
    await tester.pumpWidget(
      MyApp(
        accueil: Accueil(
          vetements: Stream.value([article]),
          ajouterAuPanier: (vetement) async {
            expect(vetement.id, article.id);
            return switch (++tentatives) {
              1 => await premierAjout.future,
              2 => false,
              _ => throw FirebaseException(
                plugin: 'cloud_firestore',
                code: 'unavailable',
              ),
            };
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jean bleu'));
    await tester.pumpAndSettle();

    final ajouter = find.text('Ajouter au panier');
    await tester.tap(ajouter);
    await tester.pump();
    final bouton = find.byWidgetPredicate((widget) => widget is FilledButton);
    expect(find.text('Ajout en cours…'), findsOneWidget);
    expect(tester.widget<FilledButton>(bouton).onPressed, isNull);

    premierAjout.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('Article ajouté au panier.'), findsOneWidget);

    await tester.tap(ajouter);
    await tester.pumpAndSettle();
    expect(find.text('Cet article est déjà dans ton panier.'), findsOneWidget);

    await tester.tap(ajouter);
    await tester.pumpAndSettle();
    expect(
      find.text('Impossible d’ajouter cet article. Réessaie.'),
      findsOneWidget,
    );
    expect(tester.widget<FilledButton>(bouton).onPressed, isNotNull);
    expect(tentatives, 3);
  });

  testWidgets('Le catalogue distingue une liste vide et un accès refusé', (
    tester,
  ) async {
    final catalogue = StreamController<List<Vetement>>();
    addTearDown(catalogue.close);
    await tester.pumpWidget(
      MyApp(
        accueil: Accueil(
          vetements: catalogue.stream,
          ajouterAuPanier: (_) async => true,
        ),
      ),
    );

    catalogue.add([]);
    await tester.pumpAndSettle();
    expect(find.text('Aucun vêtement disponible.'), findsOneWidget);

    catalogue.addError(
      FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
    );
    await tester.pumpAndSettle();
    expect(find.text('L’accès au catalogue est refusé.'), findsOneWidget);
  });

  testWidgets('Le catalogue défile et la barre permet de changer d’onglet', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 600);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final articles = [
      for (var numero = 1; numero <= 20; numero++)
        Vetement(
          id: 'article-$numero',
          titre: 'Vêtement $numero',
          taille: 'M',
          prix: 129,
        ),
    ];
    await tester.pumpWidget(
      MyApp(
        accueil: Accueil(
          vetements: Stream.value(articles),
          ajouterAuPanier: (_) async => true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final dernier = find.text('Vêtement 20');
    expect(dernier, findsNothing);
    await tester.scrollUntilVisible(dernier, 250);
    await tester.pumpAndSettle();
    expect(dernier.hitTestable(), findsOneWidget);

    final navigation = find.byType(BottomNavigationBar);
    await tester.tap(find.text('Panier'));
    await tester.pumpAndSettle();
    expect(tester.widget<BottomNavigationBar>(navigation).currentIndex, 1);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(tester.widget<BottomNavigationBar>(navigation).currentIndex, 2);
    await tester.tap(find.text('Acheter'));
    await tester.pumpAndSettle();
    expect(tester.widget<BottomNavigationBar>(navigation).currentIndex, 0);
    expect(dernier.hitTestable(), findsOneWidget);
  });

  testWidgets('La connexion valide les champs et affiche un refus', (
    tester,
  ) async {
    var tentatives = 0;
    await tester.pumpWidget(
      MyApp(
        accueil: ConnexionPage(
          connecter: (email, motDePasse) async {
            tentatives++;
            expect(email, 'demo@example.com');
            expect(motDePasse, 'exemple-test');
            throw FirebaseAuthException(code: 'invalid-credential');
          },
        ),
      ),
    );

    final bouton = find.text('Se connecter');
    await tester.tap(bouton);
    await tester.pumpAndSettle();
    expect(tentatives, 0);
    expect(find.text('Saisis ton login.'), findsOneWidget);
    expect(find.text('Saisis ton mot de passe.'), findsOneWidget);

    final champs = find.byType(TextFormField);
    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
      isTrue,
    );
    await tester.enterText(champs.first, ' demo@example.com ');
    await tester.enterText(champs.last, 'exemple-test');
    await tester.tap(bouton);
    await tester.pumpAndSettle();
    expect(tentatives, 1);
    expect(find.text('Login ou mot de passe incorrect.'), findsOneWidget);
  });
}
