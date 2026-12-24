import 'package:material_ui/material_ui.dart';
import 'package:sport_log/data_provider/data_providers/metcon_data_provider.dart';
import 'package:sport_log/data_provider/overview_data_provider.dart';
import 'package:sport_log/defaults.dart';
import 'package:sport_log/models/metcon/all.dart';
import 'package:sport_log/pages/workout/workout_page.dart';
import 'package:sport_log/pages/workout/workout_scaffold.dart';
import 'package:sport_log/routes.dart';
import 'package:sport_log/widgets/app_icons.dart';

class MetconOverviewPage extends StatelessWidget {
  const MetconOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return WorkoutScaffold<
      MetconDescription,
      void,
      MetconDescriptionDataProvider,
      void
    >(
      createDataProvider: () => OverviewDataProvider(
        dataProvider: MetconDescriptionDataProvider(),
        entityAccessor: (dataProvider) =>
            (_, _, _, search) => dataProvider.getByMetconName(search),
        recordAccessor: (_) => () async {},
        loggerName: "MetconsPage",
      ),
      page: WorkoutPage.metcons,
      hasDateFilter: false,
      itemBuilder: (_, metcon) => MetconCard(metconDescription: metcon),
      floatingActionButton: (_) => FloatingActionButton(
        child: const Icon(AppIcons.add),
        onPressed: () => Navigator.pushNamed(context, Routes.metconEdit),
      ),
    );
  }
}

class MetconCard extends StatelessWidget {
  const MetconCard({required this.metconDescription, super.key});

  final MetconDescription metconDescription;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.pushNamed(
          context,
          Routes.metconDetails,
          arguments: metconDescription,
        ),
        child: Padding(
          padding: Defaults.edgeInsets.normal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                metconDescription.metcon.name,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              Defaults.sizedBox.vertical.normal,
              Text(metconDescription.typeLengthDescription),
              Defaults.sizedBox.vertical.small,
              Text(
                metconDescription.moves
                    .map((mmd) => mmd.movement.name)
                    .join(' • '),
                overflow: TextOverflow.fade,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
