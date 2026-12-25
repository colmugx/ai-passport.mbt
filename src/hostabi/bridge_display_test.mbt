///|
test "present copies every logical pixel into the framebuffer region" {
  let writes : Array[(Int32, Int32)] = []
  let bridge = @hostabi.HostBridge::new(
    store_u16=(addr, value) => writes.push((addr, value)),
    battery_percent=() => -1,
  )
  let canvas = @graphics.Canvas::logical()
  canvas.fill_rect(
    x=0,
    y=0,
    w=@core.LOGICAL_WIDTH,
    h=@core.LOGICAL_HEIGHT,
    color=@core.Color::rgb(r=255, g=0, b=0),
  )
  let sink : &@driver.DisplaySink = bridge
  sink.present(frame=canvas.frame_view())
  // One store per logical pixel, none missing, none outside the region.
  let pixels = @core.LOGICAL_WIDTH * @core.LOGICAL_HEIGHT
  assert_eq(writes.length(), pixels)
  // Pure red quantizes to RGB565 0xF800 = 63488.
  assert_eq(writes[0], (@hostabi.FRAMEBUFFER_PTR, 63488))
  assert_eq(
    writes[pixels - 1],
    (@hostabi.FRAMEBUFFER_PTR + @hostabi.FRAMEBUFFER_LEN - 2, 63488),
  )
  // Row-major addressing with the current display stride.
  assert_eq(
    writes[@core.LOGICAL_WIDTH],
    (@hostabi.FRAMEBUFFER_PTR + 2 * @core.LOGICAL_WIDTH, 63488),
  )
}

///|
test "present maps canvas pixel (x, y) to byte offset (y * width + x) * 2" {
  let writes : Array[(Int32, Int32)] = []
  let bridge = @hostabi.HostBridge::new(
    store_u16=(addr, value) => writes.push((addr, value)),
    battery_percent=() => -1,
  )
  let canvas = @graphics.Canvas::logical()
  canvas.clear(color=@core.Color::rgb(r=0, g=0, b=0))
  // Pure green quantizes to RGB565 0x07E0 = 2016.
  canvas.pixel(x=5, y=7, color=@core.Color::rgb(r=0, g=255, b=0))
  let sink : &@driver.DisplaySink = bridge
  sink.present(frame=canvas.frame_view())
  let idx = 7 * @core.LOGICAL_WIDTH + 5
  assert_eq(writes.length(), @core.LOGICAL_WIDTH * @core.LOGICAL_HEIGHT)
  assert_eq(writes[idx], (@hostabi.FRAMEBUFFER_PTR + idx * 2, 2016))
  // Untouched pixels arrive as black.
  assert_eq(writes[0], (@hostabi.FRAMEBUFFER_PTR, 0))
  assert_eq(
    writes[writes.length() - 1],
    (@hostabi.FRAMEBUFFER_PTR + @hostabi.FRAMEBUFFER_LEN - 2, 0),
  )
}

///|
test "a narrower canvas copies prefix rows at the logical stride" {
  let writes : Array[(Int32, Int32)] = []
  let bridge = @hostabi.HostBridge::new(
    store_u16=(addr, value) => writes.push((addr, value)),
    battery_percent=() => -1,
  )
  let canvas = @graphics.Canvas::new(width=8, height=2)
  canvas.fill_rect(x=0, y=0, w=8, h=2, color=@core.Color::rgb(r=0, g=0, b=255))
  let sink : &@driver.DisplaySink = bridge
  sink.present(frame=canvas.frame_view())
  assert_eq(writes.length(), 16)
  // Row 1, column 0 uses the panel stride.
  assert_eq(writes[8], (@hostabi.FRAMEBUFFER_PTR + @core.LOGICAL_WIDTH * 2, 31))
}

