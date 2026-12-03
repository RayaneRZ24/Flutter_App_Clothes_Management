import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'catalogue/acheter_page.dart';
import 'catalogue/vetement.dart';
import 'connexion/connexion_page.dart';
import 'firebase_options.dart';
import 'panier/panier_page.dart';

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
          uid: utilisateur.uid,
          deconnecter: widget.auth.signOut,
        );
      },
    );
  }
}

class _CatalogueConnecte extends StatefulWidget {
  const _CatalogueConnecte({
    super.key,
    required this.uid,
    required this.deconnecter,
  });

  final String uid;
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
  late final _panier = _firestore
      .collection('users')
      .doc(widget.uid)
      .collection('panier');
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

  @override
  Widget build(BuildContext context) {
    return Accueil(
      vetements: _vetements,
      articlesDuPanier: _articlesDuPanier,
      ajouterAuPanier: _ajouterAuPanier,
      retirerDuPanier: (vetementId) => _panier.doc(vetementId).delete(),
      deconnecter: widget.deconnecter,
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
    this.deconnecter,
  });

  final Stream<List<Vetement>> vetements;
  final Stream<List<String>> articlesDuPanier;
  final Future<bool> Function(Vetement) ajouterAuPanier;
  final Future<void> Function(String) retirerDuPanier;
  final Future<void> Function()? deconnecter;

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
            Center(
              child: OutlinedButton(
                onPressed: widget.deconnecter == null ? null : _deconnecter,
                child: const Text('Se déconnecter'),
              ),
            ),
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

  Future<void> _deconnecter() async {
    try {
      await widget.deconnecter?.call();
    } on FirebaseAuthException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La déconnexion a échoué. Réessaie.')),
      );
    }
  }
}
