import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Centralized API service for all InspectraAI backend calls.
/// Base URL: http://127.0.0.1:8000
class ApiService {
  static const String _baseUrl = 'http://127.0.0.1:8000';

  // ── SharedPreferences keys ──────────────────────────────────────────────────

  static const String _prefApiKey = 'api_key';
  static const String _prefProvider = 'api_provider';

  // ── Persistence helpers ─────────────────────────────────────────────────────

  static Future<void> persistApiKey(String key, String provider) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefApiKey, key);
    await prefs.setString(_prefProvider, provider);
  }

  static Future<Map<String, String?>> loadPersistedApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'api_key': prefs.getString(_prefApiKey),
      'provider': prefs.getString(_prefProvider),
    };
  }

  static Future<void> clearApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefApiKey);
    await prefs.remove(_prefProvider);
  }

  // ── Internal helpers ────────────────────────────────────────────────────────

  static Map<String, String> get _jsonHeaders => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  /// Throws an [ApiException] if the response is not 2xx.
  static Map<String, dynamic> _parse(http.Response resp) {
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode >= 200 && resp.statusCode < 300) return body;
    final msg = body['detail'] ?? body['message'] ?? 'Unknown error';
    throw ApiException(msg.toString(), resp.statusCode);
  }

  static String _encode(Map<String, dynamic> body) => jsonEncode(body);

  // ══════════════════════════════════════════════════════════════════
  // HEALTH CHECK
  // ══════════════════════════════════════════════════════════════════

  /// GET /
  /// Returns { status, message, version }
  static Future<Map<String, dynamic>> healthCheck() async {
    final resp = await http
        .get(Uri.parse(_baseUrl), headers: _jsonHeaders)
        .timeout(const Duration(seconds: 5));
    return _parse(resp);
  }

  // ══════════════════════════════════════════════════════════════════
  // FEATURE 1 — API KEY
  // ══════════════════════════════════════════════════════════════════

  /// POST /setup/api-key
  /// Body: { "api_key": key, "type": provider }
  static Future<Map<String, dynamic>> saveApiKey(
    String key,
    String provider,
  ) async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/setup/api-key'),
          headers: _jsonHeaders,
          body: _encode({'api_key': key, 'type': provider}),
        )
        .timeout(const Duration(seconds: 15));
    return _parse(resp);
  }

  /// POST /setup/test
  /// Body: { "provider": provider, "model_name": "", "prompt": "Hello" }
  static Future<Map<String, dynamic>> testApiKey(String provider) async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/setup/test'),
          headers: _jsonHeaders,
          body: _encode({
            'provider': provider,
            'model_name': '',
            'prompt': 'Hello',
          }),
        )
        .timeout(const Duration(seconds: 20));
    return _parse(resp);
  }

  // ══════════════════════════════════════════════════════════════════
  // FEATURE 2 — PROJECT SOURCE SELECTION / UPLOAD
  // ══════════════════════════════════════════════════════════════════

  /// POST /setup/handle_github
  /// Body: { "path": path, "source": "github"|"local" }
  /// Returns: { task_id, cloned_path }
  /// Note: This is synchronous — backend returns immediately.
  /// For GitHub, it clones and returns cloned_path.
  /// For local, it validates the path and returns it.
  static Future<Map<String, dynamic>> handleGithub(
    String path,
    String source,
  ) async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/setup/handle_github'),
          headers: _jsonHeaders,
          body: _encode({'path': path, 'source': source}),
        )
        .timeout(const Duration(seconds: 60)); // GitHub clone can take time
    return _parse(resp);
  }

  // ══════════════════════════════════════════════════════════════════
  // FEATURE 3 — PROJECT FILE TREE
  // ══════════════════════════════════════════════════════════════════

  /// POST /setup/project-source-tree
  /// Body: { "path": path }
  /// Returns a tree of files/folders
  static Future<Map<String, dynamic>> getProjectSourceTree(String path) async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/setup/project-source-tree'),
          headers: _jsonHeaders,
          body: _encode({'path': path}),
        )
        .timeout(const Duration(seconds: 20));
    return _parse(resp);
  }

  // ══════════════════════════════════════════════════════════════════
  // FEATURE 4 — FILE CONTENT VIEWER
  // ══════════════════════════════════════════════════════════════════

  /// GET /setup/getFileContent?path={file_path}
  /// Response: { success, data: { name, path, content, size, type }, message }
  static Future<Map<String, dynamic>> getFileContent(String path) async {
    final uri = Uri.parse(
      '$_baseUrl/setup/getFileContent',
    ).replace(queryParameters: {'path': path});
    final resp = await http
        .get(uri, headers: _jsonHeaders)
        .timeout(const Duration(seconds: 10));
    return _parse(resp);
  }

  // ══════════════════════════════════════════════════════════════════
  // FEATURE 5 — ENVIRONMENT SETUP
  // ══════════════════════════════════════════════════════════════════

  /// POST /setup/env_setup
  /// Body: { venvName, venvType, installDependencies, path }
  /// Response: { success, message, venv_path }
  static Future<Map<String, dynamic>> setupEnv({
    required String venvName,
    required String venvType,
    required bool installDependencies,
    required String path,
  }) async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/setup/env_setup'),
          headers: _jsonHeaders,
          body: _encode({
            'venvName': venvName,
            'venvType': venvType,
            'installDependencies': installDependencies,
            'path': path,
          }),
        )
        .timeout(const Duration(minutes: 5));
    return _parse(resp);
  }

  // ══════════════════════════════════════════════════════════════════
  // FEATURE 6 — CURRENT PATH
  // ══════════════════════════════════════════════════════════════════

  /// GET /setup/current-path
  /// Response: { success, path, message }
  static Future<Map<String, dynamic>> getCurrentPath() async {
    final resp = await http
        .get(Uri.parse('$_baseUrl/setup/current-path'), headers: _jsonHeaders)
        .timeout(const Duration(seconds: 10));
    return _parse(resp);
  }

  // ══════════════════════════════════════════════════════════════════
  // FEATURE 7 — PROJECT PREPROCESSING
  // ══════════════════════════════════════════════════════════════════

  /// POST /setup/preprocess-project
  /// Body: { "path": path }
  /// Returns: { task_id }
  static Future<Map<String, dynamic>> preprocessProject(String path) async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/setup/preprocess-project'),
          headers: _jsonHeaders,
          body: _encode({'path': path}),
        )
        .timeout(const Duration(seconds: 30));
    return _parse(resp);
  }

  /// GET /setup/preprocess-status
  /// Response: { status: pending|processing|completed|failed, message, progress, path }
  static Future<Map<String, dynamic>> getPreprocessStatus() async {
    final resp = await http
        .get(
          Uri.parse('$_baseUrl/setup/preprocess-status'),
          headers: _jsonHeaders,
        )
        .timeout(const Duration(seconds: 10));
    return _parse(resp);
  }

  // ══════════════════════════════════════════════════════════════════
  // FEATURE 8 — DYNAMIC TESTING
  // ══════════════════════════════════════════════════════════════════

  /// POST /testing/dynamic-testing
  /// Body: { project_run_command, venv_type, venv_name, project_path }
  static Future<Map<String, dynamic>> startDynamicTesting({
    required String projectRunCommand,
    required String venvType,
    required String venvName,
    required String projectPath,
  }) async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/testing/dynamic-testing'),
          headers: _jsonHeaders,
          body: _encode({
            'project_run_command': projectRunCommand,
            'venv_type': venvType,
            'venv_name': venvName,
            'project_path': projectPath,
          }),
        )
        .timeout(const Duration(seconds: 30));
    return _parse(resp);
  }

  /// GET /testing/dynamic-testing/status
  /// Response: { status, current_agent, message, updated_at,
  ///             current_error, last_error, error_count, recent_errors, all_errors }
  static Future<Map<String, dynamic>> getDynamicTestingStatus() async {
    final resp = await http
        .get(
          Uri.parse('$_baseUrl/testing/dynamic-testing/status'),
          headers: _jsonHeaders,
        )
        .timeout(const Duration(seconds: 10));
    return _parse(resp);
  }

  // ══════════════════════════════════════════════════════════════════
  // FEATURE 9 — STATIC TESTING
  // ══════════════════════════════════════════════════════════════════

  /// POST /static-analysis/analyze-path
  /// Body: { "project_path": path }
  /// Response: { success, message, data: { type, status, timestamp, results[] } }
  /// Each result: { file_path, issue_type, description, before_code, after_code, line_number, confidence }
  static Future<Map<String, dynamic>> getStaticTestingResults(
    String path,
  ) async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/static-analysis/analyze-path'),
          headers: _jsonHeaders,
          body: _encode({'project_path': path}),
        )
        .timeout(const Duration(minutes: 10));
    return _parse(resp);
  }

  /// GET /static-analysis/workflow-status
  /// Response: { current_agent, current_file, ... }
  /// Poll this during static analysis to show real-time progress.
  static Future<Map<String, dynamic>> getStaticWorkflowStatus() async {
    final resp = await http
        .get(
          Uri.parse('$_baseUrl/static-analysis/workflow-status'),
          headers: _jsonHeaders,
        )
        .timeout(const Duration(seconds: 8));
    return _parse(resp);
  }

  // ══════════════════════════════════════════════════════════════════
  // FEATURE 10 — SQL OPTIMIZATION
  // ══════════════════════════════════════════════════════════════════

  /// POST /testing/sql-optimization
  /// Response: { success, message, data: { type, status, timestamp, results } }
  static Future<Map<String, dynamic>> runSqlOptimization() async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/testing/sql-optimization'),
          headers: _jsonHeaders,
          body: _encode({}),
        )
        .timeout(const Duration(minutes: 5));
    return _parse(resp);
  }

  // ══════════════════════════════════════════════════════════════════
  // FEATURE 11 — REPORT DOWNLOAD
  // ══════════════════════════════════════════════════════════════════

  /// Returns the download URL for the given format ('pdf' or 'docx').
  /// Caller should open this URL via url_launcher.
  static String reportDownloadUrl(String format) {
    return '$_baseUrl/report/download?format=$format';
  }
}

// ── Exception ────────────────────────────────────────────────────────────────

class ApiException implements Exception {
  final String message;
  final int statusCode;
  const ApiException(this.message, this.statusCode);

  @override
  String toString() => 'ApiException($statusCode): $message';
}
