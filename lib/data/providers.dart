import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supa.dart';
import '../models/chat.dart';
import '../models/order.dart';
import '../models/profile.dart';

/// Mtumiaji aliyeingia (au null).
final authUserProvider = StreamProvider<User?>((ref) async* {
  yield supa.auth.currentUser;
  await for (final state in supa.auth.onAuthStateChange) {
    yield state.session?.user;
  }
});

/// Watumiaji wote, kwa id. Inatumika kuonyesha majina kwenye chat na orders.
final profilesProvider = StreamProvider<Map<String, Profile>>((ref) {
  final user = ref.watch(authUserProvider).value;
  if (user == null) return Stream.value(const {});
  return supa
      .from('profiles')
      .stream(primaryKey: ['id'])
      .map((rows) => {for (final r in rows) r['id'] as String: Profile.fromMap(r)});
});

final myProfileProvider = Provider<Profile?>((ref) {
  final user = ref.watch(authUserProvider).value;
  if (user == null) return null;
  return ref.watch(profilesProvider).value?[user.id];
});

final channelsProvider = StreamProvider<List<Channel>>((ref) {
  return supa
      .from('channels')
      .stream(primaryKey: ['id'])
      .order('name', ascending: true)
      .map((rows) => rows.map(Channel.fromMap).toList());
});

/// Jumbe 300 za mwisho za channel, za zamani kwanza.
final messagesProvider = StreamProvider.autoDispose.family<List<Message>, int>((ref, channelId) {
  return supa
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('channel_id', channelId)
      .order('created_at', ascending: false)
      .limit(300)
      .map((rows) => rows.map(Message.fromMap).toList().reversed.toList());
});

/// Ujumbe wa mwisho wa kila channel (kwa orodha ya channels, kama WhatsApp).
final lastMessagesProvider = StreamProvider<Map<int, Message>>((ref) {
  return supa
      .from('messages')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .limit(200)
      .map((rows) {
        final out = <int, Message>{};
        for (final r in rows) {
          final m = Message.fromMap(r);
          out.putIfAbsent(m.channelId, () => m);
        }
        return out;
      });
});

/// Orders ambazo mtumiaji anaruhusiwa kuona (RLS inachuja kwa role).
final ordersProvider = StreamProvider<List<Order>>((ref) {
  final user = ref.watch(authUserProvider).value;
  if (user == null) return Stream.value(const []);
  return supa
      .from('orders')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .limit(500)
      .map((rows) => rows.map(Order.fromMap).toList());
});

final orderProvider = Provider.autoDispose.family<AsyncValue<Order?>, int>((ref, id) {
  return ref.watch(ordersProvider).whenData((list) {
    for (final o in list) {
      if (o.id == id) return o;
    }
    return null;
  });
});

final orderEventsProvider = StreamProvider.autoDispose.family<List<OrderEvent>, int>((ref, orderId) {
  return supa
      .from('order_events')
      .stream(primaryKey: ['id'])
      .eq('order_id', orderId)
      .order('created_at', ascending: true)
      .map((rows) => rows.map(OrderEvent.fromMap).toList());
});

final orderCommentsProvider = StreamProvider.autoDispose.family<List<OrderComment>, int>((ref, orderId) {
  return supa
      .from('order_comments')
      .stream(primaryKey: ['id'])
      .eq('order_id', orderId)
      .order('created_at', ascending: true)
      .map((rows) => rows.map(OrderComment.fromMap).toList());
});

/// Link ya muda (saa 1) ya faili kwenye bucket binafsi.
final signedUrlProvider =
    FutureProvider.autoDispose.family<String, ({String bucket, String path})>((ref, f) {
  return supa.storage.from(f.bucket).createSignedUrl(f.path, 3600);
});
