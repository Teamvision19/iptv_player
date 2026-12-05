import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The header every main section shares.
///
/// Each tab used to build its own — or fake one with padding, or skip it — so
/// the title moved as you switched tabs.
class SectionAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SectionAppBar({
    super.key,
    required this.title,
    this.location,
    this.actions = const [],
  });

  final String title;

  /// Where the user is inside the section (the selected category), shown
  /// after the title. The sidebar is too narrow for long category names.
  final String? location;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = Theme.of(context).textTheme.titleLarge
        ?.copyWith(color: p.fg, fontWeight: FontWeight.w700);
    return AppBar(
      backgroundColor: p.bg2,
      automaticallyImplyLeading: false,
      title: Row(
        children: [
          Text(title, style: style),
          if (location case final where?) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.chevron_right, color: p.dim),
            ),
            Flexible(
              child: Text(
                where,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style?.copyWith(
                  color: p.dim,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: actions,
    );
  }
}
