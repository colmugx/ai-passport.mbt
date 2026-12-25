///|
pub struct DisplayRuntime {
  priv width : Int32
  priv height : Int32
  priv monochrome : Bool
  priv backlight_level : () -> Int32
  priv set_backlight : (Int32) -> Unit
}

///|
pub fn DisplayRuntime::new(
  width~ : Int32,
  height~ : Int32,
  monochrome~ : Bool,
  backlight_level~ : () -> Int32,
  set_backlight~ : (Int32) -> Unit,
) -> DisplayRuntime {
  if width <= 0 || height <= 0 {
    abort("display Host dimensions must be positive")
  }
  { width, height, monochrome, backlight_level, set_backlight, }
}

///|
priv struct DisplaySlot {
  mut runtime : DisplayRuntime?
}

///|
let display_slot : DisplaySlot = { runtime: None, }

///|
pub fn install(runtime : DisplayRuntime) -> Unit {
  if display_slot.runtime is Some(_) {
    abort("passport display runtime installed twice")
  }
  display_slot.runtime = Some(runtime)
}

///|
fn require_display() -> DisplayRuntime {
  match display_slot.runtime {
    Some(runtime) => runtime
    None => abort("passport display queried before Host initialization")
  }
}

///|
pub fn width() -> Int32 {
  require_display().width
}

///|
pub fn height() -> Int32 {
  require_display().height
}

///|
pub fn monochrome() -> Bool {
  require_display().monochrome
}

///|
pub fn backlight_level() -> Int32 {
  (require_display().backlight_level)()
}

///|
pub fn set_backlight(level : Int32) -> Unit {
  (require_display().set_backlight)(level)
}
