import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/constants/route_names.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:smart_split/features/auth/presentation/bloc/auth_event.dart';
import 'package:smart_split/features/auth/presentation/bloc/auth_state.dart';
import 'package:smart_split/features/sync/presentation/bloc/sync_bloc.dart';
import 'package:smart_split/features/sync/presentation/bloc/sync_event.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Account & Authentication screen supporting Supabase Sign In, Sign Up,
/// offline Guest continuation, and automatic local group linking.
class LoginPage extends StatefulWidget {
  /// Creates a [LoginPage].
  const new({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUpMode = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    final bloc = context.read<AuthBloc>();
    if (_isSignUpMode) {
      bloc.add(
        AuthSignUpRequested(
          email: _emailController.text,
          password: _passwordController.text,
          displayName: _nameController.text,
        ),
      );
    } else {
      bloc.add(
        AuthSignInRequested(
          email: _emailController.text,
          password: _passwordController.text,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;

    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (prev, curr) =>
          prev.status != curr.status || prev.failure != curr.failure,
      listener: (context, state) {
        if (state.status == AuthStatus.authenticated) {
          context.read<SyncBloc>().add(const SyncTriggered());
          if (state.migratedGroupsCount > 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  l10n.guestDataMigratedMessage(state.migratedGroupsCount),
                ),
              ),
            );
          }
        } else if (state.status == AuthStatus.failure &&
            state.failure != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.failure!.message)));
        }
      },
      builder: (context, state) {
        final isBusy = state.status == AuthStatus.authenticating;
        return Scaffold(
          appBar: AppBar(title: Text(l10n.accountTitle)),
          body: ListView(
            padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
            children: [
              _AuthHeroBanner(
                isAuthenticated: state.status == AuthStatus.authenticated,
                isCloudConfigured: state.isCloudConfigured,
                email: state.user.email,
                displayName: state.user.displayName,
              ),
              const SizedBox(height: AppSpacing.lg),
              if (state.status == AuthStatus.authenticated)
                _SignedInPanel(
                  onSyncNow: () =>
                      context.read<SyncBloc>().add(const SyncTriggered()),
                  onSignOut: () => context.read<AuthBloc>().add(
                    const AuthSignOutRequested(),
                  ),
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SegmentedButton<bool>(
                          segments: [
                            ButtonSegment<bool>(
                              value: false,
                              label: Text(l10n.signInLabel),
                            ),
                            ButtonSegment<bool>(
                              value: true,
                              label: Text(l10n.signUpLabel),
                            ),
                          ],
                          selected: {_isSignUpMode},
                          onSelectionChanged: (selection) {
                            if (selection.isNotEmpty) {
                              setState(() => _isSignUpMode = selection.first);
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (_isSignUpMode) ...[
                          TextField(
                            key: const ValueKey('auth_name_field'),
                            controller: _nameController,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: l10n.displayNameLabel,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        TextField(
                          key: const ValueKey('auth_email_field'),
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: l10n.emailLabel,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextField(
                          key: const ValueKey('auth_password_field'),
                          controller: _passwordController,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: l10n.passwordLabel,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        FilledButton(
                          key: const ValueKey('auth_submit_button'),
                          onPressed: isBusy ? null : _submit,
                          child: Text(
                            _isSignUpMode ? l10n.signUpLabel : l10n.signInLabel,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        OutlinedButton(
                          key: const ValueKey('continue_guest_button'),
                          onPressed: () {
                            context.read<AuthBloc>().add(
                              const AuthContinueAsGuestRequested(),
                            );
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(RouteNames.groups);
                            }
                          },
                          child: Text(l10n.continueAsGuestLabel),
                        ),
                        if (!state.isCloudConfigured) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            l10n.cloudNotConfiguredNotice,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: colors.warning),
                          ),
                        ],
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

class _AuthHeroBanner extends StatelessWidget {
  const new({
    required this.isAuthenticated,
    required this.isCloudConfigured,
    this.email,
    this.displayName,
  });

  final bool isAuthenticated;
  final bool isCloudConfigured;
  final String? email;
  final String? displayName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final badgeColor = isAuthenticated ? colors.owedPositive : colors.primary;

    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isAuthenticated ? Icons.verified_user_outlined : Icons.cloud_sync,
            color: badgeColor,
            size: 32,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            isAuthenticated
                ? (displayName ?? email ?? l10n.signedInStatus)
                : l10n.guestModeStatus,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isAuthenticated
                ? (email ?? l10n.cloudSyncReadyLabel)
                : (isCloudConfigured
                      ? l10n.authSubtitleCloud
                      : l10n.authSubtitleOffline),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _SignedInPanel extends StatelessWidget {
  const new({required this.onSyncNow, required this.onSignOut});

  final VoidCallback onSyncNow;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: onSyncNow,
              icon: const Icon(Icons.sync),
              label: Text(l10n.syncNowLabel),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              key: const ValueKey('auth_sign_out_button'),
              onPressed: onSignOut,
              icon: const Icon(Icons.logout),
              label: Text(l10n.signOutLabel),
            ),
          ],
        ),
      ),
    );
  }
}
