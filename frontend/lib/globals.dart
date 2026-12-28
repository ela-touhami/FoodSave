/// Configuration globale FoodSave
/// Compatible Flutter Web (Chrome), Windows Desktop et Mobile sans dépendance à dart:io.
const String baseUrl = 'http://localhost/foodsave_api/';

/// Retourne l'URL complète d'une image produit.
/// - Si [image] est null ou vide → null (affiche icône de remplacement).
/// - Si [image] commence par http:// ou https:// → utilisée telle quelle (URL externe).
/// - Sinon → préfixe avec le dossier uploads de l'API locale.
String? buildImageUrl(dynamic image) {
  if (image == null) return null;
  final s = image.toString().trim();
  if (s.isEmpty) return null;
  if (s.startsWith('http://') || s.startsWith('https://')) return s;
  return '${baseUrl}uploads/$s';
}