///|
test "frames larger than the logical display are clipped into the region" {
  let writes : Array[(Int32, Int32)] = []
  let bridge = @hostabi.HostBridge::new(
    store_u16=(addr, value) => writes.push((addr, value)),
    battery_percent=() => -1,
  )
  let canvas = @graphics.Canvas::new(
    width=@core.LOGICAL_WIDTH + 10,
    height=@core.LOGICAL_HEIGHT + 10,
  )
  canvas.fill_rect(
    x=0,
    y=0,
    w=@core.LOGICAL_WIDTH + 10,
    h=@core.LOGICAL_HEIGHT + 10,
    color=@core.Color::rgb(r=255, g=255, b=255),
  )
  let sink : &@driver.DisplaySink = bridge
  sink.present(frame=canvas.frame_view())
  // Only the panel-sized prefix is copied; the framebuffer cannot overrun.
  let pixels = @core.LOGICAL_WIDTH * @core.LOGICAL_HEIGHT
  assert_eq(writes.length(), pixels)
  let mut max_addr = 0
  for pair in writes {
    if pair.0 > max_addr {
      max_addr = pair.0
    }
  }
  assert_eq(max_addr, @hostabi.FRAMEBUFFER_PTR + @hostabi.FRAMEBUFFER_LEN - 2)
}

///|
test "repeated presents on one bridge leave the region holding the last frame exactly" {
  let writes : Array[(Int32, Int32)] = []
  let bridge = @hostabi.HostBridge::new(
    store_u16=(addr, value) => writes.push((addr, value)),
    battery_percent=() => -1,
  )
  let sink : &@driver.DisplaySink = bridge
  let pixels = @core.LOGICAL_WIDTH * @core.LOGICAL_HEIGHT
  let full = @graphics.Canvas::logical()
  // Frame 1: full red (RGB565 0xF800 = 63488).
  full.fill_rect(
    x=0,
    y=0,
    w=@core.LOGICAL_WIDTH,
    h=@core.LOGICAL_HEIGHT,
    color=@core.Color::rgb(r=255, g=0, b=0),
  )
  sink.present(frame=full.frame_view())
  // Frame 2: full green (RGB565 0x07E0 = 2016).
  full.fill_rect(
    x=0,
    y=0,
    w=@core.LOGICAL_WIDTH,
    h=@core.LOGICAL_HEIGHT,
    color=@core.Color::rgb(r=0, g=255, b=0),
  )
  sink.present(frame=full.frame_view())
  // Frame 3: a narrow canvas — leaves stale entries in the tail of the
  // reused scratch row; a buggy read of entries `n..<LOGICAL_WIDTH` would
  // push old red/green pixels into this frame's write stream.
  let narrow = @graphics.Canvas::new(width=8, height=2)
  narrow.fill_rect(x=0, y=0, w=8, h=2, color=@core.Color::rgb(r=0, g=0, b=255))
  sink.present(frame=narrow.frame_view())
  // Frame 4: full white — every region pixel and scratch cell rewritten.
  full.fill_rect(
    x=0,
    y=0,
    w=@core.LOGICAL_WIDTH,
    h=@core.LOGICAL_HEIGHT,
    color=@core.Color::rgb(r=255, g=255, b=255),
  )
  sink.present(frame=full.frame_view())
  // Frame 5 (last): green with a black checkerboard, so every pixel of the
  // last frame is individually identifiable.
  full.fill_rect(
    x=0,
    y=0,
    w=@core.LOGICAL_WIDTH,
    h=@core.LOGICAL_HEIGHT,
    color=@core.Color::rgb(r=0, g=255, b=0),
  )
  for y in 0..<@core.LOGICAL_HEIGHT {
    for x in 0..<@core.LOGICAL_WIDTH {
      if (x + y) % 2 == 0 {
        full.pixel(x~, y~, color=@core.Color::rgb(r=0, g=0, b=0))
      }
    }
  }
  sink.present(frame=full.frame_view())
  // Replay every recorded write into a region model; the last write per
  // pixel wins, exactly like a host blitting after each frame.
  let region : FixedArray[Int32] = FixedArray::make(pixels, -1)
  for (addr, value) in writes {
    region[(addr - @hostabi.FRAMEBUFFER_PTR) / 2] = value
  }
  // The last frame itself must have written every pixel of the region: no
  // cell may still hold the sentinel.
  let mut stale = 0
  for i in 0..<pixels {
    if region[i] == -1 {
      stale += 1
    }
  }
  assert_eq(stale, 0)
  // ...and each pixel must equal the last frame's checkerboard — pure black
  // (0) on even diagonals, pure green (2016) elsewhere. Any leakage of the
  // earlier red/green/blue/white frames shows up here.
  for y in 0..<@core.LOGICAL_HEIGHT {
    for x in 0..<@core.LOGICAL_WIDTH {
      let expected = if (x + y) % 2 == 0 { 0 } else { 2016 }
      assert_eq(region[y * @core.LOGICAL_WIDTH + x], expected)
    }
  }
}
