import 'package:material_ui/material_ui.dart' hide Route;
import 'package:sport_log/helpers/extensions/navigator_extension.dart';
import 'package:sport_log/pages/workout/date_filter/date_filter.dart';
import 'package:sport_log/routes.dart';
import 'package:sport_log/widgets/app_icons.dart';

enum WorkoutPage {
  timeline(Routes.timelineOverview, AppIcons.timeline, "Timeline", "entries"),
  strength(
    Routes.strengthOverview,
    AppIcons.dumbbell,
    "Strength",
    "strength sessions",
  ),
  metconSessions(
    Routes.metconSessionOverview,
    AppIcons.notes,
    "Metcon",
    "metcon sessions",
    tabs: [
      (Routes.metconSessionOverview, "Sessions"),
      (Routes.metconOverview, "Metcons"),
    ],
  ),
  metcons(
    Routes.metconOverview,
    AppIcons.notes,
    "Metcon",
    "metcons",
    tabs: [
      (Routes.metconSessionOverview, "Sessions"),
      (Routes.metconOverview, "Metcons"),
    ],
  ),
  cardioSessions(
    Routes.cardioOverview,
    AppIcons.heartbeat,
    "Cardio",
    "cardio sessions",
    tabs: [
      (Routes.cardioOverview, "Sessions"),
      (Routes.routeOverview, "Routes"),
    ],
  ),
  routes(
    Routes.routeOverview,
    AppIcons.heartbeat,
    "Cardio",
    "routes",
    tabs: [
      (Routes.cardioOverview, "Sessions"),
      (Routes.routeOverview, "Routes"),
    ],
  ),
  wod(Routes.wodOverview, AppIcons.sports, "Wod", "wods"),
  diary(Routes.diaryOverview, AppIcons.calendar, "Diary", "diary entries");

  const WorkoutPage(
    this.route,
    this.icon,
    this.label,
    this.entryName, {
    this.tabs = const [],
  });
  final String route;
  final IconData icon;
  final String label;
  final String entryName;
  final List<(String route, String label)> tabs;

  /// Index of this page in [tabs], -1 if it has none.
  int get tabIndex => tabs.indexWhere((tab) => tab.$1 == route);

  static List<WorkoutPage> get bottomBarPages =>
      values.where((p) => p.tabIndex <= 0).toList();
}

/// Bar with the [tabs] of a [WorkoutPage] and the [dateFilter] below.
class WorkoutTabBar extends StatelessWidget implements PreferredSizeWidget {
  const WorkoutTabBar({
    required this.tabs,
    required this.tabIndex,
    this.dateFilter,
    super.key,
  });

  final List<(String route, String label)> tabs;
  final int tabIndex;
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
      initialIndex: tabIndex,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TabBar(
            tabs: [for (final (_, label) in tabs) Tab(text: label)],
            // ignore: prefer-extracting-callbacks
            onTap: (index) {
              if (index != tabIndex) {
                Navigator.of(context).newBase(tabs[index].$1);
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
