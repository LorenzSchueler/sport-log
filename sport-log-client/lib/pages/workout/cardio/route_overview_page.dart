import 'package:material_ui/material_ui.dart' hide Route;
import 'package:sport_log/data_provider/data_providers/cardio_data_provider.dart';
import 'package:sport_log/data_provider/overview_data_provider.dart';
import 'package:sport_log/defaults.dart';
import 'package:sport_log/helpers/map_controller.dart';
import 'package:sport_log/models/cardio/all.dart';
import 'package:sport_log/pages/workout/cardio/no_track.dart';
import 'package:sport_log/pages/workout/workout_page.dart';
import 'package:sport_log/pages/workout/workout_scaffold.dart';
import 'package:sport_log/routes.dart';
import 'package:sport_log/widgets/app_icons.dart';
import 'package:sport_log/widgets/expandable_fab.dart';
import 'package:sport_log/widgets/map_widgets/static_mapbox_map.dart';
import 'package:sport_log/widgets/value_unit_description.dart';

class RouteOverviewPage extends StatelessWidget {
  const RouteOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return WorkoutScaffold<Route, void, RouteDataProvider, void>(
      createDataProvider: () => OverviewDataProvider(
        dataProvider: RouteDataProvider(),
        entityAccessor: (dataProvider) =>
            (_, _, _, search) => dataProvider.getByName(search),
        recordAccessor: (_) => () async {},
        loggerName: "RoutePage",
      ),
      page: WorkoutPage.routes,
      hasDateFilter: false,
      itemBuilder: (_, route) =>
          RouteCard(route: route, key: ValueKey(route.id)),
      floatingActionButton: (_) => ExpandableFab(
        icon: const Icon(AppIcons.add),
        buttons: [
          ActionButton(
            icon: const Icon(AppIcons.route),
            onPressed: () => Navigator.pushNamed(context, Routes.routeEdit),
          ),
          ActionButton(
            icon: const Icon(AppIcons.upload),
            onPressed: () => Navigator.pushNamed(context, Routes.routeUpload),
          ),
        ],
      ),
    );
  }
}

class RouteCard extends StatelessWidget {
  const RouteCard({required this.route, super.key});

  final Route route;

  void showDetails(BuildContext context) {
    Navigator.pushNamed(context, Routes.routeDetails, arguments: route);
  }

  Future<void> _onMapCreated(MapController mapController) async {
    await mapController.setBoundsFromTracks(route.track, null);
    if (route.track != null) {
      await mapController.addRouteLine(route.track!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showDetails(context),
        child: Column(
          children: [
            Padding(
              padding: Defaults.edgeInsets.normal,
              child: Text(
                route.name,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            route.track != null && route.track!.isNotEmpty
                ? SizedBox(
                    height: 150,
                    child: StaticMapboxMap(
                      key: ObjectKey(
                        route,
                      ), // update on reload to get new track
                      onMapCreated: _onMapCreated,
                      onTap: (_) => showDetails(context),
                    ),
                  )
                : const Center(child: NoTrackPlaceholder()),
            Padding(
              padding: Defaults.edgeInsets.normal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ValueUnitDescription.distanceSmall(route.distance),
                  ValueUnitDescription.ascentSmall(route.ascent),
                  ValueUnitDescription.descentSmall(route.descent),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
