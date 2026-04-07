import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'landing_page.dart';
import 'upload_page.dart';
import 'env_setup_page.dart';
import 'preprocessing_page.dart';
import 'testing_type_page.dart';
import 'dynamic_testing_page.dart';
import 'static_analysis_page.dart';
import 'issues_review_page.dart';
import 'report_page.dart';
import 'api_key_page.dart';
import '../services/api_service.dart';
import '../app_state.dart';
import '../theme.dart';

/// Public interface so child pages can navigate without exposing private state.
abstract class MainLayoutController {
  void navigateTo(int index);
  void setApiKeyValidated();
}

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  static MainLayoutController? of(BuildContext context) {
    return context.findAncestorStateOfType<_MainLayoutState>();
  }

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout>
    implements MainLayoutController {
  int _selectedIndex = 0;
  bool _apiKeyValidated = false;
  bool _apiKeyValidatpref = false;

  // Backend health state
  bool _backendOnline = false;
  Timer? _healthTimer;

  final List<String> _pageTitles = [
    'Home',
    'Upload Project',
    'Env Setup',
    'Preprocessing',
    'Test Type',
    'Dynamic Test',
    'Static Analysis',
    'Issues & Fixes',
    'Report',
  ];

  final List<IconData> _pageIcons = [
    Icons.home_outlined,
    Icons.upload_file_outlined,
    Icons.settings_applications_outlined,
    Icons.build_circle_outlined,
    Icons.category_outlined,
    Icons.electric_bolt_outlined,
    Icons.manage_search_outlined,
    Icons.bug_report_outlined,
    Icons.assessment_outlined,
  ];

  List<Widget> get _pages => [
    const LandingPage(),
    const UploadPage(),
    const EnvSetupPage(),
    const PreprocessingPage(),
    const TestingTypePage(),
    const DynamicTestingPage(),
    const StaticAnalysisPage(),
    const IssuesReviewPage(),
    const ReportPage(),
  ];

  @override
  void navigateTo(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  void setApiKeyValidated() {
    setState(() => _apiKeyValidated = true);
    SharedPreferences.getInstance().then((prefs) {
      prefs.setBool('apiKeyValidated', true);
    });
    AppState.apiKeyValidated = true;
  }

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      setState(() {
        _apiKeyValidatpref = prefs.getBool('apiKeyValidated') ?? false;
      });
    });
    // Check backend health immediately and then every 30 seconds
    _checkHealth();
    _healthTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _checkHealth(),
    );
  }

  @override
  void dispose() {
    _healthTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkHealth() async {
    try {
      await ApiService.healthCheck();
      if (mounted) setState(() => _backendOnline = true);
    } catch (_) {
      if (mounted) setState(() => _backendOnline = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show API key gate first
    if (!_apiKeyValidated && !AppState.apiKeyValidated && !_apiKeyValidatpref) {
      return const ApiKeyPage();
    }

    final isWide = MediaQuery.of(context).size.width > 800;

    final sidebarMenu = Container(
      width: isWide ? 250 : null,
      color: AppTheme.surface,
      child: Column(
        children: [
          // API Key indicator
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppTheme.success.withValues(alpha: 0.3),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.key, color: AppTheme.success, size: 14),
                SizedBox(width: 6),
                Text(
                  'API Key Active',
                  style: TextStyle(
                    color: AppTheme.success,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: ListView.builder(
              itemCount: _pageTitles.length,
              itemBuilder: (context, index) {
                final isSelected = _selectedIndex == index;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (index == 2) _sectionLabel('PIPELINE'),
                    if (index == 5) _sectionLabel('ANALYSIS'),
                    if (index == 8) _sectionLabel('OUTPUT'),
                    ListTile(
                      dense: true,
                      leading: Icon(
                        _pageIcons[index],
                        color: isSelected
                            ? AppTheme.primary
                            : AppTheme.textSecondary,
                        size: 20,
                      ),
                      title: Text(
                        _pageTitles[index],
                        style: TextStyle(
                          color: isSelected
                              ? AppTheme.primary
                              : AppTheme.textSecondary,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 14,
                        ),
                      ),
                      tileColor: isSelected
                          ? AppTheme.primary.withValues(alpha: 0.1)
                          : null,
                      onTap: () {
                        navigateTo(index);
                        if (!isWide) {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                  ],
                );
              },
            ),
          ),

          // Backend health indicator
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: (_backendOnline ? AppTheme.success : AppTheme.error)
                  .withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: (_backendOnline ? AppTheme.success : AppTheme.error)
                    .withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _backendOnline ? AppTheme.success : AppTheme.error,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _backendOnline ? 'Backend Online' : 'Backend Offline',
                    style: TextStyle(
                      color: _backendOnline ? AppTheme.success : AppTheme.error,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _checkHealth,
                  child: Icon(
                    Icons.refresh,
                    size: 14,
                    color: _backendOnline ? AppTheme.success : AppTheme.error,
                  ),
                ),
              ],
            ),
          ),

          // Reset session button
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  AppState.reset();
                  setState(() => _selectedIndex = 1);
                },
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text(
                  'New Project',
                  style: TextStyle(fontSize: 13),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  side: const BorderSide(color: AppTheme.border),
                  foregroundColor: AppTheme.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(
              Icons.shield_outlined,
              color: AppTheme.primary,
              size: 28,
            ),
            const SizedBox(width: 12),
            Text(
              'Inspectra AI',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
        actions: [
          // Settings / API key button
          IconButton(
            tooltip: 'Change API Key',
            icon: const Icon(Icons.key_outlined),
            onPressed: () {
              setState(() {
                _apiKeyValidated = false;
                _apiKeyValidatpref = false;
              });
              AppState.apiKeyValidated = false;
              SharedPreferences.getInstance().then((prefs) {
                prefs.setBool('apiKeyValidated', false);
              });
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: isWide ? null : Drawer(child: sidebarMenu),
      body: Row(
        children: [
          if (isWide) sidebarMenu,
          if (isWide)
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: AppTheme.border,
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, animation) =>
                  FadeTransition(opacity: animation, child: child),
              child: KeyedSubtree(
                key: ValueKey(_selectedIndex),
                child: _pages[_selectedIndex],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        label,
        style: const TextStyle(
          color: AppTheme.textSecondary,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
