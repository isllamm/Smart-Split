import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/constants/route_names.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/groups/presentation/cubit/join_group_cubit.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Deep-link landing screen for `smartsplit://join/:inviteCode`.
class JoinGroupPage extends StatefulWidget {
  /// Creates a [JoinGroupPage].
  const new({required this.inviteCode, super.key});

  /// Invite code extracted from the deep link path parameter.
  final String inviteCode;

  @override
  State<JoinGroupPage> createState() => _JoinGroupPageState();
}

class _JoinGroupPageState extends State<JoinGroupPage> {
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;

    return BlocConsumer<JoinGroupCubit, JoinGroupState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == JoinGroupStatus.joined &&
            state.joinedGroupId != null) {
          context.go('/groups/${state.joinedGroupId}');
        } else if (state.status == JoinGroupStatus.failure &&
            state.failure != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.failure!.message)));
        }
      },
      builder: (context, state) {
        final isBusy = state.status == JoinGroupStatus.joining;
        return Scaffold(
          appBar: AppBar(title: Text(l10n.joinGroupTitle)),
          body: ListView(
            padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.group_add_outlined,
                        size: 48,
                        color: colors.primary,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        l10n.inviteCodeLabel(widget.inviteCode.toUpperCase()),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.joinGroupSubtitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      TextField(
                        key: const ValueKey('join_display_name_field'),
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: l10n.displayNameLabel,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FilledButton.icon(
                        key: const ValueKey('join_group_submit_button'),
                        onPressed: isBusy
                            ? null
                            : () => context.read<JoinGroupCubit>().join(
                                inviteCode: widget.inviteCode,
                                displayName: _nameController.text.trim().isEmpty
                                    ? null
                                    : _nameController.text.trim(),
                              ),
                        icon: const Icon(Icons.login),
                        label: Text(l10n.joinGroupButton),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton(
                        onPressed: () => context.go(RouteNames.groups),
                        child: Text(l10n.backToDashboard),
                      ),
                    ],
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
