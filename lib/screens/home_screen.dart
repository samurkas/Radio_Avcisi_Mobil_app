import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/studio.dart';
import 'daily_page.dart';
import 'practice_page.dart';
import 'language_page.dart';
import 'board_page.dart';
import 'username_dialog.dart';

class HomeScreen extends StatefulWidget {
  final User? user;
  final Future<void> Function() onLogout;
  const HomeScreen({super.key, this.user, required this.onLogout});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int nameRevision = 0;
  StudioTab tab = StudioTab.daily;
  void select(StudioTab value) {
    if (value != tab) setState(() => tab = value);
  }

  Future<void> account() async {
    final user = widget.user;
    final out = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(user?.displayName ?? 'Cihaz önizlemesi', style: sectionTitle),
            const SizedBox(height: 6),
            Text(
              user?.email ??
                  'Rastgele oyunları ve dil radyolarını deneyebilirsin.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            if (user != null)
              TextButton.icon(
                onPressed: () => Navigator.pop(ctx, false),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Sıralama kullanıcı adı'),
              ),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.logout),
              label: Text(user == null ? 'Önizlemeden çık' : 'Oturumu kapat'),
            ),
          ],
        ),
      ),
    );
    if (out == false && mounted) {
      final saved = await showDialog<bool>(
        context: context,
        builder: (_) => const UsernameDialog(),
      );
      if (saved == true && mounted) {
        setState(() => nameRevision++);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sıralama kullanıcı adın kaydedildi.')),
        );
      }
    }
    if (out == true && mounted) {
      try {
        await widget.onLogout();
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Oturum işlemi tamamlanamadı. Tekrar dene.'),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = widget.user == null;
    final body = switch (tab) {
      StudioTab.daily => DailyPage(
        preview: preview,
        onBoard: () => select(StudioTab.boards),
        onAccount: account,
      ),
      StudioTab.random => const PracticePage(),
      StudioTab.language => const LanguagePage(),
      StudioTab.boards => BoardScreen(key: ValueKey(nameRevision), preview: preview),
    };
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 9, 14, 10),
                  child: Row(
                    children: [
                      const BrandLogo(size: 36),
                      const SizedBox(width: 9),
                      const Expanded(
                        child: Text(
                          'Radyo Avcısı',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.8,
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Hesabım',
                        onPressed: account,
                        icon: const Icon(
                          Icons.person_outline_rounded,
                          size: 21,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: AppColors.surface,
            indicatorColor: const Color(0xff355248),
            labelTextStyle: WidgetStateProperty.resolveWith(
              (s) => TextStyle(
                fontSize: 11,
                fontWeight: s.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: s.contains(WidgetState.selected)
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ),
          child: NavigationBar(
            height: 68,
            selectedIndex: tab.index,
            onDestinationSelected: (i) => select(StudioTab.values[i]),
            destinations: [
              for (final dest in StudioTab.values)
                NavigationDestination(
                  icon: StudioGlyph(
                    dest,
                    size: 23,
                    color: AppColors.textSecondary,
                  ),
                  selectedIcon: StudioGlyph(
                    dest,
                    size: 23,
                    color: AppColors.amber,
                  ),
                  label: dest.label,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
