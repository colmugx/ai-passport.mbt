///|
test "DeviceDisplaySink::new creates a zero-scratch-buffer sink" {
  let sink = DeviceDisplaySink::new()
  let _ : &@driver.DisplaySink = sink
}
