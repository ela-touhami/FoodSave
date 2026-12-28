import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'globals.dart';

class EditProduct extends StatefulWidget {
  final Map<String, dynamic> product;
  final int merchantId;

  const EditProduct({
    super.key,
    required this.product,
    required this.merchantId,
  });

  @override
  State<EditProduct> createState() => _EditProductState();
}

class _EditProductState extends State<EditProduct> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController nom;
  late final TextEditingController description;
  late final TextEditingController prixOriginal;
  late final TextEditingController prixReduit;
  late final TextEditingController quantite;

  int? categoryId;
  DateTime? dateExpiration;
  bool loading = false;
  List categories = [];

  @override
  void initState() {
    super.initState();
    nom = TextEditingController(text: widget.product['nom']?.toString() ?? '');
    description = TextEditingController(text: widget.product['description']?.toString() ?? '');
    prixOriginal = TextEditingController(text: widget.product['prix_original']?.toString() ?? '');
    prixReduit = TextEditingController(text: widget.product['prix_reduit']?.toString() ?? '');
    quantite = TextEditingController(text: widget.product['quantite']?.toString() ?? '');

    categoryId = int.tryParse('${widget.product['category_id'] ?? ''}');
    final dateStr = widget.product['date_expiration']?.toString();
    if (dateStr != null && dateStr.isNotEmpty) {
      dateExpiration = DateTime.tryParse(dateStr);
    }

    chargerCategories();
  }

  Future<void> chargerCategories() async {
    try {
      final response = await http.get(Uri.parse('${baseUrl}categories/get_categories.php'));
      final result = jsonDecode(response.body);
      if (result['success'] == true && mounted) {
        setState(() => categories = result['data'] ?? []);
      }
    } catch (_) {}
  }

  Future<void> choisirDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: dateExpiration ?? DateTime.now().add(const Duration(days: 3)),
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime(2035),
    );
    if (date != null) setState(() => dateExpiration = date);
  }

  Future<void> modifier() async {
    if (!formKey.currentState!.validate()) return;

    final pOrig = double.tryParse(prixOriginal.text.trim()) ?? 0;
    final pRed = double.tryParse(prixReduit.text.trim()) ?? 0;
    if (pRed > pOrig) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le prix réduit doit être inférieur ou égal au prix original.')),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final response = await http.post(
        Uri.parse('${baseUrl}products/update_product.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id': widget.product['id'],
          'merchant_id': widget.merchantId,
          'nom': nom.text.trim(),
          'description': description.text.trim(),
          'prix_original': prixOriginal.text.trim(),
          'prix_reduit': prixReduit.text.trim(),
          'quantite': quantite.text.trim(),
          'category_id': categoryId ?? widget.product['category_id'],
          'date_expiration': dateExpiration?.toIso8601String().split('T').first ?? '',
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

      if (result['success'] == true) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur de connexion au serveur.')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget champ(String label, TextEditingController controller, {bool number = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (v) {
          if (v == null || v.trim().isEmpty) return 'Champ obligatoire';
          if (number && double.tryParse(v.trim()) == null) return 'Nombre invalide';
          return null;
        },
      ),
    );
  }

  @override
  void dispose() {
    nom.dispose();
    description.dispose();
    prixOriginal.dispose();
    prixReduit.dispose();
    quantite.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modifier le produit'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            champ('Nom du produit', nom),
            champ('Description', description),
            Row(
              children: [
                Expanded(child: champ('Prix original (DT)', prixOriginal, number: true)),
                const SizedBox(width: 12),
                Expanded(child: champ('Prix réduit (DT)', prixReduit, number: true)),
              ],
            ),
            champ('Quantité en stock', quantite, number: true),
            if (categories.isNotEmpty) ...[
              DropdownButtonFormField<int>(
                value: categoryId,
                decoration: const InputDecoration(
                  labelText: 'Catégorie',
                  border: OutlineInputBorder(),
                ),
                items: categories.map<DropdownMenuItem<int>>((c) {
                  return DropdownMenuItem<int>(
                    value: int.parse(c['id'].toString()),
                    child: Text(c['nom'].toString()),
                  );
                }).toList(),
                onChanged: (value) => setState(() => categoryId = value),
              ),
              const SizedBox(height: 14),
            ],
            OutlinedButton.icon(
              onPressed: choisirDate,
              icon: const Icon(Icons.calendar_month),
              label: Text(
                dateExpiration == null
                    ? 'Choisir une date d\'expiration'
                    : 'Expiration : ${dateExpiration!.toIso8601String().split('T').first}',
              ),
            ),
            const SizedBox(height: 25),
            ElevatedButton(
              onPressed: loading ? null : modifier,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Enregistrer les modifications', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
