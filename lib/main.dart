import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogue/acheter_page.dart';
import 'catalogue/vetement.dart';
import 'connexion/connexion_page.dart';
import 'firebase_options.dart';
import 'panier/panier_page.dart';
import 'profil/coordonnees_profil.dart';
import 'profil/profil_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(MyApp(accueil: SessionFirebase(auth: FirebaseAuth.instance)));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.accueil});

  final Widget accueil;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vestiaire',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: accueil,
    );
  }
}

class SessionFirebase extends StatefulWidget {
  const SessionFirebase({super.key, required this.auth});

  final FirebaseAuth auth;

  @override
  State<SessionFirebase> createState() => _SessionFirebaseState();
}

class _SessionFirebaseState extends State<SessionFirebase> {
  late final _session = widget.auth.authStateChanges();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _session,
      builder: (context, etat) {
        if (etat.hasError) {
          return const Scaffold(
            body: Center(child: Text('Impossible de vérifier la connexion.')),
          );
        }
        if (etat.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final utilisateur = etat.data;
        if (utilisateur == null) {
          return ConnexionPage(
            connecter: (email, motDePasse) async {
              await widget.auth.signInWithEmailAndPassword(
                email: email,
                password: motDePasse,
              );
            },
          );
        }
        return _CatalogueConnecte(
          key: ValueKey(utilisateur.uid),
          utilisateur: utilisateur,
          deconnecter: widget.auth.signOut,
        );
      },
    );
  }
}

class _CatalogueConnecte extends StatefulWidget {
  const _CatalogueConnecte({
    super.key,
    required this.utilisateur,
    required this.deconnecter,
  });

  final User utilisateur;
  final Future<void> Function() deconnecter;

  @override
  State<_CatalogueConnecte> createState() => _CatalogueConnecteState();
}

class _CatalogueConnecteState extends State<_CatalogueConnecte> {
  late final _firestore = FirebaseFirestore.instance;
  late final _vetements = _firestore
      .collection('vetements')
      .snapshots()
      .map(
        (resultat) => [
          for (final document in resultat.docs)
            Vetement.depuisDocument(document.id, document.data()),
        ],
      );
  late final _compte = _firestore
      .collection('users')
      .doc(widget.utilisateur.uid);
  late final _panier = _compte.collection('panier');
  late final _profil = _compte.collection('profil').doc('coordonnees');
  late final _articlesDuPanier = _panier.snapshots().map(
    (resultat) => [for (final document in resultat.docs) document.id],
  );

  Future<bool> _ajouterAuPanier(Vetement vetement) {
    final article = _panier.doc(vetement.id);

    return _firestore.runTransaction((transaction) async {
      final document = await transaction.get(article);
      if (document.exists) return false;

      transaction.set(article, {'ajouteLe': FieldValue.serverTimestamp()});
      return true;
    });
  }

  Future<void> _changerMotDePasse(String nouveau, {String? actuel}) async {
    final utilisateur = widget.utilisateur;
    if (actuel != null) {
      final email = utilisateur.email;
      if (email == null) throw FirebaseAuthException(code: 'invalid-email');
      await utilisateur.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: actuel),
      );
    }
    await utilisateur.updatePassword(nouveau);
  }

  @override
  Widget build(BuildContext context) {
    return Accueil(
      vetements: _vetements,
      articlesDuPanier: _articlesDuPanier,
      ajouterAuPanier: _ajouterAuPanier,
      retirerDuPanier: (vetementId) => _panier.doc(vetementId).delete(),
      profil: ProfilPage(
        login: widget.utilisateur.email ?? '',
        charger: () async =>
            CoordonneesProfil.depuisDocument((await _profil.get()).data()),
        enregistrer: (coordonnees) => _profil.set(coordonnees.versDocument()),
        changerMotDePasse: _changerMotDePasse,
        deconnecter: widget.deconnecter,
      ),
    );
  }
}

class Accueil extends StatefulWidget {
  const Accueil({
    super.key,
    required this.vetements,
    required this.articlesDuPanier,
    required this.ajouterAuPanier,
    required this.retirerDuPanier,
    required this.profil,
  });

  final Stream<List<Vetement>> vetements;
  final Stream<List<String>> articlesDuPanier;
  final Future<bool> Function(Vetement) ajouterAuPanier;
  final Future<void> Function(String) retirerDuPanier;
  final Widget profil;

  @override
  State<Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<Accueil> {
  int _onglet = 0;

  static const _titres = ['Acheter', 'Panier', 'Profil'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titres[_onglet])),
      body: StreamBuilder<List<Vetement>>(
        stream: widget.vetements,
        builder: (context, catalogue) => IndexedStack(
          index: _onglet,
          sizing: StackFit.expand,
          children: [
            AcheterPage(
              catalogue: catalogue,
              ajouterAuPanier: widget.ajouterAuPanier,
            ),
            PanierPage(
              catalogue: catalogue,
              articles: widget.articlesDuPanier,
              retirer: widget.retirerDuPanier,
            ),
            widget.profil,
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _onglet,
        onTap: (index) => setState(() => _onglet = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.storefront_outlined),
            activeIcon: Icon(Icons.storefront),
            label: 'Acheter',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart_outlined),
            activeIcon: Icon(Icons.shopping_cart),
            label: 'Panier',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
