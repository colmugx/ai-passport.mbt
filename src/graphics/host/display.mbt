///|
/// Installs one Host's panel facts and optional illumination control.
pub fn install_display(
  width~ : Int32,
  height~ : Int32,
  monochrome~ : Bool,
  backlight_level~ : () -> Int32,
  set_backlight~ : (Int32) -> Unit,
) -> Unit {
  @display_runtime.install(
    @display_runtime.DisplayRuntime::new(
      width~,
      height~,
      monochrome~,
      backlight_level~,
      set_backlight~,
    ),
  )
}
