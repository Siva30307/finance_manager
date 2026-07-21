import 'package:flutter/material.dart';

/// A widget that overlays a semi-transparent loading indicator
/// on top of its child when [isLoading] is true.
///
/// Uses [AnimatedSwitcher] for smooth fade transitions between
/// the loading and normal states.
class LoadingOverlay extends StatelessWidget {
  /// Whether the loading overlay should be displayed.
  final bool isLoading;

  /// The child widget to display underneath the overlay.
  final Widget child;

  /// Optional message to display below the loading indicator.
  final String? message;

  const LoadingOverlay({
    super.key,
    required this.isLoading,
    required this.child,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // The main child content
        child,
        // Loading overlay with animation
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: isLoading
              ? Container(
                  key: const ValueKey('loading'),
                  color: Colors.black.withValues(alpha: 0.35),
                  child: Center(
                    child: Card(
                      elevation: 8,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 32, vertical: 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(),
                            if (message != null) ...[
                              const SizedBox(height: 16),
                              Text(
                                message!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('idle')),
        ),
      ],
    );
  }
}
