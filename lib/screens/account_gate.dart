import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/league_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/studio.dart';
import 'home_screen.dart';

class AccountGate extends StatefulWidget {
  final bool configured;
  const AccountGate({super.key, required this.configured});
  @override
  State<AccountGate> createState() => _AccountGateState();
}

class _AccountGateState extends State<AccountGate> {
  bool preview = false, busy = false;
  String? error;
  Future<void>? googleInit;

  Future<void> login() async {
    if (busy) return;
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
    } on GoogleSignInException catch (e) {
      if (mounted) {
        setState(
          () => error = e.code == GoogleSignInExceptionCode.canceled
              ? 'Hesap seçimi tamamlanmadı. Yeniden deneyebilirsin.'
              : 'Google girişi tamamlanamadı (${e.code.name}).',
        );
      }
    } catch (e) {
      if (mounted) setState(() => error = studioError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> logout() async {
    if (!widget.configured) {
      setState(() => preview = false);
      return;
    }
    try {
      await (googleInit ??= GoogleSignIn.instance.initialize());
      await GoogleSignIn.instance.signOut();
    } finally {
      await FirebaseAuth.instance.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.configured) {
      if (preview) return HomeScreen(onLogout: logout);
      return _welcome();
    }
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (ctx, snap) {
        final user = snap.data;
        if (user != null) {
          return HomeScreen(
            key: ValueKey(user.uid),
            user: user,
            onLogout: logout,
          );
        }
        return _welcome();
      },
    );
  }

  Widget _welcome() => Scaffold(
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
                  Text(
                    'Radyo Avcısı',
                    style: TextStyle(
                      fontSize: 21,
                      letterSpacing: -.7,
                      fontWeight: FontWeight.w800,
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
                    semanticLabel: 'Turuncu kısa dalga radyosu',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const DialRule(),
              const SizedBox(height: 22),
              const Text('Bu ses hangi\nülkeden?', style: heroTitle),
              const SizedBox(height: 12),
              const Text(
                'Beş canlı yayın dinle, ülkeleri tahmin et. Günlük puanınla dünya sıralamasına katıl.',
                style: TextStyle(
                  fontSize: 16,
                  height: 1.45,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              if (widget.configured) ...[
                FilledButton(
                  onPressed: busy ? null : login,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.textPrimary,
                    foregroundColor: AppColors.ink,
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
                      Text(
                        busy ? 'Hesap açılıyor…' : 'Google ile devam et',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      error!,
                      style: const TextStyle(color: AppColors.coral),
                    ),
                  ),
              ] else ...[
                PrimaryAction(
                  'Uygulamayı keşfet',
                  () => setState(() => preview = true),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Önizleme sürümü · Rastgele oyun ve dil radyoları açık. Hesaplı yarışma için Firebase kurulumu gerekir.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
