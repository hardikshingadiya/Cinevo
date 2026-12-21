import 'package:cinevo/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../utils/app_colors.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController usernameEC = TextEditingController();
  final TextEditingController emailEC = TextEditingController();
  final TextEditingController passwordEC = TextEditingController();
  final AuthService _authService = AuthService();

  bool _isSignInMode = true;
  bool _obscurePassword = true;
  bool _isEmailLoading = false;
  bool _isGoogleLoading = false;
  String? _errorMessage;

  bool get _isBusy => _isEmailLoading || _isGoogleLoading;

  @override
  void dispose() {
    usernameEC.dispose();
    emailEC.dispose();
    passwordEC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: Stack(
        children: [
          // Subtle cinematic purple glow at the top
          Positioned(
            top: -90,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 280,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primary.withValues(alpha: 0.28),
                      AppColors.primarySoft.withValues(alpha: 0.12),
                      AppColors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 28,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Brand Header (aligned with HomeScreen AppBar)
                      Column(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.primary,
                                width: 1.2,
                              ),
                            ),
                            child: Icon(
                              Icons.play_arrow_rounded,
                              color: AppColors.primary,
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Cinevo',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 26,
                              fontFamily: 'Verdana',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),

                      // Mode Toggle: Sign In | Create Account
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildModeTab(
                                label: 'Sign In',
                                selected: _isSignInMode,
                                onTap: () => _switchMode(true),
                              ),
                            ),
                            Expanded(
                              child: _buildModeTab(
                                label: 'Create Account',
                                selected: !_isSignInMode,
                                onTap: () => _switchMode(false),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      if (!_isSignInMode) ...[
                        Text(
                          'Username',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontFamily: 'Verdana',
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: usernameEC,
                          enabled: !_isBusy,
                          maxLength: 30,
                          keyboardType: TextInputType.name,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => _clearError(),
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontFamily: 'Verdana',
                            fontSize: 14,
                          ),
                          decoration: _buildInputDecoration(
                            hintText: 'Choose a Username',
                            prefixIcon: Icons.person_outline_rounded,
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],

                      Text(
                        'Email Address',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontFamily: 'Verdana',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: emailEC,
                        enabled: !_isBusy,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => _clearError(),
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontFamily: 'Verdana',
                          fontSize: 14,
                        ),
                        decoration: _buildInputDecoration(
                          hintText: 'Enter Email Address',
                          prefixIcon: Icons.email_rounded,
                        ),
                      ),

                      const SizedBox(height: 18),

                      Text(
                        'Password',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontFamily: 'Verdana',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: passwordEC,
                        enabled: !_isBusy,
                        maxLength: 24,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => _clearError(),
                        onSubmitted: (_) => _handleEmailAuth(),
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontFamily: 'Verdana',
                          fontSize: 14,
                        ),
                        decoration: _buildInputDecoration(
                          hintText: 'Enter Password (min 8 chars)',
                          prefixIcon: Icons.lock_rounded,
                          suffixIcon: IconButton(
                            onPressed: _isBusy
                                ? null
                                : () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              color: AppColors.iconSecondary,
                              size: 20,
                            ),
                          ),
                        ),
                      ),

                      if (_errorMessage != null) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                color: AppColors.error,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontFamily: 'Verdana',
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 14),

                      // Primary Sign Up / Login Button
                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            disabledBackgroundColor:
                                AppColors.primary.withValues(alpha: 0.55),
                            foregroundColor: AppColors.onPrimary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _isBusy ? null : _handleEmailAuth,
                          child: _isEmailLoading
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: AppColors.onPrimary,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      _isSignInMode
                                          ? 'Sign In'
                                          : 'Create Account',
                                      style: TextStyle(
                                        color: AppColors.onPrimary,
                                        fontFamily: 'Verdana',
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 18,
                                    ),
                                  ],
                                ),
                        ),
                      ),

                      // Divider
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 22),
                        child: Row(
                          children: [
                            Expanded(
                              child: Divider(
                                color: AppColors.border,
                                thickness: 1,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'OR',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontFamily: 'Verdana',
                                  fontSize: 11,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Divider(
                                color: AppColors.border,
                                thickness: 1,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Option 2: Sign up with Google
                      SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.surfaceLight,
                            foregroundColor: AppColors.textPrimary,
                            side: BorderSide(
                              color: AppColors.border,
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _isBusy ? null : _handleGoogleAuth,
                          child: _isGoogleLoading
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: AppColors.textPrimary,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CustomPaint(
                                        painter: _GoogleLogoPainter(),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Continue with Google',
                                      style: TextStyle(
                                        color: AppColors.textPrimary,
                                        fontFamily: 'Verdana',
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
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

  InputDecoration _buildInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      filled: true,
      fillColor: AppColors.surfaceElevated,
      counterText: '',
      prefixIcon: Icon(prefixIcon, color: AppColors.iconPrimary, size: 20),
      suffixIcon: suffixIcon,
      hintText: hintText,
      hintStyle: TextStyle(
        color: AppColors.textSecondary,
        fontFamily: 'Verdana',
        fontSize: 13,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: AppColors.border,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(15),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: AppColors.primary,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(15),
      ),
    );
  }

  Widget _buildModeTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: _isBusy ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.background : AppColors.textSecondary,
            fontFamily: 'Verdana',
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _switchMode(bool signInMode) {
    if (_isSignInMode == signInMode) return;
    setState(() {
      _isSignInMode = signInMode;
      _errorMessage = null;
    });
  }

  void _clearError() {
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  bool _validateInputs() {
    final username = usernameEC.text.trim();
    final email = emailEC.text.trim();
    final password = passwordEC.text;

    if (!_isSignInMode && username.length < 2) {
      setState(
        () => _errorMessage = 'Please enter a username (min 2 characters).',
      );
      return false;
    }
    if (email.isEmpty || !email.isEmail) {
      setState(() => _errorMessage = 'Please enter a valid email address.');
      return false;
    }
    if (password.length < 8) {
      setState(() => _errorMessage = 'Password must be at least 8 characters.');
      return false;
    }
    return true;
  }

  Future<void> _handleEmailAuth() async {
    FocusScope.of(context).unfocus();
    if (!_validateInputs()) return;

    setState(() {
      _isEmailLoading = true;
      _errorMessage = null;
    });

    try {
      if (_isSignInMode) {
        await _authService.signInWithEmail(
          email: emailEC.text,
          password: passwordEC.text,
        );
      } else {
        await _authService.registerWithEmail(
          username: usernameEC.text,
          email: emailEC.text,
          password: passwordEC.text,
        );
      }
      _showWelcomeSnackbar(
        fallbackName: _isSignInMode ? null : usernameEC.text.trim(),
      );
      // AuthGate in main.dart transitions to HomeScreen on authStateChanges.
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) {
        setState(() => _isEmailLoading = false);
      }
    }
  }

  Future<void> _handleGoogleAuth() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isGoogleLoading = true;
      _errorMessage = null;
    });

    try {
      final credential = await _authService.signInWithGoogle();
      if (credential != null) {
        _showWelcomeSnackbar(
          fallbackName: credential.user?.displayName,
        );
      }
      // AuthGate in main.dart transitions to HomeScreen on authStateChanges.
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) {
        setState(() => _isGoogleLoading = false);
      }
    }
  }

  void _showWelcomeSnackbar({String? fallbackName}) {
    final currentName = (_authService.currentUser?.displayName ?? '').trim();
    final resolved = currentName.isNotEmpty
        ? currentName
        : (fallbackName ?? '').trim();
    final title = resolved.isNotEmpty ? 'Welcome, $resolved' : 'Welcome to Cinevo';

    if (Get.isSnackbarOpen) {
      Get.closeCurrentSnackbar();
    }
    Get.snackbar(
      title,
      'Ready to discover and review movies.',
      snackPosition: SnackPosition.TOP,
      backgroundColor: AppColors.surfaceElevated,
      colorText: AppColors.textPrimary,
      borderColor: AppColors.primary.withValues(alpha: 0.5),
      borderWidth: 1,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      borderRadius: 14,
      icon: Icon(
        Icons.waving_hand_rounded,
        color: AppColors.primary,
      ),
      duration: const Duration(seconds: 3),
    );
  }
}

/// Draws the multi-color Google "G" mark without external asset dependencies.
class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset center = Offset(w / 2, h / 2);
    final double radius = w * 0.42;
    final double strokeWidth = w * 0.18;

    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    // Blue arc (right)
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.45, 1.45, false, paint);

    // Green arc (bottom)
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 1.0, 1.25, false, paint);

    // Yellow arc (left)
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.25, 1.15, false, paint);

    // Red arc (top)
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, 3.4, 1.55, false, paint);

    // Blue horizontal bar
    final Paint barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        center.dx,
        center.dy - strokeWidth / 2,
        radius + strokeWidth / 2,
        strokeWidth,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
