import 'package:material_ui/material_ui.dart';
import 'package:sport_log/data_provider/data_providers/wod_data_provider.dart';
import 'package:sport_log/data_provider/overview_data_provider.dart';
import 'package:sport_log/models/wod/wod.dart';
import 'package:sport_log/pages/workout/overview_card.dart';
import 'package:sport_log/pages/workout/workout_page.dart';
import 'package:sport_log/pages/workout/workout_scaffold.dart';
import 'package:sport_log/routes.dart';
import 'package:sport_log/widgets/app_icons.dart';

class WodOverviewPage extends StatelessWidget {
  const WodOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return WorkoutScaffold<Wod, void, WodDataProvider, void>(
      createDataProvider: () => OverviewDataProvider(
        dataProvider: WodDataProvider(),
        entityAccessor: (dataProvider) =>
            (start, end, _, search) =>
                dataProvider.getByTimerangeAndDescription(
                  from: start,
                  until: end,
                  description: search,
                ),
        recordAccessor: (_) => () async {},
        loggerName: "WodPage",
      ),
      page: WorkoutPage.wod,
      itemBuilder: (_, wod) => WodCard(wod: wod),
      floatingActionButton: (_) => FloatingActionButton(
        child: const Icon(AppIcons.add),
        onPressed: () => Navigator.pushNamed(context, Routes.wodEdit),
      ),
    );
  }
}

class WodCard extends StatelessWidget {
  const WodCard({required this.wod, super.key});

  final Wod wod;

  @override
  Widget build(BuildContext context) {
    return OverviewCard(
      datetime: wod.date,
      left: const [],
      right: const [],
      comments: wod.description,
      onTap: () => Navigator.pushNamed(context, Routes.wodEdit, arguments: wod),
      onLongPress: null,
      dateOnly: true,
    );
  }
}
