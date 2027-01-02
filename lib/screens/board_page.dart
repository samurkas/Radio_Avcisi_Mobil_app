import 'package:flutter/material.dart';
import '../core/app_strings.dart';
import '../services/league_service.dart';
import '../theme/app_theme.dart';
import '../widgets/studio.dart';

class BoardScreen extends StatefulWidget {
  final bool preview;
  final LeagueService? league;
  final Future<void> Function()? onSignIn;
  const BoardScreen({
    super.key,
    required this.preview,
    this.league,
    this.onSignIn,
  });
  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  late final league = widget.league ?? LeagueService();
  BoardPeriod period = BoardPeriod.day;
  List<BoardRow> rows = [];
  BoardPage? page;
  bool loading = false;
  String? error;
  int query = 0;

  @override
  void initState() {
    super.initState();
    if (!widget.preview) fetch();
  }

  Future<void> fetch({bool more = false}) async {
    if (widget.preview || more && (loading || page?.after == null)) return;
    final id = ++query;
    setState(() {
      loading = true;
      error = null;
      if (!more) {
        rows = [];
        page = null;
      }
    });
    try {
      final result = await league.board(
        period,
        after: more ? page?.after : null,
        periodKey: more ? page?.periodKey : null,
      );
      if (!mounted || id != query) return;
      final seen = rows.map((r) => r.id).toSet();
      setState(() {
        rows = [...rows, ...result.rows.where((r) => seen.add(r.id))];
        page = result;
      });
    } catch (e) {
      if (mounted && id == query) {
        setState(() => error = studioError(e, isEn: context.l10n.isEn));
      }
    } finally {
      if (mounted && id == query) setState(() => loading = false);
    }
  }

  String _dateLabel(AppStrings l) {
    final key = page?.periodKey;
    if (key == null) return l.t('Toplam puan', 'Total score');
    final date = key.substring(2);
    if (period == BoardPeriod.week) {
      return l.t(
        '${l.formatDayKey(date)} haftası',
        'Week of ${l.formatDayKey(date)}',
      );
    }
    if (period == BoardPeriod.month) {
      const trMonths = [
        'Ocak',
        'Şubat',
        'Mart',
        'Nisan',
        'Mayıs',
        'Haziran',
        'Temmuz',
        'Ağustos',
        'Eylül',
        'Ekim',
        'Kasım',
        'Aralık',
      ];
      const enMonths = [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ];
      final m = int.tryParse(date.length >= 7 ? date.substring(5, 7) : '');
      final idx = (m != null ? m - 1 : 0).clamp(0, 11);
      final list = l.isEn ? enMonths : trMonths;
      return '${list[idx]} ${date.length >= 4 ? date.substring(0, 4) : date}';
    }
    return l.formatDayKey(date);
  }

  @override
  Widget build(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    final mine = page?.mine;
    return RefreshIndicator(
      onRefresh: () => fetch(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: studioPadding,
        children: [
          Kicker(l.t('GÜNLÜK AV LİGİ', 'DAILY HUNT LEAGUE')),
          const SizedBox(height: 8),
          Text(l.t('Sıralama', 'Leaderboard'), style: heroTitle),
          const SizedBox(height: 8),
          Text(
            l.t(
              'Günlük avlardan toplanan puanlarla oluşur.',
              'Ranked by scores earned in Daily Hunts.',
            ),
            style: TextStyle(color: z.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 18),
          SegmentedButton<BoardPeriod>(
            segments: [
              for (final p in BoardPeriod.values)
                ButtonSegment(
                  value: p,
                  label: Text(
                    l.boardPeriodLabel(p),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            selected: {period},
            showSelectedIcon: false,
            onSelectionChanged: (s) {
              setState(() => period = s.first);
              fetch();
            },
          ),
          const SizedBox(height: 18),
          if (widget.preview) ...[
            Notice(
              l.t(
                'Sıralama, Google hesabıyla tamamlanan günlük serilerden oluşur. Misafir modunda puan kaydedilmez.',
                'Leaderboards track Daily Hunts completed with a Google account. Scores are not saved in guest mode.',
              ),
            ),
            if (widget.onSignIn != null) ...[
              const SizedBox(height: 12),
              PrimaryAction(
                l.t('Google ile giriş yap', 'Sign in with Google'),
                () => widget.onSignIn?.call(),
                icon: Icons.login_rounded,
              ),
            ],
          ] else ...[
            StudioPanel(
              color: z.featurePanel,
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: z.amberSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: z.amber.withAlpha(110)),
                    ),
                    child: Icon(
                      Icons.emoji_events_rounded,
                      size: 24,
                      color: z.amber,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Kicker(mine?.name ?? l.t('SENİN PUANIN', 'YOUR SCORE')),
                        const SizedBox(height: 3),
                        Text(
                          mine == null
                              ? l.t('Henüz skorun yok', 'No score yet')
                              : l.t('${mine.points} puan', '${mine.points} pts'),
                          style: sectionTitle,
                        ),
                        if (mine != null)
                          Text(
                            [
                              if (mine.rank != null)
                                l.t('#${mine.rank} sıra', 'Rank #${mine.rank}'),
                              l.t('${mine.plays} seri', '${mine.plays} runs'),
                              l.t(
                                '${mine.correct} doğru',
                                '${mine.correct} correct',
                              ),
                            ].join(' · '),
                            style: TextStyle(color: z.textSecondary),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 21),
            Text(_dateLabel(l), style: sectionTitle),
            const SizedBox(height: 8),
            if (loading) const LinearProgressIndicator(),
            if (error != null) Notice(error!, retry: () => fetch()),
            if (!loading && error == null && rows.isEmpty)
              Notice(
                l.t(
                  'Bu dönemin ilk skoru henüz gelmedi. Günlük Av’ı tamamladığında burada görüneceksin.',
                  'No scores posted for this period yet. Finish a Daily Hunt to appear here.',
                ),
              ),
            for (final (i, r) in rows.indexed)
              Container(
                decoration: BoxDecoration(
                  color: r.me ? z.emeraldSoft : null,
                  border: Border(bottom: BorderSide(color: z.border)),
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 7,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 37,
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontSize: i < 3 ? 22 : 16,
                          fontWeight: FontWeight.w800,
                          color: i < 3 ? z.amber : z.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${r.name}${r.me ? l.t(" · Sen", " · You") : ""}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            l.t(
                              '${r.correct} doğru · ${r.plays} seri',
                              '${r.correct} correct · ${r.plays} runs',
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              color: z.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      l.t('${r.points} p', '${r.points} pts'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                  ],
                ),
              ),
            if (page?.after != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: OutlinedButton(
                  onPressed: loading ? null : () => fetch(more: true),
                  child: Text(l.t('Daha fazla oyuncu', 'Load more players')),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
