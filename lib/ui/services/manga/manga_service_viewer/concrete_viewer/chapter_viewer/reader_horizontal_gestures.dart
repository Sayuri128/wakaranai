import 'package:flutter/material.dart';
import 'package:transparent_pointer/transparent_pointer.dart';
import 'package:wakaranai/ui/services/manga/manga_service_viewer/concrete_viewer/chapter_viewer/chapter_view_mode.dart';

enum ReaderTapSide { start, middle, end }

ReaderTapSide readerTapSideAt(double offset, double extent) {
  if (extent <= 0) {
    return ReaderTapSide.middle;
  }
  final double fraction = offset / extent;
  if (fraction < 1 / 3) {
    return ReaderTapSide.start;
  }
  if (fraction > 2 / 3) {
    return ReaderTapSide.end;
  }
  return ReaderTapSide.middle;
}

class ReaderTapZones extends StatelessWidget {
  const ReaderTapZones({
    super.key,
    required this.mode,
    required this.enabled,
    required this.onForward,
    required this.onBackward,
  });

  final ChapterViewMode mode;
  final bool enabled;
  final VoidCallback onForward;
  final VoidCallback onBackward;

  @override
  Widget build(BuildContext context) {
    if (!enabled) {
      return const SizedBox();
    }
    final bool rightToLeft = mode == ChapterViewMode.rightToLeft;
    final List<Widget> zones = <Widget>[
      _zone(rightToLeft ? onForward : onBackward),
      const Spacer(),
      _zone(rightToLeft ? onBackward : onForward),
    ];
    return Positioned.fill(
      child: TransparentPointer(
        child: mode == ChapterViewMode.webtoon
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: zones,
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: zones,
              ),
      ),
    );
  }

  Widget _zone(VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: onTap,
      ),
    );
  }
}
