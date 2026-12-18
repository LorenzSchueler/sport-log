import 'package:material_ui/material_ui.dart';
import 'package:sport_log/defaults.dart';

class SlopeLegend extends StatelessWidget {
  const SlopeLegend({super.key});

  static const _classes = [
    ("30–34°", Color(0xFFFFF100)),
    ("35–39°", Color(0xFFFF9F00)),
    ("40–44°", Color(0xFFFF0000)),
    ("≥ 45°", Color(0xFFAD07FF)),
  ];

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: Defaults.edgeInsets.normal,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (label, color) in _classes)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ColoredBox(
                    color: color,
                    child: const SizedBox.square(dimension: 12),
                  ),
                  Defaults.sizedBox.horizontal.small,
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
