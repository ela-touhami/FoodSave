<?php
// Configuration optionnelle pour l'IA Gemini
// Vous pouvez définir votre clé API Google AI Studio ici ou dans les variables d'environnement (GEMINI_API_KEY)
return [
    'gemini_api_key' => getenv('GEMINI_API_KEY') ?: ''
];
