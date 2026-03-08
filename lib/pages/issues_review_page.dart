import 'package:flutter/material.dart';
import '../theme.dart';

class IssuesReviewPage extends StatefulWidget {
  const IssuesReviewPage({super.key});

  @override
  State<IssuesReviewPage> createState() => _IssuesReviewPageState();
}

class _IssuesReviewPageState extends State<IssuesReviewPage> {
  int? _selectedIssueIndex;

  final List<Map<String, dynamic>> _mockIssues = [
    {
      'file': 'utils/helper.py',
      'line': 47,
      'type': 'Bug',
      'lang': 'Python',
      'desc':
          'Potential NullPointerException if user data is None before accessing id.',
      'before': 'def get_user_id(user_data):\n    return user_data["id"]',
      'after':
          'def get_user_id(user_data):\n    if user_data is None:\n        return None\n    return user_data.get("id")',
      'explanation':
          'The original code attempts to access the "id" key without checking if the dictionary exists, leading to a crash. The fix adds a None check and uses the safer .get() dictionary method.',
      'confidence': 98,
    },
    {
      'file': 'main.js',
      'line': 112,
      'type': 'Security',
      'lang': 'JavaScript',
      'desc':
          'XSS vulnerability. Unescaped user input rendered directly in the DOM.',
      'before': 'document.getElementById("output").innerHTML = userInput;',
      'after': 'document.getElementById("output").textContent = userInput;',
      'explanation':
          'Using innerHTML with raw user input allows malicious scripts to run (XSS). Changing to textContent ensures the browser treats the input strictly as text, neutralizing the attack vector.',
      'confidence': 95,
    },
    {
      'file': 'api/auth.js',
      'line': 23,
      'type': 'Code Smell',
      'lang': 'JavaScript',
      'desc': 'Hardcoded secret token used for JWT signing.',
      'before': 'const token = jwt.sign(payload, "super_secret_key_123");',
      'after': 'const token = jwt.sign(payload, process.env.JWT_SECRET);',
      'explanation':
          'Hardcoding secrets in source code is bad practice and leads to security breaches. The fix pulls the secret from an environment variable.',
      'confidence': 99,
    },
  ];

  @override
  Widget build(BuildContext context) {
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

  Widget _buildStatsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: _buildStatCard(
            'Total Issues',
            '24',
            Icons.bug_report,
            AppTheme.error,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Auto-Fixed',
            '18',
            Icons.auto_fix_normal,
            AppTheme.primary,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Warnings',
            '6',
            Icons.warning_amber,
            AppTheme.warning,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Tests Generated',
            '12',
            Icons.science,
            AppTheme.success,
          ),
        ),
        const SizedBox(width: 32),
        Column(
          children: [
            ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.done_all),
              label: const Text('Accept All Fixes'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.success,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {},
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
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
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
      itemCount: _mockIssues.length,
      itemBuilder: (context, index) {
        final issue = _mockIssues[index];
        final isSelected = _selectedIssueIndex == index;

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(
            side: BorderSide(
              color: isSelected ? AppTheme.primary : AppTheme.border,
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
                  _buildBadge(issue['type'], _getColorForType(issue['type'])),
                  const SizedBox(width: 8),
                  _buildBadge(
                    issue['lang'],
                    AppTheme.surface,
                    border: AppTheme.border,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${issue['file']}:${issue['line']}',
                    style: AppTheme.codeFont.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  issue['desc'],
                  style: TextStyle(color: AppTheme.textPrimary),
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
                      Text(
                        'Diff Review',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildCodeDiff(issue['before'], issue['after']),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {},
                            icon: const Icon(
                              Icons.close,
                              color: AppTheme.error,
                            ),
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
                            onPressed: () {},
                            icon: const Icon(Icons.check),
                            label: const Text('Accept Fix'),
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

    final issue = _mockIssues[_selectedIssueIndex!];

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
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
          Text(
            'Why this was flagged:',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            issue['desc'],
            style: TextStyle(color: AppTheme.textPrimary, height: 1.5),
          ),
          const SizedBox(height: 24),
          Text(
            'What the fix does:',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            issue['explanation'],
            style: TextStyle(color: AppTheme.textPrimary, height: 1.5),
          ),
          const SizedBox(height: 32),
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
                  '${issue['confidence']}%',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primary,
                  ),
                ),
              ],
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
                Text(before, style: AppTheme.codeFont),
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
                Text(after, style: AppTheme.codeFont),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Color _getColorForType(String type) {
    if (type == 'Bug') return AppTheme.error;
    if (type == 'Security') return AppTheme.error;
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
