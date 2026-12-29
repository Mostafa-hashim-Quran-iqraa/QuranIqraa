import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../home/phone_widgets.dart';

/// The lock screen as it will be. The picture is dragged, and grows between two
/// fingers; the frame around the ayah is dragged, and resized from its corners.
class LockPreview extends StatelessWidget {
  const LockPreview({
    required this.aspect,
    required this.frame,
    required this.picture,
    required this.crop,
    required this.onCrop,
    required this.text,
    required this.onDrag,
    required this.onDragEnd,
    super.key,
  });

  /// The screen's height for its width.
  final double aspect;
  final LockFrame frame;
  final ImageProvider? picture;
  final LockCrop crop;
  final ValueChanged<LockCrop> onCrop;
  final Uint8List? text;
  final ValueChanged<LockFrame> onDrag;
  final ValueChanged<LockFrame> onDragEnd;

  static const _touch = 40.0;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return AspectRatio(
      aspectRatio: 1 / aspect,
      child: LayoutBuilder(
        builder: (context, box) {
          final (w, h) = (box.maxWidth, box.maxHeight);
          final area = Rect.fromLTWH(
            frame.left * w,
            frame.top * h,
            frame.width * w,
            frame.height * h,
          );

          Widget corner({required bool left, required bool top}) {
            final at = Offset(
              left ? area.left : area.right,
              top ? area.top : area.bottom,
            );
            return Positioned(
              left: at.dx - _touch / 2,
              top: at.dy - _touch / 2,
              width: _touch,
              height: _touch,
              child: _Drag(
                onUpdate: (by) => onDrag(
                  frame.resized(
                    by.dx / w,
                    by.dy / h,
                    fromLeft: left,
                    fromTop: top,
                  ),
                ),
                onEnd: () => onDragEnd(frame),
                child: Center(
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.primary, width: 3),
                    ),
                  ),
                ),
              ),
            );
          }

