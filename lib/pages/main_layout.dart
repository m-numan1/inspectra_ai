import 'package:flutter/material.dart';

import 'landing_page.dart';
import 'upload_page.dart';
import 'analysis_progress_page.dart';
import 'issues_review_page.dart';
import 'test_generation_page.dart';
import 'report_page.dart';
import '../theme.dart';

/// Public interface so child pages can navigate without exposing private state.
abstract class MainLayoutController {
  void navigateTo(int index);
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

  final List<Widget> _pages = [
    const LandingPage(),
    const UploadPage(),
    const AnalysisProgressPage(),
    const IssuesReviewPage(),
    const TestGenerationPage(),
    const ReportPage(),
  ];

  final List<String> _pageTitles = [
    'Home',
    'Upload Project',
    'Analysis',
    'Issues',
    'Tests',
    'Report',
  ];

  final List<IconData> _pageIcons = [
    Icons.home_outlined,
    Icons.upload_file_outlined,
    Icons.analytics_outlined,
    Icons.bug_report_outlined,
    Icons.science_outlined,
    Icons.assessment_outlined,
  ];

  @override
  void navigateTo(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 800;

    final sidebarMenu = Container(
      width: isWide ? 250 : null,
      color: AppTheme.surface,
      child: ListView.builder(
        itemCount: _pages.length,
        itemBuilder: (context, index) {
          final isSelected = _selectedIndex == index;
          return ListTile(
            leading: Icon(
              _pageIcons[index],
              color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
            ),
            title: Text(
              _pageTitles[index],
              style: TextStyle(
                color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            tileColor: isSelected
                ? AppTheme.primary.withValues(alpha: 0.1)
                : null,
            onTap: () {
              navigateTo(index);
              if (!isWide) {
                Navigator.of(context).pop(); // close drawer
              }
            },
          );
        },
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
              'Inspectra Ai',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {},
          ),
          const SizedBox(width: 16),
        ],
      ),
      drawer: isWide ? null : Drawer(child: sidebarMenu),
      body: Row(
        children: [
          // Sidebar Nav (only on wide screens)
          if (isWide) sidebarMenu,
          if (isWide)
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: AppTheme.border,
            ),
          // Main Content
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) {
                return FadeTransition(opacity: animation, child: child);
              },
              child: _pages[_selectedIndex],
            ),
          ),
        ],
      ),
    );
  }
}
