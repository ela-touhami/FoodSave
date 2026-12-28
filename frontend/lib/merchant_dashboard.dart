import 'package:flutter/material.dart';

class MerchantDashboard extends StatelessWidget {
  final Map<String, dynamic> user;

  const MerchantDashboard({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    final merchantId = int.tryParse(
          '${user['id'] ?? user['user_id'] ?? ''}',
        ) ??
        0;

    debugPrint('========== COMMERCANT ==========');
    debugPrint('ID : $merchantId');
    debugPrint('NOM : ${user['nom']}');
    debugPrint('ROLE : ${user['role']}');
    debugPrint('================================');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace commerçant'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [
            const Icon(
              Icons.store,
              size: 70,
              color: Colors.green,
            ),

            const SizedBox(height: 15),

            Text(
              'Bienvenue ${user['nom'] ?? 'Commerçant'}',
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Gérez vos produits et vos réservations.',
              style: TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 30),

            _bouton(
              context,
              'Mes produits',
              Icons.inventory,
              '/merchantProducts',
              user,
            ),

            _bouton(
              context,
              'Ajouter un produit',
              Icons.add_box,
              '/addProduct',
              merchantId,
            ),

            _bouton(
              context,
              'Réservations reçues',
              Icons.receipt_long,
              '/merchantReservations',
              user,
            ),
          ],
        ),
      ),
    );
  }

  Widget _bouton(
    BuildContext context,
    String titre,
    IconData icon,
    String route,
    Object arguments,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),

      child: ListTile(
        leading: Icon(
          icon,
          color: Colors.green,
        ),

        title: Text(titre),

        trailing: const Icon(Icons.arrow_forward_ios),

        onTap: () {
          if (route == '/addProduct' && arguments == 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Identifiant du commerçant introuvable.',
                ),
              ),
            );
            return;
          }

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