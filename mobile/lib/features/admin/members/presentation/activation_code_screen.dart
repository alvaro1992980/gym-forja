import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/error_messages.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/device_actions.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../data/members_repository.dart';
import 'members_providers.dart';

/// What the activation code screen shows, passed as the route `extra`.
class ActivationCodeArgs {
  const ActivationCodeArgs({
    required this.memberId,
    required this.firstName,
    required this.fullName,
    required this.code,
    required this.doneLocation,
  });

  final String memberId;
  final String firstName;
  final String fullName;
  final ActivationCode code;

  /// Where "Listo" goes (the member's detail).
  final String doneLocation;
}

/// [R-46] Shows a member's single-use activation code once, with a 15-minute
/// countdown, copy and share. When it expires the admin can create another.
class ActivationCodeScreen extends ConsumerStatefulWidget {
  const ActivationCodeScreen({super.key, required this.args});

  final ActivationCodeArgs args;

  @override
  ConsumerState<ActivationCodeScreen> createState() =>
      _ActivationCodeScreenState();
}

class _ActivationCodeScreenState extends ConsumerState<ActivationCodeScreen> {
  late ActivationCode _code = widget.args.code;
  Timer? _ticker;
  bool _renewing = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _renew() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _renewing = true);
    try {
      final code = await ref
          .read(membersRepositoryProvider)
          .newActivationCode(widget.args.memberId);
      if (mounted) setState(() => _code = code);
    } on Object catch (e) {
      if (mounted) showMessage(context, errorMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _renewing = false);
    }
  }

  void _done() {
    invalidateMember(ref, widget.args.memberId);
    context.go(widget.args.doneLocation);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final actions = ref.read(deviceActionsProvider);
    final left = _code.expiresAt.difference(ref.read(clockProvider).now());
    final expired = left <= Duration.zero;
    final mm = left.inMinutes.toString().padLeft(2, '0');
    final ss = (left.inSeconds % 60).toString().padLeft(2, '0');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _done();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.activationTitle),
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Icon(
                Icons.check_circle,
                size: 56,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.activationCreated(widget.args.fullName),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(l10n.activationHowTo, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    children: [
                      SelectableText(
                        _code.code,
                        key: const Key('activation.code'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.displayMedium?.copyWith(
                          fontFamily: 'monospace',
                          letterSpacing: 12,
                          color: expired ? theme.disabledColor : null,
                          decoration: expired
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        expired
                            ? l10n.activationExpired
                            : l10n.activationExpiresIn('$mm:$ss'),
                        key: const Key('activation.countdown'),
                        style: TextStyle(
                          color: expired ? theme.colorScheme.error : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (expired)
                FilledButton.icon(
                  key: const Key('activation.renew'),
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.activationNew),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: _renewing ? null : _renew,
                )
              else ...[
                OutlinedButton.icon(
                  key: const Key('activation.copy'),
                  icon: const Icon(Icons.copy),
                  label: Text(l10n.tempPasswordCopy),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () async {
                    await actions.copy(_code.code);
                    if (context.mounted) {
                      showMessage(context, l10n.activationCopied);
                    }
                  },
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  key: const Key('activation.share'),
                  icon: const Icon(Icons.share),
                  label: Text(l10n.tempPasswordShare),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => actions.share(
                    l10n.activationShareText(widget.args.firstName, _code.code),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('activation.done'),
                onPressed: _done,
                child: Text(l10n.commonDone),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
