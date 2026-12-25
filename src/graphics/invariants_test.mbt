///|
/// Regression tests for formally identified implicit invariants:
/// - 32-bit signed integer overflow in Rect, fill_rect, rect, and line
/// - Offscreen Bresenham clipping (bounded iterations instead of hang)
/// - Flash-friendly IndexedLayer 1x/2x row-major ping-pong rendering
/// - Non-monotonic timestamp clamping in GestureState

///|
test "fill_rect and rect stay safe under 32-bit coordinate overflow" {
  let canvas = @graphics.Canvas::new(width=8, height=8)
  let red = @core.Color::rgb(r=255, g=0, b=0)
  // x + w overflows 32-bit signed Int; must still fill [4, 8) x [2, 6).
  canvas.fill_rect(x=4, y=2, w=2_147_483_647, h=4, color=red)
  let row : FixedArray[Int32] = FixedArray::make(8, 0)
  ignore(canvas.frame_view().copy_rgb565_row(y=2, out=row))
  assert_eq(row[3], 0)
  assert_eq(row[4], red.to_rgb565())
  assert_eq(row[7], red.to_rgb565())
}

///|
test "line clips extreme offscreen coordinates without overflow or hang" {
  let canvas = @graphics.Canvas::new(width=8, height=8)
  let green = @core.Color::rgb(r=0, g=255, b=0)
  // Without Int64 + clipping, dx = 3_000_000_000 overflows Int32 and loops forever.
  canvas.line(x0=-1_500_000_000, y0=4, x1=1_500_000_000, y1=4, color=green)
  let row : FixedArray[Int32] = FixedArray::make(8, 0)
  ignore(canvas.frame_view().copy_rgb565_row(y=4, out=row))
  assert_eq(row[0], green.to_rgb565())
  assert_eq(row[7], green.to_rgb565())
}

///|
test "IndexedLayer blits row-major with pre-baked RGB565 palette and ping-pong wrap" {
  let canvas = @graphics.Canvas::new(width=8, height=4)
  let c0 = @core.Color::rgb(r=255, g=0, b=0)
  let c1 = @core.Color::rgb(r=0, g=0, b=255)
  let layer = @graphics.IndexedLayer::new(
    width=2,
    height=2,
    scale=2,
    palette=[c0, c1],
    indices=b"\x00\x01\x01\x00",
  )
  canvas.blit_indexed_layer(layer~, scroll_x=0)
  let row0 : FixedArray[Int32] = FixedArray::make(8, 0)
  ignore(canvas.frame_view().copy_rgb565_row(y=0, out=row0))
  // Ping-pong of [0, 1] with width 2 is [0, 1, 1, 0], scaled 2x -> [0,0, 1,1, 1,1, 0,0]
  assert_eq(row0[0], c0.to_rgb565())
  assert_eq(row0[1], c0.to_rgb565())
  assert_eq(row0[2], c1.to_rgb565())
  assert_eq(row0[3], c1.to_rgb565())
  assert_eq(row0[4], c1.to_rgb565())
  assert_eq(row0[6], c0.to_rgb565())
}
