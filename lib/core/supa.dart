import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient get supa => Supabase.instance.client;

/// Ujumbe wa kosa unaoeleweka kwa mtumiaji.
String friendlyError(Object e) {
  if (e is PostgrestException) return e.message;
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return 'Barua pepe au nenosiri si sahihi';
    if (m.contains('email not confirmed')) return 'Thibitisha barua pepe yako kwanza';
    if (m.contains('already registered')) return 'Barua pepe hii tayari imesajiliwa';
    return e.message;
  }
  if (e is StorageException) return 'Kupakia faili kumeshindwa: ${e.message}';
  if (e is FunctionException) {
    final d = e.details;
    if (d is Map && d['error'] != null) return d['error'].toString();
    return 'Huduma imeshindwa (${e.status})';
  }
  return e.toString();
}
