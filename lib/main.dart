import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/app/app.dart';

void main() {
  runApp(const ProviderScope(child: RandomPickerApp()));
}
