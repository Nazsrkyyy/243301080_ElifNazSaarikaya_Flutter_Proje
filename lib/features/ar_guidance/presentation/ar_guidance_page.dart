import 'package:flutter/material.dart';

import 'ar_guidance_impl_stub.dart';

class ArGuidancePage extends StatelessWidget {
  const ArGuidancePage({super.key});

  static const routePath = '/ar';
  static const routeName = 'ar';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AR kılavuz'),
      ),
      body: buildArGuidanceBody(context),
    );
  }
}
