import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../app_state.dart';
import '../theme.dart';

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

  bool _isAnalyzing = false;
  bool _showLocalProjectInfo = false;
  bool _showGithubProjectInfo = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Pre-fill if coming from landing page file picker
    if (AppState.selectedUploadPath != null) {
      _localPathController.text = AppState.selectedUploadPath!;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _localPathController.dispose();
    _githubUrlController.dispose();
    super.dispose();
  }

  void _onAnalyzeStarted() {
    setState(() {
      _isAnalyzing = true;
    });

    // Mock API call delay
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
          if (_tabController.index == 0) {
            _showLocalProjectInfo = true;
          } else {
            _showGithubProjectInfo = true;
          }
        });
      }
    });
  }

  Future<void> _pickDirectory() async {
    final result = await FilePicker.platform.getDirectoryPath();
    if (result != null && mounted) {
      setState(() {
        _localPathController.text = result;
        AppState.selectedUploadPath = result;
      });
    }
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
          Text(
            'Choose where we should analyze your codebase from.',
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 16),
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
                // Use a listener to rebuild when tab changes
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
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SizedBox(
                width: 200,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isAnalyzing ? null : _onAnalyzeStarted,
                  child: _isAnalyzing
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

  Widget _buildLocalUploadTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Drag and Drop Zone Mockup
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
        // Path input + browse button on same row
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
        if (_showLocalProjectInfo) ...[
          const SizedBox(height: 24),
          _buildLocalProjectInfoCard(),
        ],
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
        if (_showGithubProjectInfo) ...[
          const SizedBox(height: 24),
          _buildGithubProjectInfoCard(),
        ],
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

  Widget _buildLocalProjectInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.success.withValues(alpha: 0.1),
        border: Border.all(color: AppTheme.success.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Wrap(
        spacing: 32,
        runSpacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle, color: AppTheme.success, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Project Detected Successfully',
                    style: TextStyle(
                      color: AppTheme.success,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Language: Python 🐍', style: AppTheme.codeFont),
              Text('Total files: 142', style: AppTheme.codeFont),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Existing tests: 12', style: AppTheme.codeFont),
              Text('Project size: 4.2 MB', style: AppTheme.codeFont),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGithubProjectInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.1),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Wrap(
        spacing: 32,
        runSpacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    FontAwesomeIcons.github,
                    color: AppTheme.primary,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Repository Fetched',
                    style: TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'user/repo-name',
                style: AppTheme.codeFont.copyWith(fontWeight: FontWeight.bold),
              ),
              Text('Language: JavaScript 🟨', style: AppTheme.codeFont),
            ],
          ),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('⭐ 128 Stars', style: TextStyle(color: AppTheme.warning)),
              Text(
                'Last commit: 2 hours ago',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
