import 'package:material_ui/material_ui.dart';

/// Padding for a scroll view that fills a screen without a bottom navigation
/// bar: [all] on every side, plus the system bottom inset.
///
/// From Android 15 the app draws edge to edge, under the gesture or button
/// navigation bar. A `ListView` adds that inset by itself only when it has no
/// `padding`; with an explicit one the last item (often the confirm button)
/// ends up under the bar and cannot be tapped (QA 2026-12-03, Galaxy A37).
EdgeInsets edgeToEdgePadding(BuildContext context, {double all = 16}) =>
    EdgeInsets.fromLTRB(
      all,
      all,
      all,
      all + MediaQuery.paddingOf(context).bottom,
    );
