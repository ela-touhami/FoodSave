import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'globals.dart';

class MerchantReservations extends StatefulWidget {
  final Map<String, dynamic>? user;

  const MerchantReservations({super.key, this.user});

  @override
  State<MerchantReservations> createState() => _MerchantReservationsState();
}

class _MerchantReservationsState extends State<MerchantReservations> {
  List reservations = [];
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
      charger();
    }
  }

  Future<void> charger() async {
    if (merchantId <= 0) {
      setState(() {
        loading = false;
        error = 'Identifiant commerçant manquant.';
      });
      return;
    }

    setState(() {
      loading = true;
      error = '';
    });

    try {
      final response = await http.post(
        Uri.parse('${baseUrl}reservations/get_reservations.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'merchant_id': merchantId,
          'user_id': merchantId,
        }),
      );
      final result = jsonDecode(response.body);

      if (!mounted) return;
      setState(() {
        if (result['success'] == true) {
          reservations = result['data'] ?? [];
          error = '';
        } else {
          error = result['message'] ?? 'Erreur lors de la récupération.';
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

  Future<void> changerStatut(dynamic id, String statut) async {
    try {
      final response = await http.post(
        Uri.parse('${baseUrl}reservations/update_reservation_status.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'reservation_id': id,
          'merchant_id': merchantId,
          'statut': statut,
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
        charger();
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur de connexion au serveur.')),
      );
    }
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmee':
        return Colors.green;
      case 'en_attente':
        return Colors.orange;
      case 'refusee':
        return Colors.red;
      case 'annulee':
        return Colors.grey;
      case 'terminee':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  String getStatusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'confirmee':
        return 'Confirmée';
      case 'en_attente':
        return 'En attente';
      case 'refusee':
        return 'Refusée';
      case 'annulee':
        return 'Annulée';
      case 'terminee':
        return 'Terminée';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Réservations reçues'),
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
                        onPressed: charger,
                        child: const Text('Réessayer'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: charger,
                  child: reservations.isEmpty
                      ? const Center(
                          child: Text(
                            'Aucune réservation reçue pour le moment.',
                            style: TextStyle(fontSize: 16),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: reservations.length,
                          itemBuilder: (context, index) {
                            final r = reservations[index];
                            final id = r['id'] ?? r['reservation_id'];
                            final status = (r['statut'] ?? 'en_attente').toString();
                            final statusColor = getStatusColor(status);

                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Réservation N° $id',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Chip(
                                          label: Text(
                                            getStatusLabel(status),
                                            style: TextStyle(
                                              color: statusColor,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                          backgroundColor: statusColor.withAlpha(26),
                                          side: BorderSide(color: statusColor.withAlpha(77)),
                                          padding: EdgeInsets.zero,
                                        ),
                                      ],
                                    ),
                                    const Divider(),
                                    Text(
                                      'Client : ${r['client'] ?? 'Client'} (Tél: ${r['telephone_client'] ?? 'Non fourni'})',
                                      style: const TextStyle(fontWeight: FontWeight.w500),
                                    ),
                                    if (r['produit'] != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text('Produit : ${r['produit']} (x${r['quantite'] ?? 1})'),
                                      ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Date : ${r['date_reservation'] ?? '-'}',
                                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Montant : ${r['montant_total'] ?? '-'} DT',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green,
                                          ),
                                        ),
                                        if (status == 'en_attente')
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              ElevatedButton(
                                                onPressed: () => changerStatut(id, 'confirmee'),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.green,
                                                  foregroundColor: Colors.white,
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                ),
                                                child: const Text('Confirmer'),
                                              ),
                                              const SizedBox(width: 8),
                                              OutlinedButton(
                                                onPressed: () => changerStatut(id, 'refusee'),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor: Colors.red,
                                                  side: const BorderSide(color: Colors.red),
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                ),
                                                child: const Text('Refuser'),
                                              ),
                                            ],
                                          )
                                        else if (status == 'confirmee')
                                          ElevatedButton(
                                            onPressed: () => changerStatut(id, 'terminee'),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.blue,
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            ),
                                            child: const Text('Terminer'),
                                          ),
                                      ],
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
