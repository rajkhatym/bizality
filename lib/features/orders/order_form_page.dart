import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/supa.dart';
import '../../core/ux.dart';
import '../../data/providers.dart';
import '../../data/repo.dart';
import '../../models/order.dart';
import '../common.dart';
import '../home/command_menu.dart';
import 'regions.dart';

/// Admin anapost order mpya au anahariri iliyopo.
class OrderFormPage extends ConsumerStatefulWidget {
  const OrderFormPage({super.key, this.orderId});
  final int? orderId;

  @override
  ConsumerState<OrderFormPage> createState() => _OrderFormPageState();
}

class _OrderFormPageState extends ConsumerState<OrderFormPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _items = TextEditingController();
  final _amount = TextEditingController();
  final _address = TextEditingController();
  final _notes = TextEditingController();
  DeliveryType _type = DeliveryType.mjini;
  String? _region;
  bool _busy = false;
  bool _loaded = false;

  /// Kitambulisho kimoja kwa form hii: "Post order" ikibonyezwa mara mbili,
  /// au ikijaribiwa tena baada ya mtandao kukatika, order inaundwa mara moja tu.
  final _clientId = newClientId();

  @override
  void dispose() {
    for (final c in [_name, _phone, _items, _amount, _address, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(Order o) {
    _loaded = true;
    _name.text = o.customerName;
    _phone.text = o.customerPhone;
    _items.text = o.items;
    _amount.text = o.amount == 0 ? '' : o.amount.toStringAsFixed(0);
    _address.text = o.address;
    _notes.text = o.notes;
    _type = o.deliveryType;
    _region = o.region;
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final data = {
      'customer_name': _name.text.trim(),
      'customer_phone': _phone.text.trim(),
      'items': _items.text.trim(),
      'amount': double.tryParse(_amount.text.replaceAll(',', '')) ?? 0,
      'delivery_type': _type.value,
      'region': _type == DeliveryType.mkoani ? _region : null,
      'address': _address.text.trim(),
      'notes': _notes.text.trim(),
    };
    try {
      if (widget.orderId == null) {
        final id = await Repo.createOrder(data, clientId: _clientId);
        Haptics.success();
        if (mounted) context.go('/orders/$id');
      } else {
        await Repo.updateOrder(widget.orderId!, data);
        if (mounted) context.go('/orders/${widget.orderId}');
      }
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.orderId != null && !_loaded) {
      final existing = ref.watch(orderProvider(widget.orderId!)).value;
      if (existing == null) {
        return Scaffold(appBar: AppBar(), body: const SkeletonCards(count: 3));
      }
      _fill(existing);
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.orderId == null ? 'Order mpya' : 'Hariri Order #${widget.orderId}')),
      // ⌘Enter / Ctrl+Enter = hifadhi, kutoka sehemu yoyote ya form.
      body: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter, meta: true): _save,
          const SingleActivator(LogicalKeyboardKey.enter, control: true): _save,
        },
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  SegmentedButton<DeliveryType>(
                    segments: const [
                      ButtonSegment(
                        value: DeliveryType.mjini,
                        icon: Icon(Icons.two_wheeler),
                        label: Text('Mjini (delivery)'),
                      ),
                      ButtonSegment(
                        value: DeliveryType.mkoani,
                        icon: Icon(Icons.directions_bus),
                        label: Text('Mikoani'),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: (s) => setState(() => _type = s.first),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Jina la mteja', prefixIcon: Icon(Icons.person)),
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    style: tabular,
                    decoration: const InputDecoration(
                      labelText: 'Simu ya mteja',
                      helperText: 'SMS ya risiti itatumwa kwa namba hii',
                      prefixIcon: Icon(Icons.phone),
                    ),
                    validator: (v) {
                      final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                      return digits.length < 9 ? 'Namba ya simu si sahihi' : null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _items,
                    minLines: 2,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Bidhaa / mzigo',
                      hintText: 'Mfano: Viatu 2 (size 42), Mkoba 1',
                    ),
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _amount,
                    keyboardType: TextInputType.number,
                    style: tabular,
                    decoration: const InputDecoration(labelText: 'Kiasi (TSh)', prefixIcon: Icon(Icons.payments)),
                  ),
                  const SizedBox(height: 12),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: _type != DeliveryType.mkoani
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: DropdownButtonFormField<String>(
                              initialValue: _region,
                              decoration: const InputDecoration(labelText: 'Mkoa', prefixIcon: Icon(Icons.map)),
                              items: [for (final r in tanzaniaRegions) DropdownMenuItem(value: r, child: Text(r))],
                              onChanged: (v) => setState(() => _region = v),
                              validator: (v) => v == null ? 'Chagua mkoa' : null,
                            ),
                          ),
                  ),
                  TextFormField(
                    controller: _address,
                    decoration: InputDecoration(
                      labelText: _type == DeliveryType.mkoani ? 'Kituo / mahali pa kuchukulia' : 'Anwani ya delivery',
                      prefixIcon: const Icon(Icons.place),
                    ),
                    validator: _type == DeliveryType.mjini ? _required : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notes,
                    minLines: 1,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Maelezo ya ziada (si lazima)'),
                  ),
                  const SizedBox(height: 24),
                  NoteButton(
                    expand: true,
                    // Order mpya: ndege inayoruka; kuhariri: ikoni ya kawaida.
                    icon: Icons.check,
                    flyingPlane: widget.orderId == null,
                    label: widget.orderId == null ? 'Post order' : 'Hifadhi',
                    onPressed: _busy ? null : _save,
                  ),
                  if (hasHardwareKeyboard)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          KeyHint(shortcutLabel('Enter')),
                          const SizedBox(width: 6),
                          Text('kuhifadhi', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _required(String? v) => (v ?? '').trim().isEmpty ? 'Inahitajika' : null;
}
