/// Global application state shared across all pages.
class AppState {
  // API Key
  static String? apiKey;
  static String?
  selectedProvider; // 'groq' | 'gemini' | 'openai' | 'kimi' | 'anthropic'
  static bool apiKeyValidated = false;

  // Project Upload
  static String? selectedUploadPath;
  static String? githubRepoUrl;
  static String? clonedPath; // path returned by POST /setup/handle_github
  static String? uploadTaskId; // task_id for polling upload status

  // Project
  static String? projectId;
  static List<ProjectFile> projectFiles = [];

  // Environment
  static String? venvName;
  static String? venvType; // 'venv' | 'conda' | 'poetry' | 'none'
  static String? envPath; // returned by POST /setup/env_setup
  static bool installDeps = true;

  // Preprocessing
  static String? preprocessTaskId; // task_id for polling preprocess status

  // Testing
  static String? selectedTestingType; // 'static' | 'dynamic' | 'sql'
  static String? projectRunCommand; // e.g. 'python main.py' for dynamic testing

  // Results
  static List<StaticAnalysisResult> staticResults = [];
  static Set<int> acceptedFixIndices = {};
  static DynamicTestResult? dynamicResult;
  static SqlOptimizationResult? sqlResult;
  static ReportData? reportData;

  static void reset() {
    selectedUploadPath = null;
    githubRepoUrl = null;
    clonedPath = null;
    uploadTaskId = null;
    projectId = null;
    projectFiles = [];
    venvName = null;
    venvType = null;
    envPath = null;
    installDeps = true;
    preprocessTaskId = null;
    selectedTestingType = null;
    projectRunCommand = null;
    staticResults = [];
    acceptedFixIndices = {};
    dynamicResult = null;
    sqlResult = null;
    reportData = null;
  }

  /// Returns the effective project path for API calls.
  /// Uses clonedPath if available (e.g. after GitHub clone), otherwise selectedUploadPath.
  static String get projectPath => clonedPath ?? selectedUploadPath ?? '';
}

class ProjectFile {
  final String path;
  final String language;
  final int lines;
  final bool hasIssues;
  final bool isDirectory;

  const ProjectFile({
    required this.path,
    this.language = '',
    this.lines = 0,
    this.hasIssues = false,
    this.isDirectory = false,
  });
}

class StaticAnalysisResult {
  final String filePath;
  final String issueType;
  final String description;
  final String beforeCode;
  final String afterCode;
  final int lineNumber;
  final int confidence;

  const StaticAnalysisResult({
    required this.filePath,
    required this.issueType,
    required this.description,
    required this.beforeCode,
    required this.afterCode,
    required this.lineNumber,
    required this.confidence,
  });

  factory StaticAnalysisResult.fromJson(Map<String, dynamic> json) {
    return StaticAnalysisResult(
      filePath: (json['file_path'] ?? json['filePath'] ?? '').toString(),
      issueType: (json['issue_type'] ?? json['issueType'] ?? 'Issue')
          .toString(),
      description: (json['description'] ?? '').toString(),
      beforeCode: (json['before_code'] ?? json['beforeCode'] ?? '').toString(),
      afterCode: (json['after_code'] ?? json['afterCode'] ?? '').toString(),
      lineNumber:
          int.tryParse('${json['line_number'] ?? json['lineNumber'] ?? 0}') ??
          0,
      confidence: int.tryParse('${json['confidence'] ?? 0}') ?? 0,
    );
  }
}

class DynamicTestResult {
  final String taskId;
  String status; // 'queued' | 'running' | 'completed' | 'failed'
  String stage;
  String currentAgent;
  String message;
  String currentFile;
  int progress;
  List<String> logs;
  List<String> errors;

  DynamicTestResult({
    required this.taskId,
    this.status = 'queued',
    this.stage = 'Initializing',
    this.currentAgent = '',
    this.message = '',
    this.currentFile = '',
    this.progress = 0,
    this.errors = const [],
    List<String>? logs,
  }) : logs = logs ?? [];
}

class SqlOptimizationResult {
  final List<Map<String, dynamic>> results;
  const SqlOptimizationResult({required this.results});

  factory SqlOptimizationResult.fromJson(Map<String, dynamic> json) {
    final raw = json['data']?['results'] ?? json['results'] ?? [];
    return SqlOptimizationResult(results: List<Map<String, dynamic>>.from(raw));
  }
}

class ReportData {
  final int healthScore;
  final int totalIssues;
  final int fixedIssues;
  final int testsGenerated;
  final String coverageBefore;
  final String coverageAfter;
  final List<Map<String, String>> perFileSummary;

  const ReportData({
    required this.healthScore,
    required this.totalIssues,
    required this.fixedIssues,
    required this.testsGenerated,
    required this.coverageBefore,
    required this.coverageAfter,
    required this.perFileSummary,
  });

  factory ReportData.fromJson(Map<String, dynamic> json) {
    final summary =
        (json['per_file_summary'] ?? json['perFileSummary'] ?? []) as List;
    return ReportData(
      healthScore:
          int.tryParse('${json['health_score'] ?? json['healthScore'] ?? 0}') ??
          0,
      totalIssues:
          int.tryParse('${json['total_issues'] ?? json['totalIssues'] ?? 0}') ??
          0,
      fixedIssues:
          int.tryParse('${json['fixed_issues'] ?? json['fixedIssues'] ?? 0}') ??
          0,
      testsGenerated:
          int.tryParse(
            '${json['tests_generated'] ?? json['testsGenerated'] ?? 0}',
          ) ??
          0,
      coverageBefore:
          (json['coverage_before'] ?? json['coverageBefore'] ?? '0%')
              .toString(),
      coverageAfter: (json['coverage_after'] ?? json['coverageAfter'] ?? '0%')
          .toString(),
      perFileSummary: summary.map<Map<String, String>>((e) {
        final m = e as Map<String, dynamic>;
        return {
          'file': (m['file'] ?? '').toString(),
          'issues': (m['issues'] ?? '0').toString(),
          'fixed': (m['fixed'] ?? '0').toString(),
          'status': (m['status'] ?? '').toString(),
        };
      }).toList(),
    );
  }
}
