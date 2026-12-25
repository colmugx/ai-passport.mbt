///|
/// Installs the primitive sound operations supplied by one SDK-owned Host.
/// Application packages must not import this Host-only adapter.
pub fn install(
  play_sound~ : (UInt32, Bool) -> Int32?,
  pause_playback~ : (Int32) -> Unit,
  resume_playback~ : (Int32) -> Unit,
  stop_playback~ : (Int32) -> Unit,
  playback_position_us~ : (Int32) -> Int64?,
) -> Unit {
  @sound_runtime.install(
    @sound_runtime.SoundRuntime::new(
      play_sound~,
      pause_playback~,
      resume_playback~,
      stop_playback~,
      playback_position_us~,
    ),
  )
}
