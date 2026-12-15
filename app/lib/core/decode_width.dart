import 'package:flutter/widgets.dart';

/// The width in pixels to decode a photo at when it is shown [logicalWidth] wide. A 2000 px photo decoded at full
/// size in a 120 px tile holds 16 MB of memory and stalls scrolling on low-cost phones. Never larger than the photo
/// itself: Flutter does not upscale when decoding.
int decodeWidth(BuildContext context, double logicalWidth) =>
    (logicalWidth * MediaQuery.devicePixelRatioOf(context)).ceil();

/// [decodeWidth] for a photo of unknown shape covering [box]: wide enough that a 16:9 landscape photo stays sharp.
int coverDecodeWidth(BuildContext context, Size box) =>
    decodeWidth(context, box.width > box.height * 16 / 9 ? box.width : box.height * 16 / 9);
