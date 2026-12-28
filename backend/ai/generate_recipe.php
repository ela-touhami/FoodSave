<?php
require_once __DIR__ . "/../config/response.php";
require_once __DIR__ . "/../config/db.php";

if (($_SERVER["REQUEST_METHOD"] ?? "") !== "POST") {
    jsonResponse(false, "Methode POST requise.", null, 405);
}

$data = requestData();
$productIds = $data["product_ids"] ?? [];

if (!is_array($productIds) || count($productIds) === 0) {
    jsonResponse(false, "Selectionnez au moins un produit FoodSave.", null, 422);
}

$productIds = array_values(array_unique(array_filter(array_map("intval", $productIds), fn($id) => $id > 0)));

if (count($productIds) === 0 || count($productIds) > 15) {
    jsonResponse(false, "Selection invalide (1 a 15 produits maximum).", null, 422);
}

$placeholders = implode(",", array_fill(0, count($productIds), "?"));
$stmt = $conn->prepare(
    "SELECT id, nom, quantite FROM products
     WHERE id IN ($placeholders) AND quantite > 0"
);
$stmt->execute($productIds);
$products = $stmt->fetchAll();

if (count($products) !== count($productIds)) {
    jsonResponse(false, "Un ou plusieurs produits ne sont plus disponibles.", null, 422);
}

$names = array_map(fn($p) => $p["nom"], $products);
$namesList = implode(", ", $names);

// Vérifier la clé API Gemini
$aiConfigFile = __DIR__ . "/../config/ai_config.php";
$aiConfig = file_exists($aiConfigFile) ? require $aiConfigFile : [];
$apiKey = getenv("GEMINI_API_KEY") ?: ($aiConfig['gemini_api_key'] ?? '');

$recipeText = null;

if (!empty($apiKey)) {
    $prompt = "Tu es un chef cuisinier anti-gaspillage pour FoodSave. "
        . "Propose une recette savoureuse et simple en valorisant ces aliments : "
        . $namesList . ". "
        . "Reponds en francais avec : Titre de la recette, Ingrédients valorisés, Étapes de préparation numérotées, et une Astuce Anti-Gaspillage.";

    $payload = [
        "contents" => [[ "parts" => [[ "text" => $prompt ]] ]],
        "generationConfig" => ["temperature" => 0.7, "maxOutputTokens" => 1000]
    ];

    $url = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent";
    $ch = curl_init($url);
    curl_setopt_array($ch, [
        CURLOPT_POST => true,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_HTTPHEADER => [
            "Content-Type: application/json",
            "x-goog-api-key: " . $apiKey
        ],
        CURLOPT_POSTFIELDS => json_encode($payload),
        CURLOPT_TIMEOUT => 20
    ]);
    $response = curl_exec($ch);
    $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);

    if ($response !== false && $httpCode >= 200 && $httpCode < 300) {
        $result = json_decode($response, true);
        $recipeText = $result["candidates"][0]["content"]["parts"][0]["text"] ?? null;
    }
}

// Fallback intelligent anti-gaspillage si pas de clé ou en cas d'indisponibilité de l'API externe
if (!$recipeText) {
    $recipeText = "🍳 **Poêlée Gourmande Anti-Gaspillage FoodSave**\n\n"
        . "📋 **Ingrédients valorisés :**\n"
        . implode("\n", array_map(fn($n) => "• " . htmlspecialchars($n), $names)) . "\n"
        . "• Un filet d'huile d'olive ou beurre\n"
        . "• Sel, poivre et herbes au choix\n\n"
        . "👨‍🍳 **Étapes de préparation :**\n"
        . "1. Lavez et découpez soigneusement vos ingrédients en morceaux réguliers.\n"
        . "2. Faites chauffer un filet d'huile dans une poêle à feu moyen.\n"
        . "3. Faites dorer les ingrédients les plus fermes en premier, puis ajoutez les plus tendres.\n"
        . "4. Assaisonnez selon vos envies (sel, poivre, épices douces ou aromates).\n"
        . "5. Laissez mijoter 8 à 10 minutes jusqu'à ce que le tout soit tendre et savoureux.\n"
        . "6. Servez chaud accompagné de riz, pâtes ou pain frais !\n\n"
        . "💡 **Astuce Anti-Gaspillage FoodSave :**\n"
        . "Conservez les restes dans une boîte hermétique au frais pour le lendemain, ou mixez-les pour obtenir un délicieux velouté.";
}

jsonResponse(true, "Recette generee avec succes.", [
    "products_used" => $names,
    "recipe" => $recipeText
]);
