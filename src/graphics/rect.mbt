///|
/// 1-pixel rectangle OUTLINE with top-left corner (x, y). `w <= 0 || h <= 0`
/// is a no-op; `w == 1` collapses to a vertical line, `h == 1` to a horizontal
/// line. Clip-safe; interior pixels are not touched.
///
/// # Example
/// ```mbt check
/// test {
///   let canvas = @graphics.Canvas::new(width=8, height=8)
///   canvas.rect(x=1, y=1, w=4, h=3, color=@core.Color::rgb(r=0, g=0, b=255))
///   // Extends past the edges: only the visible part of the outline is drawn.
///   canvas.rect(x=6, y=6, w=10, h=10, color=@core.Color::rgb(r=255, g=255, b=0))
/// }
/// ```
pub fn Canvas::rect(
  self : Canvas,
  x~ : Int32,
  y~ : Int32,
  w~ : Int32,
  h~ : Int32,
  color~ : @core.Color,
) -> Unit {
  if w <= 0 || h <= 0 {
    return
  }
  let (cx0, cx1) = clip_span(x, w, self.width)
  let (cy0, cy1) = clip_span(y, h, self.height)
  if cx0 >= cx1 || cy0 >= cy1 {
    return
  }
  let right64 = x.to_int64() + w.to_int64() - 1L
  let bottom64 = y.to_int64() + h.to_int64() - 1L
  let right = if right64 >= 0L && right64 < self.width.to_int64() {
    right64.to_int()
  } else {
    -1
  }
  let bottom = if bottom64 >= 0L && bottom64 < self.height.to_int64() {
    bottom64.to_int()
  } else {
    -1
  }
  let value = color.to_rgb565().to_uint16()
  let pixels = self.pixels
  let width = self.width
  let height = self.height

  // Top and bottom horizontal edges: only when the row itself is visible.
  if y >= 0 && y < height {
    let row = y * width
    for px in cx0..<cx1 {
      pixels[row + px] = value
    }
  }
  if bottom >= 0 && bottom < height {
    let row = bottom * width
    for px in cx0..<cx1 {
      pixels[row + px] = value
    }
  }
  // Left and right vertical edges: only when the column itself is visible.
  if x >= 0 && x < width {
    for py in cy0..<cy1 {
      pixels[py * width + x] = value
    }
  }
  if right >= 0 && right < width {
    for py in cy0..<cy1 {
      pixels[py * width + right] = value
    }
  }
}
