import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_split/features/groups/presentation/cubit/group_filter_cubit.dart';

void main() {
  group('GroupFilterCubit', () {
    blocTest<GroupFilterCubit, GroupFilterState>(
      'switches tabs and updates search query',
      build: GroupFilterCubit.new,
      act: (cubit) => cubit
        ..selectTab(GroupDetailTab.balances)
        ..setSearchQuery('  koshary  '),
      expect: () => [
        const GroupFilterState(activeTab: GroupDetailTab.balances),
        const GroupFilterState(
          activeTab: GroupDetailTab.balances,
          searchQuery: 'koshary',
        ),
      ],
    );
  });
}
