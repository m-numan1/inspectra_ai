import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';

class TestGenerationPage extends StatefulWidget {
  const TestGenerationPage({super.key});

  @override
  State<TestGenerationPage> createState() => _TestGenerationPageState();
}

class _TestGenerationPageState extends State<TestGenerationPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<Map<String, dynamic>> _mockTests = [
    {
      'file': 'test_helper.py',
      'type': 'Unit Test',
      'coverage': '+12%',
      'code': '''import unittest
from utils.helper import get_user_id

class TestHelper(unittest.TestCase):
    def test_get_user_id_success(self):
        user = {"id": 123, "name": "Alice"}
        self.assertEqual(get_user_id(user), 123)

    def test_get_user_id_none(self):
        self.assertIsNone(get_user_id(None))

    def test_get_user_id_missing_key(self):
        user = {"name": "Bob"}
        self.assertIsNone(get_user_id(user))

if __name__ == '__main__':
    unittest.main()''',
    },
    {
      'file': 'test_auth.js',
      'type': 'Integration Test',
      'coverage': '+8%',
      'code': '''const request = require('supertest');
const app = require('../api/app');

describe('Auth Endpoint', () => {
  it('should deny access without token', async () => {
    const res = await request(app).get('/api/protected');
    expect(res.statusCode).toEqual(401);
  });

  it('should allow access with valid token', async () => {
    // Generate valid token for test user
    const token = generateTestToken();
    const res = await request(app)
      .get('/api/protected')
      .set('Authorization', `Bearer \${token}`);
    
    expect(res.statusCode).toEqual(200);
    expect(res.body).toHaveProperty('data');
  });
});''',
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _mockTests.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.science_outlined,
                        color: AppTheme.primary,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Generated Tests',
                        style: Theme.of(context).textTheme.displaySmall
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Inspect and apply AI-generated tests to your project.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.success.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Estimated Coverage Improvement',
                      style: TextStyle(color: AppTheme.success, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '+20%',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppTheme.success,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: AppTheme.border),
                      ),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      isScrollable: true,
                      indicatorColor: AppTheme.primary,
                      labelColor: AppTheme.primary,
                      unselectedLabelColor: AppTheme.textSecondary,
                      tabs: _mockTests
                          .map((t) => Tab(text: t['file']))
                          .toList(),
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: _mockTests
                          .map((t) => _buildTestViewer(t))
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestViewer(Map<String, dynamic> testFile) {
    return Column(
      children: [
        // Toolbar
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppTheme.border)),
          ),
          child: Row(
            children: [
              _buildBadge(testFile['type'], AppTheme.primary),
              const SizedBox(width: 12),
              _buildBadge('Coverage ${testFile['coverage']}', AppTheme.success),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: testFile['code']));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Code copied to clipboard')),
                  );
                },
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Copy'),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.download, size: 16),
                label: const Text('Apply Test'),
              ),
            ],
          ),
        ),
        // Code editor
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: AppTheme.background,
            child: SingleChildScrollView(
              child: Text(
                testFile['code'],
                style: AppTheme.codeFont.copyWith(height: 1.5),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
