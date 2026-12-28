import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'globals.dart';
import 'edit_product.dart';

class MerchantProducts extends StatefulWidget {
  final Map<String, dynamic>? user;

  const MerchantProducts({super.key, this.user});

  @override
  State<MerchantProducts> createState() => _MerchantProductsState();
}

class _MerchantProductsState extends State<MerchantProducts> {
  List products = [];
  bool loading = true;
  String error = '';
  int merchantId = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (merchantId == 0) {
      final args = ModalRoute.of(context)?.settings.arguments;
      final u = widget.user ?? (args is Map ? Map<String, dynamic>.from(args) : {});
      merchantId = int.tryParse('${u['id'] ?? u['user_id'] ?? ''}') ?? 0;
      chargerProduits();
    }
  }

  Future<void> chargerProduits() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final uri = merchantId > 0
          ? Uri.parse('${baseUrl}products/get_products.php?merchant_id=$merchantId')
          : Uri.parse('${baseUrl}products/get_products.php');

      final response = await http.get(uri);
      final result = jsonDecode(response.body);

      if (!mounted) return;
      if (result['success'] == true) {
        final all = result['data'] as List;
        setState(() {
          products = all.where((p) {
            return merchantId == 0 || '${p['merchant_id']}' == '$merchantId';
          }).toList();
          loading = false;
        });
      } else {
        setState(() {
          error = result['message'] ?? 'Erreur de chargement.';
          loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Erreur de connexion au serveur.';
          loading = false;
        });
      }
    }
  }

  Future<void> supprimer(dynamic id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le produit'),
        content: const Text('Voulez-vous vraiment supprimer ce produit ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await http.post(
        Uri.parse('${baseUrl}products/delete_product.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id': id,
          'merchant_id': merchantId,
        }),
      );
      final result = jsonDecode(response.body);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'Réponse du serveur'),
          backgroundColor: result['success'] == true ? Colors.green : Colors.red,
        ),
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
        title: const Text('Mes produits'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        tooltip: 'Ajouter un produit',
        onPressed: () async {
          final result = await Navigator.pushNamed(
            context,
            '/addProduct',
            arguments: merchantId,
          );
          if (result == true) chargerProduits();
        },
        child: const Icon(Icons.add),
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
                      ? const Center(
                          child: Text(
                            'Vous n\'avez encore ajouté aucun produit.\nCliquez sur + pour en publier un.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: products.length,
                          itemBuilder: (context, index) {
                            final p = products[index];
                            final imageUrl = buildImageUrl(p['image']);

                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
                                  'Prix : ${p['prix_reduit']} DT (Orig : ${p['prix_original']} DT)\n'
                                  'Stock : ${p['quantite']} • Exp : ${p['date_expiration'] ?? '-'}',
                                ),
                                isThreeLine: true,
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) async {
                                    if (value == 'delete') {
                                      supprimer(p['id']);
                                    } else {
                                      final result = await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => EditProduct(
                                            product: Map<String, dynamic>.from(p),
                                            merchantId: merchantId,
                                          ),
                                        ),
                                      );
                                      if (result == true) chargerProduits();
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Row(
                                        children: [
                                          Icon(Icons.edit, color: Colors.blue, size: 20),
                                          SizedBox(width: 8),
                                          Text('Modifier'),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          Icon(Icons.delete, color: Colors.red, size: 20),
                                          SizedBox(width: 8),
                                          Text('Supprimer'),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}
