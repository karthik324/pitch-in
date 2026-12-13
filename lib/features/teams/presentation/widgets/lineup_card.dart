import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:team_balancer/team_balancer.dart';

import '../../../../app/theme/app_theme.dart';

typedef LineupEntry = (String name, Position? position);

/// What goes on the shared lineup image: names and positions only, never
/// ratings (PLAN.md §4.7).
class LineupData {
  const LineupData({
    required this.kickoff,
    required this.turf,
    required this.blue,
    required this.white,
    this.backups = const [],
  });

  final DateTime kickoff;
  final String turf;
  final List<LineupEntry> blue;
  final List<LineupEntry> white;
  final List<String> backups;
}

/// The 540×675 image posted to WhatsApp (Lineup.dc.html). Always laid out
/// at that size; scale it with a `FittedBox` to preview.
class LineupCard extends StatelessWidget {
  const LineupCard({super.key, required this.data});

  static const size = Size(540, 675);

  final LineupData data;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium!.copyWith(color: c.onBrandMuted);

    // Its own Material, so text renders cleanly wherever the card is
    // captured (no inherited debug text style).
    return SizedBox.fromSize(
      size: size,
      child: Material(
        type: MaterialType.transparency,
        child: ColoredBox(
          color: c.brand,
          child: CustomPaint(
            painter: _PitchLines(c.onBrand.withValues(alpha: 0.10)),
            child: Padding(
              padding: const EdgeInsets.all(36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${DateFormat('EEEE').format(data.kickoff)} lineup'
                        .toUpperCase(),
                    style: AppTypography.sectionLabel.copyWith(
                      letterSpacing: 1.5,
                      color: c.onBrandMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Blue vs White',
                    style: AppTypography.number(
                      40,
                    ).copyWith(letterSpacing: -1, height: 1, color: c.onBrand),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${DateFormat('h:mm a').format(data.kickoff)} · ${data.turf}',
                    style: muted.copyWith(fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 22),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _Panel(blue: true, players: data.blue)),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _Panel(blue: false, players: data.white),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          data.backups.isEmpty
                              ? ''
                              : 'Backups: ${data.backups.join(', ')}',
                          style: muted.copyWith(fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        'Made with Pitch In',
                        style: AppTypography.number(
                          15,
                        ).copyWith(color: c.onBrand),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.blue, required this.players});

  final bool blue;
  final List<LineupEntry> players;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final ink = blue ? c.onBrand : c.ink;
    // 11 a side has to fit the fixed card height.
    final crowded = players.length > 8;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: blue ? c.brandDark : c.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              blue ? 'Team Blue' : 'Team White',
              style: AppTypography.number(20).copyWith(color: ink),
            ),
          ),
          // Long lists (up to 11 a side) shrink to fit the fixed card.
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: box.maxWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (name, pos) in players)
                        Container(
                          padding: EdgeInsets.symmetric(
                            vertical: crowded ? 4 : 6,
                          ),
                          margin: EdgeInsets.only(top: crowded ? 4 : 8),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: blue
                                    ? c.onBrand.withValues(alpha: 0.12)
                                    : c.tint,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.titleMedium!.copyWith(
                                    fontSize: crowded ? 15 : 16,
                                    color: ink,
                                  ),
                                ),
                              ),
                              if (pos != null)
                                Text(
                                  pos.code,
                                  style: text.labelSmall!.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: blue ? c.onBrandMuted : c.inkMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Faint pitch markings behind the card.
class _PitchLines extends CustomPainter {
  _PitchLines(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final w = size.width;
    final h = size.height;
    canvas
      ..drawRRect(
        RRect.fromLTRBR(20, 20, w - 20, h - 20, const Radius.circular(8)),
        p,
      )
      ..drawLine(Offset(20, h / 2), Offset(w - 20, h / 2), p)
      ..drawCircle(Offset(w / 2, h / 2), 70, p)
      ..drawRect(Rect.fromLTWH(w / 2 - 120, 20, 240, 90), p)
      ..drawRect(Rect.fromLTWH(w / 2 - 120, h - 110, 240, 90), p);
  }

  @override
  bool shouldRepaint(_PitchLines old) => old.color != color;
}
