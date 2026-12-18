import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_bloc.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_event.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Modal bottom sheet for creating a new expense-sharing group.
class CreateGroupSheet extends StatefulWidget {
  /// Creates a [CreateGroupSheet].
  const new({super.key});

  @override
  State<CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends State<CreateGroupSheet> {
  final _nameController = TextEditingController();
  final _userController = TextEditingController();
  final _othersController = TextEditingController();
  CurrencyCode _currency = CurrencyCode.egp;

  @override
  void dispose() {
    _nameController.dispose();
    _userController.dispose();
    _othersController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.createGroup,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const ValueKey('create_group_name_field'),
              controller: _nameController,
              decoration: InputDecoration(
                labelText: l10n.groupNameLabel,
                border: const OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const ValueKey('create_group_user_field'),
              controller: _userController,
              decoration: InputDecoration(
                labelText: l10n.yourNameLabel,
                border: const OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const ValueKey('create_group_others_field'),
              controller: _othersController,
              decoration: InputDecoration(
                labelText: l10n.otherMembersHint,
                border: const OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<CurrencyCode>(
              initialValue: _currency,
              decoration: InputDecoration(
                labelText: l10n.currencyLabel,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final code in CurrencyCode.values)
                  DropdownMenuItem(
                    value: code,
                    child: Text('${code.code} (${code.arabicSymbol})'),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _currency = value);
                }
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('create_group_submit_button'),
                    onPressed: _submit,
                    child: Text(l10n.create),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _submit() {
    final others = _othersController.text
        .split(RegExp('[,،]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);

    context.read<GroupsListBloc>().add(
      GroupCreated(
        name: _nameController.text,
        currency: _currency,
        currentUserName: _userController.text,
        otherMemberNames: others,
      ),
    );
    Navigator.of(context).pop();
  }
}
