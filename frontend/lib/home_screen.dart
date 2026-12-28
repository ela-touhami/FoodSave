import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  final Map<String, dynamic> user;

  const HomeScreen({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    final role = user['role']?.toString().trim().toLowerCase() ?? '';
    final nom = user['nom']?.toString() ?? 'Utilisateur';

    return Scaffold(
      appBar: AppBar(
        title: const Text('FoodSave'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Déconnexion',
            onPressed: () {
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/',
                (route) => false,
              );
            },
          ),
        ],
      ),

      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(
            Icons.eco,
            size: 65,
            color: Colors.green,
          ),

          const SizedBox(height: 10),

          Text(
            'Bienvenue $nom',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 25),

          if (role == 'client') ...[
            _item(
              context,
              'Consulter les produits',
              Icons.shopping_basket,
              '/products',
              arguments: user,
            ),
            _item(
              context,
              'Mes réservations',
              Icons.receipt_long,
              '/reservations',
              arguments: user,
            ),
            _item(
              context,
              'SmartRecipe',
              Icons.restaurant,
              '/smartRecipe',
              arguments: user,
            ),
          ] else if (role == 'commercant') ...[
            _item(
              context,
              'Espace commerçant',
              Icons.store,
              '/merchant',
              arguments: user,
            ),
          ] else if (role == 'admin') ...[
            _item(
              context,
              'Espace administrateur',
              Icons.admin_panel_settings,
              '/admin',
              arguments: user,
            ),
          ] else ...[
            const Text(
              'Rôle utilisateur non reconnu.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red),
            ),
          ],
        ],
      ),
    );
  }

  Widget _item(
    BuildContext context,
    String titre,
    IconData icon,
    String route, {
    Object? arguments,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      child: ListTile(
        leading: Icon(
          icon,
          color: Colors.green,
        ),
        title: Text(titre),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          Navigator.pushNamed(
            context,
            route,
            arguments: arguments,
          );
        },
      ),
    );
  }
}
