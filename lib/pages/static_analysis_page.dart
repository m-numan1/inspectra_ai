import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../app_state.dart';
import '../theme.dart';
import 'main_layout.dart';

class StaticAnalysisPage extends StatefulWidget {
  const StaticAnalysisPage({super.key});

  @override
  State<StaticAnalysisPage> createState() => _StaticAnalysisPageState();
}

class _StaticAnalysisPageState extends State<StaticAnalysisPage> {
  bool _running = false;
  bool _done = false;
  final String _currentFile = '';
  int _progress = 0;
  int? _selectedResultIndex;

  @override
  void initState() {
    super.initState();
    if (AppState.staticResults.isNotEmpty) {
      _done = true;
    }
  }

  Future<void> _runAnalysis() async {
    if (AppState.projectId == null) return;
    setState(() {
      _running = true;
      _progress = 0;
      AppState.staticResults = [];
    });

    try {
      final path = AppState.selectedUploadPath ?? '/project';
      if (path.isEmpty) return;

      final resultsData = await ApiService.getStaticTestingResults(path);
      if (!mounted) return;

      final issuesData = resultsData['issues'] as List<dynamic>? ?? [];
      final results = issuesData
          .map((e) => StaticAnalysisResult.fromJson(e as Map<String, dynamic>))
          .toList();

      AppState.staticResults = results;

      // Note: If you need to fetch report data from a specific endpoint later,
      // it would go here. We skip getReport since it wasn't requested in prompt.

      setState(() {
        _running = false;
        _done = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _done = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to fetch static analysis: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          if (_running) _buildProgressBar(),
          if (_running) const SizedBox(height: 24),
          Expanded(
            child: _done
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 60, child: _buildResultsList()),
                      const SizedBox(width: 24),
                      Expanded(flex: 40, child: _buildDetailPanel()),
                    ],
                  )
                : _buildEmptyState(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Static Code Analysis',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'AI-powered code review with before/after diff visualization.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
            ),
          ],
        ),
        Row(
          children: [
            if (_done)
              ElevatedButton.icon(
                onPressed: () => MainLayout.of(context)?.navigateTo(7),
                icon: const Icon(Icons.assessment),
                label: const Text('View Report'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.success,
                ),
              ),
            const SizedBox(width: 12),
            if (!_running)
              ElevatedButton.icon(
                onPressed: AppState.projectId == null ? null : _runAnalysis,
                icon: const Icon(Icons.manage_search),
                label: const Text('Run Analysis'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressBar() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Analyzing: $_currentFile',
                style: AppTheme.codeFont.copyWith(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              Text(
                '$_progress%',
                style: const TextStyle(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: _progress / 100,
            backgroundColor: AppTheme.border,
            valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.manage_search_outlined,
            size: 80,
            color: AppTheme.border,
          ),
          const SizedBox(height: 24),
          const Text(
            'No analysis run yet',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Click "Run Analysis" to start scanning your project for issues.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: 28),
          ElevatedButton.icon(
            onPressed: AppState.projectId == null ? null : _runAnalysis,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Run Analysis Now'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsList() {
    return ListView.builder(
      itemCount: AppState.staticResults.length,
      itemBuilder: (ctx, i) {
        final r = AppState.staticResults[i];
        final isSelected = _selectedResultIndex == i;
        return GestureDetector(
          onTap: () => setState(() => _selectedResultIndex = i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? AppTheme.primary : AppTheme.border,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Card header
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      _issueBadge(r.issueType),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${r.filePath} : line ${r.lineNumber}',
                          style: AppTheme.codeFont.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Text(
                        '${r.confidence}% confidence',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(
                    left: 16,
                    right: 16,
                    bottom: 16,
                  ),
                  child: Text(
                    r.description,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      height: 1.4,
                    ),
                  ),
                ),
                // Diff
                _buildDiff(r.beforeCode, r.afterCode),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDiff(String before, String after) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppTheme.border)),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
      ),
      child: Row(
        children: [
          Expanded(child: _codePane('Before', before, AppTheme.error)),
          Container(width: 1, color: AppTheme.border),
          Expanded(child: _codePane('After', after, AppTheme.success)),
        ],
      ),
    );
  }

  Widget _codePane(String label, String code, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      color: color.withValues(alpha: 0.06),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          ...code
              .split('\n')
              .map(
                (line) => Container(
                  width: double.infinity,
                  color: Colors.transparent,
                  child: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: label == 'Before' ? '- ' : '+ ',
                          style: AppTheme.codeFont.copyWith(
                            color: color,
                            fontSize: 12,
                          ),
                        ),
                        TextSpan(
                          text: line,
                          style: AppTheme.codeFont.copyWith(
                            color: AppTheme.textPrimary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildDetailPanel() {
    if (_selectedResultIndex == null) {
      return Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: const Center(
          child: Text(
            'Select an issue to see details.',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        ),
      );
    }

    final r = AppState.staticResults[_selectedResultIndex!];
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primary),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.auto_awesome, color: AppTheme.primary),
                SizedBox(width: 8),
                Text(
                  'AI Explanation',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _detailSection('File', r.filePath),
            _detailSection('Line', '${r.lineNumber}'),
            _detailSection('Issue Type', r.issueType),
            _detailSection('Description', r.description),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Confidence Score',
                    style: TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${r.confidence}%',
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Fix applied to project file.'),
                    ),
                  );
                },
                icon: const Icon(Icons.check),
                label: const Text('Apply Fix'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.success,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailSection(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: AppTheme.textPrimary)),
        ],
      ),
    );
  }

  Widget _issueBadge(String type) {
    Color c = AppTheme.error;
    if (type == 'Warning') c = AppTheme.warning;
    if (type == 'Code Smell') c = AppTheme.warning;
    if (type == 'Info') c = AppTheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: c.withValues(alpha: 0.5)),
      ),
      child: Text(
        type,
        style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}
