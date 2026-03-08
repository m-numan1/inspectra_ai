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

  @override
  void dispose() {
    _pollTimer?.cancel();
    _scrollController.dispose();
    _commandController.dispose();
    super.dispose();
  }

  Future<void> _startTest() async {
    final path = AppState.selectedUploadPath ?? '/project';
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
        venvType: AppState.venvType ?? 'venv',
        venvName: AppState.venvName ?? 'venv',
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
        final status = await ApiService.getDynamicTestingStatus();
        _pollCount++;
        if (!mounted) return;

        setState(() {
          _status = status['status'] as String? ?? 'running';
          _stage = status['stage'] as String? ?? '';
          _currentFile = status['file'] as String? ?? '';
          _progress = (status['progress'] as num?)?.toInt() ?? 0;
        });

        _addLog(
          '> [$_stage]${_currentFile.isNotEmpty ? ' — $_currentFile' : ''}',
        );

        if (_status == 'completed' || _status == 'failed') {
          _completed = true;
          _pollTimer?.cancel();
          if (_status == 'completed') {
            _addLog('> ✅ Dynamic testing complete.');
          } else {
            _addLog('> ❌ Dynamic testing failed.');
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
                onPressed: () => MainLayout.of(context)?.navigateTo(7),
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
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.terminal, color: AppTheme.textSecondary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _commandController,
              style: AppTheme.codeFont.copyWith(fontSize: 14),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'Command to run (e.g., python main.py, npm start)',
                hintStyle: TextStyle(color: AppTheme.textSecondary),
              ),
              enabled: !_started,
            ),
          ),
        ],
      ),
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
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
          const SizedBox(height: 20),
          LinearProgressIndicator(
            value: _progress / 100,
            backgroundColor: AppTheme.border,
            valueColor: AlwaysStoppedAnimation<Color>(
              _completed ? AppTheme.success : AppTheme.primary,
            ),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 24),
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
          const Spacer(),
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
