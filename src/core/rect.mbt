///|
/// An axis-aligned rectangle in logical display coordinates.
///
/// A rectangle is *empty* when `w <= 0` or `h <= 0`; rectangles are never
/// normalized, so negative sizes simply mean empty. A non-empty rectangle
/// covers `[x, x + w) × [y, y + h)`: its left and top edges are inclusive,
/// its right and bottom edges exclusive.
#derive(Debug, Eq)
pub(all) struct Rect {
  x : Int32
  y : Int32
  w : Int32
  h : Int32
}

///|
/// Explicitly promotes the derived `Debug` method to a regular method.
pub extend Rect with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Explicitly promotes the derived `Eq` methods to regular methods.
pub extend Rect with Eq::{not_equal, equal}

///|
/// Returns `true` when the rectangle is empty (`w <= 0` or `h <= 0`).
fn Rect::is_empty(self : Rect) -> Bool {
  self.w <= 0 || self.h <= 0
}

///|
/// Returns `true` when the point (`x`, `y`) lies inside the rectangle.
///
/// The left and top edges are inclusive; the right and bottom edges are
/// exclusive. An empty rectangle contains nothing.
///
/// # Example
/// ```mbt check
/// test {
///   let r : @core.Rect = { x: 0, y: 0, w: 10, h: 10, }
///   inspect(r.contains(x=0, y=0), content="true")
///   inspect(r.contains(x=9, y=9), content="true")
///   inspect(r.contains(x=10, y=5), content="false")
/// }
/// ```
pub fn Rect::contains(self : Rect, x~ : Int32, y~ : Int32) -> Bool {
  !self.is_empty() &&
  x.to_int64() >= self.x.to_int64() &&
  x.to_int64() < self.x.to_int64() + self.w.to_int64() &&
  y.to_int64() >= self.y.to_int64() &&
  y.to_int64() < self.y.to_int64() + self.h.to_int64()
}

///|
/// Returns `true` when the two rectangles overlap with positive area.
///
/// Rectangles that merely touch along an edge do not intersect, and an
/// empty rectangle intersects nothing.
///
/// # Example
/// ```mbt check
/// test {
///   let a : @core.Rect = { x: 0, y: 0, w: 10, h: 10, }
///   let b : @core.Rect = { x: 10, y: 0, w: 5, h: 5, }
///   inspect(a.intersects(other=b), content="false")
/// }
/// ```
pub fn Rect::intersects(self : Rect, other~ : Rect) -> Bool {
  !self.is_empty() &&
  !other.is_empty() &&
  self.x.to_int64() < other.x.to_int64() + other.w.to_int64() &&
  other.x.to_int64() < self.x.to_int64() + self.w.to_int64() &&
  self.y.to_int64() < other.y.to_int64() + other.h.to_int64() &&
  other.y.to_int64() < self.y.to_int64() + self.h.to_int64()
}

///|
/// Returns the overlapping rectangle, or `None` when there is no overlap.
///
/// The result is `None` when either rectangle is empty or when the overlap
/// would have zero area (disjoint rectangles, or rectangles that merely
/// touch along an edge).
///
/// # Example
/// ```mbt check
/// test {
///   let a : @core.Rect = { x: 0, y: 0, w: 10, h: 10, }
///   let b : @core.Rect = { x: 5, y: 5, w: 10, h: 10, }
///   debug_inspect(
///     a.intersection(other=b),
///     content="Some({ x: 5, y: 5, w: 5, h: 5 })",
///   )
/// }
/// ```
pub fn Rect::intersection(self : Rect, other~ : Rect) -> Rect? {
  if self.is_empty() || other.is_empty() {
    None
  } else {
    let x1 = self.x.to_int64().max(other.x.to_int64())
    let y1 = self.y.to_int64().max(other.y.to_int64())
    let x2 = (self.x.to_int64() + self.w.to_int64()).min(
      other.x.to_int64() + other.w.to_int64(),
    )
    let y2 = (self.y.to_int64() + self.h.to_int64()).min(
      other.y.to_int64() + other.h.to_int64(),
    )
    if x1 < x2 && y1 < y2 {
      Some({
        x: x1.to_int(),
        y: y1.to_int(),
        w: (x2 - x1).to_int(),
        h: (y2 - y1).to_int(),
      })
    } else {
      None
    }
  }
}
