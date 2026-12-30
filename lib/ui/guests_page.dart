import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';
import 'widgets.dart';

/// The guest list, as its own screen.
///
/// The number here is the denominator of the app's central figure, so it is a
/// list of people rather than a typed-in total: a couple who adds a family of
/// four should add one row, not remember to change a number somewhere else.
class GuestsPage extends StatelessWidget {
  const GuestsPage({super.key});

  Future<void> _edit(BuildContext context, [Map<String, dynamic>? guest]) async {
    final c = AppScope.of(context);
    final s = c.strings;
    final nameController = TextEditingController(text: '${guest?['name'] ?? ''}');
    var party = (guest?['party'] as num?)?.toInt() ?? 1;
    var missing = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(guest == null ? s.t('guestAdd') : s.t('guestEdit')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: s.t('guestName'),
                  errorText: missing ? s.t('guestNeedsName') : null,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: Text(s.t('guestParty'))),
                  IconButton(
                    onPressed: party > 1
                        ? () => setDialogState(() => party -= 1)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('$party', style: Theme.of(context).textTheme.titleMedium),
                  IconButton(
                    onPressed: party < 30
                        ? () => setDialogState(() => party += 1)
                        : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(s.t('cancel')),
            ),
            FilledButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty) {
                  setDialogState(() => missing = true);
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: Text(s.t('save')),
            ),
          ],
        ),
      ),
    );

    if (saved != true) {
      nameController.dispose();
      return;
    }
    await c.saveGuest({
      'id': guest?['id'] ?? 'guest-${clock.now().microsecondsSinceEpoch}',
      'name': nameController.text.trim(),
      'party': party,
    });
    nameController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    final theme = Theme.of(context);
    final p = Palette.of(c.spec, theme.brightness);

    return Scaffold(
      appBar: AppBar(title: Text(s.t('guestsTitle'))),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _edit(context),
        icon: const Icon(Icons.person_add_alt),
        label: Text(s.t('guestAdd')),
      ),
      body: fabSafeBody(ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          PageHeader(
            kicker: s.t('guestsTitle'),
            title: s.t('guestsTitle'),
            trailing: Pill(
              text: s.t('guestsTotal', {'count': '${c.guestCount}'}),
              tone: PillTone.primary,
            ),
          ),
          const SizedBox(height: 14),
          // The sentence that stops the app lying politely: dropping a guest
          // does not drop the deposits, so each remaining guest costs more.
          SectionCard(
            child: Text(
              s.find('perGuestSentence') ?? s.t('guestsEmptyBody'),
              style: theme.textTheme.bodyMedium?.copyWith(color: p.inkSoft),
            ),
          ),
          const SizedBox(height: 14),
          if (c.guests.isEmpty)
            SectionCard(
              child: EmptyState(
                title: s.t('guestsEmptyTitle'),
                body: s.t('guestsEmptyBody'),
                icon: Icons.groups_outlined,
              ),
            )
          else
            SectionCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: [
                  for (final guest in c.guests)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: CircleAvatar(
                        backgroundColor: p.primarySoft,
                        foregroundColor: p.primary,
                        child: Text('${(guest['party'] as num?)?.toInt() ?? 1}'),
                      ),
                      title: Text('${guest['name'] ?? ''}',
                          style: theme.textTheme.titleMedium),
                      subtitle: Text(s.t('guestParty')),
                      trailing: IconButton(
                        tooltip: s.t('delete'),
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => c.deleteGuest('${guest['id']}'),
                      ),
                      onTap: () => _edit(context, guest),
                    ),
                ],
              ),
            ),
        ],
      )),
    );
  }
}
