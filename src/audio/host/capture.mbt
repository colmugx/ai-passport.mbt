///|
/// Installs one Host's input channel beside the output channel.
pub fn install_capture(
  start~ : () -> Int32,
  status~ : () -> Int32,
  stop~ : () -> Unit,
  read~ : (FixedArray[Int32]) -> Int32,
  dropped~ : () -> Int32,
) -> Unit {
  @sound_runtime.install_capture(
    @sound_runtime.CaptureRuntime::new(start~, status~, stop~, read~, dropped~),
  )
}
