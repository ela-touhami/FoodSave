import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'globals.dart';

class Reservations extends StatefulWidget {
  final Map<String, dynamic>? user;

  const Reservations({super.key, this.user});

  @override
  State<Reservations> createState() => _ReservationsState();
}

class _ReservationsState extends State<Reservations> {
  List reservations = [];
  bool loading = true;
  String error = '';
  int clientId = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (clientId == 0) {
      final args = ModalRoute.of(context)?.settings.arguments;
      final u = widget.user ?? (args is Map ? Map<String, dynamic>.from(args) : {});
      clientId = int.tryParse('${u['id'] ?? u['user_id'] ?? ''}') ?? 0;
      chargerReservations();
    }
  }

  Future<void> chargerReservations() async {
    if (clientId <= 0) {
      setState(() {
        loading = false;
        error = 'Identifiant client introuvable. Veuillez vous reconnecter.';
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
        body: jsonEncode({'client_id': clientId, 'user_id': clientId}),
      );
      final result = jsonDecode(response.body);

      if (!mounted) return;
      setState(() {
        if (result['success'] == true) {
          reservations = result['data'] ?? [];
          error = '';
        } else {
          error = result['message'] ?? 'Erreur de récupération.';
        }
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'Erreur de connexion au serveur.';
      });
    }
  }

  Future<void> annulerReservation(dynamic reservationId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Annuler la réservation'),
        content: const Text('Voulez-vous vraiment annuler cette réservation ? Le stock sera restitué.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Non'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Oui, annuler'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await http.post(
        Uri.parse('${baseUrl}reservations/cancel_reservation.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'client_id': clientId,
          'reservation_id': reservationId,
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
        chargerReservations();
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
        title: const Text('Mes réservations'),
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
                        onPressed: chargerReservations,
                        child: const Text('Réessayer'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: chargerReservations,
                  child: reservations.isEmpty
                      ? const Center(
                          child: Text(
                            'Vous n\'avez encore aucune réservation.',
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
                            final canCancel = status == 'en_attente';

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
                                    if (r['produit'] != null)
                                      Text(
                                        'Produit : ${r['produit']} (x${r['quantite'] ?? 1})',
                                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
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
                                          'Montant total : ${r['montant_total'] ?? '-'} DT',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green,
                                          ),
                                        ),
                                        if (canCancel)
                                          OutlinedButton.icon(
                                            onPressed: () => annulerReservation(id),
                                            icon: const Icon(Icons.cancel, size: 16, color: Colors.red),
                                            label: const Text('Annuler', style: TextStyle(color: Colors.red)),
                                            style: OutlinedButton.styleFrom(
                                              side: const BorderSide(color: Colors.red),
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            ),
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
