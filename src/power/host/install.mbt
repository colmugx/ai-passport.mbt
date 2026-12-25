///|
pub fn install_power(
  request~ : (Int32) -> Int32,
  wake_reason~ : () -> Int32,
) -> Unit {
  @power_runtime.install(
    @power_runtime.PowerRuntime::new(request~, wake_reason~),
  )
}
