import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Inner tab options on `GroupDetailPage`.
enum GroupDetailTab {
  /// List of active group expenses.
  expenses,

  /// Per-member net balance progress bars.
  balances,
}

/// Immutable UI filter state for `GroupDetailPage`.
final class GroupFilterState extends Equatable {
  /// Creates a [GroupFilterState].
  const new({this.activeTab = GroupDetailTab.expenses, this.searchQuery = ''});

  /// Currently selected tab.
  final GroupDetailTab activeTab;

  /// Current expense search query.
  final String searchQuery;

  /// Returns a copy with overridden fields.
  GroupFilterState copyWith({GroupDetailTab? activeTab, String? searchQuery}) {
    return GroupFilterState(
      activeTab: activeTab ?? this.activeTab,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  @override
  List<Object?> get props => [activeTab, searchQuery];
}

/// Synchronous [Cubit] managing tabs and search filters on `GroupDetailPage`.
final class GroupFilterCubit extends Cubit<GroupFilterState> {
  /// Creates a [GroupFilterCubit].
  new() : super(const GroupFilterState());

  /// Switches the active [GroupDetailTab].
  void selectTab(GroupDetailTab tab) {
    if (state.activeTab != tab) {
      emit(state.copyWith(activeTab: tab));
    }
  }

  /// Updates the active expense search filter query.
  void setSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query.trim()));
  }
}
