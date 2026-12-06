import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/ux.dart';
import '../../data/providers.dart';
import '../../data/repo.dart';
import '../common.dart';
import 'team_page.dart';

/// Mimi: wasifu wangu, kuhariri, na kutoka.
class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myProfileProvider);
    final t = Tone.of(context);
    if (me == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mimi')),
        body: const SkeletonList(rows: 3),
      );
    }

    Widget row(IconData icon, String title, {String? value, Color? color, VoidCallback? onTap}) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
      leading: Icon(icon, color: color ?? t.pen),
      title: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w500, color: color),
      ),
      trailing: value != null
          ? Text(value, style: tabularSans.copyWith(color: t.muted))
          : (onTap != null ? Icon(Icons.chevron_right_rounded, color: t.faint) : null),
      onTap: onTap,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Mimi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          NoteCard(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
            child: Column(
              children: [
                Avatar(name: me.displayName, radius: 36),
                const SizedBox(height: 12),
                Text(me.displayName, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  me.role.label,
                  style: TextStyle(color: t.marker, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          NoteCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                row(Icons.phone_outlined, 'Simu', value: me.phone ?? '-'),
                const NoteRule(indent: 18),
                row(Icons.edit_outlined, 'Hariri wasifu', onTap: () => editMyProfile(context, me)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          NoteCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: row(Icons.logout_rounded, 'Toka', color: t.redPen, onTap: () => Repo.signOut()),
          ),
        ],
      ),
    );
  }
}
