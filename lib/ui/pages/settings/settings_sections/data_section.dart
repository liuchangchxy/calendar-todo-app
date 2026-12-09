import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'import_export_section.dart';

/// Data owns user content: tags classify it, the trash holds what was deleted,
/// and import/export moves it. Calendar configuration stays in its own group.
class DataSection extends ConsumerWidget {
  const DataSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // R9.1 §15.1: tags and trash are their own left-column items now, so
        // Data is only the interop workflows.
        const ImportExportSection(),
      ],
    );
  }
}
