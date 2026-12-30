import 'package:flutter/material.dart';

import '../core/app_strings.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/library_service.dart';
import '../theme/app_theme.dart';
import 'board_page.dart';
import 'daily_page.dart';
import 'practice_page.dart';

enum _ChallengeSection { daily, practice, board }

class ChallengeHubPage extends StatefulWidget {
  final bool preview;
  final LeagueService? league;
  final GlobalAudioController? audioController;
  final LibraryService? library;
  final int nameRevision;
  final VoidCallback onAccount;
  final Future<void> Function()? onSignIn;
  final VoidCallback onBoardUpdated;

  const ChallengeHubPage({
    super.key,
    required this.preview,
    this.league,
    this.audioController,
    this.library,
    this.nameRevision = 0,
    required this.onAccount,
    this.onSignIn,
    required this.onBoardUpdated,
  });

  @override
  State<ChallengeHubPage> createState() => _ChallengeHubPageState();
}

class _ChallengeHubPageState extends State<ChallengeHubPage> {
  _ChallengeSection _section = _ChallengeSection.daily;

  void _openBoard() {
    widget.onBoardUpdated();
    setState(() => _section = _ChallengeSection.board);
  }

  String _labelFor(AppStrings l, _ChallengeSection s) => switch (s) {
    _ChallengeSection.daily => l.t('Günlük', 'Daily'),
    _ChallengeSection.practice => l.t('Pratik', 'Practice'),
    _ChallengeSection.board => l.t('Sıralama', 'Leaderboard'),
  };

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_ChallengeSection>(
              segments: [
                for (final s in _ChallengeSection.values)
                  ButtonSegment(value: s, label: Text(_labelFor(l, s))),
              ],
              selected: {_section},
              showSelectedIcon: false,
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? z.amberSoft
                      : z.surface,
                ),
                foregroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? z.amber
                      : z.textSecondary,
                ),
                side: WidgetStatePropertyAll(BorderSide(color: z.border)),
              ),
              onSelectionChanged: (selection) =>
                  setState(() => _section = selection.first),
            ),
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _section.index,
            children: [
              DailyPage(
                preview: widget.preview,
                league: widget.league,
                audioController: widget.audioController,
                library: widget.library,
                signedIn: !widget.preview,
                onBoard: _openBoard,
                onAccount: widget.onAccount,
                onSignIn: widget.onSignIn,
              ),
              PracticePage(
                audioController: widget.audioController,
                library: widget.library,
                league: widget.league,
                signedIn: !widget.preview,
              ),
              BoardScreen(
                key: ValueKey('${widget.nameRevision}_${widget.preview}'),
                preview: widget.preview,
                league: widget.league,
                onSignIn: widget.onSignIn,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
