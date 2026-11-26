/// Data model for the animated icon set. Icon shapes and motion data come from
/// PulsoIcon by CityPulso (ISC licence); see THIRD_PARTY_NOTICES.md.
library;

/// The motion of one shape (or of the whole icon): a named recipe plus the
/// same parameters the PulsoIcon packages use. Units are viewBox units (the
/// icon is 24 by 24), degrees for rotation, seconds for [d].
class PulsoMotion {
  const PulsoMotion(
    this.recipe, {
    this.d = 0,
    this.x = 0,
    this.y = 0,
    this.a = 0,
    this.ox = 12,
    this.oy = 12,
  });

  final String recipe;

  /// Delay before this shape starts, in seconds.
  final double d;

  /// Direction for slide / shoot / bounce style recipes.
  final double x;
  final double y;

  /// Amplitude: degrees, scale delta or distance depending on the recipe.
  final double a;

  /// Pivot point for rotation and scale, in the 24 by 24 viewBox.
  final double ox;
  final double oy;
}

/// One drawn shape: an SVG-like tag, its attributes and an optional motion.
class PulsoNode {
  const PulsoNode(this.tag, this.attrs, {this.motion});

  final String tag;
  final Map<String, String> attrs;
  final PulsoMotion? motion;
}

class PulsoIconData {
  const PulsoIconData(this.key, this.nodes, {this.svg});

  final String key;
  final List<PulsoNode> nodes;

  /// Motion applied to the whole icon.
  final PulsoMotion? svg;
}
