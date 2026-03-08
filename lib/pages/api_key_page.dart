import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../app_state.dart';
import '../theme.dart';
import 'main_layout.dart';

class ApiKeyPage extends StatefulWidget {
  const ApiKeyPage({super.key});

  @override
  State<ApiKeyPage> createState() => _ApiKeyPageState();
}

class _ApiKeyPageState extends State<ApiKeyPage> {
  final TextEditingController _keyController = TextEditingController();
  bool _obscureText = true;
  bool _isSaving = false;
  bool _isTesting = false;
  bool _saveSuccess = false;
  String? _errorMessage;
  String? _testMessage;
  bool _testSuccess = false;

  String _selectedProvider = 'groq';

  static const List<Map<String, String>> _providers = [
    {'value': 'groq', 'label': 'Groq'},
    {'value': 'gemini', 'label': 'Google Gemini'},
    {'value': 'openai', 'label': 'OpenAI'},
    {'value': 'kimi', 'label': 'Kimi'},
    {'value': 'anthropic', 'label': 'Anthropic'},
  ];

  @override
  void initState() {
    super.initState();
    _loadSavedKey();
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedKey() async {
    final saved = await ApiService.loadPersistedApiKey();
    if (!mounted) return;
    if (saved['api_key'] != null) {
      setState(() {
        _keyController.text = saved['api_key']!;
        _selectedProvider = saved['provider'] ?? 'groq';
        AppState.apiKey = saved['api_key'];
        AppState.selectedProvider = _selectedProvider;
      });
    }
  }

  /// SAVE — POST /setup/api-key
  Future<void> _saveKey() async {
    final key = _keyController.text.trim();
    if (key.isEmpty) {
      setState(() => _errorMessage = 'Please enter your API key.');
      return;
    }
    if (_isSaving || _isTesting) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
      _testMessage = null;
      _saveSuccess = false;
    });

    try {
      final result = await ApiService.saveApiKey(key, _selectedProvider);
      if (!mounted) return;

      // Persist locally
      await ApiService.persistApiKey(key, _selectedProvider);
      AppState.apiKey = key;
      AppState.selectedProvider = _selectedProvider;
      AppState.apiKeyValidated = true;

      setState(() {
        _saveSuccess = true;
        _isSaving = false;
      });

      _showToast(
        result['message']?.toString() ?? 'API key saved successfully.',
        isError: false,
      );

      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) {
        MainLayout.of(context)?.setApiKeyValidated();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = _errorMsg(e);
      });
    }
  }

  /// TEST — POST /setup/test
  Future<void> _testKey() async {
    final key = _keyController.text.trim();
    if (key.isEmpty) {
      setState(() => _errorMessage = 'Please enter your API key first.');
      return;
    }
    if (_isSaving || _isTesting) return;

    setState(() {
      _isTesting = true;
      _errorMessage = null;
      _testMessage = null;
    });

    try {
      final result = await ApiService.testApiKey(_selectedProvider);
      if (!mounted) return;

      final success = result['success'] == true;
      final msg =
          result['message']?.toString() ??
          result['response']?.toString() ??
          'Test complete.';
      setState(() {
        _isTesting = false;
        _testMessage = msg;
        _testSuccess = success;
      });
      if (!success) {
        _showToast(msg, isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isTesting = false;
        _testMessage = _errorMsg(e);
        _testSuccess = false;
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
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 500,
            padding: const EdgeInsets.all(48),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppTheme.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 40,
                  offset: const Offset(0, 20),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Logo
                const Icon(
                  Icons.shield_outlined,
                  color: AppTheme.primary,
                  size: 56,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Inspectra AI',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Configure your AI provider to get started',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
                ),
                const SizedBox(height: 36),

                // Provider dropdown
                DropdownButtonFormField<String>(
                  value: _selectedProvider,
                  decoration: InputDecoration(
                    labelText: 'API Provider',
                    labelStyle: const TextStyle(color: AppTheme.textSecondary),
                    prefixIcon: const Icon(
                      Icons.cloud_outlined,
                      color: AppTheme.primary,
                    ),
                    filled: true,
                    fillColor: AppTheme.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppTheme.primary,
                        width: 2,
                      ),
                    ),
                  ),
                  dropdownColor: AppTheme.surface,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  items: _providers
                      .map(
                        (p) => DropdownMenuItem(
                          value: p['value'],
                          child: Text(p['label']!),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedProvider = val;
                        _saveSuccess = false;
                        _testMessage = null;
                      });
                    }
                  },
                ),
                const SizedBox(height: 20),

                // API Key input
                TextField(
                  controller: _keyController,
                  obscureText: _obscureText,
                  style: AppTheme.codeFont,
                  onSubmitted: (_) => _saveKey(),
                  onChanged: (_) => setState(() {
                    _errorMessage = null;
                    _saveSuccess = false;
                  }),
                  decoration: InputDecoration(
                    hintText: 'sk-xxxxxxxxxxxxxxxxxxxxxxxxxxxx',
                    hintStyle: AppTheme.codeFont.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                    prefixIcon: const Icon(
                      Icons.key_outlined,
                      color: AppTheme.primary,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureText
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: AppTheme.textSecondary,
                      ),
                      onPressed: () =>
                          setState(() => _obscureText = !_obscureText),
                    ),
                    filled: true,
                    fillColor: AppTheme.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppTheme.primary,
                        width: 2,
                      ),
                    ),
                    errorText: _errorMessage,
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.error),
                    ),
                  ),
                ),

                // Test result message
                if (_testMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (_testSuccess ? AppTheme.success : AppTheme.error)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color:
                            (_testSuccess ? AppTheme.success : AppTheme.error)
                                .withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      _testMessage!,
                      style: TextStyle(
                        color: _testSuccess ? AppTheme.success : AppTheme.error,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Save button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSaving || _isTesting || _saveSuccess
                        ? null
                        : _saveKey,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _saveSuccess
                          ? AppTheme.success
                          : AppTheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : _saveSuccess
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check_circle, color: Colors.white),
                              SizedBox(width: 8),
                              Text(
                                'Saved & Activated!',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          )
                        : const Text(
                            'Save API Key',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 12),

                // Test button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _isSaving || _isTesting ? null : _testKey,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: const BorderSide(color: AppTheme.border),
                      foregroundColor: AppTheme.textPrimary,
                    ),
                    child: _isTesting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.primary,
                            ),
                          )
                        : const Text(
                            'Test Connection',
                            style: TextStyle(fontSize: 15),
                          ),
                  ),
                ),

                const SizedBox(height: 24),
                const Divider(color: AppTheme.border),
                const SizedBox(height: 16),
                const Text(
                  'Your API key is stored locally and never sent to third parties.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
