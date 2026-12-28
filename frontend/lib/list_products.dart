import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'globals.dart';
import 'product_detail.dart';

class ListProducts extends StatefulWidget {
  final Map<String, dynamic>? user;

  const ListProducts({super.key, this.user});

  @override
  State<ListProducts> createState() => _ListProductsState();
}

class _ListProductsState extends State<ListProducts> {
  List products = [];
  bool loading = true;
  String error = '';

  Map<String, dynamic> get currentUser {
    if (widget.user != null && widget.user!.isNotEmpty) {
      return widget.user!;
    }
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map) {
      return Map<String, dynamic>.from(args);
    }
    return {};
  }

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  Future<void> fetchProducts() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final response = await http.get(
        Uri.parse('${baseUrl}products/get_products.php'),
      );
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
      if (!mounted) return;
      setState(() {
        error = 'Impossible de contacter le serveur.';
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Produits disponibles'),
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
                        onPressed: fetchProducts,
                        child: const Text('Réessayer'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: fetchProducts,
                  child: products.isEmpty
                      ? const Center(child: Text('Aucun produit disponible pour le moment.'))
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
                                          errorBuilder: (_, __, ___) => const CircleAvatar(
                                            backgroundColor: Colors.green,
                                            foregroundColor: Colors.white,
                                            child: Icon(Icons.shopping_basket),
                                          ),
                                        )
                                      : const CircleAvatar(
                                          backgroundColor: Colors.green,
                                          foregroundColor: Colors.white,
                                          child: Icon(Icons.shopping_basket),
                                        ),
                                ),

                                title: Text(
                                  p['nom'] ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  '${p['categorie'] ?? ''} • Stock : ${p['quantite']}\n'
                                  '${p['commercant'] ?? ''}',
                                ),
                                trailing: Text(
                                  '${p['prix_reduit']} DT',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: Colors.green,
                                  ),
                                ),
                                isThreeLine: true,
                                onTap: () async {
                                  final refresh = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ProductDetail(
                                        product: p,
                                        user: currentUser,
                                      ),
                                    ),
                                  );
                                  if (refresh == true) {
                                    fetchProducts();
                                  }
                                },
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}