          return ClipRRect(
            borderRadius: BorderRadius.circular(cardRadius),
            child: ColoredBox(
              color: c.field,
              // Left is left here, in both languages.
              child: Stack(
                textDirection: TextDirection.ltr,
                children: [
                  if (picture case final picture?)
                    Positioned.fill(
                      child: _Picture(
                        key: const Key('lock-picture'),
                        image: picture,
                        crop: crop,
                        onCrop: onCrop,
                      ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: h * 0.1,
                    child: IgnorePointer(
                      child: Text(
                        '9:41',
                        semanticsLabel: '',
                        textAlign: TextAlign.center,
                        textScaler: TextScaler.noScaling,
                        style: rubik(w * 0.2, weight: 600, color: Colors.white)
                            .copyWith(
                              shadows: const [
                                Shadow(color: Color(0x99000000), blurRadius: 6),
                              ],
                            ),
                      ),
                    ),
                  ),
                  Positioned.fromRect(
                    rect: area,
                    child: _Drag(
                      key: const Key('lock-frame'),
                      onUpdate: (by) =>
                          onDrag(frame.moved(by.dx / w, by.dy / h)),
                      onEnd: () => onDragEnd(frame),
                      child: CustomPaint(
                        foregroundPainter: const _Dashes(Colors.white),
                        child: switch (text) {
                          final text? => Image.memory(
                            text,
                            fit: BoxFit.fill,
                            gaplessPlayback: true,
                            semanticLabel: S.of(context).lockAyah,
                            errorBuilder: (_, _, _) => const SizedBox(),
                          ),
                          null => const SizedBox(),
                        },
                      ),
                    ),
                  ),
                  corner(left: true, top: true),
                  corner(left: false, top: true),
                  corner(left: true, top: false),
                  corner(left: false, top: false),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// All of the picture, laid out by its crop.
class _Picture extends StatefulWidget {
  const _Picture({
    required this.image,
    required this.crop,
    required this.onCrop,
    super.key,
  });

  final ImageProvider image;
  final LockCrop crop;
  final ValueChanged<LockCrop> onCrop;

  @override
  State<_Picture> createState() => _PictureState();
}

class _PictureState extends State<_Picture> {
  ImageStream? _stream;
  late final _listener = ImageStreamListener(
    (info, _) => setState(() {
      _info?.dispose();
      _info = info;
    }),
    onError: (_, _) {},
  );
  ImageInfo? _info;

  /// The fingers' last place, and how far apart they were.
  Offset _at = Offset.zero;
  double _apart = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(_Picture old) {
    super.didUpdateWidget(old);
    if (old.image != widget.image) _resolve();
  }

  void _resolve() {
    // Sharp enough up close, and not the whole of a camera's picture.
    final stream = ResizeImage(
      widget.image,
      width: 2000,
      height: 2000,
      policy: ResizeImagePolicy.fit,
    ).resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _info?.dispose();
    super.dispose();
  }

  void _moved(ScaleUpdateDetails details) {
    final (image, screen) = (_info?.image, context.size);
    if (image == null || screen == null) return;
    widget.onCrop(
      widget.crop.moved(
        Size(image.width.toDouble(), image.height.toDouble()),
        screen,
        from: _at,
        to: details.localFocalPoint,
        by: details.scale / _apart,
      ),
    );
    _at = details.localFocalPoint;
    _apart = details.scale;
  }

  /// Whether there is more of the picture above or below.
  bool _tall() {
    final (image, screen) = (_info?.image, context.size);
    if (image == null || screen == null) return false;
    final whole = Size(image.width.toDouble(), image.height.toDouble());
    return widget.crop.place(whole, screen).height > screen.height + 1;
  }

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    gestures: {
      _PictureScale: GestureRecognizerFactoryWithHandlers<_PictureScale>(
        _PictureScale.new,
        (scale) => scale
          ..tall = _tall
          ..onStart = (details) {
            _at = details.localFocalPoint;
            _apart = 1;
          }
          ..onUpdate = _moved,
      ),
    },
    child: CustomPaint(
      painter: _Cut(_info?.image, widget.crop),
      size: Size.infinite,
    ),
  );
}

/// Two fingers are always the picture's. One is too while the picture can go up
/// or down; else going up or down scrolls the page.
class _PictureScale extends ScaleGestureRecognizer {
  late bool Function() tall;
  int _fingers = 0;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _fingers++;
    if (_fingers > 1 || tall()) resolve(GestureDisposition.accepted);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _fingers = 0;
    super.didStopTrackingLastPointer(pointer);
  }
}

class _Cut extends CustomPainter {
  const _Cut(this.image, this.crop);

  final ui.Image? image;
  final LockCrop crop;

  @override
  void paint(Canvas canvas, Size size) {
    final image = this.image;
    if (image == null) return;
    final whole = Size(image.width.toDouble(), image.height.toDouble());
    canvas.drawImageRect(
      image,
      Offset.zero & whole,
      crop.place(whole, size),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_Cut old) => old.image != image || old.crop != crop;
}

/// Takes the finger at once: the page under it does not scroll.
class _Drag extends StatelessWidget {
  const _Drag({
    required this.onUpdate,
    required this.onEnd,
    required this.child,
    super.key,
  });

  final ValueChanged<Offset> onUpdate;
  final VoidCallback onEnd;
  final Widget child;

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    gestures: {
      _EagerPan: GestureRecognizerFactoryWithHandlers<_EagerPan>(
        _EagerPan.new,
        (pan) => pan
          ..onUpdate = ((details) => onUpdate(details.delta))
          ..onEnd = (_) => onEnd(),
      ),
    },
    child: child,
  );
}

class _EagerPan extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _Dashes extends CustomPainter {
  const _Dashes(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    void line(Offset from, Offset to) {
      final length = (to - from).distance;
      for (var at = 0.0; at < length; at += 7) {
        canvas.drawLine(
          Offset.lerp(from, to, at / length)!,
          Offset.lerp(from, to, ((at + 4) / length).clamp(0, 1))!,
          paint,
        );
      }
    }

    final box = Offset.zero & size;
    line(box.topLeft, box.topRight);
    line(box.topRight, box.bottomRight);
    line(box.bottomRight, box.bottomLeft);
    line(box.bottomLeft, box.topLeft);
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}
