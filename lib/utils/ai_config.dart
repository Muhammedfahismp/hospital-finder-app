const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY', defaultValue: 'AIzaSyD1VkpeDYldYHVK35eOmROaP9nvDKOvpLo');

// NOTE: For production, prefer passing GEMINI_API_KEY via --dart-define
// and remove the defaultValue. This file centralizes AI-related config.