import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'globals.dart';

class AdminProducts extends StatefulWidget {
  final Map<String, dynamic>? user;

  const AdminProducts({super.key, this.user});

  @override
  State<AdminProducts> createState() => _AdminProductsState();
}

class _AdminProductsState extends State<AdminProducts> {
  List products = [];
  bool loading = true;
  String error = '';
  int adminId = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (adminId == 0) {
      final args = ModalRoute.of(context)?.settings.arguments;
      final u = widget.user ?? (args is Map ? Map<String, dynamic>.from(args) : {});
      adminId = int.tryParse('${u['id'] ?? u['user_id'] ?? ''}') ?? 0;
      chargerProduits();
    }
  }

  Future<void> chargerProduits() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final uri = adminId > 0
          ? Uri.parse('${baseUrl}admin/get_all_products.php?admin_id=$adminId')
          : Uri.parse('${baseUrl}admin/get_all_products.php');

      final response = await http.get(uri);
      final result = jsonDecode(response.body);

      if (!mounted) return;
      setState(() {
        if (result['success'] == true) {
          products = result['data'] ?? [];
          error = '';
        } else {
          error = result['message'] ?? 'Erreur lors de la récupération.';
        }
        loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Impossible de contacter le serveur.';
          loading = false;
        });
      }
    }
  }

  Future<void> supprimer(dynamic id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le produit'),
        content: const Text('Confirmez-vous la suppression de ce produit par l\'administrateur ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await http.post(
        Uri.parse('${baseUrl}admin/delete_product.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'product_id': id,
          'id': id,
          'admin_id': adminId,
        }),
      );
      final result = jsonDecode(response.body);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? 'Réponse du serveur')),
      );

      if (result['success'] == true) chargerProduits();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur de connexion au serveur.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des produits'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error.isNotEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(error, style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: chargerProduits,
                        child: const Text('Réessayer'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: chargerProduits,
                  child: products.isEmpty
                      ? const Center(child: Text('Aucun produit enregistré.'))
                      : ListView.builder(
                          itemCount: products.length,
                          itemBuilder: (context, index) {
                            final p = products[index];
                            final imageUrl = buildImageUrl(p['image']);

                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              child: ListTile(
                                leading: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: imageUrl != null
                                      ? Image.network(
                                          imageUrl,
                                          width: 48,
                                          height: 48,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => const Icon(
                                            Icons.shopping_basket,
                                            size: 32,
                                            color: Colors.green,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.shopping_basket,
                                          size: 32,
                                          color: Colors.green,
                                        ),
                                ),
                                title: Text(
                                  p['nom'] ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  'Prix : ${p['prix_reduit']} DT (Stock : ${p['quantite']})\n'
                                  'Commerçant : ${p['commercant'] ?? '-'} (${p['categorie'] ?? '-'})',
                                ),
                                isThreeLine: true,
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  tooltip: 'Supprimer',
                                  onPressed: () => supprimer(p['id']),
                                ),
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}
