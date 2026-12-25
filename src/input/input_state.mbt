///|
/// Frame-polled input state for the three semantic buttons, packed into a
/// single 9-bit integer (0 heap sub-allocations, 1-instruction `advance`):
/// - bits 0..2: `held` (Up=0, Down=1, Ok=2)
/// - bits 3..5: `just_pressed`
/// - bits 6..8: `just_released`
#derive(Debug)
pub struct InputState {
  priv mut bits : Int32
}

///|
/// Explicitly promotes the derived `Debug` method to a regular method.
pub extend InputState with @moonbitlang/core/debug.Debug::{to_repr}

///|
fn button_bit(btn : Button) -> Int32 {
  match btn {
    Up => 1
    Down => 2
    Ok => 4
  }
}

///|
/// Creates a state where every button is released and no edge is latched.
pub fn InputState::new() -> InputState {
  { bits: 0, }
}

///|
/// Marks `btn` as held and latches its `just_pressed` edge until `advance`.
pub fn InputState::press(self : InputState, btn : Button) -> Unit {
  let mask = button_bit(btn)
  if (self.bits & mask) == 0 {
    self.bits = self.bits | mask | (mask << 3)
  }
}

///|
/// Marks `btn` as released and latches its `just_released` edge until `advance`.
pub fn InputState::release(self : InputState, btn : Button) -> Unit {
  let mask = button_bit(btn)
  if (self.bits & mask) != 0 {
    self.bits = (self.bits & mask.lnot()) | (mask << 6)
  }
}

///|
/// End-of-frame boundary: clears `just_pressed` and `just_released` latches
/// for all buttons in a single bitwise AND while keeping `held` intact.
pub fn InputState::advance(self : InputState) -> Unit {
  self.bits = self.bits & 0x7
}

///|
/// Returns whether `btn` is currently held.
pub fn InputState::pressed(self : InputState, btn : Button) -> Bool {
  (self.bits & button_bit(btn)) != 0
}

///|
/// Returns whether `btn` was pressed during the current frame.
pub fn InputState::just_pressed(self : InputState, btn : Button) -> Bool {
  (self.bits & (button_bit(btn) << 3)) != 0
}

///|
/// Returns whether `btn` was released during the current frame.
pub fn InputState::just_released(self : InputState, btn : Button) -> Bool {
  (self.bits & (button_bit(btn) << 6)) != 0
}
