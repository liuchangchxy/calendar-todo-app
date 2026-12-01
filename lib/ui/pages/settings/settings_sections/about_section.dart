import 'package:flutter/material.dart';

import 'package:dayspark/ui/pages/about/about_page.dart';

/// Settings · 关于 (R9.1 §15.9).
///
/// Version, update check, repository link, feedback and licences live in the
/// Settings content area. The left column therefore keeps "关于" selected while
/// the user reads them, instead of pushing a separate About route.
class AboutSection extends StatelessWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const AboutBody(shrinkWrap: true);
  }
}
