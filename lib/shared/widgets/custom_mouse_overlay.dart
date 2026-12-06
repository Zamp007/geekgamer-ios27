import 'package:flutter/material.dart';
import '../../core/input/ios27_input_service.dart';
import '../../core/models/mapping_models.dart';
import '../../core/theme/app_theme.dart';

/// Reconstructed `MouseEventCaptureLayer` & `CustomMouseCursor`
/// (`package:geekgamer/mouse/MouseEventCaptureLayer.dart` & `CustomMouseCursor.dart`).
///
/// Captures hardware keyboard + mouse events on iOS 27 (and fallback pointer/hover events)
/// and optionally renders the Geekgamer virtual tactical cursor.
class MouseEventCaptureLayer extends StatefulWidget {
  final IOS27InputService inputService;
  final MouseCursorStyle cursorStyle;
  final bool showVirtualCursor;
  final Widget child;

  const MouseEventCaptureLayer({
    super.key,
    required this.inputService,
    required this.cursorStyle,
    this.showVirtualCursor = false,
    required this.child,
  });

  @override
  State<MouseEventCaptureLayer> createState() => _MouseEventCaptureLayerState();
}

class _MouseEventCaptureLayerState extends State<MouseEventCaptureLayer> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'GeekgamerGlobalKbmFocus');

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: widget.inputService.handleFlutterKeyEvent,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerHover: (event) {
          widget.inputService
              .handleSyntheticMouseMove(event.delta.dx, event.delta.dy);
        },
        onPointerMove: (event) {
          if (event.buttons != 0) {
            widget.inputService
                .handleSyntheticMouseMove(event.delta.dx, event.delta.dy);
          }
        },
        child: Stack(
          children: [
            widget.child,
            if (widget.showVirtualCursor &&
                widget.cursorStyle != MouseCursorStyle.hiddenWhenLocked)
              AnimatedBuilder(
                animation: widget.inputService,
                builder: (context, _) {
                  final size = MediaQuery.of(context).size;
                  final x = widget.inputService.cursorX * size.width;
                  final y = widget.inputService.cursorY * size.height;
                  return Positioned(
                    left: x - 12,
                    top: y - 12,
                    child: IgnorePointer(
                      child: _buildCursorGlyph(widget.cursorStyle),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCursorGlyph(MouseCursorStyle style) {
    switch (style) {
      case MouseCursorStyle.classicArrow:
        return const Icon(Icons.near_me, color: AppTheme.accentCyan, size: 22);
      case MouseCursorStyle.tacticalCrosshair:
        return Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.accentCyan, width: 2),
          ),
          child: Center(
            child: Container(
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                color: AppTheme.accentGreen,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
      case MouseCursorStyle.neonDot:
        return Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: AppTheme.accentCyan,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppTheme.accentCyan.withValues(alpha: 0.7),
                blurRadius: 8,
              ),
            ],
          ),
        );
      case MouseCursorStyle.hiddenWhenLocked:
        return const SizedBox.shrink();
    }
  }
}
