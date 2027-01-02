import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_brand.dart';
import '../core/app_strings.dart';
import '../services/global_audio_service.dart';
import '../services/league_service.dart';
import '../services/library_service.dart';
import '../services/locale_controller.dart';
import '../services/theme_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/studio.dart';
import 'home_screen.dart';

class AccountGate extends StatefulWidget {
  final bool configured;
  final GlobalAudioController? audioController;
  final ThemeController? themeController;
  final LocaleController? localeController;
  final LibraryService? libraryService;
  final Stream<User?>? authStream;
  final User? initialUser;
  const AccountGate({
    super.key,
    required this.configured,
    this.audioController,
    this.themeController,
    this.localeController,
    this.libraryService,
    this.authStream,
    this.initialUser,
  });
  @override
  State<AccountGate> createState() => _AccountGateState();
}

class _AccountGateState extends State<AccountGate> {
  bool preview = false, guestMode = false, busy = false;
  String? error;
  Future<void>? googleInit;

  Future<void> login() async {
    if (busy || !widget.configured) return;
    final l = context.l10n;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await (googleInit ??= GoogleSignIn.instance.initialize());
      final account = await GoogleSignIn.instance.authenticate();
      final credential = GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
      if (mounted) setState(() => guestMode = false);
    } on GoogleSignInException catch (e) {
      if (mounted) {
        setState(
          () => error = e.code == GoogleSignInExceptionCode.canceled
              ? l.t(
                  'Hesap seçimi tamamlanmadı. Yeniden deneyebilirsin.',
                  'Account selection was canceled. You can try again.',
                )
              : l.t(
                  'Google girişi tamamlanamadı (${e.code.name}).',
                  'Google sign-in could not be completed (${e.code.name}).',
                ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => error = studioError(e, isEn: l.isEn));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> logout() async {
    if (!widget.configured) {
      setState(() => preview = false);
      return;
    }
    if (guestMode) {
      setState(() => guestMode = false);
      return;
    }
    try {
      await (googleInit ??= GoogleSignIn.instance.initialize());
      await GoogleSignIn.instance.signOut();
    } finally {
      await FirebaseAuth.instance.signOut();
    }
  }

  Future<void> _openLegal(Uri? uri) async {
    final l = context.l10n;
    if (uri == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l.t(
                'Bu önizleme sürümünde bağlantı yapılandırılmamış.',
                'This link is not configured in this preview build.',
              ),
            ),
          ),
        );
      }
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.configured) {
      if (preview) {
        return HomeScreen(
          audioController: widget.audioController,
          themeController: widget.themeController,
          localeController: widget.localeController,
          libraryService: widget.libraryService,
          onLogout: logout,
        );
      }
      return _welcome(context);
    }
    return StreamBuilder<User?>(
      stream: widget.authStream ?? FirebaseAuth.instance.authStateChanges(),
      initialData: widget.authStream != null
          ? widget.initialUser
          : FirebaseAuth.instance.currentUser,
      builder: (ctx, snap) {
        final user = snap.data;
        if (user != null) {
          return HomeScreen(
            key: ValueKey(user.uid),
            user: user,
            audioController: widget.audioController,
            themeController: widget.themeController,
            localeController: widget.localeController,
            libraryService: widget.libraryService,
            onLogout: logout,
          );
        }
        if (guestMode) {
          return HomeScreen(
            key: const ValueKey('guest'),
            audioController: widget.audioController,
            themeController: widget.themeController,
            localeController: widget.localeController,
            libraryService: widget.libraryService,
            onLogout: logout,
            onSignIn: login,
          );
        }
        return _welcome(context);
      },
    );
  }

  Widget _welcome(BuildContext context) {
    final z = context.zonara;
    final l = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 26),
              children: [
                const Row(
                  children: [
                    BrandLogo(size: 38),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        AppBrand.appName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 21,
                          letterSpacing: -0.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: AspectRatio(
                    aspectRatio: 1.75,
                    child: Image.asset(
                      artPath,
                      fit: BoxFit.cover,
                      semanticLabel: l.t(
                        'Turuncu kısa dalga radyosu',
                        'Orange shortwave radio',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const DialRule(),
                const SizedBox(height: 22),
                Text(
                  l.t(
                    'Dünyanın canlı\nsesine bağlan.',
                    'Tune into the\nlive sound of Earth.',
                  ),
                  style: heroTitle,
                ),
                const SizedBox(height: 12),
                Text(
                  l.t(
                    'Canlı dünya radyolarını arka planda dinle, dil kulağını geliştir ve her gün 5 yayınla keşfe çık.',
                    'Listen to live world radio in the background, train your ear for languages, and explore 5 daily broadcasts.',
                  ),
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.45,
                    color: z.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                if (widget.configured) ...[
                  FilledButton(
                    onPressed: busy ? null : login,
                    style: FilledButton.styleFrom(
                      backgroundColor: z.textPrimary,
                      foregroundColor: z.isDark ? z.ink : z.background,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (busy)
                          const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          Image.asset(
                            'assets/studio/google-g.png',
                            width: 21,
                            height: 21,
                          ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            busy
                                ? l.t('Hesap açılıyor…', 'Signing in…')
                                : l.t(
                                    'Google ile devam et',
                                    'Continue with Google',
                                  ),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            guestMode = true;
                            error = null;
                          }),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: z.textPrimary,
                      minimumSize: const Size.fromHeight(48),
                      side: BorderSide(color: z.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      l.t('Giriş yapmadan keşfet', 'Explore without signing in'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(error!, style: TextStyle(color: z.coral)),
                    ),
                ] else ...[
                  PrimaryAction(
                    l.t('Uygulamayı keşfet', 'Explore the app'),
                    () => setState(() => preview = true),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l.t(
                      'Önizleme sürümü · Keşfet, Atlas, serbest pratik ve dil radyoları açık. Hesaplı yarışma ve bulut favoriler için Firebase kurulumu gerekir.',
                      'Preview build · Discover, Atlas, practice, and language radio are open. Firebase setup is needed for ranked daily play and cloud sync.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: z.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => _openLegal(AppBrand.privacyUri),
                      child: Text(
                        l.t('Gizlilik Politikası', 'Privacy Policy'),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: z.textSecondary,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    Text('·', style: TextStyle(color: z.textSecondary)),
                    TextButton(
                      onPressed: () => _openLegal(AppBrand.termsUri),
                      child: Text(
                        l.t('Kullanım Koşulları', 'Terms of Use'),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: z.textSecondary,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
