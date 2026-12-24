import 'package:conference_contract/conference_contract.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/talk_times.dart';
import '../design/colors.dart';
import '../design/sticker.dart';
import '../design/theme.dart';
import 'time_labels.dart';

/// A break, for everybody.
class BreakSticker extends StatelessWidget {
  const BreakSticker(this.talk, {super.key});
  final Talk talk;

  @override
  Widget build(BuildContext context) => Sticker(
    color: Pastel.butter,
    radius: 16,
    depth: 0,
    child: CustomPaint(
      painter: const Stripes(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runAlignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(talk.title, style: lightTheme.textTheme.titleSmall),
            TimeRange(talk.startsAt, talk.endsAt),
          ],
        ),
      ),
    ),
  );
}
