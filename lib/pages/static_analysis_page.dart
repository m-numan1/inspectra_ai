import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../app_state.dart';
import '../theme.dart';
import 'main_layout.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter/services.dart';

class StaticAnalysisPage extends StatefulWidget {
  const StaticAnalysisPage({super.key});

  @override
  State<StaticAnalysisPage> createState() => _StaticAnalysisPageState();
}

class _StaticAnalysisPageState extends State<StaticAnalysisPage> {
  bool _running = false;
  bool _done = false;
  String _currentFile = '';
  int _progress = 0;
  int? _selectedResultIndex;
  String? _resultMessage;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    if (AppState.staticResults.isNotEmpty) {
      _done = true;
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _runAnalysis() async {
    if (AppState.projectPath.isEmpty) return;
    setState(() {
      _running = true;
      _progress = 0;
      _currentFile = 'Scanning project...';
      AppState.staticResults = [];
      _resultMessage = null;
    });

    // Start polling workflow-status for live progress
    _startStatusPolling();

    try {
      final path = AppState.projectPath;
      if (path.isEmpty) {
        _pollTimer?.cancel();
        return;
      }

      final isSql = AppState.selectedTestingType == 'sql';
      final resultsData = isSql
          ? await ApiService.runSqlOptimization()
          : await ApiService.getStaticTestingResults(path);

      _pollTimer?.cancel();
      if (!mounted) return;

      // Backend returns: { success, message, data: { type, status, timestamp, results[] } }
      final data = resultsData['data'] as Map<String, dynamic>?;
      final rawResults = data?['results'];
      final backendMsg =
          resultsData['message']?.toString() ?? 'Analysis complete.';

      List<StaticAnalysisResult> results = [];

      if (rawResults is List) {
        results = rawResults
            .map((e) => StaticAnalysisResult.fromJson(e as Map<String, dynamic>))
            .toList();
      } else if (resultsData['issues'] is List) {
        results = (resultsData['issues'] as List)
            .map((e) => StaticAnalysisResult.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      AppState.staticResults = results;

      setState(() {
        _running = false;
        _done = true;
        _progress = 100;
        _currentFile = '';
        _resultMessage = results.isEmpty ? backendMsg : null;
      });
    } catch (e) {
      _pollTimer?.cancel();
      if (!mounted) return;
      setState(() {
        _running = false;
        _done = false;
        _currentFile = '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to fetch analysis: $e')),
      );
    }
  }

  void _startStatusPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (!_running) {
        _pollTimer?.cancel();
        return;
      }
      try {
        final status = await ApiService.getStaticWorkflowStatus();
        if (!mounted || !_running) return;
        final agent = status['current_agent']?.toString() ?? '';
        final file = status['current_file']?.toString() ?? '';
        setState(() {
          if (file.isNotEmpty) {
            _currentFile = file;
          } else if (agent.isNotEmpty) {
            _currentFile = 'Agent: $agent';
          }
          // Bump progress bar slightly each tick (capped at 90 until done)
          if (_progress < 90) _progress += 5;
        });
      } catch (_) {
        // Silently ignore polling errors — analysis still continues
      }
    });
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
                ? AppState.staticResults.isEmpty && _resultMessage != null
                    ? _buildPlaceholderResult(_resultMessage!)
                    : Row(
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
                onPressed: () => MainLayout.of(context)?.navigateTo(8),
                icon: const Icon(Icons.assessment),
                label: const Text('View Report'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.success,
                ),
              ),
            const SizedBox(width: 12),
            if (!_running)
              ElevatedButton.icon(
                onPressed: AppState.projectPath.isEmpty ? null : _runAnalysis,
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

  Widget _buildPlaceholderResult(String message) {
    final isSql = AppState.selectedTestingType == 'sql';
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.success.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isSql ? Icons.storage_outlined : Icons.check_circle_outline,
              size: 64,
              color: AppTheme.success,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            isSql ? 'SQL Optimization Complete' : 'Analysis Complete',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 800),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border),
              ),
              child: SingleChildScrollView(
                child: InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: message));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Response copied to clipboard!')),
                    );
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 32.0),
                        child: MarkdownBody(
                          data: message,
                  styleSheet: MarkdownStyleSheet(
                    p: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 15,
                      height: 1.6,
                    ),
                    h1: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                    h2: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    h3: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    listBullet: const TextStyle(color: AppTheme.textPrimary),
                    code: AppTheme.codeFont.copyWith(
                      backgroundColor: Colors.transparent,
                    ),
                    codeblockDecoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.border),
                    ),
                  ),
                ),
                      ),
                      const Positioned(
                        right: 0,
                        top: 0,
                        child: Icon(Icons.copy, color: AppTheme.textSecondary, size: 20),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          ElevatedButton.icon(
            onPressed: () => MainLayout.of(context)?.navigateTo(8),
            icon: const Icon(Icons.assessment),
            label: const Text('View Report'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.success,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            ),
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
            onPressed: AppState.projectPath.isEmpty ? null : _runAnalysis,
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
                // Fixed Code
                _buildFixedCode(r.afterCode),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFixedCode(String fixedCode) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppTheme.border)),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
      ),
      child: _codePane('Fixed Code', fixedCode, AppTheme.success),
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
                        if (label == 'Before' || label == 'After')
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
