import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 3, color: kInk),
            ),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: AppText.muted),
          ],
        ),
      ),
    );
  }
}

class LoadErrorView extends StatelessWidget {
  const LoadErrorView({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, color: kMuted, size: 36),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: AppText.muted),
          ],
        ),
      ),
    );
  }
}
