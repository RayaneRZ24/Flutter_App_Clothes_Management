import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

class ConnexionPage extends StatefulWidget {
  const ConnexionPage({super.key, required this.connecter});

  final Future<void> Function(String email, String motDePasse) connecter;

  @override
  State<ConnexionPage> createState() => _ConnexionPageState();
}

class _ConnexionPageState extends State<ConnexionPage> {
  final _formulaire = GlobalKey<FormState>();
  final _login = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _connexionEnCours = false;
  String? _erreur;

  @override
  void dispose() {
    _login.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _seConnecter() async {
    if (_connexionEnCours || !_formulaire.currentState!.validate()) return;

    setState(() {
      _connexionEnCours = true;
      _erreur = null;
    });

    try {
      await widget.connecter(_login.text.trim(), _motDePasse.text);
    } on FirebaseAuthException catch (erreur) {
      debugPrint('Connexion Firebase refusée (${erreur.code}).');
      if (!mounted) return;
      setState(() {
        _erreur = switch (erreur.code) {
          'invalid-email' => 'Vérifie ton adresse e-mail.',
          'invalid-credential' ||
          'user-not-found' ||
          'wrong-password' => 'Login ou mot de passe incorrect.',
          'too-many-requests' => 'Trop de tentatives. Réessaie plus tard.',
          'network-request-failed' => 'Connexion réseau indisponible.',
          _ => 'La connexion a échoué. Réessaie.',
        };
      });
    } finally {
      if (mounted) setState(() => _connexionEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vestiaire')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: AutofillGroup(
              child: Form(
                key: _formulaire,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _login,
                      enabled: !_connexionEnCours,
                      decoration: const InputDecoration(
                        labelText: 'Login',
                        hintText: 'Adresse e-mail du compte',
                      ),
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.username],
                      validator: (valeur) =>
                          valeur == null || valeur.trim().isEmpty
                          ? 'Saisis ton login.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _motDePasse,
                      enabled: !_connexionEnCours,
                      decoration: const InputDecoration(labelText: 'Password'),
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _seConnecter(),
                      validator: (valeur) => valeur == null || valeur.isEmpty
                          ? 'Saisis ton mot de passe.'
                          : null,
                    ),
                    if (_erreur case final message?) ...[
                      const SizedBox(height: 12),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          message,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _connexionEnCours ? null : _seConnecter,
                      child: Text(
                        _connexionEnCours ? 'Connexion…' : 'Se connecter',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
