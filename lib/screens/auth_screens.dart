import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_data.dart';
import '../core/app_ui.dart';
import '../widgets/app_widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = context.read<AuthProvider>();
      await auth.init();
      if (!mounted) return;
      final route = auth.isLoggedIn
          ? AppRoutes.home
          : auth.awaitingEmailVerification
              ? AppRoutes.verifyEmail
              : AppRoutes.login;
      Navigator.of(context).pushReplacementNamed(route);
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: AppColors.backgroundGradient),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppLogo(size: 82),
              SizedBox(height: 18),
              Text(
                AppConfig.appName,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 18),
              CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _loginController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _fadeAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _animationController.dispose();
    _loginController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final success = await auth.signIn(
      login: _loginController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    } else if (auth.awaitingEmailVerification) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.verifyEmail);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Connexion impossible')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        return LoadingOverlay(
          isLoading: auth.isLoading,
          message: 'Connexion en cours...',
          child: Scaffold(
            body: DecoratedBox(
              decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
              child: SafeArea(
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: MediaQuery.of(context).size.height - 48,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const AppLogo(size: 128),
                          const SizedBox(height: 22),
                          const Text(
                            'Bienvenue',
                            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Connectez-vous pour continuer',
                            style: TextStyle(
                              color: AppColors.textSecondary.withValues(alpha: 0.8),
                            ),
                          ),
                          const SizedBox(height: 28),
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  AppTextField(
                                    label: 'Login',
                                    hint: 'Votre email',
                                    controller: _loginController,
                                    validator: Validators.email,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    prefixIcon: Icons.person_outline_rounded,
                                  ),
                                  const SizedBox(height: 16),
                                  AppTextField(
                                    label: 'Mot de passe',
                                    hint: '••••••••',
                                    controller: _passwordController,
                                    validator: Validators.password,
                                    obscureText: true,
                                    textInputAction: TextInputAction.done,
                                    prefixIcon: Icons.lock_outline_rounded,
                                    onEditingComplete: _submit,
                                  ),
                                  const SizedBox(height: 24),
                                  GradientButton(
                                    text: 'Se connecter',
                                    icon: Icons.login_rounded,
                                    onPressed: _submit,
                                  ),
                                  const SizedBox(height: 18),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.of(context).pushNamed(AppRoutes.subscription);
                                    },
                                    child: const Text(
                                      'Pas encore de compte ? Créer un abonnement',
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
            ),
          ),
        );
      },
    );
  }
}

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final success = await auth.signUp(
      email: _emailController.text.trim(),
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.verifyEmail, (_) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Inscription impossible')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        return LoadingOverlay(
          isLoading: auth.isLoading,
          message: 'Création du compte...',
          child: Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(title: const Text('Abonnement')),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        children: [
                          AppTextField(
                            label: 'Email',
                            hint: 'votre@email.com',
                            controller: _emailController,
                            validator: Validators.email,
                            keyboardType: TextInputType.emailAddress,
                            prefixIcon: Icons.email_outlined,
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: 'Nom',
                            hint: 'Nom complet',
                            controller: _nameController,
                            validator: (value) => Validators.required(value, 'Le nom'),
                            prefixIcon: Icons.badge_outlined,
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: 'Téléphone',
                            hint: '+213...',
                            controller: _phoneController,
                            validator: Validators.phone,
                            keyboardType: TextInputType.phone,
                            prefixIcon: Icons.phone_outlined,
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: 'Mot de passe',
                            hint: 'Minimum 6 caractères',
                            controller: _passwordController,
                            validator: Validators.password,
                            obscureText: true,
                            prefixIcon: Icons.lock_outline_rounded,
                          ),
                          const SizedBox(height: 24),
                          GradientButton(
                            text: 'Créer le compte',
                            icon: Icons.person_add_alt_1_rounded,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class VerifyEmailScreen extends StatelessWidget {
  const VerifyEmailScreen({super.key});

  Future<void> _resend(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final sent = await auth.resendVerificationEmail();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          sent
              ? 'Email de confirmation renvoyé'
              : (auth.error ?? 'Impossible de renvoyer l\'email'),
        ),
      ),
    );
  }

  Future<void> _checkVerified(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final verified = await auth.checkEmailVerified();
    if (!context.mounted) return;
    if (verified) {
      Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Email non confirmé')),
      );
    }
  }

  Future<void> _signOut(BuildContext context) async {
    await context.read<AuthProvider>().signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final email = auth.currentUser?.email ?? '';
        return LoadingOverlay(
          isLoading: auth.isLoading,
          message: 'Vérification...',
          child: Scaffold(
            body: DecoratedBox(
              decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: auth.isLoading ? null : () => _signOut(context),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.mark_email_read_outlined, size: 72, color: AppColors.primary),
                      const SizedBox(height: 24),
                      const Text(
                        'Confirmez votre email',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        email.isEmpty
                            ? 'Un email de confirmation vous a été envoyé.'
                            : 'Nous avons envoyé un lien à :\n$email',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Un email FixTrack vous a été envoyé.\n(Vérifiez aussi les spams.)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 32),
                      GradientButton(
                        text: 'J\'ai confirmé — continuer',
                        icon: Icons.check_circle_outline_rounded,
                        onPressed: auth.isLoading ? null : () => _checkVerified(context),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: auth.isLoading ? null : () => _resend(context),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Renvoyer l\'email'),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

