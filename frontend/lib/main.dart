import 'package:flutter/material.dart';

// Importation des pages
import 'login_form.dart';
import 'register_form.dart';
import 'home_screen.dart';
import 'list_products.dart';
import 'product_detail.dart';
import 'add_product_form.dart';
import 'reservations.dart';
import 'merchant_dashboard.dart';
import 'merchant_products.dart';
import 'merchant_reservations.dart';
import 'admin_dashboard.dart';
import 'admin_users.dart';
import 'admin_products.dart';
import 'smart_recipe.dart';

void main() {
  runApp(const FoodSaveApp());
}

class FoodSaveApp extends StatelessWidget {
  const FoodSaveApp({super.key});

  // Récupérer les arguments sous forme de Map
  Map<String, dynamic> getMapArguments(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;

    if (args is Map) {
      return Map<String, dynamic>.from(args);
    }

    return <String, dynamic>{};
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FoodSave',

      // Thème de l'application
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          primary: Colors.green,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          elevation: 1,
          centerTitle: true,
        ),
      ),

      initialRoute: '/',

      // Toutes les routes de l'application
      routes: {
        // =====================================
        // AUTHENTIFICATION
        // =====================================
        '/': (context) => const LoginForm(),

        '/register': (context) => const RegisterForm(),

        // =====================================
        // ACCUEIL
        // =====================================
        '/home': (context) {
          final user = getMapArguments(context);
          return HomeScreen(user: user);
        },

        // =====================================
        // ESPACE CLIENT : PRODUITS
        // =====================================
        '/products': (context) {
          final user = getMapArguments(context);
          return ListProducts(user: user);
        },

        '/productDetail': (context) {
          final args = getMapArguments(context);
          final product = args.containsKey('product') && args['product'] is Map
              ? Map<String, dynamic>.from(args['product'])
              : args;
          final user = args.containsKey('user') && args['user'] is Map
              ? Map<String, dynamic>.from(args['user'])
              : null;

          return ProductDetail(product: product, user: user);
        },

        // =====================================
        // AJOUT D'UN PRODUIT
        // =====================================
        '/addProduct': (context) {
          final args = ModalRoute.of(context)?.settings.arguments;

          final merchantId = args is int
              ? args
              : int.tryParse(args?.toString() ?? '') ?? 0;

          return AddProductForm(
            merchantId: merchantId,
          );
        },

        // =====================================
        // ESPACE CLIENT : RESERVATIONS
        // =====================================
        '/reservations': (context) {
          final user = getMapArguments(context);
          return Reservations(user: user);
        },

        // =====================================
        // ESPACE COMMERCANT
        // =====================================
        '/merchant': (context) {
          final user = getMapArguments(context);
          return MerchantDashboard(
            user: user,
          );
        },

        '/merchantProducts': (context) {
          final user = getMapArguments(context);
          return MerchantProducts(user: user);
        },

        '/merchantReservations': (context) {
          final user = getMapArguments(context);
          return MerchantReservations(user: user);
        },

        // =====================================
        // ESPACE ADMINISTRATEUR
        // =====================================
        '/admin': (context) {
          final user = getMapArguments(context);
          return AdminDashboard(user: user);
        },

        '/adminUsers': (context) {
          final user = getMapArguments(context);
          return AdminUsers(user: user);
        },

        '/adminProducts': (context) {
          final user = getMapArguments(context);
          return AdminProducts(user: user);
        },

        // =====================================
        // SMART RECIPE (IA)
        // =====================================
        '/smartRecipe': (context) {
          final user = getMapArguments(context);
          return SmartRecipe(user: user);
        },
      },
    );
  }
}
