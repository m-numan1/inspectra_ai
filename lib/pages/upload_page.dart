import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../app_state.dart';
import '../services/api_service.dart';
import '../theme.dart';
import 'main_layout.dart';

class UploadPage extends StatefulWidget {
  const UploadPage({super.key});

  @override
  State<UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _localPathController = TextEditingController();
  final TextEditingController _githubUrlController = TextEditingController();

  bool _isSubmitting = false;
  String _statusMessage = '';
  String _statusState = 'idle'; // idle | running | completed | failed

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    if (AppState.selectedUploadPath != null) {
      _localPathController.text = AppState.selectedUploadPath!;
    }
    if (AppState.githubRepoUrl != null) {
      _githubUrlController.text = AppState.githubRepoUrl!;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _localPathController.dispose();
    _githubUrlController.dispose();
    super.dispose();
  }

  Future<void> _pickDirectory() async {
    try {
      final result = await FilePicker.platform.getDirectoryPath();
      if (result != null && mounted) {
        setState(() {
          _localPathController.text = result;
          AppState.selectedUploadPath = result;
        });
      }
    } catch (e) {
      if (mounted) {
        _showToast(
          'Folder picking is not supported on web. Please type the absolute path manually.',
          isError: true,
        );
      }
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final isGithub = _tabController.index == 1;
    final path = isGithub
        ? _githubUrlController.text.trim()
        : _localPathController.text.trim();

    if (path.isEmpty) {
      _showToast(
        isGithub
            ? 'Please enter a GitHub repository URL.'
            : 'Please enter or pick a project folder.',
        isError: true,
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _statusState = 'running';
      _statusMessage = isGithub ? 'Cloning repository...' : 'Validating path...';
    });

    try {
      final source = isGithub ? 'github' : 'local';
      // handleGithub is synchronous — returns immediately with cloned_path
      final result = await ApiService.handleGithub(path, source);

      if (!mounted) return;

      // For GitHub: backend returns the local cloned path
      // For local: backend validates and returns the absolute path
      final effectivePath =
          result['cloned_path']?.toString() ?? path;

      AppState.clonedPath = effectivePath;
      if (isGithub) {
        AppState.githubRepoUrl = path;
      } else {
        AppState.selectedUploadPath = effectivePath;
      }
      if (result['task_id'] != null) {
        AppState.uploadTaskId = result['task_id'].toString();
      }

      setState(() {
        _isSubmitting = false;
        _statusState = 'completed';
        _statusMessage = result['message']?.toString() ?? 'Project ready!';
      });

      _showToast('Project loaded successfully!', isError: false);
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) MainLayout.of(context)?.navigateTo(3);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _statusState = 'failed';
        _statusMessage = _errorMsg(e);
      });
      _showToast(_errorMsg(e), isError: true);
    }
  }

  String _errorMsg(Object e) {
    if (e is ApiException) return e.message;
    return e.toString().replaceFirst('Exception: ', '');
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
      padding: const EdgeInsets.all(48.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Project Source',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Choose where we should analyze your codebase from.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 32),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TabBar(
                  controller: _tabController,
                  indicatorColor: AppTheme.primary,
                  labelColor: AppTheme.primary,
                  unselectedLabelColor: AppTheme.textSecondary,
                  tabs: const [
                    Tab(icon: Icon(Icons.folder_open), text: 'Local Directory'),
                    Tab(
                      icon: Icon(FontAwesomeIcons.github),
                      text: 'GitHub Repository',
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                AnimatedBuilder(
                  animation: _tabController,
                  builder: (context, _) {
                    return _tabController.index == 0
                        ? _buildLocalUploadTab()
                        : _buildGithubUploadTab();
                  },
                ),
              ],
            ),
          ),

          // Polling/status card
          if (_statusState != 'idle') ...[
            const SizedBox(height: 24),
            _buildStatusCard(),
          ],

          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SizedBox(
                width: 220,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Text(
                          'Analyze Project →',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    Color color = AppTheme.primary;
    if (_statusState == 'completed') color = AppTheme.success;
    if (_statusState == 'failed') color = AppTheme.error;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          if (_isSubmitting)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: color),
            )
          else
            Icon(
              _statusState == 'completed'
                  ? Icons.check_circle
                  : Icons.error_outline,
              color: color,
              size: 18,
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _statusMessage,
              style: TextStyle(color: color, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocalUploadTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: _pickDirectory,
          child: Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border, width: 2),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(
                  Icons.cloud_upload_outlined,
                  size: 48,
                  color: AppTheme.textSecondary,
                ),
                SizedBox(height: 16),
                Text(
                  'Click to pick a folder, or drag & drop here',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Row(
          children: [
            Expanded(child: Divider(color: AppTheme.border)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'OR',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ),
            Expanded(child: Divider(color: AppTheme.border)),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _localPathController,
                style: AppTheme.codeFont,
                decoration: InputDecoration(
                  hintText: 'Enter project path (e.g., C:\\Projects\\my_app)',
                  hintStyle: AppTheme.codeFont.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                  prefixIcon: const Icon(
                    Icons.keyboard_arrow_right,
                    color: AppTheme.primary,
                  ),
                  filled: true,
                  fillColor: AppTheme.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppTheme.primary),
                  ),
                ),
                onChanged: (v) => AppState.selectedUploadPath = v.trim(),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: _pickDirectory,
              icon: const Icon(Icons.folder_open),
              label: const Text('Browse'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGithubUploadTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _githubUrlController,
          style: AppTheme.codeFont,
          decoration: InputDecoration(
            hintText:
                'GitHub Repository URL (e.g., https://github.com/user/repo)',
            hintStyle: AppTheme.codeFont.copyWith(
              color: AppTheme.textSecondary,
            ),
            prefixIcon: const Icon(
              FontAwesomeIcons.github,
              color: AppTheme.textSecondary,
              size: 20,
            ),
            filled: true,
            fillColor: AppTheme.background,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppTheme.primary),
            ),
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 600;
            if (isNarrow) {
              return Column(
                children: [
                  _buildBranchDropdown(),
                  const SizedBox(height: 16),
                  _buildTokenField(),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: _buildBranchDropdown()),
                const SizedBox(width: 16),
                Expanded(child: _buildTokenField()),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildBranchDropdown() {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(
        filled: true,
        fillColor: AppTheme.background,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppTheme.primary),
        ),
      ),
      dropdownColor: AppTheme.surface,
      value: 'main',
      items: const [
        DropdownMenuItem(value: 'main', child: Text('main')),
        DropdownMenuItem(value: 'develop', child: Text('develop')),
        DropdownMenuItem(value: 'master', child: Text('master')),
      ],
      onChanged: (val) {},
    );
  }

  Widget _buildTokenField() {
    return TextField(
      obscureText: true,
      decoration: InputDecoration(
        hintText: 'Optional: Personal Access Token',
        hintStyle: const TextStyle(color: AppTheme.textSecondary),
        filled: true,
        fillColor: AppTheme.background,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppTheme.primary),
        ),
      ),
    );
  }
}
