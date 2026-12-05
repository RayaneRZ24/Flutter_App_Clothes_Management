import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tp2_vetements/main.dart';
import 'package:tp2_vetements/profil/coordonnees_profil.dart';
import 'package:tp2_vetements/profil/profil_page.dart';

Finder champ(String libelle) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == libelle,
);

void main() {
  testWidgets('Le profil valide et recharge les coordonnées enregistrées', (
    tester,
  ) async {
    var donnees = const CoordonneesProfil(ville: 'Rabat');
    var enregistrements = 0;
    var deconnexions = 0;
    Widget application() => MyApp(
      accueil: Accueil(
        vetements: const Stream.empty(),
        articlesDuPanier: const Stream.empty(),
        ajouterAuPanier: (_, _, _) async => true,
        retirerDuPanier: (_) async {},
        profil: ProfilPage(
          login: 'test@example.com',
          charger: () async => donnees,
          enregistrer: (profil) async {
            enregistrements++;
            donnees = profil;
          },
          changerMotDePasse: (_, {actuel}) async {},
          deconnecter: () async => deconnexions++,
        ),
      ),
    );

    await tester.pumpWidget(application());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('test@example.com'), findsOneWidget);
    expect(tester.widget<TextField>(champ('Login')).readOnly, isTrue);
    expect(find.text('Rabat'), findsOneWidget);
    final postal = champ('Code postal');
    expect(tester.widget<TextField>(postal).keyboardType, TextInputType.number);
    await tester.enterText(postal, '06A000');
    await tester.enterText(champ('Ville'), '  Nice ');
    await tester.enterText(champ('Adresse'), '10 rue du Port');
    await tester.enterText(champ('Anniversaire'), '31/02/2000');
    final valider = find.text('Valider');
    await tester.ensureVisible(valider);
    await tester.tap(valider);
    await tester.pumpAndSettle();
    expect(enregistrements, 0);
    expect(find.text('Saisis une date valide.'), findsOneWidget);

    await tester.enterText(champ('Anniversaire'), '29/02/2000');
    await tester.ensureVisible(valider);
    await tester.tap(valider);
    await tester.pumpAndSettle();
    expect(enregistrements, 1);
    expect(donnees.versDocument(), {
      'anniversaire': '29/02/2000',
      'adresse': '10 rue du Port',
      'codePostal': '06000',
      'ville': 'Nice',
    });
    expect(find.text('Profil enregistré.'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Se déconnecter'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Se déconnecter'));
    await tester.pumpAndSettle();
    expect(deconnexions, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(application());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Nice'), findsOneWidget);
    expect(find.text('06000'), findsOneWidget);
  });

  testWidgets('Le mot de passe est masqué et peut demander une confirmation', (
    tester,
  ) async {
    final confirmations = <String?>[];
    await tester.pumpWidget(
      MyApp(
        accueil: Scaffold(
          body: ProfilPage(
            login: 'test@example.com',
            charger: () async => const CoordonneesProfil(),
            enregistrer: (_) async =>
                fail('Enregistrement Firestore inattendu'),
            changerMotDePasse: (nouveau, {actuel}) async {
              expect(nouveau, 'Nouveau123!');
              confirmations.add(actuel);
              if (actuel == null) {
                throw FirebaseAuthException(code: 'requires-recent-login');
              }
            },
            deconnecter: () async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final nouveau = champ('Nouveau mot de passe');
    final modifier = find.text('Modifier le mot de passe');
    await tester.ensureVisible(nouveau);
    expect(tester.widget<TextField>(nouveau).obscureText, isTrue);
    expect(tester.widget<TextField>(nouveau).controller!.text, isEmpty);
    await tester.enterText(nouveau, 'Nouveau123!');
    await tester.ensureVisible(modifier);
    await tester.tap(modifier);
    await tester.pumpAndSettle();

    final actuel = champ('Mot de passe actuel');
    expect(tester.widget<TextField>(actuel).obscureText, isTrue);
    await tester.enterText(actuel, 'Actuel123!');
    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();
    expect(confirmations, [null, 'Actuel123!']);
    expect(find.text('Mot de passe modifié.'), findsOneWidget);
    expect(tester.widget<TextField>(nouveau).controller!.text, isEmpty);
  });
}
