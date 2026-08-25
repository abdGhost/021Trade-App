import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../shell/presentation/app_shell_page.dart';
import '../application/auth_controller.dart';
import 'login_page.dart';
import 'widgets/auth_background.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  static const route = '/register';

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  var _accepted = true;
  var _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.chrome,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(24, 32, 24, 0),
                        child: _AuthBrandHeader(),
                      ),
                      const Spacer(),
                      BottomAuthCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Create Account',
                              style: TextStyle(
                                color: AppColors.text,
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Start with a simulated wallet and live mock prices.',
                              style: TextStyle(
                                  color: AppColors.muted, height: 1.4),
                            ),
                            const SizedBox(height: 32),
                            AuthTextField(
                              controller: _nameController,
                              label: 'Full Name',
                              hint: 'Enter full name',
                            ),
                            const SizedBox(height: 16),
                            AuthTextField(
                              controller: _emailController,
                              label: 'Email',
                              hint: 'Enter email',
                              keyboardType: TextInputType.emailAddress,
                            ),
                            const SizedBox(height: 16),
                            AuthTextField(
                              controller: _passwordController,
                              label: 'Password',
                              hint: 'Enter password',
                              obscureText: true,
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Checkbox(
                                  value: _accepted,
                                  onChanged: (value) {
                                    setState(() {
                                      _accepted = value ?? false;
                                      _error = null;
                                    });
                                  },
                                  activeColor: AppColors.primary,
                                  visualDensity: VisualDensity.compact,
                                ),
                                const Expanded(
                                  child: Text(
                                    'I agree to the terms for paper trading.',
                                    style: TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                _error!,
                                style: const TextStyle(
                                    color: AppColors.red, fontSize: 12),
                              ),
                            ],
                            const SizedBox(height: 18),
                            AuthPrimaryButton(
                              label: 'Create Account',
                              loading: _loading,
                              onPressed: _loading ? null : _register,
                            ),
                            const SizedBox(height: 24),
                            AuthLinkRow(
                              text: 'Already have an account?',
                              actionText: 'Log In',
                              onTap: () => context.go(LoginPage.route),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _register() async {
    if (!_accepted) {
      setState(() => _error = 'Accept terms to continue');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    final error = await ref.read(authControllerProvider.notifier).register(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
    });
    if (error == null) context.go(AppShellPage.route);
  }
}

class _AuthBrandHeader extends StatelessWidget {
  const _AuthBrandHeader();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        _BrandMark(size: 34),
        SizedBox(width: 10),
        Text(
          '021 Trade',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.show_chart_rounded,
      color: AppColors.primary,
      size: size,
    );
  }
}
