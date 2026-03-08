import 'dart:async';
import '../app_state.dart';

/// All API calls are mocked with Future.delayed to simulate real backend latency.
class MockApiService {
  // ── API Key ──────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> validateApiKey(String key) async {
    await Future.delayed(const Duration(seconds: 2));
    if (key.length >= 8) {
      return {'success': true, 'message': 'API key validated successfully.'};
    }
    return {
      'success': false,
      'message': 'Invalid API key. Please check and try again.',
    };
  }

  // ── Project Upload ────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> cloneGithubRepo(String repoUrl) async {
    await Future.delayed(const Duration(seconds: 3));
    return {
      'success': true,
      'localPath': '/tmp/cloned_repos/my_project',
      'projectId': 'proj_${DateTime.now().millisecondsSinceEpoch}',
    };
  }

  // ── Preprocessing ─────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> preprocessProject(String path) async {
    await Future.delayed(const Duration(seconds: 2));
    final projectId = 'proj_${DateTime.now().millisecondsSinceEpoch}';
    return {'success': true, 'projectId': projectId, 'files': _mockFileList()};
  }

  static Future<Map<String, dynamic>> createVectorDatabase(
    String projectId,
    void Function(double progress, String step) onProgress,
  ) async {
    final steps = [
      'Parsing source files...',
      'Tokenizing code chunks...',
      'Generating embeddings...',
      'Indexing into vector store...',
      'Finalizing database...',
    ];
    for (int i = 0; i < steps.length; i++) {
      await Future.delayed(const Duration(milliseconds: 800));
      onProgress((i + 1) / steps.length, steps[i]);
    }
    return {'success': true, 'collections': _mockFileList().length};
  }

  // ── File Content ──────────────────────────────────────────────────────────

  static Future<String> getFileContent(String filePath) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _mockFileContent(filePath);
  }

  // ── Static Analysis ───────────────────────────────────────────────────────

  static Future<List<StaticAnalysisResult>> runStaticAnalysis(
    String projectId,
    void Function(String currentFile, int progress) onProgress,
  ) async {
    final files = _mockFileList();
    for (int i = 0; i < files.length; i++) {
      await Future.delayed(const Duration(milliseconds: 600));
      onProgress(files[i].path, ((i + 1) / files.length * 100).toInt());
    }
    return _mockStaticResults();
  }

  // ── Dynamic Testing ───────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> startDynamicTest(String projectId) async {
    await Future.delayed(const Duration(seconds: 1));
    return {
      'success': true,
      'taskId': 'task_${DateTime.now().millisecondsSinceEpoch}',
    };
  }

  /// Simulate polling — caller should call this repeatedly every ~2s
  static Future<Map<String, dynamic>> pollDynamicTestStatus(
    String taskId,
    int pollCount,
  ) async {
    await Future.delayed(const Duration(seconds: 2));
    final stages = [
      {
        'status': 'running',
        'stage': 'Setting up test environment',
        'file': 'main.py',
        'progress': 10,
      },
      {
        'status': 'running',
        'stage': 'Loading project modules',
        'file': 'utils/helper.py',
        'progress': 25,
      },
      {
        'status': 'running',
        'stage': 'Executing test agent on functions',
        'file': 'api/routes.js',
        'progress': 40,
      },
      {
        'status': 'running',
        'stage': 'Analyzing runtime exceptions',
        'file': 'database.py',
        'progress': 60,
      },
      {
        'status': 'running',
        'stage': 'Generating coverage report',
        'file': 'auth/jwt.js',
        'progress': 80,
      },
      {
        'status': 'completed',
        'stage': 'Dynamic testing complete',
        'file': '',
        'progress': 100,
      },
    ];
    final idx = pollCount.clamp(0, stages.length - 1);
    return stages[idx];
  }

  // ── Report ─────────────────────────────────────────────────────────────────

  static Future<ReportData> getReport(String projectId) async {
    await Future.delayed(const Duration(seconds: 1));
    return const ReportData(
      healthScore: 87,
      totalIssues: 24,
      fixedIssues: 20,
      testsGenerated: 14,
      coverageBefore: '42%',
      coverageAfter: '63%',
      perFileSummary: [
        {'file': 'main.py', 'issues': '3', 'fixed': '3', 'status': 'Clean'},
        {
          'file': 'utils/helper.py',
          'issues': '5',
          'fixed': '4',
          'status': '1 Remaining',
        },
        {
          'file': 'api/routes.js',
          'issues': '4',
          'fixed': '4',
          'status': 'Clean',
        },
        {'file': 'database.py', 'issues': '2', 'fixed': '2', 'status': 'Clean'},
        {
          'file': 'auth/jwt.js',
          'issues': '6',
          'fixed': '5',
          'status': '1 Remaining',
        },
        {
          'file': 'models/user.py',
          'issues': '4',
          'fixed': '2',
          'status': '2 Remaining',
        },
      ],
    );
  }

  // ── Private mock data ─────────────────────────────────────────────────────

  static List<ProjectFile> _mockFileList() => [
    const ProjectFile(
      path: 'main.py',
      language: 'Python',
      lines: 142,
      hasIssues: true,
    ),
    const ProjectFile(
      path: 'utils/helper.py',
      language: 'Python',
      lines: 87,
      hasIssues: true,
    ),
    const ProjectFile(path: 'utils/logger.py', language: 'Python', lines: 45),
    const ProjectFile(
      path: 'api/routes.js',
      language: 'JavaScript',
      lines: 210,
      hasIssues: true,
    ),
    const ProjectFile(path: 'database.py', language: 'Python', lines: 165),
    const ProjectFile(
      path: 'auth/jwt.js',
      language: 'JavaScript',
      lines: 78,
      hasIssues: true,
    ),
    const ProjectFile(
      path: 'models/user.py',
      language: 'Python',
      lines: 98,
      hasIssues: true,
    ),
    const ProjectFile(path: 'requirements.txt', language: 'Text', lines: 12),
    const ProjectFile(
      path: 'tests/test_main.py',
      language: 'Python',
      lines: 55,
    ),
  ];

  static String _mockFileContent(String filePath) {
    if (filePath.endsWith('.py')) {
      return '''# $filePath
import os
from typing import Optional

def get_user_id(user_data: Optional[dict]) -> Optional[int]:
    """Returns the user ID from user data dict."""
    return user_data["id"]  # BUG: no None check

def connect_db():
    host = "localhost"
    password = "admin123"  # SECURITY: hardcoded credentials
    return {"host": host, "password": password}

class UserManager:
    def __init__(self):
        self.users = []

    def add_user(self, user):
        self.users.append(user)
        return True
''';
    }
    return '''// $filePath
const express = require('express');
const router = express.Router();

router.get('/user', (req, res) => {
  const userId = req.query.id;
  // XSS: unescaped user input
  res.send('<h1>' + userId + '</h1>');
});

module.exports = router;
''';
  }

  static List<StaticAnalysisResult> _mockStaticResults() => [
    const StaticAnalysisResult(
      filePath: 'utils/helper.py',
      issueType: 'Bug',
      description:
          'Potential NullPointerException — no None check before dict access.',
      beforeCode: 'def get_user_id(user_data):\n    return user_data["id"]',
      afterCode:
          'def get_user_id(user_data):\n    if user_data is None:\n        return None\n    return user_data.get("id")',
      lineNumber: 47,
      confidence: 98,
    ),
    const StaticAnalysisResult(
      filePath: 'api/routes.js',
      issueType: 'Security',
      description:
          'XSS vulnerability — unescaped user input rendered directly in DOM.',
      beforeCode: "res.send('<h1>' + userId + '</h1>');",
      afterCode:
          "const safe = escapeHtml(userId);\nres.send(`<h1>\${safe}</h1>`);",
      lineNumber: 7,
      confidence: 95,
    ),
    const StaticAnalysisResult(
      filePath: 'auth/jwt.js',
      issueType: 'Security',
      description:
          'Hardcoded JWT secret. Should be pulled from environment variables.',
      beforeCode: "const token = jwt.sign(payload, 'super_secret_123');",
      afterCode: "const token = jwt.sign(payload, process.env.JWT_SECRET);",
      lineNumber: 23,
      confidence: 99,
    ),
    const StaticAnalysisResult(
      filePath: 'main.py',
      issueType: 'Code Smell',
      description: 'Hardcoded database credentials in source file.',
      beforeCode: 'password = "admin123"',
      afterCode: 'password = os.getenv("DB_PASSWORD")',
      lineNumber: 12,
      confidence: 97,
    ),
  ];
}
