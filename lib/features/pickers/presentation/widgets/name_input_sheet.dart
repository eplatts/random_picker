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
  bool _submitting = false;
  String? _submitError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      await widget.onSubmit(_controller.text);
    } on Object {
      // Keep the sheet open so the user's input isn't lost.
      if (mounted) {
        setState(() {
          _submitting = false;
          _submitError = 'Could not save. Please try again.';
        });
      }
      return;
    }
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
              decoration: InputDecoration(
                labelText: 'Name',
                border: const OutlineInputBorder(),
                errorText: _submitError,
              ),
              onChanged: (_) {
                if (_submitError != null) {
                  setState(() => _submitError = null);
                }
              },
              validator: (value) => widget.validator(value ?? ''),
              onFieldSubmitted: (_) => unawaited(_submit()),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _submitting ? null : () => unawaited(_submit()),
              child: Text(widget.submitLabel),
            ),
          ],
        ),
      ),
    );
  }
}
