///|
/// Unified overflow-safe 1D span clipping onto `[0, limit)`.
/// Uses `Int64` endpoint arithmetic so extreme coordinates near `Int::max_value`
/// or `Int::min_value` never wrap around.
fn clip_span(pos : Int32, len : Int32, limit : Int32) -> (Int32, Int32) {
  if len <= 0 || limit <= 0 {
    return (0, 0)
  }
  let start = if pos < 0 { 0L } else { pos.to_int64() }
  let end = pos.to_int64() + len.to_int64()
  let max_end = limit.to_int64()
  let clamped_end = if end > max_end { max_end } else { end }
  if start >= clamped_end {
    (0, 0)
  } else {
    (start.to_int(), clamped_end.to_int())
  }
}
