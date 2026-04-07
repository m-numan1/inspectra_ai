import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../app_state.dart';
import '../theme.dart';
import 'main_layout.dart';

class EnvSetupPage extends StatefulWidget {
  const EnvSetupPage({super.key});

  @override
  State<EnvSetupPage> createState() => _EnvSetupPageState();
}

class _EnvSetupPageState extends State<EnvSetupPage> {
  final TextEditingController _venvNameController =
      TextEditingController(text: 'venv');

  String _venvType = 'none'; // none | venv | conda | poetry
  bool _installDependencies = true;
  bool _isLoading = false;
  bool _isDone = false;
  String? _resultMessage;
  bool _resultSuccess = false;

  static const _venvOptions = [
    {'value': 'none', 'label': 'No Virtual Environment', 'desc': 'Run with system Python'},
    {'value': 'venv', 'label': 'venv', 'desc': 'Standard Python virtual environment'},
    {'value': 'conda', 'label': 'conda', 'desc': 'Anaconda/Miniconda environment'},
    {'value': 'poetry', 'label': 'poetry', 'desc': 'Poetry dependency management (coming soon)'},
  ];

  @override
  void dispose() {
    _venvNameController.dispose();
    super.dispose();
  }

  Future<void> _setupEnv() async {
    if (_isLoading) return;

    final path = AppState.projectPath;
    if (path.isEmpty) {
      _showToast('No project path set. Please upload a project first.',
          isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
      _resultMessage = null;
    });

    try {
      final result = await ApiService.setupEnv(
        venvName: _venvNameController.text.trim().isEmpty
            ? 'venv'
            : _venvNameController.text.trim(),
        venvType: _venvType,
        installDependencies: _installDependencies,
        path: path,
      );
      if (!mounted) return;

      final success = result['success'] == true;
      final msg = result['message']?.toString() ?? 'Environment setup complete.';
      final venvPath = result['venv_path']?.toString();

      // Save to AppState
      AppState.venvName = _venvNameController.text.trim();
      AppState.venvType = _venvType;
      if (venvPath != null) AppState.envPath = venvPath;

      setState(() {
        _isLoading = false;
        _isDone = success;
        _resultSuccess = success;
        _resultMessage = msg;
      });

      _showToast(msg, isError: !success);

      if (success) {
        await Future.delayed(const Duration(milliseconds: 800));
        if (mounted) MainLayout.of(context)?.navigateTo(3); // → Preprocessing
      }
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException ? e.message : e.toString();
      setState(() {
        _isLoading = false;
        _resultSuccess = false;
        _resultMessage = msg;
      });
      _showToast(msg, isError: true);
    }
  }

  void _skip() {
    // Store "none" defaults and skip env setup
    AppState.venvType = 'none';
    AppState.venvName = '';
    MainLayout.of(context)?.navigateTo(3); // → Preprocessing
  }

  void _showToast(String message, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? AppTheme.error : AppTheme.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Environment Setup',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Configure the Python environment for your project. You can skip this if your project runs with system Python.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: _isLoading ? null : _skip,
                icon: const Icon(Icons.skip_next, color: AppTheme.textSecondary),
                label: const Text(
                  'Skip →',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
                ),
              ),
            ],
          ),

          // Project path indicator
          if (AppState.projectPath.isNotEmpty) ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppTheme.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.folder_open, color: AppTheme.primary, size: 16),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Project: ${AppState.projectPath}',
                      style: AppTheme.codeFont.copyWith(
                        color: AppTheme.primary,
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 32),

          // Main form card
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
            ),
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Venv type selector
                const Text(
                  'Environment Type',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Choose how to manage your Python environment.',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 16),
                _buildVenvTypeGrid(),

                const SizedBox(height: 28),

                // Venv name (hidden if type = none)
                if (_venvType != 'none') ...[
                  const Text(
                    'Environment Name',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Name of the virtual environment folder inside your project.',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _venvNameController,
                    style: AppTheme.codeFont,
                    decoration: InputDecoration(
                      hintText: 'e.g. venv, .venv, myenv',
                      hintStyle:
                          AppTheme.codeFont.copyWith(color: AppTheme.textSecondary),
                      prefixIcon:
                          const Icon(Icons.folder_outlined, color: AppTheme.primary),
                      filled: true,
                      fillColor: AppTheme.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppTheme.primary),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                ],

                // Install dependencies toggle
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.download_rounded,
                        color: AppTheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Install Dependencies',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Run pip install -r requirements.txt automatically.',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _installDependencies,
                        onChanged: (v) => setState(() => _installDependencies = v),
                        activeColor: AppTheme.primary,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // Result message
                if (_resultMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: (_resultSuccess ? AppTheme.success : AppTheme.error)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: (_resultSuccess ? AppTheme.success : AppTheme.error)
                            .withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _resultSuccess
                              ? Icons.check_circle
                              : Icons.error_outline,
                          color:
                              _resultSuccess ? AppTheme.success : AppTheme.error,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _resultMessage!,
                            style: TextStyle(
                              color: _resultSuccess
                                  ? AppTheme.success
                                  : AppTheme.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isLoading ? null : _skip,
                        icon: const Icon(Icons.skip_next),
                        label: const Text('Skip This Step'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: const BorderSide(color: AppTheme.border),
                          foregroundColor: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: _isLoading || _isDone ? null : _setupEnv,
                        icon: _isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : _isDone
                            ? const Icon(Icons.check_circle)
                            : const Icon(Icons.play_arrow),
                        label: Text(
                          _isLoading
                              ? 'Setting up...'
                              : _isDone
                              ? 'Setup Complete!'
                              : 'Setup Environment',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor:
                              _isDone ? AppTheme.success : AppTheme.primary,
                        ),
                      ),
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

  Widget _buildVenvTypeGrid() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: _venvOptions.map((opt) {
        final isSelected = _venvType == opt['value'];
        final isDisabled = opt['value'] == 'poetry';
        return GestureDetector(
          onTap: isDisabled ? null : () => setState(() => _venvType = opt['value']!),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 200,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppTheme.primary.withValues(alpha: 0.12)
                  : AppTheme.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? AppTheme.primary : AppTheme.border,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: isSelected
                          ? AppTheme.primary
                          : AppTheme.textSecondary,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      opt['label']!,
                      style: TextStyle(
                        color: isDisabled
                            ? AppTheme.textSecondary.withValues(alpha: 0.4)
                            : isSelected
                            ? AppTheme.primary
                            : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  opt['desc']!,
                  style: TextStyle(
                    color: isDisabled
                        ? AppTheme.textSecondary.withValues(alpha: 0.4)
                        : AppTheme.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
