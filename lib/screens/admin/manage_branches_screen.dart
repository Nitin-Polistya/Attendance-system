import 'package:flutter/material.dart';

import 'package:demo_app/controllers/branch_management_controller.dart';
import 'package:demo_app/models/branch_model.dart';
import 'package:demo_app/repositories/branch_repository.dart';
import 'package:demo_app/repositories/branch_repository_scope.dart';

class ManageBranchesScreen extends StatefulWidget {
  const ManageBranchesScreen({super.key, this.repository});

  final BranchRepository? repository;

  @override
  State<ManageBranchesScreen> createState() => _ManageBranchesScreenState();
}

class _ManageBranchesScreenState extends State<ManageBranchesScreen> {
  BranchManagementController? _controller;

  BranchManagementController get _managementController => _controller!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= BranchManagementController(
      widget.repository ?? BranchRepositoryScope.of(context),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _openBranchDialog({BranchModel? branch}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _BranchEditorDialog(
        controller: _managementController,
        branch: branch,
      ),
    );
    if (!mounted || saved != true) return;
    _showMessage(
      branch == null
          ? 'Branch added successfully.'
          : 'Branch updated successfully.',
    );
  }

  Future<void> _setBranchActive(BranchModel branch) async {
    if (branch.isActive) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Deactivate Branch'),
          content: Text(
            'Deactivate "${branch.name}"? Existing references will remain safe, but the branch will no longer be selectable.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Deactivate'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    final failure = await _managementController.setBranchActive(
      branchId: branch.id,
      isActive: !branch.isActive,
    );
    if (!mounted) return;
    if (failure != null) {
      _showMessage(failure.message, isError: true);
      return;
    }
    _showMessage(
      branch.isActive
          ? 'Branch deactivated successfully.'
          : 'Branch reactivated successfully.',
    );
  }

  Widget _buildBranchCard(BranchModel branch) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        title: Text(
          branch.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Code: ${branch.code}'),
              Text('Display Order: ${branch.displayOrder}'),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: branch.isActive
                      ? Colors.green.withValues(alpha: 0.12)
                      : Colors.red.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  branch.isActive ? 'Active' : 'Inactive',
                  style: TextStyle(
                    color: branch.isActive ? Colors.green : Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              _openBranchDialog(branch: branch);
            } else if (value == 'toggle') {
              _setBranchActive(branch);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(
              value: 'toggle',
              child: Text(branch.isActive ? 'Deactivate' : 'Reactivate'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    final controller = _managementController;
    if (controller.status == BranchManagementStatus.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (controller.status == BranchManagementStatus.failure) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                controller.loadFailure?.message ??
                    'Branches could not be loaded.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: controller.retry,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (controller.branches.isEmpty) {
      return const Center(
        child: Text('No branches found. Add your first branch.'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      itemCount: controller.branches.length,
      itemBuilder: (context, index) =>
          _buildBranchCard(controller.branches[index]),
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _managementController,
      builder: (context, child) {
        return Scaffold(
          appBar: AppBar(title: const Text('Manage Branches')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _managementController.isSubmitting
                ? null
                : () => _openBranchDialog(),
            icon: const Icon(Icons.add),
            label: const Text('Add Branch'),
          ),
          body: _buildBody(),
        );
      },
    );
  }
}

class _BranchEditorDialog extends StatefulWidget {
  const _BranchEditorDialog({required this.controller, this.branch});

  final BranchManagementController controller;
  final BranchModel? branch;

  @override
  State<_BranchEditorDialog> createState() => _BranchEditorDialogState();
}

class _BranchEditorDialogState extends State<_BranchEditorDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _orderController;
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;
  String? _dialogError;

  @override
  void initState() {
    super.initState();
    final branch = widget.branch;
    _nameController = TextEditingController(text: branch?.name ?? '');
    _codeController = TextEditingController(text: branch?.code ?? '');
    _orderController = TextEditingController(
      text: branch?.displayOrder.toString() ?? '0',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _orderController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _dialogError = null;
    });

    final displayOrder = int.parse(_orderController.text.trim());
    final branch = widget.branch;
    final failure = branch == null
        ? await widget.controller.createBranch(
            code: _codeController.text,
            name: _nameController.text,
            displayOrder: displayOrder,
          )
        : await widget.controller.updateBranch(
            branchId: branch.id,
            code: _codeController.text,
            name: _nameController.text,
            displayOrder: displayOrder,
          );

    if (!mounted) return;
    if (failure != null) {
      setState(() {
        _isSaving = false;
        _dialogError = failure.message;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final branch = widget.branch;
    return AlertDialog(
      title: Text(branch == null ? 'Add Branch' : 'Edit Branch'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_dialogError != null) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _dialogError!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Branch Name',
                  border: OutlineInputBorder(),
                ),
                validator: widget.controller.validateName,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _codeController,
                readOnly: branch != null,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Branch Code',
                  border: const OutlineInputBorder(),
                  helperText: branch == null
                      ? 'Code is normalized to uppercase.'
                      : 'Branch codes are immutable after creation.',
                ),
                validator: widget.controller.validateCode,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _orderController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Display Order',
                  border: OutlineInputBorder(),
                ),
                validator: widget.controller.validateDisplayOrder,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          child: Text(_isSaving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}
