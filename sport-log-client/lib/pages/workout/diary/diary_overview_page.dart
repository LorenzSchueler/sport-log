import 'package:material_ui/material_ui.dart';
import 'package:sport_log/data_provider/data_providers/diary_data_provider.dart';
import 'package:sport_log/data_provider/overview_data_provider.dart';
import 'package:sport_log/defaults.dart';
import 'package:sport_log/models/diary/diary.dart';
import 'package:sport_log/pages/workout/date_filter/date_filter_state.dart';
import 'package:sport_log/pages/workout/diary/diary_chart.dart';
import 'package:sport_log/pages/workout/overview_card.dart';
import 'package:sport_log/pages/workout/workout_page.dart';
import 'package:sport_log/pages/workout/workout_scaffold.dart';
import 'package:sport_log/routes.dart';
import 'package:sport_log/widgets/app_icons.dart';
import 'package:sport_log/widgets/value_unit_description.dart';

class DiaryOverviewPage extends StatelessWidget {
  const DiaryOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return WorkoutScaffold<Diary, void, DiaryDataProvider, void>(
      createDataProvider: () => OverviewDataProvider(
        dataProvider: DiaryDataProvider(),
        entityAccessor: (dataProvider) =>
            (start, end, _, search) => dataProvider.getByTimerangeAndComment(
              from: start,
              until: end,
              comment: search,
            ),
        recordAccessor: (_) => () async {},
        loggerName: "DiaryPage",
      ),
      page: WorkoutPage.diary,
      header: (dataProvider) => [
        if (dataProvider.dateFilter is! DayFilter &&
            dataProvider.entities.any((d) => d.bodyweight != null)) ...[
          Defaults.sizedBox.vertical.normal,
          DiaryChart(
            diaries: dataProvider.entities,
            dateFilterState: dataProvider.dateFilter,
          ),
          Defaults.sizedBox.vertical.normal,
        ],
      ],
      itemBuilder: (_, diary) => DiaryCard(diary: diary),
      floatingActionButton: (_) => FloatingActionButton(
        child: const Icon(AppIcons.add),
        onPressed: () => Navigator.pushNamed(context, Routes.diaryEdit),
      ),
    );
  }
}

class DiaryCard extends StatelessWidget {
  const DiaryCard({required this.diary, super.key});

  final Diary diary;

  @override
  Widget build(BuildContext context) {
    return OverviewCard(
      datetime: diary.date,
      left: const [],
      right: [
        if (diary.bodyweight != null)
          ValueUnitDescription(
            value: diary.bodyweight?.toStringAsFixed(1),
            unit: "kg Bodyweight",
            description: null,
          ),
      ],
      comments: diary.comments,
      onTap: () =>
          Navigator.pushNamed(context, Routes.diaryEdit, arguments: diary),
      onLongPress: null,
      dateOnly: true,
    );
  }
}
