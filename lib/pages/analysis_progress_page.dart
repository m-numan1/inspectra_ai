import 'dart:async';
import 'package:flutter/material.dart';
import '../theme.dart';

class AnalysisProgressPage extends StatefulWidget {
  const AnalysisProgressPage({super.key});

  @override
  State<AnalysisProgressPage> createState() => _AnalysisProgressPageState();
}

class _AnalysisProgressPageState extends State<AnalysisProgressPage> {
  int _currentStep = 1; // 0: Upload, 1: Scan, 2: Detect, etc.
  double _progress = 0.0;
  final List<String> _logs = [];
  Timer? _timer;
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _mockLogs = [
    {'time': 500, 'msg': '> Scanning project structure...'},
    {'time': 1200, 'msg': '> Detected: Python 3.11 environment'},
    {'time': 2000, 'msg': '> Analyzing main.py — 2 issues found'},
    {'time': 2800, 'msg': '> Running LLM analysis on utils/helper.py...'},
    {
      'time': 4000,
      'msg': '> Fix generated for NullPointerException on line 47',
    },
    {'time': 4800, 'msg': '> Checking coverage...'},
    {'time': 5500, 'msg': '> Tests generated for module: database.py'},
    {'time': 6000, 'msg': '> Finalizing report...'},
  ];

  @override
  void initState() {
    super.initState();
    _startMockAnalysis();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _startMockAnalysis() {
    int elapsed = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      elapsed += 100;

      // Update progress
      setState(() {
        if (_progress < 1.0) {
          _progress += 0.015;
          if (_progress > 1.0) _progress = 1.0;
        }

        // Update steps based on progress
        if (_progress > 0.2 && _currentStep < 2) _currentStep = 2;
        if (_progress > 0.5 && _currentStep < 3) _currentStep = 3;
        if (_progress > 0.7 && _currentStep < 4) _currentStep = 4;
        if (_progress >= 1.0 && _currentStep < 5) _currentStep = 5;
      });

      // Add logs
      for (var log in _mockLogs) {
        if (log['time'] == elapsed) {
          setState(() {
            _logs.add(log['msg']);
          });
          _scrollToBottom();
        }
      }

      if (elapsed >= 6500) {
        timer.cancel();
      }
    });
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 50,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepper(),
          const SizedBox(height: 32),
          Expanded(
            child: Row(
              children: [
                _buildFileTree(),
                const SizedBox(width: 32),
                _buildTerminalPanel(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepper() {
    final steps = [
      'Upload',
      'Scan',
      'Detect Issues',
      'Apply Fixes',
      'Generate Tests',
      'Report',
    ];

    return Row(
      children: List.generate(steps.length, (index) {
        final isActive = index <= _currentStep;
        return Expanded(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Divider(
                      color: index == 0
                          ? Colors.transparent
                          : (isActive ? AppTheme.primary : AppTheme.border),
                      thickness: 2,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isActive ? AppTheme.primary : AppTheme.surface,
                      border: Border.all(
                        color: isActive ? AppTheme.primary : AppTheme.border,
                      ),
                    ),
                    child: Icon(
                      _getIconForStep(index),
                      size: 16,
                      color: isActive ? Colors.white : AppTheme.textSecondary,
                    ),
                  ),
                  Expanded(
                    child: Divider(
                      color: index == steps.length - 1
                          ? Colors.transparent
                          : (index < _currentStep
                                ? AppTheme.primary
                                : AppTheme.border),
                      thickness: 2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                steps[index],
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isActive
                      ? AppTheme.textPrimary
                      : AppTheme.textSecondary,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  IconData _getIconForStep(int index) {
    switch (index) {
      case 0:
        return Icons.upload_file;
      case 1:
        return Icons.radar;
      case 2:
        return Icons.bug_report;
      case 3:
        return Icons.auto_fix_high;
      case 4:
        return Icons.science;
      case 5:
        return Icons.assessment;
      default:
        return Icons.circle;
    }
  }

  Widget _buildFileTree() {
    return Expanded(
      flex: 35,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Project Files',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                children: [
                  _buildTreeItem('src', Icons.folder, isDir: true, open: true),
                  _buildTreeItem(
                    'main.py',
                    Icons.insert_drive_file,
                    indent: 1,
                    status: 'error',
                  ),
                  _buildTreeItem(
                    'utils',
                    Icons.folder,
                    indent: 1,
                    isDir: true,
                    open: true,
                  ),
                  _buildTreeItem(
                    'helper.py',
                    Icons.insert_drive_file,
                    indent: 2,
                    status: 'warning',
                  ),
                  _buildTreeItem(
                    'logger.py',
                    Icons.insert_drive_file,
                    indent: 2,
                    status: 'clean',
                  ),
                  _buildTreeItem(
                    'database.py',
                    Icons.insert_drive_file,
                    indent: 1,
                    status: 'clean',
                  ),
                  _buildTreeItem('tests', Icons.folder, isDir: true),
                  _buildTreeItem(
                    'requirements.txt',
                    Icons.description,
                    status: 'clean',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTreeItem(
    String name,
    IconData icon, {
    int indent = 0,
    bool isDir = false,
    bool open = false,
    String? status,
  }) {
    Color iconColor = AppTheme.textSecondary;
    if (status == 'error') iconColor = AppTheme.error;
    if (status == 'warning') iconColor = AppTheme.warning;
    if (status == 'clean') iconColor = AppTheme.success;
    if (isDir) iconColor = AppTheme.primary;

    return Padding(
      padding: EdgeInsets.only(left: indent * 16.0, bottom: 8),
      child: Row(
        children: [
          if (isDir)
            Icon(
              open ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right,
              size: 16,
              color: AppTheme.textSecondary,
            ),
          if (!isDir) const SizedBox(width: 16),
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 8),
          Text(
            name,
            style: TextStyle(
              color: isDir ? AppTheme.textPrimary : AppTheme.textSecondary,
            ),
          ),
          const Spacer(),
          if (status == 'error')
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.error,
              ),
            ),
          if (status == 'warning')
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.warning,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTerminalPanel() {
    return Expanded(
      flex: 65,
      child: Column(
        children: [
          // Terminal view
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.black, // true black for terminal
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.terminal,
                        color: AppTheme.textSecondary,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Live Analysis Log',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const Divider(color: AppTheme.border),
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      itemCount: _logs.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4.0),
                          child: Text(
                            _logs[index],
                            style: AppTheme.codeFont.copyWith(
                              color: AppTheme.success,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Progress bar below
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Analysis Progress',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${(_progress * 100).toInt()}%',
                    style: TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: _progress,
                backgroundColor: AppTheme.surface,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppTheme.primary,
                ),
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  onPressed: () {},
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.error),
                  ),
                  child: const Text(
                    'Cancel Analysis',
                    style: TextStyle(color: AppTheme.error),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
