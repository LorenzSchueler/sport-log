import 'package:material_ui/material_ui.dart';
import 'package:sport_log/data_provider/data_providers/strength_data_provider.dart';
import 'package:sport_log/data_provider/overview_data_provider.dart';
import 'package:sport_log/defaults.dart';
import 'package:sport_log/helpers/extensions/date_time_extension.dart';
import 'package:sport_log/models/movement/movement.dart';
import 'package:sport_log/models/strength/all.dart';
import 'package:sport_log/models/strength/strength_records.dart';
import 'package:sport_log/pages/workout/overview_card.dart';
import 'package:sport_log/pages/workout/strength_sessions/strength_chart.dart';
import 'package:sport_log/pages/workout/strength_sessions/strength_record_card.dart';
import 'package:sport_log/pages/workout/workout_page.dart';
import 'package:sport_log/pages/workout/workout_scaffold.dart';
import 'package:sport_log/routes.dart';
import 'package:sport_log/widgets/app_icons.dart';
import 'package:sport_log/widgets/picker/picker.dart';

class StrengthOverviewPage extends StatelessWidget {
  const StrengthOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return WorkoutScaffold<
      StrengthSessionDescription,
      StrengthRecords,
      StrengthSessionDescriptionDataProvider,
      Movement
    >(
      createDataProvider: () => OverviewDataProvider(
        dataProvider: StrengthSessionDescriptionDataProvider(),
        entityAccessor: (dataProvider) =>
            (start, end, movement, search) =>
                dataProvider.getByTimerangeAndMovementAndComment(
                  from: start,
                  until: end,
                  movement: movement,
                  comment: search,
                ),
        recordAccessor: (dataProvider) =>
            () => dataProvider.getStrengthRecords(),
        loggerName: "StrengthSessionsPage",
      ),
      page: WorkoutPage.strength,
      filter: WorkoutFilter(
        showPicker: (selected) =>
            showMovementPicker(context: context, selectedMovement: selected),
        isSame: (a, b) => a.id == b.id,
        name: (movement) => movement.name,
      ),
      header: (dataProvider) => [
        if (dataProvider.isSelected) ...[
          if (dataProvider.entities.isNotEmpty) ...[
            StrengthChart(
              strengthSessionDescriptions: dataProvider.entities,
              dateFilterState: dataProvider.dateFilter,
            ),
            Defaults.sizedBox.vertical.normal,
          ],
          StrengthRecordsCard(
            strengthRecords: dataProvider.records ?? {},
            movement: dataProvider.selected!,
          ),
          Defaults.sizedBox.vertical.normal,
        ],
      ],
      itemBuilder: (dataProvider, session) => StrengthSessionCard(
        strengthSessionDescription: session,
        strengthRecords: dataProvider.records ?? {},
        onSelected: (movement) => dataProvider.selected = movement,
      ),
      floatingActionButton: (dataProvider) => FloatingActionButton(
        child: const Icon(AppIcons.add),
        onPressed: () => Navigator.pushNamed(
          context,
          Routes.strengthEdit,
          arguments: dataProvider.selected,
        ),
      ),
    );
  }
}

class StrengthSessionCard extends StatelessWidget {
  StrengthSessionCard({
    required this.strengthSessionDescription,
    required this.strengthRecords,
    required this.onSelected,
    super.key,
  }) : strengthRecordTypes = strengthRecords.getCombinedRecordTypes(
         strengthSessionDescription,
       );

  final StrengthSessionDescription strengthSessionDescription;
  final StrengthRecords strengthRecords;
  final List<StrengthRecordType> strengthRecordTypes;
  final void Function(Movement) onSelected;

  @override
  Widget build(BuildContext context) {
    return OverviewCard(
      datetime: strengthSessionDescription.session.datetime,
      left: [
        Text(
          strengthSessionDescription.movement.name,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        if (strengthRecordTypes.isNotEmpty) ...[
          Defaults.sizedBox.vertical.normal,
          StrengthRecordMarkers(strengthRecordTypes: strengthRecordTypes),
        ],
        if (strengthSessionDescription.session.interval != null) ...[
          Defaults.sizedBox.vertical.normal,
          Text(
            "Interval: ${strengthSessionDescription.session.interval!.formatTimeShort}",
          ),
        ],
      ],
      right: strengthSessionDescription.sets
          .map(
            (set) => Text(
              set.toDisplayName(strengthSessionDescription.movement.dimension),
            ),
          )
          .toList(),
      comments: strengthSessionDescription.session.comments,
      onTap: () => Navigator.pushNamed(
        context,
        Routes.strengthDetails,
        arguments: strengthSessionDescription,
      ),
      onLongPress: () => onSelected(strengthSessionDescription.movement),
    );
  }
}
