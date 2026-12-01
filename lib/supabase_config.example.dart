// Plantilla de configuración de Supabase.
//
// 1. Copia este archivo como lib/supabase_config.dart (ese archivo está en
//    .gitignore y no se sube al repositorio).
// 2. Pega la llave "anon" / "publishable" del proyecto
//    (Supabase → Project Settings → API Keys).
class SupabaseConfig {
  // URL del proyecto de Supabase
  static const String url = 'https://TU-PROYECTO.supabase.co';

  // Llave pública (anon o publishable). Nunca uses la service_role aquí.
  static const String anonKey = 'PEGA-AQUI-TU-LLAVE';

  // Bucket público donde viven las imágenes de los productos
  static const String bucket = 'productos';
}
