import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'story_placed_item.dart';
import 'story_stickers.dart';
import 'story_text.dart';

/// The marker's thicknesses, in screen points.
const storyMarkerSizes = [4.0, 9.0, 16.0];

/// The longer side of the finished story image, in pixels.
const _outputSide = 1280.0;

/// A line drawn with the marker.
class _Stroke {
  _Stroke(this.colour, this.width, Offset start) : points = [start];

  final Color colour;
  final double width;
  final List<Offset> points;
}

/// What can be taken back with Undo, newest last.
sealed class _Edit {}

class _StrokeAdded extends _Edit {}

class _TextAdded extends _Edit {
  _TextAdded(this.text);
  final StoryText text;
}

class _TextRemoved extends _Edit {
  _TextRemoved(this.text, this.index);
  final StoryText text;
  final int index;
}

/// Edits a photo before it goes to the story, like Instagram: draw on it with a marker in any colour, add text in
/// different looks, emoji and stickers (see [PlacedStoryItem] for moving and resizing them), undo, then share. Pops
/// with the finished image as PNG bytes, or null when closed.
class StoryEditorScreen extends StatefulWidget {
  const StoryEditorScreen({super.key, required this.photo});

  final Uint8List photo;

  @override
  State<StoryEditorScreen> createState() => _StoryEditorScreenState();
}

class _StoryEditorScreenState extends State<StoryEditorScreen> {
  final _canvasKey = GlobalKey();
  final _strokes = <_Stroke>[];
  // Ticks for each point drawn: only the strokes layer repaints, not the whole editor 60 times a second.
  final _strokeMoved = ValueNotifier(0);
  final _texts = <StoryText>[];
  final _edits = <_Edit>[];
  Size? _photoSize;
  bool _drawing = false;
  Color _colour = Colors.white;
  double _markerSize = storyMarkerSizes[1];
  bool _sharing = false;

  /// The item showing its frame and corner buttons: the one added or moved last. Tapping the photo hides them.
  StoryText? _selected;

  @override
  void initState() {
    super.initState();
    _readPhotoSize();
  }

  @override
  void dispose() {
    _strokeMoved.dispose();
    super.dispose();
  }

  Future<void> _readPhotoSize() async {
    // A codec, not ui.ImageDescriptor: the descriptor is not implemented on the web.
    final codec = await ui.instantiateImageCodec(widget.photo);
    final frame = await codec.getNextFrame();
    final size = Size(frame.image.width.toDouble(), frame.image.height.toDouble());
    frame.image.dispose();
    codec.dispose();
    if (mounted) setState(() => _photoSize = size);
  }

  void _undo() {
    if (_edits.isEmpty) return;
    setState(() {
      switch (_edits.removeLast()) {
        case _StrokeAdded():
          _strokes.removeLast();
        case _TextAdded(:final text):
          _texts.remove(text);
        case _TextRemoved(:final text, :final index):
          _texts.insert(index, text);
      }
    });
  }

  Future<void> _addText(Size canvas) async {
    setState(() => _drawing = false);
    final text = await writeStoryText(
      context,
      StoryText(text: '', style: StoryTextStyle.classic, colour: _colour, centre: canvas.center(Offset.zero)),
    );
    if (text == null || !mounted) return;
    _place(text);
  }

  Future<void> _addSticker(Size canvas) async {
    setState(() => _drawing = false);
    final sticker = await pickStorySticker(context);
    if (sticker == null || !mounted) return;
    _place(sticker..centre = canvas.center(Offset.zero));
  }

  void _place(StoryText item) => setState(() {
        _texts.add(item);
        _edits.add(_TextAdded(item));
        _selected = item;
      });

  /// Takes an item off the photo; Undo puts it back where it was.
  void _remove(StoryText item) => setState(() {
        _edits.add(_TextRemoved(item, _texts.indexOf(item)));
        _texts.remove(item);
        _selected = null;
      });

  Future<void> _editText(StoryText text) async {
    final edited = await writeStoryText(context, text);
    // Emptying a text removes it.
    if (mounted && edited == null) _remove(text);
  }

  Size get _canvasSize => _canvasKey.currentContext?.size ?? Size.zero;

