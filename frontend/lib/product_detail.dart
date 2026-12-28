import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'globals.dart';

class ProductDetail extends StatefulWidget {
  final Map<String, dynamic> product;
  final Map<String, dynamic>? user;

  const ProductDetail({
    super.key,
    required this.product,
    this.user,
  });

  @override
  State<ProductDetail> createState() => _ProductDetailState();
}

class _ProductDetailState extends State<ProductDetail> {
  bool reserving = false;

  Map<String, dynamic> get currentUser {
    if (widget.user != null && widget.user!.isNotEmpty) {
      return widget.user!;
    }
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map) {
      if (args.containsKey('user') && args['user'] is Map) {
        return Map<String, dynamic>.from(args['user']);
      }
      return Map<String, dynamic>.from(args);
    }
    return {};
  }

  Future<void> ouvrirDialogueReservation() async {
    final maxStock = int.tryParse('${widget.product['quantite']}') ?? 1;
    if (maxStock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ce produit est actuellement en rupture de stock.')),
      );
      return;
    }

    final user = currentUser;
    final clientId = int.tryParse('${user['id'] ?? user['user_id'] ?? ''}') ?? 0;

    if (clientId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez vous connecter en tant que client pour réserver.')),
      );
      return;
    }

    int quantiteChoisie = 1;
    final prixUnitaire = double.tryParse('${widget.product['prix_reduit']}') ?? 0.0;

    final bool? confirmer = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final total = (quantiteChoisie * prixUnitaire).toStringAsFixed(2);
            return AlertDialog(
              title: Text('Réserver "${widget.product['nom']}"'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Stock disponible : $maxStock'),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: quantiteChoisie > 1
                            ? () => setModalState(() => quantiteChoisie--)
                            : null,
                      ),
                      Text(
                        '$quantiteChoisie',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: quantiteChoisie < maxStock
                            ? () => setModalState(() => quantiteChoisie++)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Total : $total DT',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Confirmer la réservation'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmer != true) return;

    setState(() => reserving = true);

    try {
      final response = await http.post(
        Uri.parse('${baseUrl}reservations/add_reservation.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'client_id': clientId,
          'product_id': widget.product['id'],
          'quantite': quantiteChoisie,
        }),
      );

      final result = jsonDecode(response.body);

      if (!mounted) return;

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Réservation effectuée avec succès !'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Échec de la réservation.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur de connexion au serveur.')),
      );
    } finally {
      if (mounted) setState(() => reserving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final imageUrl = buildImageUrl(p['image']);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Détails du produit'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            Center(
              child: imageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.network(
                        imageUrl,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.shopping_basket,
                          size: 100,
                          color: Colors.green,
                        ),
                      ),
                    )
                  : const Icon(Icons.shopping_basket, size: 100, color: Colors.green),
            ),
            const SizedBox(height: 20),
            Text(
              p['nom'] ?? '',
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              p['description']?.toString().isNotEmpty == true
                  ? p['description']
                  : 'Aucune description fournie.',
              style: const TextStyle(fontSize: 16, color: Colors.black87),
            ),
            const Divider(height: 30),
            _info('Catégorie', p['categorie']),
            _info('Commerçant', p['commercant']),
            _info('Prix original', '${p['prix_original']} DT'),
            _info('Prix réduit', '${p['prix_reduit']} DT'),
            _info('Quantité disponible', '${p['quantite']} unités'),
            _info('Date d’expiration', p['date_expiration'] ?? 'Non précisée'),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: reserving ? null : ouvrirDialogueReservation,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: reserving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.shopping_cart),
              label: Text(
                reserving ? 'Réservation en cours...' : 'Réserver ce produit',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _info(String label, dynamic value) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
      trailing: Text(
        value?.toString() ?? '-',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }
}
