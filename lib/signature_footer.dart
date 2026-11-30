import 'package:flutter/material.dart';

class AppSignatureFooter extends StatelessWidget {
  const AppSignatureFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12.0, bottom: 8.0),
      child: Text(
        'Powered by M. A-R Niazi FDR-2249 SKP 03024027069',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
              letterSpacing: 0.3,
            ),
      ),
    );
  }
}