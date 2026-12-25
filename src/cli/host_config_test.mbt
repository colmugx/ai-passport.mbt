///|
test "parse_contract defaults display and features when omitted" {
  let c = @cli.parse_contract("entry = \"app\"\n")
  debug_inspect(
    c.display,
    content="{ width: 240, height: 320, scale: 1, mode: Framebuffer }",
  )
  debug_inspect(
    c.features,
    content=(
      #|{
      #|  buttons: true,
      #|  audio: None,
      #|  microphone: false,
      #|  battery: true,
      #|  power: false,
      #|}
    ),
  )
  assert_false(@cli.effective_audio_enabled(c))
}

///|
test "parse_contract parses sprite-first 120x160 strip display and explicit features" {
  let toml =
    #|entry = "app"
    #|
    #|[display]
    #|width = 120
    #|height = 160
    #|scale = 2
    #|mode = "strip"
    #|
    #|[features]
    #|buttons = true
    #|audio = true
    #|microphone = false
    #|battery = false
    #|power = false
    #|
  let c = @cli.parse_contract(toml)
  assert_eq(c.display.width, 120)
  assert_eq(c.display.height, 160)
  assert_eq(c.display.scale, 2)
  assert_eq(c.display.mode, @cli.Strip)
  assert_true(@cli.effective_audio_enabled(c))
  assert_false(c.features.microphone)
  assert_false(c.features.battery)

  let header = @cli.render_device_config_header(c)
  assert_true(header.contains("#define PASSPORT_FEAT_MIC 0"))
  assert_true(header.contains("#define PASSPORT_FEAT_BATTERY 0"))
  assert_true(header.contains("#define PASSPORT_FEAT_AUDIO 1"))
  assert_true(header.contains("#define PASSPORT_LOGICAL_W 120"))
  assert_true(header.contains("#define PASSPORT_DISPLAY_SCALE 2"))
  assert_true(header.contains("#define PASSPORT_DISPLAY_STRIP_MODE 1"))

  let cmake = @cli.render_device_host_sources_cmake(c)
  assert_true(cmake.contains("\"feature_stubs.c\""))
  assert_true(cmake.contains("esp_driver_i2c"))
  assert_true(cmake.contains("\"sound_player.c\""))
  assert_false(cmake.contains("microphone_bridge.c"))
  assert_false(cmake.contains("battery_bridge.c"))
  assert_false(cmake.contains("power_bridge.c"))
  assert_true(cmake.contains("PASSPORT_EMBED_SOUNDS_BANK ON"))
}

///|
test "parse_contract rejects mismatched display scale" {
  let bad =
    #|entry = "app"
    #|[display]
    #|width = 120
    #|height = 160
    #|scale = 1
    #|
  let failed = try {
    ignore(@cli.parse_contract(bad))
    false
  } catch {
    _ => true
  }
  assert_true(failed)
}
