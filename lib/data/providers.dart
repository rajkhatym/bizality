import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/cache.dart';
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
  return swr(
    'profiles',
    supa.from('profiles').stream(primaryKey: ['id']),
  ).map((rows) => {for (final r in rows) r['id'] as String: Profile.fromMap(r)});
});

final myProfileProvider = Provider<Profile?>((ref) {
  final user = ref.watch(authUserProvider).value;
  if (user == null) return null;
  return ref.watch(profilesProvider).value?[user.id];
});

final channelsProvider = StreamProvider<List<Channel>>((ref) {
  return swr(
    'channels',
    supa.from('channels').stream(primaryKey: ['id']).order('name', ascending: true),
  ).map((rows) => rows.map(Channel.fromMap).toList());
});

/// Jumbe 300 za mwisho za channel, za zamani kwanza.
final messagesProvider = StreamProvider.autoDispose.family<List<Message>, int>((ref, channelId) {
  return swr(
    'messages:$channelId',
    supa
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('channel_id', channelId)
        .order('created_at', ascending: false)
        .limit(300),
    keep: 60,
  ).map((rows) => rows.map(Message.fromMap).toList().reversed.toList());
});

/// Ujumbe wa mwisho wa kila channel (kwa orodha ya channels, kama WhatsApp).
final lastMessagesProvider = StreamProvider<Map<int, Message>>((ref) {
  return swr(
    'last_messages',
    supa.from('messages').stream(primaryKey: ['id']).order('created_at', ascending: false).limit(200),
  ).map((rows) {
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
  return swr(
    'orders',
    supa.from('orders').stream(primaryKey: ['id']).order('created_at', ascending: false).limit(500),
  ).map((rows) => rows.map(Order.fromMap).toList());
});

/// Orders pamoja na mabadiliko ya optimistic (hali mpya inaonekana mara moja,
/// kabla seva haijajibu).
final visibleOrdersProvider = Provider<AsyncValue<List<Order>>>((ref) {
  final over = ref.watch(orderOverridesProvider);
  return ref
      .watch(ordersProvider)
      .whenData(
        (list) => over.isEmpty
            ? list
            : [
                for (final o in list)
                  over[o.id] == null ? o : o.withStatus(over[o.id]!.status, assignedTo: over[o.id]!.assignedTo),
              ],
      );
});

final orderProvider = Provider.autoDispose.family<AsyncValue<Order?>, int>((ref, id) {
  return ref.watch(visibleOrdersProvider).whenData((list) {
    for (final o in list) {
      if (o.id == id) return o;
    }
    return null;
  });
});

// ---------------------------------------------------------------------------
// Optimistic state
// ---------------------------------------------------------------------------

/// Jumbe zinazotumwa sasa hivi, kwa channel. Zinaonyeshwa mara moja zikiwa na
/// alama ya saa; zinaondoka ujumbe halisi (client_id ileile) ukifika.
class PendingMessages extends Notifier<Map<int, List<Message>>> {
  @override
  Map<int, List<Message>> build() => const {};

  void add(Message m) => state = {
    ...state,
    m.channelId: [...?state[m.channelId], m],
  };

  void remove(int channelId, String clientId) => state = {
    ...state,
    channelId: [...?state[channelId]?.where((m) => m.clientId != clientId)],
  };
}

final pendingMessagesProvider = NotifierProvider<PendingMessages, Map<int, List<Message>>>(PendingMessages.new);

/// Id za jumbe zilizofichwa (zinasubiri kufutwa; zinaweza kutenduliwa).
class HiddenIds extends Notifier<Set<int>> {
  @override
  Set<int> build() => const {};
  void hide(int id) => state = {...state, id};
  void show(int id) => state = {...state}..remove(id);
}

final hiddenMessagesProvider = NotifierProvider<HiddenIds, Set<int>>(HiddenIds.new);

/// Hali mpya ya order iliyobadilishwa na mtumiaji, kabla seva haijathibitisha.
class OrderOverrides extends Notifier<Map<int, ({OrderStatus status, String? assignedTo})>> {
  @override
  Map<int, ({OrderStatus status, String? assignedTo})> build() => const {};
  void set(int id, OrderStatus s, {String? assignedTo}) => state = {...state, id: (status: s, assignedTo: assignedTo)};
  void clear(int id) => state = {...state}..remove(id);
}

final orderOverridesProvider = NotifierProvider<OrderOverrides, Map<int, ({OrderStatus status, String? assignedTo})>>(
  OrderOverrides.new,
);

/// Maoni yanayotumwa sasa hivi, kwa order.
class PendingComments extends Notifier<Map<int, List<OrderComment>>> {
  @override
  Map<int, List<OrderComment>> build() => const {};
  void add(int orderId, OrderComment c) => state = {
    ...state,
    orderId: [...?state[orderId], c],
  };
  void remove(int orderId, String clientId) => state = {
    ...state,
    orderId: [...?state[orderId]?.where((c) => c.clientId != clientId)],
  };
}

final pendingCommentsProvider = NotifierProvider<PendingComments, Map<int, List<OrderComment>>>(PendingComments.new);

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
final signedUrlProvider = FutureProvider.autoDispose.family<String, ({String bucket, String path})>((ref, f) {
  return supa.storage.from(f.bucket).createSignedUrl(f.path, 3600);
});

/// Nani anaandika kwenye channel sasa hivi. Inatumia Realtime broadcast
/// (haihifadhiwi kwenye database): kila anayeandika anatuma "ping", na jina
/// linapotea sekunde 4 bila ping mpya.
class TypingRoom {
  TypingRoom(this.channelId, this.myId);
  final int channelId;
  final String? myId;
  final typing = ValueNotifier<Set<String>>(const {});
  final _until = <String, DateTime>{};
  Timer? _tick;
  RealtimeChannel? _ch;
  DateTime _lastPing = DateTime.fromMillisecondsSinceEpoch(0);
  bool _disposed = false;

  static const ttl = Duration(seconds: 4);

  void start() {
    _ch = supa
        .channel('typing:$channelId')
        .onBroadcast(event: 'typing', callback: (p) => heard(p['user_id'] as String?))
        .subscribe();
  }

  /// Mtu fulani ameandika (kutoka mtandaoni au demo).
  void heard(String? userId) {
    if (_disposed || userId == null || userId == myId) return;
    _until[userId] = DateTime.now().add(ttl);
    _emit();
    _tick ??= Timer.periodic(const Duration(milliseconds: 500), (_) => _emit());
  }

  /// Mimi ninaandika: tuma ping, si zaidi ya mara moja kila sekunde 2.
  void ping() {
    final now = DateTime.now();
    if (now.difference(_lastPing) < const Duration(seconds: 2) || myId == null) return;
    _lastPing = now;
    _ch?.sendBroadcastMessage(event: 'typing', payload: {'user_id': myId});
  }

  /// Nimetuma ujumbe: wengine waache kuniona "ninaandika" mara moja.
  void stop(String userId) {
    if (_until.remove(userId) != null) _emit();
  }

  void _emit() {
    final now = DateTime.now();
    _until.removeWhere((_, t) => t.isBefore(now));
    final next = _until.keys.toSet();
    if (!setEquals(next, typing.value)) typing.value = next;
    if (_until.isEmpty) {
      _tick?.cancel();
      _tick = null;
    }
  }

  void dispose() {
    _disposed = true;
    _tick?.cancel();
    if (_ch != null) supa.removeChannel(_ch!);
    typing.dispose();
  }
}

final typingRoomProvider = Provider.autoDispose.family<TypingRoom, int>((ref, channelId) {
  final room = TypingRoom(channelId, ref.watch(myProfileProvider)?.id)..start();
  ref.onDispose(room.dispose);
  return room;
});
