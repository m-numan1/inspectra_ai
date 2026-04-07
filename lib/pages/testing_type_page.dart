import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme.dart';
import 'main_layout.dart';

class TestingTypePage extends StatefulWidget {
  const TestingTypePage({super.key});

  @override
  State<TestingTypePage> createState() => _TestingTypePageState();
}

class _TestingTypePageState extends State<TestingTypePage> {
  String? _selected;

  final List<Map<String, dynamic>> _options = [
    {
      'id': 'static',
      'icon': Icons.manage_search_outlined,
      'title': 'Static Code Analysis',
      'subtitle': 'Analyze code quality without running it.',
      'description':
          'Detect bugs, security vulnerabilities, code smells, and anti-patterns. AI generates patches and explains each issue in detail.',
      'badge': 'Recommended',
      'badgeColor': AppTheme.success,
      'features': [
        'Bug Detection',
        'Security Audit',
        'Code Smell',
        'Auto-Fix Patches',
      ],
    },
    {
      'id': 'dynamic',
      'icon': Icons.electric_bolt_outlined,
      'title': 'Dynamic Testing',
      'subtitle': 'Execute and observe code behavior at runtime.',
      'description':
          'An AI agent runs your project, generates inputs, monitors for runtime exceptions, and captures unexpected behavior.',
      'badge': 'AI Agent',
      'badgeColor': AppTheme.primary,
      'features': [
        'Runtime Analysis',
        'Input Fuzzing',
        'Exception Capture',
        'Coverage Report',
      ],
    },
    {
      'id': 'sql',
      'icon': Icons.table_chart_outlined,
      'title': 'SQL Query Optimization',
      'subtitle': 'Detect and rewrite slow or unsafe SQL queries.',
      'description':
          'Scan your codebase for SQL queries and let AI identify N+1 issues, missing indexes, unsafe patterns, and generate optimized rewrites.',
      'badge': 'Database',
      'badgeColor': AppTheme.warning,
      'features': [
        'N+1 Detection',
        'Index Suggestions',
        'SQL Injection Audit',
        'Query Rewrite',
      ],
    },
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text(
            'Choose Analysis Type',
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Select how you want Inspectra AI to analyze your project.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 48),
          Wrap(
            spacing: 24,
            runSpacing: 24,
            alignment: WrapAlignment.center,
            children: _options.map((opt) => _buildOptionCard(opt)).toList(),
          ),
          const SizedBox(height: 48),
          SizedBox(
            width: 260,
            height: 54,
            child: ElevatedButton(
              onPressed: _selected == null ? null : _proceed,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                disabledBackgroundColor: AppTheme.border,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                _selected == null ? 'Select a type above' : 'Start Analysis →',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _proceed() {
    AppState.selectedTestingType = _selected;
    if (_selected == 'static') {
      MainLayout.of(context)?.navigateTo(6); // Static Analysis
    } else if (_selected == 'dynamic') {
      MainLayout.of(context)?.navigateTo(5); // Dynamic Testing
    } else {
      MainLayout.of(context)?.navigateTo(6); // SQL → use Static for now
    }
  }

  Widget _buildOptionCard(Map<String, dynamic> opt) {
    final isSelected = _selected == opt['id'];
    return GestureDetector(
      onTap: () => setState(() => _selected = opt['id'] as String),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 300,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primary.withValues(alpha: 0.12)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.primary : AppTheme.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.2),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (opt['badgeColor'] as Color).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    opt['icon'] as IconData,
                    color: opt['badgeColor'] as Color,
                    size: 24,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: (opt['badgeColor'] as Color).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: (opt['badgeColor'] as Color).withValues(
                        alpha: 0.4,
                      ),
                    ),
                  ),
                  child: Text(
                    opt['badge'] as String,
                    style: TextStyle(
                      color: opt['badgeColor'] as Color,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isSelected) ...[
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.check_circle,
                    color: AppTheme.primary,
                    size: 20,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),
            Text(
              opt['title'] as String,
              style: TextStyle(
                color: isSelected ? AppTheme.primary : Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              opt['subtitle'] as String,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              opt['description'] as String,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                height: 1.5,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: (opt['features'] as List<String>)
                  .map(
                    (f) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Text(
                        f,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
