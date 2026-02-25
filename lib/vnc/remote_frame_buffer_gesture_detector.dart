import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart' hide Image;
import 'remote_frame_buffer_isolate_messages.dart';
import 'package:fpdart/fpdart.dart' hide State;

/// Tracks the last known pointer position for use by the VNC keyboard toolbar
/// (e.g. right-click at last touch position).
Offset lastKnownPointerPosition = Offset.zero;

class RemoteFrameBufferGestureDetector extends StatefulWidget {
  final Image image;
  final Size remoteFrameBufferWidgetSize;
  final Option<SendPort> sendPort;
  final Widget child;

  const RemoteFrameBufferGestureDetector({
    super.key,
    required this.image,
    required this.remoteFrameBufferWidgetSize,
    required this.sendPort,
    required this.child,
  });

  @override
  State<RemoteFrameBufferGestureDetector> createState() =>
      _RemoteFrameBufferGestureDetectorState();
}

class _RemoteFrameBufferGestureDetectorState
    extends State<RemoteFrameBufferGestureDetector> {
  int _toFbX(double localX) {
    if (widget.remoteFrameBufferWidgetSize.width == 0) return 0;
    return (localX /
            widget.remoteFrameBufferWidgetSize.width *
            widget.image.width)
        .toInt();
  }

  int _toFbY(double localY) {
    if (widget.remoteFrameBufferWidgetSize.height == 0) return 0;
    return (localY /
            widget.remoteFrameBufferWidgetSize.height *
            widget.image.height)
        .toInt();
  }

  void _sendPointer({
    bool button1Down = false,
    bool button2Down = false,
    bool button3Down = false,
    bool button4Down = false,
    bool button5Down = false,
    required int x,
    required int y,
  }) {
    widget.sendPort.match(
      () {},
      (SendPort sendPort) => sendPort.send(
        RemoteFrameBufferIsolateSendMessage.pointerEvent(
          button1Down: button1Down,
          button2Down: button2Down,
          button3Down: button3Down,
          button4Down: button4Down,
          button5Down: button5Down,
          button6Down: false,
          button7Down: false,
          button8Down: false,
          x: x,
          y: y,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerSignal: (PointerSignalEvent event) {
        if (event is PointerScrollEvent) {
          final x = _toFbX(event.localPosition.dx);
          final y = _toFbY(event.localPosition.dy);
          final scrollUp = event.scrollDelta.dy < 0;
          // Press scroll button
          _sendPointer(
            button4Down: scrollUp,
            button5Down: !scrollUp,
            x: x,
            y: y,
          );
          // Release immediately
          Future.microtask(() => _sendPointer(x: x, y: y));
        }
      },
      child: GestureDetector(
        // Left click
        onTapDown: (details) {
          final x = _toFbX(details.localPosition.dx);
          final y = _toFbY(details.localPosition.dy);
          lastKnownPointerPosition =
              Offset(x.toDouble(), y.toDouble());
          _sendPointer(button1Down: true, x: x, y: y);
        },
        onTapUp: (details) {
          final x = _toFbX(details.localPosition.dx);
          final y = _toFbY(details.localPosition.dy);
          _sendPointer(x: x, y: y);
        },
        // Right click
        onSecondaryTapDown: (details) {
          final x = _toFbX(details.localPosition.dx);
          final y = _toFbY(details.localPosition.dy);
          lastKnownPointerPosition =
              Offset(x.toDouble(), y.toDouble());
          _sendPointer(button3Down: true, x: x, y: y);
        },
        onSecondaryTapUp: (details) {
          final x = _toFbX(details.localPosition.dx);
          final y = _toFbY(details.localPosition.dy);
          _sendPointer(x: x, y: y);
        },
        // Drag (pan) — mouse move with left button held
        onPanStart: (details) {
          final x = _toFbX(details.localPosition.dx);
          final y = _toFbY(details.localPosition.dy);
          lastKnownPointerPosition =
              Offset(x.toDouble(), y.toDouble());
          _sendPointer(button1Down: true, x: x, y: y);
        },
        onPanUpdate: (details) {
          final x = _toFbX(details.localPosition.dx);
          final y = _toFbY(details.localPosition.dy);
          lastKnownPointerPosition =
              Offset(x.toDouble(), y.toDouble());
          _sendPointer(button1Down: true, x: x, y: y);
        },
        onPanEnd: (details) {
          final x = lastKnownPointerPosition.dx.toInt();
          final y = lastKnownPointerPosition.dy.toInt();
          _sendPointer(x: x, y: y);
        },
        child: widget.child,
      ),
    );
  }
}
