class AppConstants {
  static const String baseUrl = 'https://api.inventory-app.com';
  static const String supabaseUrl = 'YOUR_SUPABASE_URL';
  static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
  static const String websocketUrl = 'wss://api.inventory-app.com/ws';
  
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration animationDuration = Duration(milliseconds: 300);
}