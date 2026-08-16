import 'dart:async';

import 'package:flutter/material.dart';

/// Opens a bottom sheet collecting a single validated text field.
///
/// The same shape backs creating/renaming a picker and adding/renaming an
/// option — only the title, validator, and submit action differ.
Future<void> showNameInputSheet(
  BuildContext context, {
  required String title,
  required String submitLabel,
  required String? Function(String value) validator,
  required Future<void> Function(String value) onSubmit,
  String? initialValue,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _NameInputSheet(
      title: title,
      submitLabel: submitLabel,
      validator: validator,
      onSubmit: onSubmit,
      initialValue: initialValue,
    ),
  );
}

class _NameInputSheet extends StatefulWidget {
  const _NameInputSheet({
    required this.title,
    required this.submitLabel,
    required this.validator,
    required this.onSubmit,
    this.initialValue,
  });

  final String title;
  final String submitLabel;
  final String? Function(String value) validator;
  final Future<void> Function(String value) onSubmit;
  final String? initialValue;

  @override
  State<_NameInputSheet> createState() => _NameInputSheetState();
}

class _NameInputSheetState extends State<_NameInputSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    await widget.onSubmit(_controller.text);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Name',
                border: OutlineInputBorder(),
              ),
              validator: (value) => widget.validator(value ?? ''),
              onFieldSubmitted: (_) => unawaited(_submit()),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => unawaited(_submit()),
              child: Text(widget.submitLabel),
            ),
          ],
        ),
      ),
    );
  }
}
