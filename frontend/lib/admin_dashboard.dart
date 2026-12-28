import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'globals.dart';

class AdminDashboard extends StatefulWidget {
  final Map<String, dynamic>? user;

  const AdminDashboard({super.key, this.user});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  Map<String, dynamic> stats = {};
  bool loading = true;

  Map<String, dynamic> get activeUser {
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
    chargerStats();
  }

  Future<void> chargerStats() async {
    setState(() => loading = true);
    final adminId = int.tryParse('${activeUser['id'] ?? activeUser['user_id'] ?? ''}') ?? 0;

    try {
      final uri = adminId > 0
          ? Uri.parse('${baseUrl}admin/get_stats.php?admin_id=$adminId')
          : Uri.parse('${baseUrl}admin/get_stats.php');

      final response = await http.get(uri);
      final result = jsonDecode(response.body);

      if (!mounted) return;
      if (result['success'] == true) {
        setState(() {
          stats = Map<String, dynamic>.from(result['data'] ?? {});
          loading = false;
        });
      } else {
        setState(() => loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = activeUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de bord Administrateur'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: chargerStats,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: chargerStats,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.green,
                  child: Icon(Icons.admin_panel_settings, size: 32, color: Colors.white),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bonjour ${user['nom'] ?? 'Administrateur'}',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const Text(
                        'Plateforme FoodSave - Supervision',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 25),
            const Text(
              'Statistiques de la plateforme',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: CircularProgressIndicator(),
                ),
              )
            else
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.4,
                children: [
                  _statCard(
                    'Utilisateurs',
                    '${stats['total_utilisateurs'] ?? 0}',
                    '${stats['clients'] ?? 0} clients • ${stats['commercants'] ?? 0} pros',
                    Icons.people,
                    Colors.blue,
                  ),
                  _statCard(
                    'Produits en ligne',
                    '${stats['produits_actifs'] ?? 0}',
                    'Total : ${stats['produits_total'] ?? 0}',
                    Icons.shopping_basket,
                    Colors.orange,
                  ),
                  _statCard(
                    'Réservations',
                    '${stats['reservations_total'] ?? 0}',
                    '${stats['reservations_en_attente'] ?? 0} en attente',
                    Icons.receipt_long,
                    Colors.teal,
                  ),
                  _statCard(
                    'Volume d\'affaires',
                    '${stats['volume_ventes_dt'] ?? '0.00'} DT',
                    'Réservations traitées',
                    Icons.euro,
                    Colors.green,
                  ),
                ],
              ),
            const SizedBox(height: 30),
            const Text(
              'Actions de gestion',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _menu(
              context,
              'Gestion des utilisateurs',
              'Consulter, vérifier les rôles et administrer les comptes',
              Icons.group,
              '/adminUsers',
              user,
            ),
            _menu(
              context,
              'Gestion des produits',
              'Superviser le catalogue et supprimer des produits non conformes',
              Icons.inventory_2,
              '/adminProducts',
              user,
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String titre, String valeur, String sousTitre, IconData icon, Color couleur) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(titre, style: const TextStyle(fontSize: 13, color: Colors.black54)),
                Icon(icon, color: couleur, size: 22),
              ],
            ),
            Text(
              valeur,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: couleur),
            ),
            Text(
              sousTitre,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _menu(
    BuildContext context,
    String title,
    String description,
    IconData icon,
    String route,
    Object arguments,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.green.withAlpha(26),
          child: Icon(icon, color: Colors.green),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(description, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () async {
          await Navigator.pushNamed(context, route, arguments: arguments);
          chargerStats();
        },
      ),
    );
  }
}
