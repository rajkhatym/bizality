import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/cache.dart';
import '../core/supa.dart';
import '../core/ux.dart';
import '../models/chat.dart';

/// Shughuli zote za kuandika data. RLS na functions za DB ndizo zinalinda ruhusa.
class Repo {
  static Future<void> signIn(String email, String password) =>
      supa.auth.signInWithPassword(email: email.trim(), password: password);

  static Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) => supa.auth.signUp(
    email: email.trim(),
    password: password,
    data: {'full_name': fullName.trim(), 'phone': phone.trim()},
  );

  static Future<void> signOut() async {
    await LocalCache.clear(); // data ya mtumiaji huyu isibaki kwenye kifaa
    await supa.auth.signOut();
  }

  // ---------------- Chat ----------------
  static Future<void> createChannel(String name, String description) =>
      supa.from('channels').insert({'name': name.trim().toLowerCase(), 'description': description.trim()});

  /// [clientId] ni ileile kwa kila jaribio la ujumbe mmoja: seva ikipokea mara
  /// mbili (double tap, retry), nakala ya pili inapuuzwa.
  static Future<void> sendMessage(int channelId, String body, {required String clientId, XFile? image}) async {
    String? path;
    String? thumb;
    if (image != null) {
      final uid = supa.auth.currentUser!.id;
      final bytes = await image.readAsBytes();
      path = '$uid/${clientId}_${_safeName(image.name)}';
      thumb = tinyThumb(bytes);
      await _upload('attachments', path, bytes, image.mimeType);
    }
    await supa
        .from('messages')
        .upsert(
          {
            'client_id': clientId,
            'channel_id': channelId,
            'user_id': supa.auth.currentUser!.id,
            'body': body.trim(),
            'attachment_path': path,
            'attachment_thumb': thumb,
            'order_id': Message.findOrderRef(body),
          },
          onConflict: 'client_id',
          ignoreDuplicates: true,
        );
  }

  static Future<void> deleteMessage(int id) => supa.from('messages').delete().eq('id', id);

  // ---------------- Orders ----------------
  /// Idempotent: form moja ina [clientId] moja, kwa hiyo kubonyeza "Hifadhi"
  /// mara mbili kunaunda order moja tu.
  static Future<int> createOrder(Map<String, dynamic> data, {required String clientId}) async {
    await supa
        .from('orders')
        .upsert(
          {...data, 'client_id': clientId, 'created_by': supa.auth.currentUser!.id},
          onConflict: 'client_id',
          ignoreDuplicates: true,
        );
    final row = await supa.from('orders').select('id').eq('client_id', clientId).single();
    return row['id'] as int;
  }

  static Future<void> updateOrder(int id, Map<String, dynamic> data) => supa.from('orders').update(data).eq('id', id);

  static Future<void> accept(int id) => supa.rpc('accept_order', params: {'p_order_id': id});

  static Future<void> startDelivery(int id) => supa.rpc('start_delivery', params: {'p_order_id': id});

  static Future<void> markDelivered(int id, String note) =>
      supa.rpc('mark_delivered', params: {'p_order_id': id, 'p_note': note});

  static Future<void> cancel(int id, String reason) =>
      supa.rpc('cancel_order', params: {'p_order_id': id, 'p_reason': reason});

  /// Inapakia risiti, inaweka order "shipped", kisha inatuma SMS kwa mteja.
  /// Inarudisha kosa la SMS (kama lipo); mzigo unabaki umetumwa hata SMS ikishindwa.
  static Future<String?> ship({
    required int orderId,
    required String transporter,
    required String trackingNo,
    required XFile receipt,
    required String clientId,
  }) async {
    final bytes = await receipt.readAsBytes();
    // Njia inatokana na clientId: jaribio la pili linaandika faili lilelile,
    // na mark_shipped inatambua ombi lilelile na kurudisha token iliyopo.
    final path = '$orderId/${clientId}_${_safeName(receipt.name)}';
    await _upload('receipts', path, bytes, receipt.mimeType);
    await supa.rpc(
      'mark_shipped',
      params: {
        'p_order_id': orderId,
        'p_transporter': transporter.trim(),
        'p_tracking_no': trackingNo.trim(),
        'p_receipt_path': path,
        'p_receipt_thumb': tinyThumb(bytes),
      },
    );
    return sendReceiptSms(orderId);
  }

  /// Inarudisha null kama SMS imetumwa, au ujumbe wa kosa.
  static Future<String?> sendReceiptSms(int orderId) async {
    try {
      await supa.functions.invoke('send-receipt-sms', body: {'order_id': orderId});
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  static Future<void> addComment(int orderId, String body, {required String clientId}) => supa
      .from('order_comments')
      .upsert(
        {'client_id': clientId, 'order_id': orderId, 'user_id': supa.auth.currentUser!.id, 'body': body.trim()},
        onConflict: 'client_id',
        ignoreDuplicates: true,
      );

  // ---------------- Timu ----------------
  static Future<void> setRole(String userId, String role) =>
      supa.from('profiles').update({'role': role}).eq('id', userId);

  static Future<void> updateMyProfile(String fullName, String phone) => supa
      .from('profiles')
      .update({'full_name': fullName.trim(), 'phone': phone.trim()})
      .eq('id', supa.auth.currentUser!.id);

  // ---------------- Helpers ----------------
  /// Faili likiwa lipo tayari (jaribio la pili la kitendo kilekile, njia
  /// ileile), tunaliacha: hakuna nakala mbili.
  static Future<void> _upload(String bucket, String path, Uint8List bytes, String? mime) async {
    try {
      await supa.storage
          .from(bucket)
          .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mime ?? _guessMime(path)));
    } on StorageException catch (e) {
      final dup = e.statusCode == '409' || e.message.toLowerCase().contains('exist');
      if (!dup) rethrow;
    }
  }

  static String _safeName(String name) {
    final cleaned = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return cleaned.isEmpty ? 'picha.jpg' : cleaned;
  }

  static String _guessMime(String path) {
    final p = path.toLowerCase();
    if (p.endsWith('.png')) return 'image/png';
    if (p.endsWith('.webp')) return 'image/webp';
    if (p.endsWith('.pdf')) return 'application/pdf';
    return 'image/jpeg';
  }
}
