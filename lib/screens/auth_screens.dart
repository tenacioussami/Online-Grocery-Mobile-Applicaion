import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
// Legacy Material facade retained for the existing project's Flutter SDK.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/language.dart';

import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../services/auth_service.dart';
import '../services/repo.dart';
import '../state/session.dart';
import '../widgets/common.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.message = ''});
  final String message;
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kGreen,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Logo(size: 34, light: true),
              const SizedBox(height: 10),
              const LText(
                'Smart shopping, live',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 30),
              const CircularProgressIndicator(color: Colors.white),
              if (message.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: LText(
                    message,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// Shown when Firebase is not configured yet.
class SetupErrorApp extends StatelessWidget {
  const SetupErrorApp({super.key, required this.error});
  final String error;
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        home: Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Logo(size: 28),
                const SizedBox(height: 24),
                const LText(
                  'Firebase setup needed',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Note(
                  error,
                  icon: Icons.warning_amber,
                  color: kAmber,
                  bg: kAmberLight,
                ),
                const SizedBox(height: 16),
                const LText(
                  '1. Create a Firebase project (free Spark plan).\n2. Enable Authentication > Email/Password.\n3. Create a Firestore database and publish firestore.rules.\n4. In the project folder run:  flutterfire configure\n5. Run the app again.\n\nFull steps are in README.md.',
                  style: TextStyle(height: 1.6),
                ),
              ],
            ),
          ),
        ),
      );
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final ctl = PageController();
  int page = 0;
  static const pages = [
    (
      Icons.qr_code_scanner,
      'Scan any product',
      'Point your camera at a barcode to see the live price, stock and offers.',
    ),
    (
      Icons.delivery_dining,
      'Live delivery tracking',
      'Watch your rider move on the map in real time and confirm delivery with a one-time code.',
    ),
    (
      Icons.local_fire_department,
      'Dhamaka offers & points',
      'Get instant offer alerts and earn 1 point for every ৳100 you spend.',
    ),
  ];

  Future<void> _finish() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('onboarded', true);
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.topRight,
                child:
                    TextButton(onPressed: _finish, child: const LText('Skip')),
              ),
              Expanded(
                child: PageView(
                  controller: ctl,
                  onPageChanged: (i) => setState(() => page = i),
                  children: [
                    for (final pg in pages)
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 70,
                              backgroundColor: kGreenLight,
                              child: Icon(pg.$1, size: 70, color: kGreen),
                            ),
                            const SizedBox(height: 32),
                            LText(
                              pg.$2,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 12),
                            LText(
                              pg.$3,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 16,
                                color: kMuted,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.all(4),
                      width: i == page ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == page ? kGreen : kBorder,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => page == pages.length - 1
                        ? _finish()
                        : ctl.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                          ),
                    child: LText(
                        page == pages.length - 1 ? 'Get started' : 'Next'),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final idf = TextEditingController();
  final pw = TextEditingController();
  bool hide = true;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Align(
                  alignment: Alignment.centerRight,
                  child: LanguageSwitch(),
                ),
                const SizedBox(height: 20),
                const Logo(size: 30),
                const SizedBox(height: 28),
                const LText(
                  'Welcome back',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                ),
                const LText(
                  'Log in with your email or mobile number',
                  style: TextStyle(color: kMuted),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: idf,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: tr(context, 'Email or mobile number'),
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: pw,
                  obscureText: hide,
                  decoration: InputDecoration(
                    labelText: tr(context, 'Password'),
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon:
                          Icon(hide ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => hide = !hide),
                    ),
                  ),
                  validator: (v) => (v ?? '').isEmpty ? 'Required' : null,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ForgotPasswordScreen(),
                      ),
                    ),
                    child: const LText('Forgot password?'),
                  ),
                ),
                const SizedBox(height: 6),
                BusyButton(
                  label: 'Log in',
                  onPressed: () async {
                    if (!form.currentState!.validate()) return;
                    await AuthService.login(idf.text, pw.text);
                  },
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                  ),
                  child: const LText('Create a new account'),
                ),
                const SizedBox(height: 24),
                const Note(
                  'Two-phone demo: Phone 1 logs in as admin@shwapno.com (admin + rider). Phone 2 registers as a customer. Every change syncs live through Firebase.',
                ),
              ],
            ),
          ),
        ),
      );
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      phone = TextEditingController(),
      pw = TextEditingController(),
      pw2 = TextEditingController();
  bool hide = true, agree = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const LText('Create account')),
        body: Form(
          key: form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const LText(
                'We will send a one-time code (OTP) to verify your mobile number.',
                style: TextStyle(color: kMuted),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: tr(context, 'Full name'),
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: validateName,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: tr(context, 'Email'),
                  prefixIcon: Icon(Icons.mail_outline),
                ),
                validator: validateEmail,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: tr(context, 'Mobile number'),
                  hintText: tr(context, '01XXXXXXXXX'),
                  prefixIcon: Icon(Icons.phone_android),
                ),
                validator: validatePhone,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: pw,
                obscureText: hide,
                decoration: InputDecoration(
                  labelText: tr(context, 'Password'),
                  helperText: 'At least 6 characters with letters and a number',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(hide ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => hide = !hide),
                  ),
                ),
                validator: validatePassword,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: pw2,
                obscureText: hide,
                decoration: InputDecoration(
                  labelText: tr(context, 'Confirm password'),
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                validator: (v) =>
                    v == pw.text ? null : 'Passwords do not match',
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: agree,
                onChanged: (v) => setState(() => agree = v == true),
                title: const LText('I agree to the Terms & Privacy Policy'),
              ),
              const SizedBox(height: 8),
              BusyButton(
                label: 'Create account',
                onPressed: () async {
                  if (!form.currentState!.validate()) return;
                  if (!agree)
                    throw AppException(
                        'Please accept the Terms & Privacy Policy.');
                  await AuthService.register(
                    name: name.text,
                    email: email.text,
                    phone: phone.text,
                    password: pw.text,
                  );
                  if (context.mounted)
                    Navigator.of(context).popUntil((r) => r.isFirst);
                },
              ),
            ],
          ),
        ),
      );
}

