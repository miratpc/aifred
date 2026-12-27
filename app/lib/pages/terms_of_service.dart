import 'package:flutter/material.dart';

class TermsOfServicePage extends StatelessWidget {
  const TermsOfServicePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms of Service'),
      ),
      body: const Padding(
        padding: EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Text(
            '''Terms of Service

By accessing or using this app, you agree to be bound by these terms. If you disagree with any part of the terms, then you may not access the service.

Use License:
Permission is granted to temporarily download one copy of the materials for personal, non-commercial use only. This is the grant of a license, not a transfer of title.

Disclaimer:
The materials on this app are provided on an 'as is' basis. We make no warranties and hereby disclaim all other warranties including, without limitation, implied warranties of merchantability or fitness.

Limitations:
In no event shall the creators be liable for any damages arising out of the use or inability to use the materials.

Modifications:
We may revise these terms of service at any time without notice. By using this app you agree to be bound by the then current version.

Governing Law:
These terms are governed by and construed in accordance with the laws of our local jurisdiction.

Thanks for reading this wall of seriousness. Carry on.
''',
          ),
        ),
      ),
    );
  }
}
