import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'globals.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool loading = false;
  bool hidePassword = true;

  // Fonction de connexion
  Future<void> login() async {
    // Vérifier les champs
    if (emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty) {
      message('Veuillez remplir tous les champs.');
      return;
    }

    setState(() {
      loading = true;
    });

    try {
      // Envoyer les données au serveur PHP
      final response = await http.post(
        Uri.parse('${baseUrl}auth/login.php'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'email': emailController.text.trim(),
          'password': passwordController.text,
        }),
      );

      // Afficher la réponse PHP dans le terminal VS Code
      debugPrint('========== LOGIN FOODSAVE ==========');
      debugPrint('STATUS CODE : ${response.statusCode}');
      debugPrint('REPONSE PHP : ${response.body}');
      debugPrint('====================================');

      // Décoder la réponse, même en cas d'erreur HTTP 401
      final decoded = jsonDecode(response.body);

      if (decoded is! Map) {
        message('Réponse du serveur invalide.');
        return;
      }

      final Map<String, dynamic> result =
          Map<String, dynamic>.from(decoded);

      if (!mounted) return;

      // Vérifier le résultat de la connexion
      if (result['success'] == true) {
        // Vérifier les données utilisateur
        if (result['data'] is! Map) {
          message('Les informations utilisateur sont invalides.');
          return;
        }

        final Map<String, dynamic> user =
            Map<String, dynamic>.from(result['data']);

        // Accepter id ou user_id
        user['id'] ??= user['user_id'];

        // Normaliser le rôle
        final role = user['role']?.toString().trim().toLowerCase();

        // Vérifier les informations obligatoires
        if (user['id'] == null ||
            user['nom'] == null ||
            role == null ||
            role.isEmpty) {
          debugPrint('DONNEES UTILISATEUR INCOMPLETES : $user');

          message(
            'Informations utilisateur incomplètes. '
            'Vérifiez la réponse de login.php.',
          );
          return;
        }

        user['role'] = role;

        // Afficher les informations récupérées
        debugPrint('========== UTILISATEUR CONNECTE ==========');
        debugPrint('ID : ${user['id']}');
        debugPrint('NOM : ${user['nom']}');
        debugPrint('ROLE : ${user['role']}');
        debugPrint('==========================================');

        // Rediriger vers la page d'accueil
        Navigator.pushReplacementNamed(
          context,
          '/home',
          arguments: user,
        );
      } else {
        // Afficher le message envoyé par PHP
        message(
          result['message']?.toString() ??
              'Email ou mot de passe incorrect.',
        );
      }
    } on FormatException catch (e) {
      debugPrint('ERREUR JSON : $e');
      message('Le serveur a renvoyé une réponse invalide.');
    } catch (e) {
      debugPrint('ERREUR LOGIN : $e');

      if (mounted) {
        message('Impossible de contacter le serveur.');
      }
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  // Afficher un message
  void message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),

          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo
              const Icon(
                Icons.eco,
                size: 85,
                color: Colors.green,
              ),

              const SizedBox(height: 10),

              // Nom de l'application
              const Text(
                'FoodSave',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const Text(
                'Réduisons le gaspillage alimentaire',
              ),

              const SizedBox(height: 35),

              // Champ Email
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Adresse email',
                  prefixIcon: Icon(Icons.email),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 15),

              // Champ Mot de passe
              TextField(
                controller: passwordController,
                obscureText: hidePassword,
                decoration: InputDecoration(
                  labelText: 'Mot de passe',
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(
                      hidePassword
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() {
                        hidePassword = !hidePassword;
                      });
                    },
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 20),

              // Bouton Se connecter
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: loading ? null : login,
                  child: loading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Se connecter'),
                ),
              ),

              // Bouton Inscription
              TextButton(
                onPressed: loading
                    ? null
                    : () {
                        Navigator.pushNamed(context, '/register');
                      },
                child: const Text('Créer un compte'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}