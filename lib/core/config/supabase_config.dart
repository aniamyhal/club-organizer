/// Налаштування Supabase Storage для матеріалів і фото профілю.
///
/// Ключ є publishable (anon) і призначений для використання у Web-клієнті.
/// Доступ до файлів обмежують політики bucket-а `club-organizer`.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = 'https://tmficjyegcrfiytqlbdd.supabase.co';
  static const String anonKey =
      'sb_publishable_nTez6BMD8zndgJuP88tP2A_K_BOpeX8';
  static const String bucketName = 'club-organizer';
}
