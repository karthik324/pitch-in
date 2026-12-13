import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/sharing/clipboard_service.dart';
import '../../../core/sharing/share_service.dart';
import '../../games/domain/game_messages.dart';
import 'widgets/lineup_card.dart';

/// Preview of the lineup card, with "Share image" and "Copy as text".
class LineupPage extends StatefulWidget {
  const LineupPage({super.key, required this.data, DateTime Function()? now})
    : now = now ?? DateTime.now;

  final LineupData data;
  final DateTime Function() now;

  @override
  State<LineupPage> createState() => _LineupPageState();
}

class _LineupPageState extends State<LineupPage> {
  final _cardKey = GlobalKey();
  bool _sharing = false;

  String get _text => GameMessages.teams(
    kickoff: widget.data.kickoff,
    turf: widget.data.turf,
    blue: widget.data.blue,
    white: widget.data.white,
    backups: widget.data.backups,
    now: widget.now(),
  );

  Future<void> _shareImage() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final share = context.read<ShareService>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final boundary =
          _cardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      // 2× of 540×675 = 1080×1350, a sharp 4:5 image for WhatsApp.
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await share.shareImage(
        bytes!.buffer.asUint8List(),
        fileName: 'pitch-in-lineup.png',
      );
    } catch (e) {
      debugPrint('Lineup share failed: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text("Couldn't share the image. Try again.")),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _copyText() async {
    final messenger = ScaffoldMessenger.of(context);
    await context.read<ClipboardService>().copyText(_text);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Teams copied')));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: c.surface,
        shape: Border(bottom: BorderSide(color: c.border)),
        leading: IconButton(
          tooltip: 'Back to teams',
          icon: const Icon(LucideIcons.arrowLeft, size: 22),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Lineup card'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.screen),
                child: Center(
                  child: Semantics(
                    image: true,
                    label: 'Lineup card: Team Blue vs Team White',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      child: FittedBox(
                        child: RepaintBoundary(
                          key: _cardKey,
                          child: LineupCard(data: widget.data),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                12,
                AppSpacing.screen,
                16,
              ),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _copyText,
                      icon: const Icon(LucideIcons.copy, size: 18),
                      label: const Text('Copy as text'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _sharing ? null : _shareImage,
                      icon: const Icon(LucideIcons.share2, size: 18),
                      label: const Text('Share image'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
