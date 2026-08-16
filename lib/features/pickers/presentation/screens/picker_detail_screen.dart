import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/features/pickers/domain/picker_option.dart';
import 'package:random_picker/features/pickers/presentation/view_models/picker_detail_view_model.dart';
import 'package:random_picker/features/pickers/presentation/widgets/option_label_sheet.dart';

/// Detail screen for a single picker: lists its options with add, rename,
/// and delete actions.
class PickerDetailScreen extends ConsumerWidget {
  const PickerDetailScreen({required this.pickerId, super.key});

  final int pickerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(pickerDetailsProvider(pickerId));
    return Scaffold(
      appBar: AppBar(
        title: Text(details.value?.picker.name ?? 'Picker'),
      ),
      body: details.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const _ErrorState(),
        data: (pickerDetails) => pickerDetails == null
            ? const _NotFoundState()
            : pickerDetails.options.isEmpty
                ? const _EmptyOptionsState()
                : _OptionList(
                    pickerId: pickerId,
                    options: pickerDetails.options,
                  ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => unawaited(
          showOptionLabelSheet(context, ref, pickerId: pickerId),
        ),
        tooltip: 'Add option',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _OptionList extends ConsumerWidget {
  const _OptionList({required this.pickerId, required this.options});

  final int pickerId;
  final List<PickerOption> options;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: options.length,
      itemBuilder: (context, index) {
        final option = options[index];
        return ListTile(
          title: Text(option.label),
          trailing: PopupMenuButton<_OptionAction>(
            onSelected: (action) =>
                _handleAction(context, ref, option, action),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _OptionAction.rename,
                child: Text('Rename'),
              ),
              PopupMenuItem(
                value: _OptionAction.delete,
                child: Text('Delete'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _handleAction(
    BuildContext context,
    WidgetRef ref,
    PickerOption option,
    _OptionAction action,
  ) {
    switch (action) {
      case _OptionAction.rename:
        unawaited(
          showOptionLabelSheet(
            context,
            ref,
            pickerId: pickerId,
            optionId: option.id,
            initialLabel: option.label,
          ),
        );
      case _OptionAction.delete:
        unawaited(_deleteWithUndo(context, ref, option));
    }
  }

  Future<void> _deleteWithUndo(
    BuildContext context,
    WidgetRef ref,
    PickerOption option,
  ) async {
    final viewModel = ref.read(pickerDetailViewModelProvider);
    await viewModel.deleteOption(option.id);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Deleted "${option.label}"'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => unawaited(
            viewModel.addOption(option.pickerId, option.label),
          ),
        ),
      ),
    );
  }
}

enum _OptionAction { rename, delete }

class _EmptyOptionsState extends StatelessWidget {
  const _EmptyOptionsState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.list_alt_outlined,
              size: 64,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text('No options yet', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Add an option to get this picker started.',
              style: textTheme.bodyMedium
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _NotFoundState extends StatelessWidget {
  const _NotFoundState();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('This picker no longer exists.'));
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: colorScheme.error),
            const SizedBox(height: 16),
            const Text(
              'Something went wrong loading this picker.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
