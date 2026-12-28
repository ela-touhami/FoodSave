import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'globals.dart';

class AdminUsers extends StatefulWidget {
  final Map<String, dynamic>? user;

  const AdminUsers({super.key, this.user});

  @override
  State<AdminUsers> createState() => _AdminUsersState();
}

class _AdminUsersState extends State<AdminUsers> {
  List users = [];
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
      chargerUtilisateurs();
    }
  }

  Future<void> chargerUtilisateurs() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final uri = adminId > 0
          ? Uri.parse('${baseUrl}admin/get_users.php?admin_id=$adminId')
          : Uri.parse('${baseUrl}admin/get_users.php');

      final response = await http.get(uri);
      final result = jsonDecode(response.body);

      if (!mounted) return;
      setState(() {
        if (result['success'] == true) {
          users = result['data'] ?? [];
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

  Future<void> supprimerUtilisateur(dynamic id, String nom) async {
    final targetId = int.tryParse('$id') ?? 0;
    if (adminId > 0 && targetId == adminId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de supprimer votre propre compte administrateur.')),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Supprimer l\'utilisateur "$nom"'),
        content: const Text(
          'Attention : la suppression supprimera également les données associées (produits ou réservations). Confirmez-vous ?',
        ),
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
        Uri.parse('${baseUrl}admin/delete_user.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': targetId,
          'admin_id': adminId,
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

      if (result['success'] == true) {
        chargerUtilisateurs();
      }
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
        title: const Text('Gestion des utilisateurs'),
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
                        onPressed: chargerUtilisateurs,
                        child: const Text('Réessayer'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: chargerUtilisateurs,
                  child: users.isEmpty
                      ? const Center(child: Text('Aucun utilisateur trouvé.'))
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: users.length,
                          itemBuilder: (context, index) {
                            final u = users[index];
                            final id = u['id'];
                            final role = (u['role'] ?? 'client').toString();
                            final isMe = adminId > 0 && id == adminId;

                            Color badgeColor = Colors.blue;
                            if (role == 'admin') badgeColor = Colors.purple;
                            if (role == 'commercant') badgeColor = Colors.orange;

                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: badgeColor.withAlpha(40),
                                  child: Icon(Icons.person, color: badgeColor),
                                ),
                                title: Row(
                                  children: [
                                    Text(
                                      u['nom'] ?? '',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    if (isMe) ...[
                                      const SizedBox(width: 8),
                                      const Chip(
                                        label: Text('Moi', style: TextStyle(fontSize: 10, color: Colors.purple)),
                                        padding: EdgeInsets.zero,
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ],
                                  ],
                                ),
                                subtitle: Text(
                                  '${u['email'] ?? ''}\nTél : ${u['telephone'] ?? 'Non renseigné'}',
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Chip(
                                      label: Text(
                                        role,
                                        style: TextStyle(color: badgeColor, fontSize: 12),
                                      ),
                                      backgroundColor: badgeColor.withAlpha(26),
                                      side: BorderSide(color: badgeColor.withAlpha(77)),
                                    ),
                                    if (!isMe)
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                                        tooltip: 'Supprimer',
                                        onPressed: () => supprimerUtilisateur(id, u['nom'] ?? 'Utilisateur'),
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
