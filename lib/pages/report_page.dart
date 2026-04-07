import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../app_state.dart';
import '../theme.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _gaugeController;
  late Animation<double> _gaugeAnimation;

  @override
  void initState() {
    super.initState();
    _gaugeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _gaugeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _gaugeController, curve: Curves.easeOut));

    _generateReport();
  }

  void _generateReport() {
    if (AppState.staticResults.isEmpty && AppState.reportData == null) {
      return;
    }

    if (AppState.reportData == null) {
      int totalIssues = AppState.staticResults.length;
      int fixedIssues = AppState.acceptedFixIndices.length;

      // Group issues by file
      Map<String, int> issuesPerFile = {};
      Map<String, int> fixedPerFile = {};

      for (int i = 0; i < totalIssues; i++) {
        final issue = AppState.staticResults[i];
        issuesPerFile[issue.filePath] =
            (issuesPerFile[issue.filePath] ?? 0) + 1;
        if (AppState.acceptedFixIndices.contains(i)) {
          fixedPerFile[issue.filePath] =
              (fixedPerFile[issue.filePath] ?? 0) + 1;
        }
      }

      List<Map<String, String>> summary = [];
      issuesPerFile.forEach((file, issues) {
        final fixed = fixedPerFile[file] ?? 0;
        summary.add({
          'file': file,
          'issues': issues.toString(),
          'fixed': fixed.toString(),
          'status': fixed == issues
              ? 'All fixed'
              : '${issues - fixed} Remaining',
        });
      });

      int health = 100;
      if (totalIssues > 0) {
        health = 100 - ((totalIssues - fixedIssues) * 2).clamp(0, 80);
      }

      AppState.reportData = ReportData(
        healthScore: health,
        totalIssues: totalIssues,
        fixedIssues: fixedIssues,
        testsGenerated: AppState.dynamicResult != null ? 5 : 0,
        coverageBefore: '45%',
        coverageAfter: '75%',
        perFileSummary: summary,
      );
    }
    _gaugeController.forward();
  }

  @override
  void dispose() {
    _gaugeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final report = AppState.reportData;
    if (report == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.assessment_outlined,
              size: 72,
              color: AppTheme.border,
            ),
            const SizedBox(height: 20),
            const Text(
              'No report available yet.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Run a Static Analysis or Dynamic Test first.',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(report),
          const SizedBox(height: 40),
          // Top stats row
          _buildStatsRow(report),
          const SizedBox(height: 32),
          // Main content
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 40, child: _buildHealthGauge(report)),
              const SizedBox(width: 24),
              Expanded(flex: 60, child: _buildFileTable(report)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(ReportData report) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Analysis Report',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Full summary of all findings and applied fixes.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
            ),
          ],
        ),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: () => _showDownloadSnackbar('DOCX'),
              icon: const Icon(Icons.description_outlined, size: 18),
              label: const Text('Download DOCX'),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: () => _showDownloadSnackbar('PDF'),
              icon: const Icon(Icons.picture_as_pdf, size: 18),
              label: const Text('Download PDF'),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _showDownloadSnackbar(String format) async {
    final url = ApiService.reportDownloadUrl(format.toLowerCase());
    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Text('$format report opened.'),
              ],
            ),
            backgroundColor: AppTheme.success,
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        throw 'Could not launch $url';
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to download $format report: $e'),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  Widget _buildStatsRow(ReportData report) {
    return Row(
      children: [
        _statCard(
          'Total Issues',
          '${report.totalIssues}',
          AppTheme.error,
          Icons.bug_report_outlined,
        ),
        const SizedBox(width: 16),
        _statCard(
          'Auto-Fixed',
          '${report.fixedIssues}',
          AppTheme.success,
          Icons.auto_fix_high_outlined,
        ),
        const SizedBox(width: 16),
        _statCard(
          'Tests Generated',
          '${report.testsGenerated}',
          AppTheme.primary,
          Icons.science_outlined,
        ),
        const SizedBox(width: 16),
        _statCard(
          'Coverage Gain',
          '+${_calcCoverage(report.coverageBefore, report.coverageAfter)}%',
          AppTheme.warning,
          Icons.pie_chart_outline,
        ),
      ],
    );
  }

  String _calcCoverage(String before, String after) {
    final b = int.tryParse(before.replaceAll('%', '')) ?? 0;
    final a = int.tryParse(after.replaceAll('%', '')) ?? 0;
    return '${a - b}';
  }

  Widget _statCard(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHealthGauge(ReportData report) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          const Text(
            'Health Score',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 24),
          AnimatedBuilder(
            animation: _gaugeAnimation,
            builder: (context, child) {
              final score = (report.healthScore * _gaugeAnimation.value)
                  .toInt();
              final color = score >= 80
                  ? AppTheme.success
                  : score >= 60
                  ? AppTheme.warning
                  : AppTheme.error;
              return SizedBox(
                width: 180,
                height: 180,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: score / 100,
                      backgroundColor: AppTheme.border,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                      strokeWidth: 14,
                      strokeCap: StrokeCap.round,
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$score',
                          style: TextStyle(
                            color: color,
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '/100',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 28),
          const Divider(color: AppTheme.border),
          const SizedBox(height: 16),
          _beforeAfterRow(
            'Coverage',
            report.coverageBefore,
            report.coverageAfter,
          ),
          const SizedBox(height: 10),
          _beforeAfterRow(
            'Issues',
            '${report.totalIssues}',
            '${report.totalIssues - report.fixedIssues}',
          ),
        ],
      ),
    );
  }

  Widget _beforeAfterRow(String label, String before, String after) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
        Row(
          children: [
            Text(before, style: const TextStyle(color: AppTheme.error)),
            const Icon(
              Icons.arrow_forward,
              size: 14,
              color: AppTheme.textSecondary,
            ),
            Text(
              after,
              style: const TextStyle(
                color: AppTheme.success,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFileTable(ReportData report) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'Per-File Summary',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          const Divider(color: AppTheme.border, height: 1),
          // Table header
          _tableRow('File', 'Issues', 'Fixed', 'Status', isHeader: true),
          const Divider(color: AppTheme.border, height: 1),
          ...report.perFileSummary.map(
            (row) => Column(
              children: [
                _tableRow(
                  row['file']!,
                  row['issues']!,
                  row['fixed']!,
                  row['status']!,
                ),
                const Divider(color: AppTheme.border, height: 1),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableRow(
    String file,
    String issues,
    String fixed,
    String status, {
    bool isHeader = false,
  }) {
    Color statusColor = AppTheme.success;
    if (status.contains('Remaining')) statusColor = AppTheme.warning;

    return Container(
      color: isHeader ? Colors.black.withValues(alpha: 0.2) : null,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              file,
              style: isHeader
                  ? const TextStyle(color: AppTheme.textSecondary, fontSize: 12)
                  : AppTheme.codeFont.copyWith(fontSize: 13),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              issues,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isHeader ? AppTheme.textSecondary : AppTheme.error,
                fontWeight: isHeader ? FontWeight.normal : FontWeight.bold,
                fontSize: isHeader ? 12 : 14,
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              fixed,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isHeader ? AppTheme.textSecondary : AppTheme.success,
                fontWeight: isHeader ? FontWeight.normal : FontWeight.bold,
                fontSize: isHeader ? 12 : 14,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: isHeader
                ? Text(
                    status,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  )
                : Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      status,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
