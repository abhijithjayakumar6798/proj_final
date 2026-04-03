import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'package:provider/provider.dart';
import '../services/reward_state.dart';
import 'main_shell.dart';

class AuthScreen extends StatefulWidget {
  final bool startOnSignUp;
  const AuthScreen({super.key, this.startOnSignUp = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _auth = AuthService();

  final _loginEmailCtrl     = TextEditingController();
  final _loginPasswordCtrl  = TextEditingController();
  final _signupNameCtrl     = TextEditingController();
  final _signupEmailCtrl    = TextEditingController();
  final _signupPasswordCtrl = TextEditingController();

  bool _loading       = false;
  String? _error;
  String? _success;
  bool _obscureLogin  = true;
  bool _obscureSignup = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.startOnSignUp ? 1 : 0,
    );
    _tabController.addListener(() => setState(() { _error = null; _success = null; }));
  }

  @override
  void dispose() {
    _tabController.dispose();
    _loginEmailCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _signupNameCtrl.dispose();
    _signupEmailCtrl.dispose();
    _signupPasswordCtrl.dispose();
    super.dispose();
  }

  void _goToDashboard() {
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, __, ___) => const MainShell(),
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 500),
    ));
  }

  bool _validEmail(String e) =>
      RegExp(r'^[\w.-]+@[\w.-]+\.[a-zA-Z]{2,}$').hasMatch(e);

  Future<void> _login() async {
    final email    = _loginEmailCtrl.text.trim();
    final password = _loginPasswordCtrl.text;
    if (!_validEmail(email)) { setState(() => _error = 'Enter a valid email address.'); return; }
    if (password.length < 6) { setState(() => _error = 'Password must be at least 6 characters.'); return; }
    setState(() { _loading = true; _error = null; });
    try {
      await _auth.signInWithEmail(email, password);
      if (mounted) {
        final fs = FirestoreService();
        await fs.createProfileIfNotExists(
          _auth.getDisplayName(), _auth.getEmail());
        await context.read<RewardState>().load();
        _goToDashboard();
      }
    } on Exception catch (e) {
      String msg = e.toString().replaceAll('Exception: ', '');
      // Extract Firebase error code if present
      final codeMatch = RegExp(r'\[([^\]]+)\]').firstMatch(msg);
      final code = codeMatch != null ? codeMatch.group(1) ?? msg : msg;
      setState(() => _error = _auth.friendlyError(code));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signup() async {
    final name     = _signupNameCtrl.text.trim();
    final email    = _signupEmailCtrl.text.trim();
    final password = _signupPasswordCtrl.text;
    if (name.isEmpty)        { setState(() => _error = 'Enter your full name.'); return; }
    if (!_validEmail(email)) { setState(() => _error = 'Enter a valid email address.'); return; }
    if (password.length < 6) { setState(() => _error = 'Password must be at least 6 characters.'); return; }
    setState(() { _loading = true; _error = null; _success = null; });
    try {
      await _auth.signUpWithEmail(email, password, name);
      setState(() {
        _loading = false;
        _success = 'Account created! Check your inbox to verify your email, then log in.';
      });
      _tabController.animateTo(0);
    } on Exception catch (e) {
      String msg = e.toString().replaceAll('Exception: ', '');
      final codeMatch = RegExp(r'\[([^\]]+)\]').firstMatch(msg);
      final code = codeMatch != null ? codeMatch.group(1) ?? msg : msg;
      setState(() { _error = _auth.friendlyError(code); _loading = false; });
    }
  }

  void _showForgotPassword() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: kGrey900,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withOpacity(0.08)),
        ),
        title: Text('Reset password',
            style: GoogleFonts.playfairDisplay(
                color: Colors.white, fontWeight: FontWeight.w700)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Enter your email and we will send a reset link.',
              style: GoogleFonts.dmSans(
                  color: Colors.white.withOpacity(0.45), fontSize: 13)),
          const SizedBox(height: 16),
          _QTextField(controller: ctrl, hint: 'Email address',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: GoogleFonts.dmSans(color: Colors.white.withOpacity(0.35))),
          ),
          TextButton(
            onPressed: () async {
              await _auth.resetPassword(ctrl.text.trim());
              if (mounted) {
                Navigator.pop(context);
                setState(() => _success = 'Password reset email sent. Check your inbox.');
              }
            },
            child: Text('Send',
                style: GoogleFonts.dmSans(
                    color: kAccentPurpleLight, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLogo()
                  .animate()
                  .fadeIn(duration: 400.ms)
                  .slideY(begin: -0.1, end: 0),

              const SizedBox(height: 40),

              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  decoration: BoxDecoration(
                    color: kGrey900,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withOpacity(0.07)),
                    boxShadow: [
                      BoxShadow(
                        color: kAccentPurple.withOpacity(0.12),
                        blurRadius: 60,
                        offset: const Offset(0, 24),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      _buildTabBar(),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        child: SizedBox(
                          height: _tabController.index == 0 ? 440 : 510,
                          child: TabBarView(
                            controller: _tabController,
                            children: [_buildLoginTab(), _buildSignupTab()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ).animate(delay: 200.ms).fadeIn(duration: 500.ms).slideY(begin: 0.08, end: 0),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Text(
      'Questify',
      style: GoogleFonts.playfairDisplay(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        color: Colors.white,
        letterSpacing: -0.5,
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.06))),
      ),
      child: TabBar(
        controller: _tabController,
        indicatorColor: kAccentPurple,
        indicatorWeight: 2,
        labelStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14),
        unselectedLabelStyle:
            GoogleFonts.dmSans(fontWeight: FontWeight.w500, fontSize: 14),
        labelColor: kAccentPurpleLight,
        unselectedLabelColor: Colors.white.withOpacity(0.3),
        tabs: const [Tab(text: 'Log In'), Tab(text: 'Sign Up')],
      ),
    );
  }

  Widget _buildLoginTab() {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _QTextField(
            controller: _loginEmailCtrl,
            hint: 'Email address',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 12),
          _QTextField(
            controller: _loginPasswordCtrl,
            hint: 'Password',
            icon: Icons.lock_outline_rounded,
            obscure: _obscureLogin,
            toggleObscure: () =>
                setState(() => _obscureLogin = !_obscureLogin),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: _showForgotPassword,
              child: Text('Forgot password?',
                  style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.3))),
            ),
          ),
          if (_error   != null) _buildMsg(_error!,   isError: true),
          if (_success != null) _buildMsg(_success!, isError: false),
          const SizedBox(height: 20),
          _PrimaryButton(label: 'Log In', loading: _loading, onTap: _login),
        ],
      ),
    );
  }

  Widget _buildSignupTab() {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _QTextField(
            controller: _signupNameCtrl,
            hint: 'Full name',
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 12),
          _QTextField(
            controller: _signupEmailCtrl,
            hint: 'Email address',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 12),
          _QTextField(
            controller: _signupPasswordCtrl,
            hint: 'Create a password (min 6 chars)',
            icon: Icons.lock_outline_rounded,
            obscure: _obscureSignup,
            toggleObscure: () =>
                setState(() => _obscureSignup = !_obscureSignup),
          ),
          if (_error   != null) _buildMsg(_error!,   isError: true),
          if (_success != null) _buildMsg(_success!, isError: false),
          const SizedBox(height: 20),
          _PrimaryButton(
              label: 'Create Account', loading: _loading, onTap: _signup),
          const SizedBox(height: 14),
          Center(
            child: Text(
              'A verification email will be sent before you can log in.',
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                  fontSize: 11, color: Colors.white.withOpacity(0.22)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMsg(String msg, {required bool isError}) {
    final color = isError ? const Color(0xFFF87171) : const Color(0xFF4ADE80);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.07),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: color, size: 15,
          ),
          const SizedBox(width: 8),
          Expanded(
              child: Text(msg,
                  style: GoogleFonts.dmSans(fontSize: 13, color: color))),
        ]),
      ),
    );
  }
}

