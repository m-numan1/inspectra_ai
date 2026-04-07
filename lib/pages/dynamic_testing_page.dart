import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../app_state.dart';
import '../theme.dart';
import 'main_layout.dart';

class DynamicTestingPage extends StatefulWidget {
  const DynamicTestingPage({super.key});

  @override
  State<DynamicTestingPage> createState() => _DynamicTestingPageState();
}

class _DynamicTestingPageState extends State<DynamicTestingPage> {
  bool _started = false;
  bool _completed = false;
  int _pollCount = 0;
  Timer? _pollTimer;

  // Live state
  String _status = 'idle';
  String _stage = '';
  String _currentFile = '';
  int _progress = 0;
  final List<String> _logs = [];
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _commandController = TextEditingController(
    text: 'python main.py',
  );
  final TextEditingController _venvNameController = TextEditingController(
    text: 'venv',
  );
  String _venvType = 'none'; // default: none = skip venv activation

  @override
  void dispose() {
    _pollTimer?.cancel();
    _scrollController.dispose();
    _commandController.dispose();
    _venvNameController.dispose();
    super.dispose();
  }

  Future<void> _startTest() async {
    final path = AppState.projectPath;
    if (path.isEmpty) return;

    setState(() {
      _started = true;
      _status = 'starting';
      _logs.add('> Sending test request to backend...');
    });

    try {
      await ApiService.startDynamicTesting(
        projectRunCommand: _commandController.text.trim().isNotEmpty
            ? _commandController.text.trim()
            : 'python main.py',
        venvType: _venvType,
        venvName: _venvType == 'none' ? '' : _venvNameController.text.trim(),
        projectPath: path,
      );
      if (!mounted) return;

      // Usually the backend might return task_id or just an empty success
      _addLog('> Test initiated...');
      _startPolling();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = 'failed';
        _completed = true;
      });
      _addLog('> ❌ Failed to start test: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to start test: $e')));
    }
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (_completed) {
        _pollTimer?.cancel();
        return;
      }

      try {
        // Backend DynamicTestingStatusResponse fields:
        // status, current_agent, message, updated_at,
        // current_error, last_error, error_count, recent_errors, all_errors
        final status = await ApiService.getDynamicTestingStatus();
        _pollCount++;
        if (!mounted) return;

        final st = status['status'] as String? ?? 'running';
        final currentAgent = status['current_agent'] as String? ?? '';
        final message = status['message'] as String? ?? '';
        final errorCount = (status['error_count'] as num?)?.toInt() ?? 0;
        final recentErrors = status['recent_errors'] as List<dynamic>? ?? [];

        setState(() {
          _status = st;
          _stage = currentAgent.isNotEmpty ? currentAgent : st;
          _currentFile = message;
          _progress = st == 'completed' ? 100 : _progress.clamp(5, 95);
        });

        // Add message to log if it's new
        if (message.isNotEmpty) {
          _addLog('> [$_stage] $message');
        }

        // Log recent errors
        for (final err in recentErrors) {
          final errMsg = err is Map
              ? (err['message'] ?? err.toString())
              : err.toString();
          _addLog('> ⚠️ Error: $errMsg');
        }

        if (errorCount > 0 && recentErrors.isEmpty) {
          _addLog('> ⚠️ $errorCount error(s) encountered during testing.');
        }

        if (st == 'completed' || st == 'failed' || st == 'error') {
          _completed = true;
          _pollTimer?.cancel();
          setState(() => _progress = st == 'completed' ? 100 : _progress);
          if (st == 'completed') {
            _addLog('> ✅ Dynamic testing complete.');
          } else {
            _addLog('> ❌ Dynamic testing failed. Status: $st');
          }
        }
      } catch (e) {
        _pollTimer?.cancel();
        if (!mounted) return;
        setState(() {
          _status = 'failed';
          _completed = true;
        });
        _addLog('> ❌ Polling failed: $e');
      }
    });
  }

  void _addLog(String msg) {
    setState(() => _logs.add(msg));
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 40,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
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
          if (!_started) _buildCommandInput(),
          const SizedBox(height: 8),
          // Status bar
          if (_started) _buildStatusBar(),
          if (_started) const SizedBox(height: 24),
          // Main panels
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 40, child: _buildInfoPanel()),
                const SizedBox(width: 24),
                Expanded(flex: 60, child: _buildTerminal()),
              ],
            ),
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
              'Dynamic Testing',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'AI agent executes your project and monitors runtime behavior.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
            ),
          ],
        ),
        Row(
          children: [
            if (_completed)
              ElevatedButton.icon(
                onPressed: () => MainLayout.of(context)?.navigateTo(8),
                icon: const Icon(Icons.assessment),
                label: const Text('View Report'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.success,
                ),
              ),
            const SizedBox(width: 12),
            if (!_started)
              ElevatedButton.icon(
                onPressed: _startTest,
                icon: const Icon(Icons.electric_bolt),
                label: const Text('Start Dynamic Test'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                ),
              )
            else if (!_completed)
              OutlinedButton.icon(
                onPressed: () {
                  _pollTimer?.cancel();
                  setState(() {
                    _started = false;
                    _completed = false;
                    _logs.clear();
                    _pollCount = 0;
                    _status = 'idle';
                  });
                },
                icon: const Icon(Icons.stop, color: AppTheme.error),
                label: const Text(
                  'Cancel',
                  style: TextStyle(color: AppTheme.error),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.error),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildCommandInput() {
    final projectPath = AppState.projectPath;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Project path indicator
        if (projectPath.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppTheme.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.folder_open,
                  color: AppTheme.primary,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Project: $projectPath',
                    style: AppTheme.codeFont.copyWith(
                      color: AppTheme.primary,
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.error.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning_amber, color: AppTheme.error, size: 16),
                SizedBox(width: 8),
                Text(
                  'No project loaded. Please upload a project first.',
                  style: TextStyle(color: AppTheme.error, fontSize: 12),
                ),
              ],
            ),
          ),
        // Command input
        const Text(
          'Run Command',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.terminal,
                color: AppTheme.textSecondary,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _commandController,
                  style: AppTheme.codeFont.copyWith(fontSize: 14),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: 'e.g. python main.py, npm start, uvicorn app:app',
                    hintStyle: TextStyle(color: AppTheme.textSecondary),
                  ),
                  enabled: !_started,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Change this to match how your project is run.',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 11),
        ),
        const SizedBox(height: 16),
        // Venv configuration
        const Text(
          'Python Environment',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.border),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _venvType,
                    dropdownColor: AppTheme.surface,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    items: const [
                      DropdownMenuItem(
                        value: 'none',
                        child: Text('No venv (system python)'),
                      ),
                      DropdownMenuItem(value: 'venv', child: Text('venv')),
                      DropdownMenuItem(value: 'conda', child: Text('conda')),
                      DropdownMenuItem(value: 'poetry', child: Text('poetry')),
                    ],
                    onChanged: _started
                        ? null
                        : (v) => setState(() => _venvType = v ?? 'none'),
                  ),
                ),
              ),
            ),
            if (_venvType != 'none') ...[
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: TextField(
                    controller: _venvNameController,
                    style: AppTheme.codeFont.copyWith(fontSize: 13),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'venv folder name',
                      hintStyle: TextStyle(color: AppTheme.textSecondary),
                    ),
                    enabled: !_started,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          _venvType == 'none'
              ? 'No virtual environment — runs directly with system Python.'
              : 'Folder name of your $_venvType environment inside the project.',
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildStatusBar() {
    Color statusColor = AppTheme.textSecondary;
    if (_status == 'running') statusColor = AppTheme.primary;
    if (_status == 'completed') statusColor = AppTheme.success;
    if (_status == 'failed') statusColor = AppTheme.error;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          if (_status == 'running')
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: statusColor,
              ),
            )
          else
            Icon(
              _completed ? Icons.check_circle : Icons.circle_outlined,
              color: statusColor,
              size: 16,
            ),
          const SizedBox(width: 10),
          Text(
            _stage.isNotEmpty ? _stage : 'Starting...',
            style: TextStyle(color: statusColor, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          if (_currentFile.isNotEmpty)
            Text(
              'File: $_currentFile',
              style: AppTheme.codeFont.copyWith(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
          const SizedBox(width: 20),
          Text(
            '$_progress%',
            style: TextStyle(color: statusColor, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoPanel() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Test Progress',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: _progress / 100,
              backgroundColor: AppTheme.border,
              valueColor: AlwaysStoppedAnimation<Color>(
                _completed ? AppTheme.success : AppTheme.primary,
              ),
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 20),
            _buildInfoRow(
              'Status',
              _status == 'idle' ? 'Not started' : _status.toUpperCase(),
              _status == 'completed' ? AppTheme.success : AppTheme.primary,
            ),
            _buildInfoRow(
              'Stage',
              _stage.isEmpty ? '—' : _stage,
              AppTheme.textSecondary,
            ),
            _buildInfoRow(
              'Current File',
              _currentFile.isEmpty ? '—' : _currentFile,
              AppTheme.warning,
            ),
            _buildInfoRow('Poll count', '$_pollCount', AppTheme.textSecondary),
            const SizedBox(height: 16),
            if (_completed)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.success.withValues(alpha: 0.4),
                  ),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.check_circle, color: AppTheme.success, size: 32),
                    SizedBox(height: 8),
                    Text(
                      'Testing Complete',
                      style: TextStyle(
                        color: AppTheme.success,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'View the report for full results.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, Color valueColor) {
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
          Text(
            value,
            style: AppTheme.codeFont.copyWith(color: valueColor, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildTerminal() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.terminal, color: AppTheme.textSecondary, size: 16),
                SizedBox(width: 8),
                Text(
                  'Agent Execution Log',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
              ],
            ),
          ),
          const Divider(color: AppTheme.border, height: 1),
          Expanded(
            child: _logs.isEmpty
                ? const Center(
                    child: Text(
                      'Start the test to see live logs here.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _logs.length,
                    itemBuilder: (ctx, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        _logs[i],
                        style: AppTheme.codeFont.copyWith(
                          color: _logs[i].contains('✅')
                              ? AppTheme.success
                              : AppTheme.success.withValues(alpha: 0.8),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