  /// The photo with everything on it, as a PNG about [_outputSide] pixels on its longer side.
  Future<void> _share() async {
    final hadFrame = _selected != null;
    setState(() {
      _sharing = true;
      _selected = null;
    });
    try {
      // The frame and arrows are for editing only; let them leave the screen before the picture is taken.
      if (hadFrame) await WidgetsBinding.instance.endOfFrame;
      final boundary = _canvasKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: _outputSide / boundary.size.longestSide);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (mounted) Navigator.pop(context, png!.buffer.asUint8List());
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final photoSize = _photoSize;
    return Theme(
      data: darkTheme,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: photoSize == null
              ? const Center(child: CircularProgressIndicator())
              : _editor(l10n, photoSize),
        ),
      ),
    );
  }

  Widget _editor(AppLocalizations l10n, Size photoSize) => Column(
        children: [
          Row(
            children: [
              IconButton(tooltip: MaterialLocalizations.of(context).closeButtonTooltip, icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              if (_edits.isNotEmpty) IconButton(tooltip: l10n.storyUndo, icon: const Icon(Icons.undo), onPressed: _undo),
              const Spacer(),
              _ToolButton(icon: Icons.brush_outlined, label: l10n.storyDraw, selected: _drawing, onTap: () => setState(() => _drawing = !_drawing)),
              _ToolButton(icon: Icons.text_fields, label: l10n.storyText, selected: false, onTap: () => _addText(_canvasSize)),
              _ToolButton(icon: Icons.emoji_emotions_outlined, label: l10n.storySticker, selected: false, onTap: () => _addSticker(_canvasSize)),
              const SizedBox(width: Spacing.x2),
            ],
          ),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: photoSize.aspectRatio,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: RepaintBoundary(
                    key: _canvasKey,
                    child: GestureDetector(
                      // A shortcut only: the frame never blocks anything, so screen readers skip it.
                      excludeFromSemantics: true,
                      onTap: () => setState(() => _selected = null),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.memory(widget.photo, fit: BoxFit.cover),
                          RepaintBoundary(child: CustomPaint(painter: _StrokesPainter(_strokes, _strokeMoved))),
                          for (final item in _texts)
                            PlacedStoryItem(
                              key: ObjectKey(item),
                              item: item,
                              selected: item == _selected,
                              canvasKey: _canvasKey,
                              // An emoji has no words to change, so a tap only selects it.
                              onTap: item.style == StoryTextStyle.emoji ? () => setState(() => _selected = item) : () => _editText(item),
                              onSelect: () => setState(() => _selected = item),
                              onChanged: () => setState(() {}),
                              onRemove: () => _remove(item),
                            ),
                          if (_drawing) _drawingLayer(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_drawing) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final (index, size) in storyMarkerSizes.indexed)
                  Semantics(
                    button: true,
                    selected: size == _markerSize,
                    label: [l10n.storyMarkerThin, l10n.storyMarkerMedium, l10n.storyMarkerThick][index],
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: () => setState(() => _markerSize = size),
                      radius: 24,
                      child: SizedBox.square(
                        dimension: 48,
                        child: Center(
                          child: Container(
                            width: size + 8,
                            height: size + 8,
                            decoration: BoxDecoration(
                              color: _colour,
                              shape: BoxShape.circle,
                              border: Border.all(color: size == _markerSize ? Colors.white : Colors.white38, width: 2),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            StoryColourPicker(selected: _colour, onPick: (colour) => setState(() => _colour = colour)),
          ],
          Padding(
            padding: const EdgeInsets.all(Spacing.x3),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: procapIce, foregroundColor: procapNavy, minimumSize: const Size.fromHeight(52)),
                onPressed: _sharing ? null : _share,
                icon: const Icon(Icons.send_rounded),
                label: Text(l10n.storyShare, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ],
      );

  /// Catches the finger while the marker is on, so drawing never moves a text by mistake.
  Widget _drawingLayer() => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (details) => setState(() {
          _strokes.add(_Stroke(_colour, _markerSize, details.localPosition));
          _edits.add(_StrokeAdded());
        }),
        onPanUpdate: (details) {
          _strokes.last.points.add(details.localPosition);
          _strokeMoved.value++;
        },
      );
}

/// A tool in the editor's top bar: an icon with its word, lit while in use.
class _ToolButton extends StatelessWidget {
  const _ToolButton({required this.icon, required this.label, required this.selected, required this.onTap});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Semantics(
          selected: selected,
          // Icon over its word, as in Instagram's editor, so three tools fit beside Close on a small phone.
          child: TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(56, 52),
              padding: const EdgeInsets.symmetric(horizontal: Spacing.x2, vertical: 4),
              foregroundColor: selected ? procapNavy : Colors.white,
              backgroundColor: selected ? procapIce : Colors.white.withValues(alpha: 0.12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: onTap,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 22),
                Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      );
}

class _StrokesPainter extends CustomPainter {
  _StrokesPainter(this.strokes, Listenable strokeMoved) : super(repaint: strokeMoved);

  final List<_Stroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      final paint = Paint()
        ..color = stroke.colour
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (stroke.points.length == 1) {
        canvas.drawCircle(stroke.points.first, stroke.width / 2, paint..style = PaintingStyle.fill);
        continue;
      }
      final path = Path()..moveTo(stroke.points.first.dx, stroke.points.first.dy);
      for (final point in stroke.points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  // The strokes list changes in place (a stroke added, one undone), so a rebuild always repaints.
  @override
  bool shouldRepaint(_StrokesPainter old) => true;
}
