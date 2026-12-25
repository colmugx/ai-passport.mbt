///|
/// Bresenham line from (x0, y0) to (x1, y1). Uses Int64 deltas and viewport
/// clipping so extreme offscreen coordinates never overflow or hang, while
/// keeping exact endpoint-order symmetry: (x0,y0)->(x1,y1) and
/// (x1,y1)->(x0,y0) produce identical pixels.
fn outcode(x : Int64, y : Int64, max_x : Int64, max_y : Int64) -> Int32 {
  let mut c = 0
  if x < 0L {
    c = c | 1
  } else if x > max_x {
    c = c | 2
  }
  if y < 0L {
    c = c | 4
  } else if y > max_y {
    c = c | 8
  }
  c
}

///|
pub fn Canvas::line(
  self : Canvas,
  x0~ : Int32,
  y0~ : Int32,
  x1~ : Int32,
  y1~ : Int32,
  color~ : @core.Color,
) -> Unit {
  let width = self.width
  let height = self.height
  let max_x = (width - 1).to_int64()
  let max_y = (height - 1).to_int64()
  let (ax0, ay0, bx0, by0) = if x0 < x1 || (x0 == x1 && y0 <= y1) {
    (x0.to_int64(), y0.to_int64(), x1.to_int64(), y1.to_int64())
  } else {
    (x1.to_int64(), y1.to_int64(), x0.to_int64(), y0.to_int64())
  }
  let value = color.to_rgb565().to_uint16()
  let pixels = self.pixels

  // Fast path: axis-aligned horizontal or vertical segments (O(clipped len)).
  if ay0 == by0 {
    if ay0 >= 0L && ay0 <= max_y {
      let xs = if ax0 < 0L {
        0
      } else if ax0 > max_x {
        width
      } else {
        ax0.to_int()
      }
      let xe = if bx0 < 0L {
        -1
      } else if bx0 > max_x {
        width - 1
      } else {
        bx0.to_int()
      }
      if xs <= xe {
        let row = ay0.to_int() * width
        for px in xs..<=xe {
          pixels[row + px] = value
        }
      }
    }
    return
  }
  if ax0 == bx0 {
    if ax0 >= 0L && ax0 <= max_x {
      let ymin = if ay0 < by0 { ay0 } else { by0 }
      let ymax = if ay0 > by0 { ay0 } else { by0 }
      let ys = if ymin < 0L {
        0
      } else if ymin > max_y {
        height
      } else {
        ymin.to_int()
      }
      let ye = if ymax < 0L {
        -1
      } else if ymax > max_y {
        height - 1
      } else {
        ymax.to_int()
      }
      if ys <= ye {
        let col = ax0.to_int()
        for py in ys..<=ye {
          pixels[py * width + col] = value
        }
      }
    }
    return
  }

  // Trivial reject when both endpoints lie outside the same viewport edge.
  if (outcode(ax0, ay0, max_x, max_y) & outcode(bx0, by0, max_x, max_y)) != 0 {
    return
  }

  // Exact Int64 Bresenham with viewport-bounded skip for extreme offscreen spans.
  let dx = bx0 - ax0
  let dy_abs = if by0 >= ay0 { by0 - ay0 } else { ay0 - by0 }
  let dy = -dy_abs
  let sx : Int64 = if ax0 < bx0 { 1L } else { -1L }
  let sy : Int64 = if ay0 < by0 { 1L } else { -1L }
  let mut err = dx + dy
  let mut x = ax0
  let mut y = ay0
  for ;; {
    if x >= 0L && x <= max_x && y >= 0L && y <= max_y {
      pixels[y.to_int() * width + x.to_int()] = value
    }
    if x == bx0 && y == by0 {
      break
    }
    let e2 = err * 2L
    if e2 >= dy {
      if x == bx0 {
        break
      }
      err += dy
      x += sx
    }
    if e2 <= dx {
      if y == by0 {
        break
      }
      err += dx
      y += sy
    }
  }
}