// ── Shared sub-widgets ────────────────────────────────────────────────────────

class _QTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final VoidCallback? toggleObscure;
  final TextInputType? keyboardType;

  const _QTextField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.toggleObscure,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      style: GoogleFonts.dmSans(fontSize: 14, color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon:
            Icon(icon, size: 18, color: Colors.white.withOpacity(0.28)),
        suffixIcon: toggleObscure != null
            ? GestureDetector(
                onTap: toggleObscure,
                child: Icon(
                  obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 18,
                  color: Colors.white.withOpacity(0.28),
                ),
              )
            : null,
      ),
    );
  }
}

class _PrimaryButton extends StatefulWidget {
  final String label;
  final bool loading;
  final VoidCallback onTap;
  const _PrimaryButton(
      {required this.label, required this.loading, required this.onTap});

  @override
  State<_PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<_PrimaryButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.loading ? null : widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 50,
          decoration: BoxDecoration(
            color: _hovered ? kAccentPurple : kAccentPurple.withOpacity(0.88),
            borderRadius: BorderRadius.circular(12),
            boxShadow: _hovered
                ? [BoxShadow(
                    color: kAccentPurple.withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 6))]
                : [],
          ),
          child: Center(
            child: widget.loading
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : Text(widget.label,
                    style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white)),
          ),
        ),
      ),
    );
  }
}