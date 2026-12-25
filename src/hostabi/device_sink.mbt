///|
/// Native-target-gated display adapter for physical Hosts: presents a finished
/// logical frame (240x320 1x or 120x160 2x) to the C display bridge in one
/// zero-copy `#borrow` FFI call, allocating zero scratch buffers.
pub struct DeviceDisplaySink {
  priv _unit : Unit
}

///|
pub fn DeviceDisplaySink::new() -> DeviceDisplaySink {
  { _unit: (), }
}

///|
pub impl @driver.DisplaySink for DeviceDisplaySink with fn present(
  self : DeviceDisplaySink,
  frame~ : @graphics.FrameView,
) -> Unit {
  let _ = self
  let w = frame.width()
  let h = frame.height()
  let native_1x = w == @core.LOGICAL_WIDTH && h == @core.LOGICAL_HEIGHT
  let scaled_2x = w * 2 == @core.LOGICAL_WIDTH && h * 2 == @core.LOGICAL_HEIGHT
  if !native_1x && !scaled_2x {
    abort(
      "DeviceDisplaySink expects a 240 x 320 (1x) or 120 x 160 (2x) logical frame",
    )
  }
  frame.present_borrowed(display_present_rgb565)
}

///|
/// Explicitly promotes the `DisplaySink` trait methods to regular methods.
pub extend DeviceDisplaySink with @colmugx/ai-passport/driver.DisplaySink::{
  present,
}
