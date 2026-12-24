import 'package:material_ui/material_ui.dart';
import 'package:sport_log/data_provider/data_providers/timeline_data_provider.dart';
import 'package:sport_log/data_provider/overview_data_provider.dart';
import 'package:sport_log/models/timeline_union.dart';
import 'package:sport_log/pages/workout/cardio/cardio_overview_page.dart';
import 'package:sport_log/pages/workout/diary/diary_overview_page.dart';
import 'package:sport_log/pages/workout/metcon_sessions/metcon_session_overview_page.dart';
import 'package:sport_log/pages/workout/strength_sessions/strength_overview_page.dart';
import 'package:sport_log/pages/workout/wod/wod_overview_page.dart';
import 'package:sport_log/pages/workout/workout_page.dart';
import 'package:sport_log/pages/workout/workout_scaffold.dart';
import 'package:sport_log/widgets/picker/picker.dart';

class TimelinePage extends StatelessWidget {
  const TimelinePage({super.key});

  @override
  Widget build(BuildContext context) {
    return WorkoutScaffold<
      TimelineUnion,
      TimelineRecords,
      TimelineDataProvider,
      MovementOrMetcon
    >(
      createDataProvider: () => OverviewDataProvider(
        dataProvider: TimelineDataProvider(),
        entityAccessor: (dataProvider) =>
            (start, end, movementOrMetcon, search) =>
                dataProvider.getByTimerangeAndMovementOrMetconAndComment(
                  from: start,
                  until: end,
                  comment: search,
                  movementOrMetcon: movementOrMetcon,
                ),
        recordAccessor: (dataProvider) =>
            () => dataProvider.getRecords(),
        loggerName: "TimelinePage",
      ),
      page: WorkoutPage.timeline,
      filter: WorkoutFilter(
        showPicker: (selected) => showMovementOrMetconPicker(
          context: context,
          selectedMovementOrMetcon: selected,
        ),
        isSame: (a, b) => a == b,
        name: (movementOrMetcon) => movementOrMetcon.name,
      ),
      itemBuilder: (dataProvider, item) => item.map(
        (strengthSession) => StrengthSessionCard(
          strengthSessionDescription: strengthSession,
          strengthRecords: dataProvider.records?.strengthRecords ?? {},
          onSelected: (movement) =>
              dataProvider.selected = MovementOrMetcon.movement(movement),
        ),
        (metconSession) => MetconSessionCard(
          metconSessionDescription: metconSession,
          metconRecords: dataProvider.records?.metconRecords ?? {},
          onSelected: (metcon) =>
              dataProvider.selected = MovementOrMetcon.metcon(metcon),
        ),
        (cardioSession) => CardioSessionCard(
          cardioSessionDescription: cardioSession,
          onSelected: (movement) =>
              dataProvider.selected = MovementOrMetcon.movement(movement),
        ),
        (wod) => WodCard(wod: wod),
        (diary) => DiaryCard(diary: diary),
      ),
    );
  }
}
