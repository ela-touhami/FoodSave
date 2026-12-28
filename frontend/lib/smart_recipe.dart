import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'globals.dart';

class SmartRecipe extends StatefulWidget {
  final Map<String, dynamic>? user;

  const SmartRecipe({super.key, this.user});

  @override
  State<SmartRecipe> createState() => _SmartRecipeState();
}

class _SmartRecipeState extends State<SmartRecipe> {
  List products = [];
  final Set<int> selectedIds = {};
  bool loading = true;
  bool generating = false;
  String recipe = '';
  String error = '';

  @override
  void initState() {
    super.initState();
    chargerProduits();
  }

  Future<void> chargerProduits() async {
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
        } else {
          error = result['message'] ?? 'Erreur lors du chargement des produits.';
        }
        loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          error = 'Erreur de connexion au serveur.';
        });
      }
    }
  }

  Future<void> genererRecette() async {
    if (selectedIds.isEmpty) {
      message('Veuillez sélectionner au moins un ingrédient.');
      return;
    }

    setState(() {
      generating = true;
      recipe = '';
    });

    try {
      final response = await http.post(
        Uri.parse('${baseUrl}ai/generate_recipe.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'product_ids': selectedIds.toList()}),
      );

      final result = jsonDecode(response.body);

      if (!mounted) return;
      if (result['success'] == true) {
        final data = result['data'];
        setState(() {
          recipe = data is Map
              ? (data['recipe'] ?? data['text'] ?? data.toString()).toString()
              : data.toString();
        });
      } else {
        message(result['message'] ?? 'Génération impossible.');
      }
    } catch (_) {
      message('Erreur de communication avec le service IA.');
    } finally {
      if (mounted) setState(() => generating = false);
    }
  }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  void copierRecette() {
    if (recipe.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: recipe));
      message('Recette copiée dans le presse-papiers !');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SmartRecipe • Anti-Gaspi'),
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
              : ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    // Bannière d'introduction
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.green.shade700, Colors.teal.shade600],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome, color: Colors.amberAccent, size: 40),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Générateur de recettes IA',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Transformez vos invendus FoodSave en délicieux repas sans gaspillage.',
                                  style: TextStyle(color: Colors.white70, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Ingrédients disponibles (${selectedIds.length} sélectionné${selectedIds.length > 1 ? 's' : ''})',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        if (selectedIds.isNotEmpty)
                          TextButton(
                            onPressed: () => setState(() => selectedIds.clear()),
                            child: const Text('Tout désélectionner', style: TextStyle(color: Colors.red)),
                          ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    if (products.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(child: Text('Aucun produit disponible en ce moment.')),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: products.map<Widget>((p) {
                          final id = int.tryParse('${p['id']}') ?? 0;
                          final isSelected = selectedIds.contains(id);
                          final nom = p['nom'] ?? 'Produit';

                          return FilterChip(
                            label: Text(nom),
                            avatar: Icon(
                              Icons.eco,
                              size: 16,
                              color: isSelected ? Colors.white : Colors.green,
                            ),
                            selected: isSelected,
                            selectedColor: Colors.green,
                            checkmarkColor: Colors.white,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : Colors.black87,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            onSelected: (bool selected) {
                              setState(() {
                                if (selected) {
                                  selectedIds.add(id);
                                } else {
                                  selectedIds.remove(id);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),

                    const SizedBox(height: 25),

                    ElevatedButton.icon(
                      onPressed: generating ? null : genererRecette,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: generating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.restaurant_menu),
                      label: Text(
                        generating ? 'Création de la recette par l\'IA...' : 'Générer la recette anti-gaspillage',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),

                    if (recipe.isNotEmpty) ...[
                      const SizedBox(height: 30),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Votre Recette Créative',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy, color: Colors.green),
                            tooltip: 'Copier la recette',
                            onPressed: copierRecette,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Card(
                        elevation: 3,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: SelectableText(
                            recipe,
                            style: const TextStyle(fontSize: 15, height: 1.5),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
    );
  }
}
