import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/route_names.dart';
import '../../core/services/api_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_button.dart';

class UploadReceiptPage extends ConsumerStatefulWidget {
  const UploadReceiptPage({super.key});

  @override
  ConsumerState<UploadReceiptPage> createState() => _UploadReceiptPageState();
}

class _UploadReceiptPageState extends ConsumerState<UploadReceiptPage> {
  File? _selectedFile;
  bool _isProcessing = false;
  List<ReceiptHistory> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }
  Future<void> _loadHistory() async {
    try {
      final apiService = ref.read(apiServiceProvider);
      final response = await apiService.get('/receipts');
      setState(() {
        _history = (response.data as List)
            .map((e) => ReceiptHistory.fromJson(e))
            .toList();
      });
    } catch (e) {
      // Silently fail for history load
    }
  }

  Future<void> _pickImage(String sourceLabel) async {
    setState(() {
      _selectedFile = File('/mock/$sourceLabel-receipt.jpg');
    });
  }

  Future<void> _processReceipt() async {
    if (_selectedFile == null) return;
    
    setState(() => _isProcessing = true);
    
    try {
      final apiService = ref.read(apiServiceProvider);
      await apiService.processReceipt(_selectedFile);
      
      if (mounted) {
        _showResultBanner(true);
        _loadHistory();
        setState(() => _selectedFile = null);
      }
    } catch (e) {
      if (mounted) {
        _showResultBanner(false);
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showResultBanner(bool success) {
    ScaffoldMessenger.of(context).showMaterialBanner(
      MaterialBanner(
        content: Text(
          success 
              ? 'Receipt processed. Inventory updated.'
              : 'Failed to process receipt. Please try again.',
        ),
        leading: Icon(
          success ? Icons.check_circle : Icons.error,
          color: success ? Colors.green : Colors.red,
        ),
        backgroundColor: success 
            ? Colors.green.withValues(alpha: 0.1) 
            : Colors.red.withValues(alpha: 0.1),
        actions: [
          if (success)
            TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
                context.go(RouteNames.dashboard);
              },
              child: const Text('View dashboard'),
            )
          else
            TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
              },
              child: const Text('Try again'),
            ),
          TextButton(
            onPressed: () => ScaffoldMessenger.of(context).hideCurrentMaterialBanner(),
            child: const Text('Dismiss'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload receipt'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Upload card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    if (_selectedFile == null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: _UploadOption(
                              icon: Icons.camera_alt_outlined,
                              label: 'Take photo',
                              onTap: () => _pickImage('camera'),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _UploadOption(
                              icon: Icons.folder_outlined,
                              label: 'Choose file',
                              onTap: () => _pickImage('gallery'),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 200,
                          width: double.infinity,
                          color: theme.colorScheme.surfaceContainer,
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.receipt_long,
                                size: 56,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _selectedFile!.path.split('/').last,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: () => setState(() => _selectedFile = null),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Choose different file'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (_selectedFile != null) ...[
              if (_isProcessing) ...[
                LinearProgressIndicator(
                  backgroundColor: theme.colorScheme.surfaceContainer,
                  valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                ),
                const SizedBox(height: 16),
                Text(
                  'Processing receipt...',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ] else ...[
                LoadingButton(
                  text: 'Process receipt',
                  onPressed: _processReceipt,
                ),
              ],
              const SizedBox(height: 32),
            ],
            // History section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent uploads',
                  style: theme.textTheme.titleMedium,
                ),
                TextButton(
                  onPressed: _loadHistory,
                  child: const Text('Refresh'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_history.isEmpty)
              const EmptyState(message: 'No uploads yet')
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _history.length,
                itemBuilder: (context, index) {
                  final item = _history[index];
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        item.status == 'processed' 
                            ? Icons.check_circle 
                            : Icons.error_outline,
                        color: item.status == 'processed' 
                            ? Colors.green 
                            : theme.colorScheme.error,
                      ),
                      title: Text(item.filename),
                      subtitle: Text(item.date),
                      trailing: Chip(
                        label: Text(
                          item.status,
                          style: TextStyle(
                            color: item.status == 'processed' 
                                ? Colors.green 
                                : theme.colorScheme.error,
                          ),
                        ),
                        backgroundColor: item.status == 'processed'
                            ? Colors.green.withValues(alpha: 0.1)
                            : theme.colorScheme.error.withValues(alpha: 0.1),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _UploadOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _UploadOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 32),
        decoration: BoxDecoration(
          border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 40, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text(label, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class ReceiptHistory {
  final String filename;
  final String date;
  final String status;

  ReceiptHistory({
    required this.filename,
    required this.date,
    required this.status,
  });

  factory ReceiptHistory.fromJson(Map<String, dynamic> json) {
    return ReceiptHistory(
      filename: json['filename'],
      date: json['created_at'],
      status: json['status'],
    );
  }
}
