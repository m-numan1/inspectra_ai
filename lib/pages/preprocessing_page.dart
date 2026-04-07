import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../app_state.dart';
import '../theme.dart';
import 'main_layout.dart';

class PreprocessingPage extends StatefulWidget {
  const PreprocessingPage({super.key});

  @override
  State<PreprocessingPage> createState() => _PreprocessingPageState();
}

class _PreprocessingPageState extends State<PreprocessingPage> {
  bool _preprocessing = false;
  bool _preprocessingDone = false;
  bool _vectorizing = false;
  bool _vectorizingDone = false;
  double _vectorProgress = 0;
  String _vectorStep = '';
  String? _selectedFileContent;
  String? _selectedFilePath;
  bool _loadingFile = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    // Use projectPath (covers clonedPath and selectedUploadPath)
    if (AppState.projectFiles.isEmpty && AppState.projectPath.isNotEmpty) {
      _fetchProjectTree();
    } else if (AppState.projectFiles.isNotEmpty) {
      _preprocessingDone = true;
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchProjectTree() async {
    setState(() => _preprocessing = true);
    try {
      final path = AppState.projectPath;
      if (path.isEmpty) {
        setState(() => _preprocessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No project path set. Please upload a project first.',
            ),
          ),
        );
        return;
      }
      final result = await ApiService.getProjectSourceTree(path);
      if (!mounted) return;

      // Backend returns the root DirectoryNode directly:
      // { name, type, path, children: [ { name, type, path, children }, ... ] }
      final parsedFiles = <ProjectFile>[];

      void flattenTree(dynamic node, String parentPath) {
        if (node == null) return;
        if (node is List) {
          for (final child in node) {
            flattenTree(child, parentPath);
          }
        } else if (node is Map) {
          final name =
              node['name']?.toString() ?? node['path']?.toString() ?? '';
          final type = node['type']?.toString() ?? '';
          final isDir =
              type == 'directory' || type == 'dir' || type == 'folder';
          final fullPath =
              node['path']?.toString() ??
              (parentPath.isNotEmpty ? '$parentPath/$name' : name);
          if (name.isNotEmpty) {
            parsedFiles.add(ProjectFile(path: fullPath, isDirectory: isDir));
          }
          if (node['children'] is List) {
            flattenTree(node['children'], fullPath);
          }
        }
      }

      // Backend returns root node directly — flatten it (children only, skip root dir)
      if (result['children'] is List) {
        flattenTree(result['children'], result['path']?.toString() ?? '');
      } else if (result['files'] is List) {
        flattenTree(result['files'], '');
      } else if (result['tree'] != null) {
        flattenTree(result['tree'], '');
      } else {
        // Fallback: treat the whole map as a node
        flattenTree(result, '');
      }

      AppState.projectFiles = parsedFiles;

      setState(() {
        _preprocessing = false;
        _preprocessingDone = parsedFiles.isNotEmpty;
      });

      if (parsedFiles.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No files found. Backend response keys: ${result.keys.toList()}',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _preprocessing = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to fetch file tree: $e')));
    }
  }

  Future<void> _runPreprocessing() async {
    final path = AppState.projectPath;
    if (path.isEmpty) return;

    setState(() {
      _vectorizing = true;
      _vectorProgress = 0;
      _vectorStep = 'Starting preprocessing...';
    });

    try {
      final result = await ApiService.preprocessProject(path);
      if (!mounted) return;

      // Usually returns {"task_id": "abc..."}
      final taskId =
          result['task_id']?.toString() ?? result['taskId']?.toString() ?? '';
      if (taskId.isNotEmpty) {
        AppState.preprocessTaskId = taskId;
        _startPollingPreprocess();
      } else {
        // If it's a synchronous response or no task ID
        setState(() {
          _vectorizing = false;
          _vectorizingDone = true;
          _vectorProgress = 1.0;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _vectorizing = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Preprocessing failed: $e')));
    }
  }

  void _startPollingPreprocess() {
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      try {
        final result = await ApiService.getPreprocessStatus();
        if (!mounted) return;

        final status = result['status']?.toString() ?? '';
        final message = result['message']?.toString() ?? status;
        final progress = (result['progress'] as num?)?.toInt();

        setState(() {
          _vectorStep = message;
          if (progress != null) {
            _vectorProgress = (progress / 100).clamp(0.0, 1.0);
          } else if (status == 'processing') {
            _vectorProgress = 0.5;
          }
        });

        if (status == 'completed' || status == 'success') {
          timer.cancel();
          setState(() {
            _vectorizing = false;
            _vectorizingDone = true;
            _vectorProgress = 1.0;
            _vectorStep = 'Completed';
          });
        } else if (status == 'failed' || status == 'error') {
          timer.cancel();
          setState(() => _vectorizing = false);
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Vector building failed: ${result['message'] ?? ''}')) );
          }
        }
      } catch (e) {
        timer.cancel();
        if (mounted) {
          setState(() => _vectorizing = false);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error checking status: $e')));
        }
      }
    });
  }

  Future<void> _viewFile(ProjectFile file) async {
    if (file.isDirectory) {
      return;
    }

    setState(() {
      _loadingFile = true;
      _selectedFilePath = file.path;
      _selectedFileContent = null;
    });

    try {
      final contentResult = await ApiService.getFileContent(file.path);
      if (!mounted) return;

      // Backend returns: { success, data: { name, path, content, size, type }, message }
      // Try data.content first, fall back to direct content field
      String? content;
      final data = contentResult['data'];
      if (data is Map<String, dynamic>) {
        content = data['content']?.toString();
      }
      content ??= contentResult['content']?.toString();
      content ??= contentResult.toString();

      setState(() {
        _selectedFileContent = content!;
        _loadingFile = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _selectedFileContent = 'Error loading file: $e';
        _loadingFile = false;
      });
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
          const SizedBox(height: 32),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 40, child: _buildLeftPanel()),
                const SizedBox(width: 24),
                Expanded(flex: 60, child: _buildRightPanel()),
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Project Preprocessing',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Scanning files and building vector embeddings for AI analysis.',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 15,
              ),
            ),
          ],
        ),
        if (_vectorizingDone)
          ElevatedButton.icon(
            onPressed: () => MainLayout.of(context)?.navigateTo(4),
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Choose Test Type →'),
          ),
        IconButton(
          tooltip: 'Refresh file list',
          icon: const Icon(Icons.refresh, color: AppTheme.textSecondary),
          onPressed: _preprocessing ? null : _fetchProjectTree,
        ),
      ],
    );
  }

  Widget _buildLeftPanel() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(
                  Icons.folder_open,
                  color: AppTheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Project Files',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (_preprocessingDone)
                  Text(
                    '${AppState.projectFiles.length} files',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          const Divider(color: AppTheme.border, height: 1),
          Expanded(
            child: _preprocessing
                ? const Center(child: CircularProgressIndicator())
                : !_preprocessingDone
                ? Center(
                    child: ElevatedButton(
                      onPressed: _fetchProjectTree,
                      child: const Text('Scan Project'),
                    ),
                  )
                : ListView.builder(
                    itemCount: AppState.projectFiles.length,
                    itemBuilder: (context, i) {
                      final f = AppState.projectFiles[i];
                      final isSelected = f.path == _selectedFilePath;
                      return InkWell(
                        onTap: () => _viewFile(f),
                        child: Container(
                          color: isSelected
                              ? AppTheme.primary.withValues(alpha: 0.15)
                              : null,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.insert_drive_file_outlined,
                                size: 16,
                                color: f.hasIssues
                                    ? AppTheme.warning
                                    : AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  f.path,
                                  style: TextStyle(
                                    color: isSelected
                                        ? AppTheme.primary
                                        : AppTheme.textPrimary,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Text(
                                '${f.lines} L',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                              if (f.hasIssues) ...[
                                const SizedBox(width: 6),
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppTheme.warning,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRightPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Vector DB creation card
        _buildVectorDbCard(),
        const SizedBox(height: 24),
        // File content viewer
        Expanded(child: _buildFileViewer()),
      ],
    );
  }

  Widget _buildVectorDbCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _vectorizingDone ? AppTheme.success : AppTheme.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _vectorizingDone ? Icons.check_circle : Icons.storage_outlined,
                color: _vectorizingDone ? AppTheme.success : AppTheme.primary,
                size: 22,
              ),
              const SizedBox(width: 10),
              Text(
                _vectorizingDone
                    ? 'Vector Database Ready'
                    : 'Vector Database Creation',
                style: TextStyle(
                  color: _vectorizingDone ? AppTheme.success : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              if (!_vectorizingDone && _preprocessingDone && !_vectorizing)
                ElevatedButton(
                  onPressed: _runPreprocessing,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                  child: const Text('Create Index'),
                ),
            ],
          ),
          if (_vectorizing || _vectorizingDone) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: _vectorProgress,
              backgroundColor: AppTheme.border,
              valueColor: AlwaysStoppedAnimation<Color>(
                _vectorizingDone ? AppTheme.success : AppTheme.primary,
              ),
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
            ),
            const SizedBox(height: 10),
            Text(
              _vectorizingDone
                  ? 'Indexing complete — ${AppState.projectFiles.length} collections created.'
                  : _vectorStep,
              style: AppTheme.codeFont.copyWith(
                color: _vectorizingDone
                    ? AppTheme.success
                    : AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFileViewer() {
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.code, color: AppTheme.textSecondary, size: 16),
                const SizedBox(width: 8),
                Text(
                  _selectedFilePath ?? 'Select a file to view its content',
                  style: AppTheme.codeFont.copyWith(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: AppTheme.border, height: 1),
          Expanded(
            child: _loadingFile
                ? const Center(child: CircularProgressIndicator())
                : _selectedFileContent == null
                ? const Center(
                    child: Text(
                      'Click any file on the left to preview its source code.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _selectedFileContent!,
                      style: AppTheme.codeFont.copyWith(
                        height: 1.6,
                        fontSize: 13,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
