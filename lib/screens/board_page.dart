import 'package:flutter/material.dart';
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
      if (mounted && id == query) setState(() => error = studioError(e));
    } finally {
      if (mounted && id == query) setState(() => loading = false);
    }
  }

  String get dateLabel {
    final key = page?.periodKey;
    if (key == null) return 'Toplam puan';
    final date = key.substring(2);
    if (period == BoardPeriod.week) return '${trDate(date)} haftası';
    if (period == BoardPeriod.month) {
      const months = [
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
      return '${months[int.parse(date.substring(5)) - 1]} ${date.substring(0, 4)}';
    }
    return trDate(date);
  }

  @override
  Widget build(BuildContext context) {
    final mine = page?.mine;
    return RefreshIndicator(
      onRefresh: () => fetch(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: studioPadding,
        children: [
          const Kicker('GÜNLÜK AV LİGİ'),
          const SizedBox(height: 8),
          const Text('Sıralama', style: heroTitle),
          const SizedBox(height: 8),
          const Text(
            'Günlük avlardan toplanan puanlarla oluşur.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 18),
          SegmentedButton<BoardPeriod>(
            segments: [
              for (final p in BoardPeriod.values)
                ButtonSegment(value: p, label: Text(p.label)),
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
            const Notice(
              'Sıralama, Google hesabıyla tamamlanan günlük serilerden oluşur. Misafir modunda puan kaydedilmez.',
            ),
            if (widget.onSignIn != null) ...[
              const SizedBox(height: 12),
              PrimaryAction(
                'Google ile giriş yap',
                () => widget.onSignIn?.call(),
                icon: Icons.login_rounded,
              ),
            ],
          ] else ...[
            StudioPanel(
              color: const Color(0xff244237),
              child: Row(
                children: [
                  const StudioGlyph(
                    StudioTab.boards,
                    size: 37,
                    color: AppColors.amber,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Kicker(mine?.name ?? 'SENİN PUANIN'),
                        const SizedBox(height: 3),
                        Text(
                          mine == null
                              ? 'Henüz skorun yok'
                              : '${mine.points} puan',
                          style: sectionTitle,
                        ),
                        if (mine != null)
                          Text(
                            [
                              if (mine.rank != null) '#${mine.rank} sıra',
                              '${mine.plays} seri',
                              '${mine.correct} doğru',
                            ].join(' · '),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 21),
            Text(dateLabel, style: sectionTitle),
            const SizedBox(height: 8),
            if (loading) const LinearProgressIndicator(),
            if (error != null) Notice(error!, retry: () => fetch()),
            if (!loading && error == null && rows.isEmpty)
              const Notice(
                'Bu dönemin ilk skoru henüz gelmedi. Günlük Av’ı tamamladığında burada görüneceksin.',
              ),
            for (final (i, r) in rows.indexed)
              Container(
                decoration: BoxDecoration(
                  color: r.me ? AppColors.emeraldSoft : null,
                  border: const Border(
                    bottom: BorderSide(color: AppColors.border),
                  ),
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
                          color: i < 3
                              ? AppColors.amber
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${r.name}${r.me ? " · Sen" : ""}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${r.correct} doğru · ${r.plays} seri',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${r.points} p',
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
                  child: const Text('Daha fazla oyuncu'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
