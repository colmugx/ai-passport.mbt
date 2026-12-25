///|
/// Primitive operations supplied by one Host sound runtime. This package is
/// an SDK implementation boundary: application packages use `@audio`, never
/// this type.
pub struct SoundRuntime {
  priv play_sound : (UInt32, Bool) -> Int32?
  priv pause_playback : (Int32) -> Unit
  priv resume_playback : (Int32) -> Unit
  priv stop_playback : (Int32) -> Unit
  priv playback_position_us : (Int32) -> Int64?
}

///|
/// Constructs the narrow operation table installed by a Host. Resource IDs
/// and playback handles remain primitive at this boundary; no application
/// type or Host implementation detail crosses it.
pub fn SoundRuntime::new(
  play_sound~ : (UInt32, Bool) -> Int32?,
  pause_playback~ : (Int32) -> Unit,
  resume_playback~ : (Int32) -> Unit,
  stop_playback~ : (Int32) -> Unit,
  playback_position_us~ : (Int32) -> Int64?,
) -> SoundRuntime {
  {
    play_sound,
    pause_playback,
    resume_playback,
    stop_playback,
    playback_position_us,
  }
}

///|
priv struct RuntimeSlot {
  mut runtime : SoundRuntime?
}

///|
let runtime_slot : RuntimeSlot = { runtime: None, }

///|
/// Installs the process-wide Host sound runtime. A Host owns exactly one
/// runtime for the lifetime of an application; replacing it would invalidate
/// every live playback handle, so duplicate installation is a hard error.
pub fn install(runtime : SoundRuntime) -> Unit {
  if runtime_slot.runtime is Some(_) {
    abort("passport sound runtime installed twice")
  }
  runtime_slot.runtime = Some(runtime)
}

///|
fn require_runtime() -> SoundRuntime {
  match runtime_slot.runtime {
    Some(runtime) => runtime
    None => abort("passport sound runtime used before Host initialization")
  }
}

///|
pub fn play(sound_id : UInt32, looping : Bool) -> Int32? {
  (require_runtime().play_sound)(sound_id, looping)
}

///|
pub fn pause(handle : Int32) -> Unit {
  (require_runtime().pause_playback)(handle)
}

///|
pub fn resume_playback(handle : Int32) -> Unit {
  (require_runtime().resume_playback)(handle)
}

///|
pub fn stop(handle : Int32) -> Unit {
  (require_runtime().stop_playback)(handle)
}

///|
pub fn position(handle : Int32) -> Int64? {
  (require_runtime().playback_position_us)(handle)
}
