import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:iptv_player/core/a11y/accessibility_cubit.dart';
import 'package:iptv_player/core/a11y/accessibility_settings.dart';
import 'package:iptv_player/core/i18n/locale_cubit.dart';
import 'package:iptv_player/core/theme/app_sizes.dart';
import 'package:iptv_player/core/theme/app_theme.dart';
import 'package:iptv_player/core/widgets/focusable_button.dart';
import 'package:iptv_player/l10n/generated/app_localizations.dart';

/// Settings & Accessibility screen for IPTV Player.
///
/// Reads [AccessibilityCubit] and [LocaleCubit] via [BlocBuilder] and exposes:
/// - Language selector (EN / عربي)
/// - Display toggles: High contrast, Reduce motion, Colorblind-safe, High-legibility font
/// - Text size selector (Default / Large / Larger)
/// - Captions section: on/off, size, background opacity, color
/// - Compliance note at the bottom
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: context.palette.bg,
      appBar: AppBar(
        title: Text(l10n.settings),
        backgroundColor: context.palette.surface,
        foregroundColor: context.palette.fg,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          _SectionHeader(title: l10n.language),
          const SizedBox(height: 8),
          const _LanguageSelector(),
          const SizedBox(height: 24),
          _SectionHeader(title: l10n.accessibility),
          const SizedBox(height: 8),
          const _DisplayToggles(),
          const SizedBox(height: 24),
          _SectionHeader(title: l10n.textSize),
          const SizedBox(height: 8),
          const _TextSizeSelector(),
          const SizedBox(height: 24),
          _SectionHeader(title: l10n.captionsLabel),
          const SizedBox(height: 8),
          const _CaptionsSection(),
          const SizedBox(height: 24),
          _SectionHeader(title: l10n.troubleshooting),
          const SizedBox(height: 8),
          const _LogsEntry(),
          const SizedBox(height: 32),
          const _ComplianceNote(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Section header
// ---------------------------------------------------------------------------

/// Opens the in-app log viewer. Reaching the logs otherwise means a computer
/// and a USB cable, which is not an option for someone hitting an import
/// failure on a TV.
class _LogsEntry extends StatelessWidget {
  const _LogsEntry();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final p = context.palette;
    return FocusableButton(
      semanticLabel: l10n.viewLogs,
      onPressed: () => context.push('/logs'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            Icon(Icons.description_outlined, color: p.fg, size: IconSize.sm),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.viewLogs,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            Icon(Icons.chevron_right, color: p.dim, size: IconSize.sm),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.labelLarge
          ?.copyWith(color: context.palette.dim, letterSpacing: 0.8),
    );
  }
}

// ---------------------------------------------------------------------------
// Language selector
// ---------------------------------------------------------------------------

class _LanguageSelector extends StatelessWidget {
  const _LanguageSelector();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LocaleCubit, Locale>(
      builder: (ctx, locale) {
        final isEn = locale.languageCode == 'en';
        return Semantics(
          label: AppLocalizations.of(ctx)!.language,
          child: Container(
            decoration: BoxDecoration(
              color: context.palette.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.palette.border),
            ),
            child: Row(
              children: [
                _LangChip(
                  label: 'EN',
                  selected: isEn,
                  autofocus: true,
                  onTap: () => ctx.read<LocaleCubit>().setEnglish(),
                  semanticLabel: 'English',
                ),
                _LangChip(
                  label: 'عربي',
                  selected: !isEn,
                  onTap: () => ctx.read<LocaleCubit>().setArabic(),
                  semanticLabel: 'Arabic',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LangChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String semanticLabel;
  final bool autofocus;

  const _LangChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.semanticLabel,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        selected: selected,
        child: FocusableButton(
          autofocus: autofocus,
          semanticLabel: semanticLabel,
          onPressed: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: selected ? context.palette.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Center(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: selected ? context.palette.bg : context.palette.fg,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Display toggles
// ---------------------------------------------------------------------------

class _DisplayToggles extends StatelessWidget {
  const _DisplayToggles();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccessibilityCubit, AccessibilitySettings>(
      builder: (ctx, state) {
        final l10n = AppLocalizations.of(ctx)!;
        return Material(
          color: context.palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: context.palette.border),
          ),
          child: Column(
            children: [
              _ToggleRow(
                label: l10n.highContrast,
                value: state.highContrast,
                onChanged: (_) =>
                    ctx.read<AccessibilityCubit>().toggleHighContrast(),
                semanticLabel: l10n.highContrast,
                isFirst: true,
              ),
              const _Divider(),
              _ToggleRow(
                label: l10n.reduceMotion,
                value: state.reduceMotion,
                onChanged: (_) =>
                    ctx.read<AccessibilityCubit>().toggleReduceMotion(),
                semanticLabel: l10n.reduceMotion,
              ),
              const _Divider(),
              _ToggleRow(
                label: l10n.colorblindSafe,
                value: state.colorblindSafe,
                onChanged: (_) =>
                    ctx.read<AccessibilityCubit>().toggleColorblindSafe(),
                semanticLabel: l10n.colorblindSafe,
              ),
              const _Divider(),
              _ToggleRow(
                label: l10n.highLegibilityFont,
                value: state.hyperlegibleFont,
                onChanged: (_) =>
                    ctx.read<AccessibilityCubit>().toggleHyperlegible(),
                semanticLabel: l10n.highLegibilityFont,
                isLast: true,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String semanticLabel;
  final bool isFirst;
  final bool isLast;

  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    this.isFirst = false,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      toggled: value,
      child: SwitchListTile(
        title: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: context.palette.fg),
        ),
        value: value,
        onChanged: onChanged,
        activeThumbColor: context.palette.accent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: isFirst ? const Radius.circular(14) : Radius.zero,
            bottom: isLast ? const Radius.circular(14) : Radius.zero,
          ),
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 16,
      endIndent: 16,
      color: context.palette.border,
    );
  }
}

// ---------------------------------------------------------------------------
// Text size selector
// ---------------------------------------------------------------------------

class _TextSizeSelector extends StatelessWidget {
  const _TextSizeSelector();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final options = [
      (label: l10n.sizeDefault, value: 1.0),
      (label: l10n.sizeLarge, value: 1.25),
      (label: l10n.sizeLarger, value: 1.5),
    ];
    return BlocBuilder<AccessibilityCubit, AccessibilitySettings>(
      builder: (ctx, state) {
        return Semantics(
          label: l10n.textSize,
          child: Container(
            decoration: BoxDecoration(
              color: context.palette.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.palette.border),
            ),
            child: Row(
              children: options.map((opt) {
                final selected = state.textScale == opt.value;
                return _SegmentChip(
                  label: opt.label,
                  selected: selected,
                  onTap: () =>
                      ctx.read<AccessibilityCubit>().setTextScale(opt.value),
                  semanticLabel: '${l10n.textSize} ${opt.label}',
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }
}

class _SegmentChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String semanticLabel;

  const _SegmentChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        selected: selected,
        child: FocusableButton(
          semanticLabel: semanticLabel,
          onPressed: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: selected ? context.palette.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Center(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: selected ? context.palette.bg : context.palette.fg,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Captions section
// ---------------------------------------------------------------------------

class _CaptionsSection extends StatelessWidget {
  const _CaptionsSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccessibilityCubit, AccessibilitySettings>(
      builder: (ctx, state) {
        final l10n = AppLocalizations.of(ctx)!;
        return Material(
          color: context.palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: context.palette.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Default for the player's subtitle picker, which also sets it.
              Semantics(
                label: l10n.subtitlesWhenAvailable,
                toggled: state.captionsOn,
                child: SwitchListTile(
                  title: Text(
                    l10n.subtitlesWhenAvailable,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: context.palette.fg),
                  ),
                  value: state.captionsOn,
                  onChanged: (_) =>
                      ctx.read<AccessibilityCubit>().toggleCaptions(),
                  activeThumbColor: context.palette.accent,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ComplianceNote extends StatelessWidget {
  const _ComplianceNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        AppLocalizations.of(context)!.complianceNote,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: context.palette.dim),
        textAlign: TextAlign.center,
      ),
    );
  }
}
