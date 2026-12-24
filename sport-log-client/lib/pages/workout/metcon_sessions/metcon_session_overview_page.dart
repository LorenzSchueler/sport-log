import 'package:material_ui/material_ui.dart';
import 'package:sport_log/data_provider/data_providers/metcon_data_provider.dart';
import 'package:sport_log/data_provider/overview_data_provider.dart';
import 'package:sport_log/defaults.dart';
import 'package:sport_log/models/all.dart';
import 'package:sport_log/models/metcon/metcon_records.dart';
import 'package:sport_log/pages/workout/metcon_sessions/metcon_description_card.dart';
import 'package:sport_log/pages/workout/metcon_sessions/metcon_session_results_card.dart';
import 'package:sport_log/pages/workout/overview_card.dart';
import 'package:sport_log/pages/workout/workout_page.dart';
import 'package:sport_log/pages/workout/workout_scaffold.dart';
import 'package:sport_log/routes.dart';
import 'package:sport_log/widgets/app_icons.dart';
import 'package:sport_log/widgets/picker/picker.dart';

class MetconSessionOverviewPage extends StatelessWidget {
  const MetconSessionOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return WorkoutScaffold<
      MetconSessionDescription,
      MetconRecords,
      MetconSessionDescriptionDataProvider,
      Metcon
    >(
      createDataProvider: () => OverviewDataProvider(
        dataProvider: MetconSessionDescriptionDataProvider(),
        entityAccessor: (dataProvider) =>
            (start, end, metcon, search) =>
                dataProvider.getByTimerangeAndMetconAndComment(
                  from: start,
                  until: end,
                  metcon: metcon,
                  comment: search,
                ),
        recordAccessor: (dataProvider) =>
            () => dataProvider.getMetconRecords(),
        loggerName: "MetconSessionsPage",
      ),
      page: WorkoutPage.metconSessions,
      filter: WorkoutFilter(
        showPicker: (selected) =>
            showMetconPicker(context: context, selectedMetcon: selected),
        isSame: (a, b) => a.id == b.id,
        name: (metcon) => metcon.name,
      ),
      header: (dataProvider) => [
        if (dataProvider.isSelected && dataProvider.entities.isNotEmpty) ...[
          MetconDescriptionCard(
            metconDescription: dataProvider.entities.first.metconDescription,
          ),
          Defaults.sizedBox.vertical.normal,
          MetconSessionResultsCard(
            metconSessionDescription: null,
            metconSessionDescriptions: dataProvider.entities,
            metconRecords: dataProvider.records ?? {},
          ),
          Defaults.sizedBox.vertical.normal,
        ],
      ],
      itemBuilder: (dataProvider, session) => MetconSessionCard(
        metconSessionDescription: session,
        metconRecords: dataProvider.records ?? {},
        onSelected: (metcon) => dataProvider.selected = metcon,
      ),
      floatingActionButton: (dataProvider) => FloatingActionButton(
        child: const Icon(AppIcons.add),
        onPressed: () async {
          final arg = dataProvider.selected == null
              ? null
              : await MetconDescriptionDataProvider().getByMetcon(
                  dataProvider.selected!,
                );
          if (context.mounted) {
            await Navigator.pushNamed(
              context,
              Routes.metconSessionEdit,
              arguments: arg,
            );
          }
        },
      ),
    );
  }
}

class MetconSessionCard extends StatelessWidget {
  MetconSessionCard({
    required this.metconSessionDescription,
    required MetconRecords metconRecords,
    required this.onSelected,
    super.key,
  }) : metconRecord = metconRecords.isMetconRecord(metconSessionDescription);

  final MetconSessionDescription metconSessionDescription;
  final bool metconRecord;
  final void Function(Metcon) onSelected;

  @override
  Widget build(BuildContext context) {
    return OverviewCard(
      datetime: metconSessionDescription.metconSession.datetime,
      left: [
        Text(
          metconSessionDescription.metconDescription.metcon.name,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        if (metconRecord) ...[
          Defaults.sizedBox.vertical.normal,
          const Icon(AppIcons.medal, color: Colors.orange, size: 20),
        ],
      ],
      right: [
        Text(metconSessionDescription.longResultDescription),
        Defaults.sizedBox.vertical.normal,
        Text(metconSessionDescription.metconSession.rx ? "Rx" : "Scaled"),
      ],
      comments: metconSessionDescription.metconSession.comments,
      onTap: () => Navigator.pushNamed(
        context,
        Routes.metconSessionDetails,
        arguments: metconSessionDescription,
      ),
      onLongPress: () =>
          onSelected(metconSessionDescription.metconDescription.metcon),
    );
  }
}
