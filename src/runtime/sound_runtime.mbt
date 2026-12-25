///|
/// Shared Host-side adapter for installing primitive Sound operations. Web
/// and device supply different ABI functions but use this exact boundary.
#warnings("-unused_value")
fn install_sound_runtime(
  play_sound~ : (UInt32, Bool) -> Int32?,
  pause_playback~ : (Int32) -> Unit,
  resume_playback~ : (Int32) -> Unit,
  stop_playback~ : (Int32) -> Unit,
  playback_position_us~ : (Int32) -> Int64?,
) -> Unit {
  @sound_host.install(
    play_sound~,
    pause_playback~,
    resume_playback~,
    stop_playback~,
    playback_position_us~,
  )
}
