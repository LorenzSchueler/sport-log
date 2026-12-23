import 'package:material_ui/material_ui.dart' hide Route;
import 'package:sport_log/helpers/extensions/navigator_extension.dart';
import 'package:sport_log/pages/workout/date_filter/date_filter.dart';
import 'package:sport_log/routes.dart';
import 'package:sport_log/widgets/app_icons.dart';

enum SessionsPageTab {
  timeline(Routes.timelineOverview, AppIcons.timeline, "Timeline", "entries"),
  strength(
    Routes.strengthOverview,
    AppIcons.dumbbell,
    "Strength",
    "strength sessions",
  ),
  metcon(
    Routes.metconSessionOverview,
    AppIcons.notes,
    "Metcon",
    "metcon sessions",
  ),
  cardio(
    Routes.cardioOverview,
    AppIcons.heartbeat,
    "Cardio",
    "cardio sessions",
  ),
  wod(Routes.wodOverview, AppIcons.sports, "Wod", "wods"),
  diary(Routes.diaryOverview, AppIcons.calendar, "Diary", "diary entries");

  const SessionsPageTab(this.route, this.icon, this.label, this.entryName);
  final String route;
  final IconData icon;
  final String label;
  final String entryName;

  String get noEntriesText =>
      "Looks like there are no $entryName there yet 😔 \nSelect a different time range above ↑\nor press ＋ to create a new one";

  String get noEntriesWithoutAddText =>
      "Looks like there are no $entryName there yet 😔 \nSelect a different time range above ↑";

  static NavigationBar bottomNavigationBar({
    required BuildContext context,
    required SessionsPageTab sessionsPageTab,
  }) {
    return NavigationBar(
      destinations: SessionsPageTab.values
          .map(
            (tab) =>
                NavigationDestination(icon: Icon(tab.icon), label: tab.label),
          )
          .toList(),
      selectedIndex: sessionsPageTab.index,
      onDestinationSelected: (index) =>
          Navigator.of(context).newBase(values[index].route),
    );
  }
}

/// Tabs of the pages that share a [SessionsPageTab], with the [dateFilter]
/// of the page below.
class OverviewTabBar extends StatelessWidget implements PreferredSizeWidget {
  const OverviewTabBar({
    required this.tabs,
    required this.selectedRoute,
    this.dateFilter,
    super.key,
  });

  static const cardioTabs = [
    (Routes.cardioOverview, "Sessions"),
    (Routes.routeOverview, "Routes"),
  ];

  static const metconTabs = [
    (Routes.metconSessionOverview, "Sessions"),
    (Routes.metconOverview, "Metcons"),
  ];

  final List<(String route, String label)> tabs;
  final String selectedRoute;
  final DateFilter? dateFilter;

  /// Height of the buttons of [DateFilter], which exceeds its preferred height.
  static const double _dateFilterHeight = kMinInteractiveDimension;

  @override
  Size get preferredSize => Size.fromHeight(
    kTextTabBarHeight + (dateFilter != null ? _dateFilterHeight : 0),
  );

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: tabs.length,
      initialIndex: tabs.indexWhere((tab) => tab.$1 == selectedRoute),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TabBar(
            tabs: [for (final (_, label) in tabs) Tab(text: label)],
            // ignore: prefer-extracting-callbacks
            onTap: (index) {
              final route = tabs[index].$1;
              if (route != selectedRoute) {
                Navigator.of(context).newBase(route);
              }
            },
          ),
          if (dateFilter != null)
            SizedBox(height: _dateFilterHeight, child: dateFilter),
        ],
      ),
    );
  }
}
