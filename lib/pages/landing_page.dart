import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:file_picker/file_picker.dart';
import '../theme.dart';
import '../app_state.dart';
import 'main_layout.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _gradientController;
  late Animation<Alignment> _topAlignmentAnimation;
  late Animation<Alignment> _bottomAlignmentAnimation;

  @override
  void initState() {
    super.initState();
    _gradientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat(reverse: true);

    _topAlignmentAnimation = TweenSequence<Alignment>([
      TweenSequenceItem(
        tween: AlignmentTween(
          begin: Alignment.topLeft,
          end: Alignment.topRight,
        ),
        weight: 1,
      ),
    ]).animate(_gradientController);

    _bottomAlignmentAnimation = TweenSequence<Alignment>([
      TweenSequenceItem(
        tween: AlignmentTween(
          begin: Alignment.bottomRight,
          end: Alignment.bottomLeft,
        ),
        weight: 1,
      ),
    ]).animate(_gradientController);
  }

  @override
  void dispose() {
    _gradientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hero Section
          AnimatedBuilder(
            animation: _gradientController,
            builder: (context, child) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 80,
                  horizontal: 24,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.background,
                      const Color(
                        0xFF1E3A8A,
                      ).withValues(alpha: 0.5), // Dark blue base
                      AppTheme.primary.withValues(alpha: 0.2),
                      AppTheme.background,
                    ],
                    begin: _topAlignmentAnimation.value,
                    end: _bottomAlignmentAnimation.value,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'AI-Powered Code Testing & Analysis',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.displayMedium
                          ?.copyWith(
                            color: Colors.white,
                            fontSize: 48,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                          ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: Text(
                        'Upload any project — Python, JavaScript, Java and more. Let AI detect bugs, fix issues, and generate tests automatically.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontSize: 18,
                          color: AppTheme.textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 48),
                    Wrap(
                      spacing: 24,
                      runSpacing: 24,
                      alignment: WrapAlignment.center,
                      children: [
                        _buildCTACard(
                          title: 'Upload Local Project',
                          icon: Icons.folder_open_outlined,
                          color: AppTheme.primary,
                          inputHint: 'Path: e.g. /home/project',
                          onPressed: () async {
                            final nav = MainLayout.of(context);
                            final result = await FilePicker.platform
                                .getDirectoryPath();
                            if (result != null) {
                              AppState.selectedUploadPath = result;
                              nav?.navigateTo(1);
                            }
                          },
                        ),
                        _buildCTACard(
                          title: 'Import from GitHub',
                          icon: FontAwesomeIcons.github,
                          color: Colors.white,
                          inputHint: 'https://github.com/user/repo',
                          onPressed: () {
                            MainLayout.of(context)?.navigateTo(1);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),

          // Languages Strip
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppTheme.border),
                bottom: BorderSide(color: AppTheme.border),
              ),
              color: AppTheme.surface,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(width: 48),
                  Text(
                    'SUPPORTED LANGUAGES:',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      letterSpacing: 1.2,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 24),
                  _buildLang('Python 🐍'),
                  _buildLang('JavaScript / TS 🟨'),
                  _buildLang('Java ☕'),
                  _buildLang('C++ ⚙️'),
                  _buildLang('Go 🐹'),
                  _buildLang('Rust 🦀'),
                  const SizedBox(width: 48),
                ],
              ),
            ),
          ),

          // Features Section
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 48),
            child: Column(
              children: [
                Text(
                  'Everything you need for perfect code',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 48),
                Wrap(
                  spacing: 24,
                  runSpacing: 24,
                  alignment: WrapAlignment.center,
                  children: [
                    _buildFeatureCard(
                      Icons.bug_report_outlined,
                      'Bug Detection',
                      'Automatically identify security flaws, logic errors, and anti-patterns.',
                    ),
                    _buildFeatureCard(
                      Icons.auto_fix_high_outlined,
                      'Auto Fix',
                      'Get perfectly contextualized, one-click solutions to resolve your bugs.',
                    ),
                    _buildFeatureCard(
                      Icons.science_outlined,
                      'Test Generation',
                      'Generate comprehensive unit and integration tests instantly.',
                    ),
                    _buildFeatureCard(
                      Icons.pie_chart_outline,
                      'Coverage Report',
                      'Detailed architectural insights and health scores for your codebase.',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCTACard({
    required String title,
    required IconData icon,
    required Color color,
    required String inputHint,
    required VoidCallback onPressed,
  }) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          TextField(
            style: AppTheme.codeFont,
            decoration: InputDecoration(
              hintText: inputHint,
              hintStyle: AppTheme.codeFont.copyWith(
                color: AppTheme.textSecondary,
              ),
              filled: true,
              fillColor: AppTheme.background,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.primary),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onPressed,
              child: const Text('Start Analysis'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLang(String name) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Text(
        name,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _buildFeatureCard(IconData icon, String title, String description) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 250),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.primary, size: 28),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: const TextStyle(color: AppTheme.textSecondary, height: 1.5),
          ),
        ],
      ),
    );
  }
}