/// Mobile number verification with a random 6-digit OTP stored in Firestore.
class VerifyAccountScreen extends StatefulWidget {
  const VerifyAccountScreen({super.key});
  @override
  State<VerifyAccountScreen> createState() => _VerifyAccountScreenState();
}

class _VerifyAccountScreenState extends State<VerifyAccountScreen> {
  final code = TextEditingController();
  String? otpId;
  int wait = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _send());
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _send() async {
    final s = context.read<Session>();
    try {
      final otp = await Repo.createOtp(uid: s.uid, purpose: 'register');
      otpId = otp.id;
      if (!mounted) return;
      showSms(
        context,
        'SMS from BAZAR-SODAI',
        'Your verification code is ${otp.code}. Valid for 5 minutes. Do not share it.',
      );
      setState(() => wait = 30);
      _t?.cancel();
      _t = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted || wait <= 1) {
          t.cancel();
          if (mounted) setState(() => wait = 0);
          return;
        }
        setState(() => wait--);
      });
    } catch (e) {
      if (mounted) toast(context, errText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final phone = s.user?.phone ?? '';
    return Scaffold(
      appBar: AppBar(
        title: const LText('Verify mobile number'),
        actions: [
          TextButton(
            onPressed: () => s.signOut(),
            child: const LText('Log out'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const CircleAvatar(
            radius: 40,
            backgroundColor: kGreenLight,
            child: Icon(Icons.sms_outlined, color: kGreen, size: 38),
          ),
          const SizedBox(height: 18),
          LText(
            'Enter the 6-digit code sent to ${maskPhone(phone)}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: code,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              letterSpacing: 10,
              fontWeight: FontWeight.w800,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: tr(context, '------'),
            ),
          ),
          const SizedBox(height: 14),
          BusyButton(
            label: 'Verify',
            onPressed: () async {
              if (otpId == null)
                throw AppException('Please wait, sending code...');
              await Repo.verifyOtp(otpId!, code.text);
              await Repo.users.doc(s.uid).update({
                'verified': true,
                'verifiedAt': Timestamp.now(),
              });
              await Repo.notify(
                s.uid,
                'Welcome to Bazar-Sodai!',
                'Your mobile number is verified. Happy shopping!',
                type: 'info',
              );
            },
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: wait > 0 ? null : _send,
            child: LText(wait > 0 ? 'Resend code in ${wait}s' : 'Resend code'),
          ),
          const SizedBox(height: 12),
          const Note(
            'The code is random and checked against our Firebase database (expires in 5 minutes, max 3 wrong tries). Real SMS needs a paid SMS gateway, so the code arrives as an in-app SMS banner in this demo.',
          ),
        ],
      ),
    );
  }
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final idf = TextEditingController();
  String? sentTo;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const LText('Reset password')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (sentTo == null) ...[
              const LText(
                'Enter your email or mobile number. Firebase will email you a secure link to set a new password.',
                style: TextStyle(color: kMuted, height: 1.4),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: idf,
                decoration: InputDecoration(
                  labelText: tr(context, 'Email or mobile number'),
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 16),
              BusyButton(
                label: 'Send reset link',
                onPressed: () async {
                  final e = await AuthService.sendReset(idf.text);
                  setState(() => sentTo = e);
                },
              ),
            ] else ...[
              const CircleAvatar(
                radius: 40,
                backgroundColor: kGreenLight,
                child: Icon(
                  Icons.mark_email_read_outlined,
                  color: kGreen,
                  size: 38,
                ),
              ),
              const SizedBox(height: 16),
              LText(
                'Reset link sent to ${maskEmail(sentTo!)}',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const LText(
                'Open the email (check Spam too), set a new password, then come back and log in.',
                textAlign: TextAlign.center,
                style: TextStyle(color: kMuted),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const LText('Back to login'),
              ),
            ],
          ],
        ),
      );
}
