import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/app_theme.dart';
import 'focusable_button.dart';

/// The one confirmation dialog: Cancel on the left (focused first), the
/// action on the right, labelled with what it does. [destructive] fills it
/// red for actions that cannot be undone. Resolves true only on confirm.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? body,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) {
      final p = context.palette;
      final tt = Theme.of(context).textTheme;
      final l10n = AppLocalizations.of(context)!;
      Widget button(String label, bool value, Color fill, Color ink) =>
          FocusableButton(
            autofocus: !value,
            semanticLabel: label,
            onPressed: () => Navigator.of(context).pop(value),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(label, style: tt.labelLarge?.copyWith(color: ink)),
            ),
          );
      return AlertDialog(
        backgroundColor: p.bg2,
        title: Text(title, style: tt.titleLarge?.copyWith(color: p.fg)),
        content: body == null
            ? null
            : Text(body, style: tt.bodyLarge?.copyWith(color: p.dim)),
        actions: [
          button(l10n.cancel, false, p.surface2, p.fg),
          button(
            confirmLabel,
            true,
            destructive ? p.live : p.accent,
            p.onAccent,
          ),
        ],
      );
    },
  );
  return ok ?? false;
}
