///|
/// Primitive full-duplex capture operations supplied by the active Host.
/// Status codes are stable inside the co-versioned SDK/Host release only.
pub struct CaptureRuntime {
  priv start : () -> Int32
  priv status : () -> Int32
  priv stop : () -> Unit
  priv read : (FixedArray[Int32]) -> Int32
  priv dropped : () -> Int32
}

///|
pub fn CaptureRuntime::new(
  start~ : () -> Int32,
  status~ : () -> Int32,
  stop~ : () -> Unit,
  read~ : (FixedArray[Int32]) -> Int32,
  dropped~ : () -> Int32,
) -> CaptureRuntime {
  { start, status, stop, read, dropped, }
}

///|
priv struct CaptureSlot {
  mut runtime : CaptureRuntime?
}

///|
let capture_slot : CaptureSlot = { runtime: None, }

///|
pub fn install_capture(runtime : CaptureRuntime) -> Unit {
  if capture_slot.runtime is Some(_) {
    abort("passport capture runtime installed twice")
  }
  capture_slot.runtime = Some(runtime)
}

///|
fn require_capture() -> CaptureRuntime {
  match capture_slot.runtime {
    Some(runtime) => runtime
    None => abort("passport capture runtime used before Host initialization")
  }
}

///|
pub fn capture_start() -> Int32 {
  (require_capture().start)()
}

///|
pub fn capture_status() -> Int32 {
  (require_capture().status)()
}

///|
pub fn capture_stop() -> Unit {
  (require_capture().stop)()
}

///|
pub fn capture_read(out : FixedArray[Int32]) -> Int32 {
  (require_capture().read)(out)
}

///|
pub fn capture_dropped() -> Int32 {
  (require_capture().dropped)()
}
