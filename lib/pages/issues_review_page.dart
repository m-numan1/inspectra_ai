import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme.dart';
import 'main_layout.dart';

class IssuesReviewPage extends StatefulWidget {
  const IssuesReviewPage({super.key});

  @override
  State<IssuesReviewPage> createState() => _IssuesReviewPageState();
}

class _IssuesReviewPageState extends State<IssuesReviewPage> {
  int? _selectedIssueIndex;

  // Track which fixes have been accepted/rejected
  final Set<int> _acceptedIndices = {};
  final Set<int> _rejectedIndices = {};

  List<StaticAnalysisResult> get _issues => AppState.staticResults;

  int get _totalIssues => _issues.length;
  int get _autoFixed => _acceptedIndices.length;
  int get _warnings =>
      _issues.where((r) => r.issueType == 'Warning' || r.issueType == 'Code Smell').length;

  void _acceptFix(int index) {
    setState(() {
      _acceptedIndices.add(index);
      _rejectedIndices.remove(index);
      AppState.acceptedFixIndices.add(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fix accepted.'),
        backgroundColor: AppTheme.success,
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _rejectFix(int index) {
    setState(() {
      _rejectedIndices.add(index);
      _acceptedIndices.remove(index);
      AppState.acceptedFixIndices.remove(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fix rejected.'),
        backgroundColor: AppTheme.error,
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _acceptAll() {
    setState(() {
      for (int i = 0; i < _issues.length; i++) {
        _acceptedIndices.add(i);
        AppState.acceptedFixIndices.add(i);
      }
      _rejectedIndices.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('All ${_issues.length} fixes accepted.'),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _rejectAll() {
    setState(() {
      _rejectedIndices.addAll(List.generate(_issues.length, (i) => i));
      _acceptedIndices.clear();
      AppState.acceptedFixIndices.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_issues.isEmpty) {
      return _buildEmptyState();
    }

    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        children: [
          _buildStatsRow(),
          const SizedBox(height: 32),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 70, child: _buildIssuesList()),
                const SizedBox(width: 32),
                Expanded(flex: 30, child: _buildRightPanel()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.bug_report_outlined,
            size: 80,
            color: AppTheme.border,
          ),
          const SizedBox(height: 24),
          const Text(
            'No issues found',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Run Static Analysis first to detect and review issues.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
          ),
          const SizedBox(height: 28),
          ElevatedButton.icon(
            onPressed: () => MainLayout.of(context)?.navigateTo(6),
            icon: const Icon(Icons.manage_search),
            label: const Text('Go to Static Analysis'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: _buildStatCard(
            'Total Issues',
            '$_totalIssues',
            Icons.bug_report,
            AppTheme.error,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Accepted Fixes',
            '$_autoFixed',
            Icons.auto_fix_normal,
            AppTheme.primary,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Warnings',
            '$_warnings',
            Icons.warning_amber,
            AppTheme.warning,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Remaining',
            '${_totalIssues - _autoFixed}',
            Icons.pending_outlined,
            AppTheme.textSecondary,
          ),
        ),
        const SizedBox(width: 32),
        Column(
          children: [
            ElevatedButton.icon(
              onPressed: _issues.isEmpty ? null : _acceptAll,
              icon: const Icon(Icons.done_all),
              label: const Text('Accept All Fixes'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.success,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _issues.isEmpty ? null : _rejectAll,
              child: const Text(
                'Reject All',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
              Text(
                value,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIssuesList() {
    return ListView.builder(
      itemCount: _issues.length,
      itemBuilder: (context, index) {
        final issue = _issues[index];
        final isSelected = _selectedIssueIndex == index;
        final isAccepted = _acceptedIndices.contains(index);
        final isRejected = _rejectedIndices.contains(index);

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(
            side: BorderSide(
              color: isAccepted
                  ? AppTheme.success
                  : isRejected
                  ? AppTheme.error
                  : isSelected
                  ? AppTheme.primary
                  : AppTheme.border,
              width: isSelected || isAccepted || isRejected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              onExpansionChanged: (expanded) {
                if (expanded) {
                  setState(() => _selectedIssueIndex = index);
                } else if (isSelected) {
                  setState(() => _selectedIssueIndex = null);
                }
              },
              title: Row(
                children: [
                  _buildBadge(issue.issueType, _getColorForType(issue.issueType)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${issue.filePath}  :  line ${issue.lineNumber}',
                      style: AppTheme.codeFont.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isAccepted)
                    _buildBadge('✓ Accepted', AppTheme.success)
                  else if (isRejected)
                    _buildBadge('✗ Rejected', AppTheme.error),
                  const SizedBox(width: 8),
                  Text(
                    '${issue.confidence}%',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  issue.description,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: AppTheme.border)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Diff Review',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildCodeDiff(issue.beforeCode, issue.afterCode),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton.icon(
                            onPressed: isRejected
                                ? null
                                : () => _rejectFix(index),
                            icon: const Icon(Icons.close, color: AppTheme.error),
                            label: const Text(
                              'Reject Fix',
                              style: TextStyle(color: AppTheme.error),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppTheme.error),
                            ),
                          ),
                          const SizedBox(width: 16),
                          ElevatedButton.icon(
                            onPressed: isAccepted
                                ? null
                                : () => _acceptFix(index),
                            icon: const Icon(Icons.check),
                            label: Text(isAccepted ? 'Accepted' : 'Accept Fix'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.success,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRightPanel() {
    if (_selectedIssueIndex == null) {
      return Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: const Center(
          child: Text(
            'Select an issue to view AI explanation.',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
        ),
      );
    }

    final issue = _issues[_selectedIssueIndex!];

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primary),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.auto_awesome, color: AppTheme.primary),
                SizedBox(width: 8),
                Text(
                  'AI Explanation',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _detailSection('File', issue.filePath),
            _detailSection('Line', '${issue.lineNumber}'),
            _detailSection('Issue Type', issue.issueType),
            const SizedBox(height: 8),
            Text(
              'Why this was flagged:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              issue.description,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'AI Confidence Score',
                    style: TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${issue.confidence}%',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _rejectedIndices.contains(_selectedIssueIndex)
                        ? null
                        : () => _rejectFix(_selectedIssueIndex!),
                    icon: const Icon(Icons.close, color: AppTheme.error, size: 16),
                    label: const Text('Reject', style: TextStyle(color: AppTheme.error)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.error),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _acceptedIndices.contains(_selectedIssueIndex)
                        ? null
                        : () => _acceptFix(_selectedIssueIndex!),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Accept'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.success,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailSection(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: AppTheme.codeFont.copyWith(
              color: AppTheme.textPrimary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCodeDiff(String before, String after) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Before',
                  style: TextStyle(
                    color: AppTheme.error,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  before.isEmpty ? '(no before code)' : before,
                  style: AppTheme.codeFont.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppTheme.success.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'After',
                  style: TextStyle(
                    color: AppTheme.success,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  after.isEmpty ? '(no fix available)' : after,
                  style: AppTheme.codeFont.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Color _getColorForType(String type) {
    if (type == 'Bug' || type == 'Security') return AppTheme.error;
    if (type == 'Warning' || type == 'Code Smell') return AppTheme.warning;
    return AppTheme.primary;
  }

  Widget _buildBadge(String text, Color color, {Color? border}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (border == null) ? color.withValues(alpha: 0.2) : color,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: border ?? color),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: border == null ? color : AppTheme.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
