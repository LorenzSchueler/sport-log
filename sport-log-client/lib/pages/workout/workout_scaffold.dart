import 'package:material_ui/material_ui.dart';
import 'package:sport_log/data_provider/data_provider.dart';
import 'package:sport_log/data_provider/overview_data_provider.dart';
import 'package:sport_log/defaults.dart';
import 'package:sport_log/helpers/extensions/navigator_extension.dart';
import 'package:sport_log/pages/workout/date_filter/date_filter.dart';
import 'package:sport_log/pages/workout/workout_page.dart';
import 'package:sport_log/widgets/app_icons.dart';
import 'package:sport_log/widgets/main_drawer.dart';
import 'package:sport_log/widgets/pop_scopes.dart';
import 'package:sport_log/widgets/provider_consumer.dart';
import 'package:sport_log/widgets/sync_refresh_indicator.dart';

class WorkoutFilter<S> {
  const WorkoutFilter({
    required this.showPicker,
    required this.isSame,
    required this.name,
  });

  final Future<S?> Function(S? selected) showPicker;
  final bool Function(S a, S b) isSame;
  final String Function(S selected) name;
}

class WorkoutScaffold<T, R, D extends DataProvider<T>, S>
    extends StatelessWidget {
  const WorkoutScaffold({
    required this.createDataProvider,
    required this.page,
    required this.itemBuilder,
    this.hasDateFilter = true,
    this.filter,
    this.header,
    this.floatingActionButton,
    super.key,
  });

  final OverviewDataProvider<T, R, D, S> Function() createDataProvider;
  final WorkoutPage page;
  final Widget Function(OverviewDataProvider<T, R, D, S>, T) itemBuilder;
  final bool hasDateFilter;
  final WorkoutFilter<S>? filter;

  /// Shown above the entries, also when there are none.
  final List<Widget> Function(OverviewDataProvider<T, R, D, S>)? header;
  final Widget Function(OverviewDataProvider<T, R, D, S>)? floatingActionButton;

  String get _noEntriesText => [
    "Looks like there are no ${page.entryName} there yet 😔",
    if (hasDateFilter) "Select a different time range above ↑",
    if (floatingActionButton != null)
      "${hasDateFilter ? "or press" : "Press"} ＋ to create a new one",
  ].join("\n");

  Future<void> _pickFilter(
    OverviewDataProvider<T, R, D, S> dataProvider,
    WorkoutFilter<S> filter,
  ) async {
    final selected = dataProvider.selected;
    final picked = await filter.showPicker(selected);
    if (picked == null) {
      return;
    }
    dataProvider.selected = selected != null && filter.isSame(picked, selected)
        ? null
        : picked;
  }

  PreferredSizeWidget? _appBarBottom(
    OverviewDataProvider<T, R, D, S> dataProvider,
  ) {
    final dateFilter = hasDateFilter
        ? DateFilter(
            initialState: dataProvider.dateFilter,
            onFilterChanged: (dateFilter) =>
                dataProvider.dateFilter = dateFilter,
          )
        : null;
    return page.tabs.isEmpty
        ? dateFilter
        : WorkoutTabBar(
            tabs: page.tabs,
            tabIndex: page.tabIndex,
            dateFilter: dateFilter,
          );
  }

  @override
  Widget build(BuildContext context) {
    final filter = this.filter;
    return NeverPop(
      child: ProviderConsumer<OverviewDataProvider<T, R, D, S>>(
        create: (_) => createDataProvider(),
        builder: (_, dataProvider, _) {
          final selected = dataProvider.selected;
          return Scaffold(
            appBar: AppBar(
              title: dataProvider.isSearch
                  ? TextFormField(
                      focusNode: dataProvider.searchBar,
                      onChanged: (search) => dataProvider.search = search,
                    )
                  : Text(
                      filter != null && selected != null
                          ? filter.name(selected)
                          : page.label,
                    ),
              actions: [
                IconButton(
                  onPressed: dataProvider.toggleSearch,
                  icon: Icon(
                    dataProvider.isSearch ? AppIcons.close : AppIcons.search,
                  ),
                ),
                if (filter != null)
                  IconButton(
                    onPressed: () => _pickFilter(dataProvider, filter),
                    icon: Icon(
                      dataProvider.isSelected
                          ? AppIcons.filterFilled
                          : AppIcons.filter,
                    ),
                  ),
              ],
              bottom: _appBarBottom(dataProvider),
            ),
            body: Stack(
              alignment: Alignment.topCenter,
              children: [
                SyncRefreshIndicator(
                  child: Padding(
                    padding: Defaults.edgeInsets.normal,
                    child: CustomScrollView(
                      slivers: [
                        if (header != null)
                          SliverList.list(children: header!(dataProvider)),
                        if (dataProvider.entities.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Text(
                                _noEntriesText,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        else
                          SliverList.separated(
                            itemBuilder: (_, index) => itemBuilder(
                              dataProvider,
                              dataProvider.entities[index],
                            ),
                            separatorBuilder: (_, _) =>
                                Defaults.sizedBox.vertical.normal,
                            itemCount: dataProvider.entities.length,
                          ),
                      ],
                    ),
                  ),
                ),
                if (dataProvider.isLoading)
                  const Positioned(top: 40, child: RefreshProgressIndicator()),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              destinations: WorkoutPage.bottomBarPages
                  .map(
                    (page) => NavigationDestination(
                      icon: Icon(page.icon),
                      label: page.label,
                    ),
                  )
                  .toList(),
              selectedIndex: WorkoutPage.bottomBarPages.indexWhere(
                (p) => p == page || p.tabs.any((tab) => tab.$1 == page.route),
              ),
              onDestinationSelected: (index) =>
                  Navigator.of(context)
                      .newBase(WorkoutPage.bottomBarPages[index].route),
            ),
            drawer: MainDrawer(selectedRoute: page.route),
            floatingActionButton: floatingActionButton?.call(dataProvider),
          );
        },
      ),
    );
  }
}
