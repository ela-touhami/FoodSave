import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'globals.dart';

class AddProductForm extends StatefulWidget {
  final int merchantId;

  const AddProductForm({super.key, required this.merchantId});

  @override
  State<AddProductForm> createState() => _AddProductFormState();
}

class _AddProductFormState extends State<AddProductForm> {
  final formKey = GlobalKey<FormState>();
  final nom = TextEditingController();
  final description = TextEditingController();
  final prixOriginal = TextEditingController();
  final prixReduit = TextEditingController();
  final quantite = TextEditingController();

  DateTime? dateExpiration;
  XFile? imageFile;
  Uint8List? imageBytes;
  int? categoryId;
  bool loading = false;
  List categories = [];

  @override
  void initState() {
    super.initState();
    chargerCategories();
  }

  Future<void> chargerCategories() async {
    try {
      final response = await http.get(
        Uri.parse('${baseUrl}categories/get_categories.php'),
      );
      final result = jsonDecode(response.body);
      if (result['success'] == true && mounted) {
        setState(() => categories = result['data'] ?? []);
      }
    } catch (_) {}
  }

  Future<void> choisirImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        setState(() {
          imageFile = picked;
          imageBytes = bytes;
        });
      }
    } catch (e) {
      message('Impossible de sélectionner l\'image : $e');
    }
  }

  Future<void> choisirDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 3)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2035),
    );
    if (date != null) setState(() => dateExpiration = date);
  }

  Future<void> ajouterProduit() async {
    if (!formKey.currentState!.validate()) return;
    if (categoryId == null) {
      message('Veuillez sélectionner une catégorie.');
      return;
    }

    final pOrig = double.tryParse(prixOriginal.text.trim()) ?? 0;
    final pRed = double.tryParse(prixReduit.text.trim()) ?? 0;
    if (pRed > pOrig) {
      message('Le prix réduit doit être inférieur ou égal au prix original.');
      return;
    }

    setState(() => loading = true);

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${baseUrl}products/add_product.php'),
      );

      request.fields.addAll({
        'merchant_id': widget.merchantId.toString(),
        'nom': nom.text.trim(),
        'description': description.text.trim(),
        'prix_original': prixOriginal.text.trim(),
        'prix_reduit': prixReduit.text.trim(),
        'quantite': quantite.text.trim(),
        'category_id': categoryId.toString(),
        'date_expiration':
            dateExpiration?.toIso8601String().split('T').first ?? '',
      });

      if (imageBytes != null && imageFile != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'image',
            imageBytes!,
            filename: imageFile!.name,
          ),
        );
      }

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      final result = jsonDecode(response.body);

      if (!mounted) return;
      message(result['message'] ?? 'Réponse du serveur.');

      if (result['success'] == true) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      message('Erreur de connexion au serveur.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Widget champ(String label, TextEditingController controller,
      {bool number = false, String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Champ obligatoire';
          }
          if (number && double.tryParse(value.trim()) == null) {
            return 'Veuillez saisir un nombre valide';
          }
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
        title: const Text('Ajouter un produit'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            champ('Nom du produit', nom, hint: 'Ex: Pommes Golden bio'),
            champ('Description', description, hint: 'Ex: Fruits frais à consommer rapidement'),
            Row(
              children: [
                Expanded(child: champ('Prix original (DT)', prixOriginal, number: true)),
                const SizedBox(width: 12),
                Expanded(child: champ('Prix réduit (DT)', prixReduit, number: true)),
              ],
            ),
            champ('Quantité disponible', quantite, number: true, hint: 'Ex: 10'),
            DropdownButtonFormField<int>(
              value: categoryId,
              decoration: const InputDecoration(
                labelText: 'Catégorie *',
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
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: choisirDate,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      dateExpiration == null
                          ? 'Date expiration'
                          : dateExpiration!.toIso8601String().split('T').first,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: choisirImage,
                    icon: const Icon(Icons.image),
                    label: Text(imageBytes == null ? 'Photo produit' : 'Photo choisie ✓'),
                  ),
                ),
              ],
            ),
            if (imageBytes != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(imageBytes!, height: 140, fit: BoxFit.cover),
              ),
            ],
            const SizedBox(height: 25),
            ElevatedButton(
              onPressed: loading ? null : ajouterProduit,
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
                  : const Text(
                      'Publier le produit',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
