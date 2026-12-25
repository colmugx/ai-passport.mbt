///|
/// The minimal downstream project contract (machine-readable `passport.toml`
/// at the project root). It answers exactly what generic tooling needs to
/// build a Host bundle: which application package is the wasm entry, and
/// which project files to materialize into the bundle. Deliberately small —
/// device backends and richer manifests are later rounds.

///|
/// One file to materialize into the bundle.
#derive(Eq, Debug)
pub(all) struct AssetEntry {
  /// Path relative to the project root.
  source : String
  /// Destination path relative to the bundle root (`.passport/web/`).
  bundle_path : String
}

///|
/// Explicitly promotes the derived `Eq` methods to regular methods.
pub extend AssetEntry with Eq::{not_equal, equal}

///|
/// Explicitly promotes the derived `Debug` method to a regular method.
pub extend AssetEntry with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// One preprocessed PCM sound resource. Playback behavior is deliberately
/// absent: loop, volume and routing belong to each playback, not the resource.
#derive(Eq, Debug)
pub(all) struct SoundEntry {
  /// Stable logical name used to derive the generated MoonBit symbol.
  name : String
  /// Path to headerless PCM16 LE mono 16000 Hz data, relative to the project.
  source : String
}

///|
/// Explicitly promotes the derived `Eq` methods to regular methods.
pub extend SoundEntry with Eq::{not_equal, equal}

///|
/// Explicitly promotes the derived `Debug` method to a regular method.
pub extend SoundEntry with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// One external dependency a Host build consumes outside the SDK release
/// (for example a pinned hardware vendor checkout). The SDK never carries
/// or publishes this code; the path is project-provided and points at a
/// checkout the project owns (a git submodule in the reference template).
#derive(Eq, Debug)
pub(all) struct HostDependency {
  /// Host id this dependency is declared for (a registered Host).
  host_id : String
  /// Checkout location, relative to the project root.
  path : String
}

///|
/// Explicitly promotes the derived `Eq` methods to regular methods.
pub extend HostDependency with Eq::{not_equal, equal}

///|
/// Explicitly promotes the derived `Debug` method to a regular method.
pub extend HostDependency with @moonbitlang/core/debug.Debug::{to_repr}

///|

///|
/// Logical display rasterization mode declared in `passport.toml` (`[display]`).
#derive(Eq, Debug)
pub(all) enum DisplayMode {
  Framebuffer
  Strip
}

///|
pub extend DisplayMode with Eq::{not_equal, equal}

///|
pub extend DisplayMode with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// AOT display geometry & scaling declared in `passport.toml` (`[display]`).
#derive(Eq, Debug)
pub(all) struct DisplayConfig {
  width : Int32
  height : Int32
  scale : Int32
  mode : DisplayMode
}

///|
pub extend DisplayConfig with Eq::{not_equal, equal}

///|
pub extend DisplayConfig with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub fn DisplayConfig::default() -> DisplayConfig {
  { width: 240, height: 320, scale: 1, mode: Framebuffer, }
}

///|
/// Explicit AOT hardware feature flags declared in `passport.toml` (`[features]`).
/// Disabled features are omitted from firmware compilation and linking entirely.
#derive(Eq, Debug)
pub(all) struct HostFeatures {
  buttons : Bool
  audio : Bool?
  microphone : Bool
  battery : Bool
  power : Bool
}

///|
pub extend HostFeatures with Eq::{not_equal, equal}

///|
pub extend HostFeatures with @moonbitlang/core/debug.Debug::{to_repr}

///|
pub fn HostFeatures::default() -> HostFeatures {
  {
    buttons: true,
    audio: None,
    microphone: false,
    battery: true,
    power: false,
  }
}

///|
#derive(Eq, Debug)
pub(all) struct ProjectContract {
  /// Application entry package path, relative to the module source root
  /// (the package whose moon.pkg exports the passport_* wasm symbols).
  entry : String
  /// Optional device entry package path, relative to the module source root
  /// (the native foreign-library package a physical Host builds). Absent
  /// means the project declares no device entry yet.
  device_entry : String?
  /// Files to materialize into the bundle; may be empty.
  assets : Array[AssetEntry]
  /// Preprocessed PCM resources compiled into the deterministic sound bank.
  sounds : Array[SoundEntry]
  /// Project-provided external Host dependencies; may be empty.
  host_dependencies : Array[HostDependency]
  display : DisplayConfig
  features : HostFeatures
}

///|
/// Explicitly promotes the derived `Eq` methods to regular methods.
pub extend ProjectContract with Eq::{not_equal, equal}

///|
/// Explicitly promotes the derived `Debug` method to a regular method.
pub extend ProjectContract with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Location of the project-provided checkout for `host_id`, when declared.
pub fn host_dependency_path(
  contract : ProjectContract,
  host_id : String,
) -> String? {
  for dep in contract.host_dependencies {
    if dep.host_id == host_id {
      return Some(dep.path)
    }
  }
  None
}

///|
/// An application project: its root, its module facts, and its contract.
#derive(Eq, Debug)
pub(all) struct Project {
  /// Absolute project root (the directory holding moon.mod).
  root : String
  /// Module name from moon.mod (for example `colmugx/ai-passport-template`).
  module_name : String
  /// Module source directory from moon.mod ("" when packages live at the
  /// module root, "src" for the common layout).
  source_dir : String
  contract : ProjectContract
}

///|
/// Explicitly promotes the derived `Eq` methods to regular methods.
pub extend Project with Eq::{not_equal, equal}

///|
/// Explicitly promotes the derived `Debug` method to a regular method.
pub extend Project with @moonbitlang/core/debug.Debug::{to_repr}

///|
/// Contract paths are portable, project-relative slash paths. Reject
/// traversal and platform-specific separators before any filesystem access.
fn validate_relative_path(value : String, field : String) -> Unit raise {
  guard value != "" else {
    fail_cli("passport.toml: \{field} must not be empty")
  }
  guard !value.has_prefix("/") else {
    fail_cli("passport.toml: \{field} must be relative")
  }
  guard value.find("\\") is None else {
    fail_cli("passport.toml: \{field} must use forward slashes")
  }
  for part in value.split("/").to_array() {
    if part == "" || part == "." || part == ".." {
      fail_cli("passport.toml: \{field} contains an unsafe path component")
    }
  }
}

///|
fn reserved_bundle_path(path : String) -> Bool {
  path == "app.wasm" ||
  path == "index.html" ||
  path == "passport-host.js" ||
  path == "sound-worklet.js" ||
  path == SOUND_BANK_FILE
}

///|
/// Whether an entry package's `moon.pkg` text declares an executable
/// package. That is the legacy (published 0.0.5) entry contract: the entry
/// itself is the Wasm executable exporting the `passport_*` ABI symbols and
/// `deviceEntry` names a separate native entry. A library entry instead
/// implements the application contract and the CLI generates every Host
/// entry around it.
fn config_argument_after(statement : String, key : String) -> String? {
  match statement.find("(") {
    Some(open) =>
      for part in statement[open + 1:].split(",").to_array() {
        match part.find(":") {
          Some(at) =>
            if part[:at].trim() == key {
              return Some(part[at + 1:].trim().to_owned())
            }
          None => ()
        }
      }
    None => ()
  }
  None
}

///|
/// Detects only actual package declarations, not words that happen to occur
/// in comments, descriptions, import paths or unrelated option values.
/// Moon's current form is `pkgtype(kind: "executable")`; the legacy
/// `options("is-main": true)` form remains accepted for published 0.0.5
/// projects.
pub fn entry_is_executable_package(pkg_text : String) -> Bool {
  let mut statement = ""
  let mut statement_kind = 0
  for raw_line in pkg_text.split("\n").to_array() {
    let trimmed = strip_config_line_comment(raw_line.to_owned()).trim()
    if trimmed == "" {
      continue
    }
    if statement_kind == 0 {
      if trimmed.has_prefix("pkgtype(") {
        statement_kind = 1
      } else if trimmed.has_prefix("options(") {
        statement_kind = 2
      } else {
        continue
      }
      statement = trimmed.to_owned()
    } else {
      statement = "\{statement}\{trimmed}"
    }

    if statement.contains(")") {
      if statement_kind == 1 {
        match config_argument_after(statement, "kind") {
          Some(value) => if value.has_prefix("\"executable\"") { return true }
          None => ()
        }
      } else {
        match config_argument_after(statement, "\"is-main\"") {
          Some(value) => if value.has_prefix("true") { return true }
          None => ()
        }
      }
      statement = ""
      statement_kind = 0
    }
  }
  false
}

///|
/// Parses the project contract TOML text. Pure (no filesystem access).
pub fn parse_contract(text : String) -> ProjectContract raise {
  let value = @toml.parse(text) catch {
    _ => fail_cli("passport.toml: not valid TOML")
  }
  guard value is @toml.TomlTable(root) else {
    fail_cli("passport.toml: the top level must be a TOML table")
  }
  let entry = match root.get("entry") {
    Some(@toml.TomlString(entry)) => entry
    Some(_) => fail_cli("passport.toml: \"entry\" must be a string")
    None =>
      fail_cli(
        "passport.toml: missing required field \"entry\" (the application wasm entry package)",
      )
  }
  validate_relative_path(entry, "\"entry\"")
  let device_entry = match root.get("deviceEntry") {
    Some(@toml.TomlString(device_entry)) => {
      validate_relative_path(device_entry, "\"deviceEntry\"")
      Some(device_entry)
    }
    Some(_) => fail_cli("passport.toml: \"deviceEntry\" must be a string")
    None => None
  }
  let assets : Array[AssetEntry] = []
  match root.get("assets") {
    Some(@toml.TomlArray(list)) =>
      for raw in list {
        let asset = parse_asset(raw)
        for existing in assets {
          if existing.bundle_path == asset.bundle_path {
            fail_cli(
              "passport.toml: duplicate asset \"bundlePath\" \"\{asset.bundle_path}\"",
            )
          }
        }
        assets.push(asset)
      }
    Some(_) => fail_cli("passport.toml: \"assets\" must be an array")
    None => ()
  }
  let sounds : Array[SoundEntry] = []
  match root.get("sounds") {
    Some(@toml.TomlArray(list)) => {
      let names : Set[String] = Set([], capacity=list.length())
      for raw in list {
        let sound = parse_sound(raw)
        guard names.insert_and_check(sound.name) else {
          fail_cli("passport.toml: duplicate sound name \"\{sound.name}\"")
        }
        sounds.push(sound)
      }
    }
    Some(_) => fail_cli("passport.toml: \"sounds\" must be an array")
    None => ()
  }
  let host_dependencies : Array[HostDependency] = []
  match root.get("hostDependencies") {
    Some(@toml.TomlTable(map)) =>
      for (key, raw) in map {
        guard raw is @toml.TomlTable(dep) else {
          fail_cli(
            "passport.toml: hostDependencies[\"\{key}\"] must be a table",
          )
        }
        guard dep.get("path") is Some(@toml.TomlString(path)) else {
          fail_cli(
            "passport.toml: hostDependencies[\"\{key}\"] is missing required string field \"path\"",
          )
        }
        validate_relative_path(path, "hostDependencies[\"\{key}\"].\"path\"")
        host_dependencies.push({ host_id: key, path, })
      }
    Some(_) => fail_cli("passport.toml: \"hostDependencies\" must be a table")
    None => ()
  }
  let display = match root.get("display") {
    Some(raw) => parse_display(raw)
    None => DisplayConfig::default()
  }
  let features = match root.get("features") {
    Some(raw) => parse_features(raw)
    None => HostFeatures::default()
  }
  { entry, device_entry, assets, sounds, host_dependencies, display, features, }
}

///|
fn parse_sound(value : @toml.TomlValue) -> SoundEntry raise {
  guard value is @toml.TomlTable(obj) else {
    fail_cli("passport.toml: each sound must be a table")
  }
  for (key, _) in obj {
    if key != "name" && key != "source" {
      fail_cli("passport.toml: sound field \"\{key}\" is not supported")
    }
  }
  guard obj.get("name") is Some(@toml.TomlString(name)) else {
    fail_cli("passport.toml: sound is missing required string field \"name\"")
  }
  guard obj.get("source") is Some(@toml.TomlString(source)) else {
    fail_cli(
      "passport.toml: sound \"\{name}\" is missing required string field \"source\"",
    )
  }
  validate_relative_path(source, "sound \"\{name}\" source")
  { name, source, }
}

///|
fn parse_asset(value : @toml.TomlValue) -> AssetEntry raise {
  guard value is @toml.TomlTable(obj) else {
    fail_cli("passport.toml: each asset must be a table")
  }
  for (key, _) in obj {
    if key != "source" && key != "bundlePath" {
      fail_cli("passport.toml: asset field \"\{key}\" is not supported")
    }
  }
  guard obj.get("source") is Some(@toml.TomlString(source)) else {
    fail_cli("passport.toml: asset is missing required string field \"source\"")
  }
  guard obj.get("bundlePath") is Some(@toml.TomlString(bundle_path)) else {
    fail_cli(
      "passport.toml: asset is missing required string field \"bundlePath\"",
    )
  }
  validate_relative_path(source, "asset \"source\"")
  validate_relative_path(bundle_path, "asset \"bundlePath\"")
  guard !reserved_bundle_path(bundle_path) else {
    fail_cli(
      "passport.toml: asset \"bundlePath\" \"\{bundle_path}\" is reserved by the Web Host",
    )
  }
  { source, bundle_path, }
}

///|
fn parse_display(value : @toml.TomlValue) -> DisplayConfig raise {
  guard value is @toml.TomlTable(obj) else {
    fail_cli("passport.toml: \"display\" must be a table")
  }
  for (key, _) in obj {
    if key != "width" && key != "height" && key != "scale" && key != "mode" {
      fail_cli("passport.toml: display field \"\{key}\" is not supported")
    }
  }
  let width = match obj.get("width") {
    Some(@toml.TomlInteger(v)) => v.to_int()
    Some(_) => fail_cli("passport.toml: display.width must be an integer")
    None => 240
  }
  let height = match obj.get("height") {
    Some(@toml.TomlInteger(v)) => v.to_int()
    Some(_) => fail_cli("passport.toml: display.height must be an integer")
    None => 320
  }
  let scale = match obj.get("scale") {
    Some(@toml.TomlInteger(v)) => v.to_int()
    Some(_) => fail_cli("passport.toml: display.scale must be an integer")
    None => 1
  }
  let mode = match obj.get("mode") {
    Some(@toml.TomlString("framebuffer")) => Framebuffer
    Some(@toml.TomlString("strip")) => Strip
    Some(_) =>
      fail_cli(
        "passport.toml: display.mode must be \"framebuffer\" or \"strip\"",
      )
    None => Framebuffer
  }
  guard width > 0 && height > 0 else {
    fail_cli("passport.toml: display width and height must be positive")
  }
  guard scale == 1 || scale == 2 else {
    fail_cli("passport.toml: display.scale must be 1 or 2")
  }
  guard width * scale == 240 && height * scale == 320 else {
    fail_cli(
      "passport.toml: display width*scale must equal 240 and height*scale must equal 320",
    )
  }
  { width, height, scale, mode, }
}

///|
fn parse_bool_feature(
  obj : Map[String, @toml.TomlValue],
  key : String,
  default : Bool,
) -> Bool raise {
  match obj.get(key) {
    Some(@toml.TomlBoolean(v)) => v
    Some(_) => fail_cli("passport.toml: features.\{key} must be a boolean")
    None => default
  }
}

///|
fn parse_features(value : @toml.TomlValue) -> HostFeatures raise {
  guard value is @toml.TomlTable(obj) else {
    fail_cli("passport.toml: \"features\" must be a table")
  }
  for (key, _) in obj {
    if key != "buttons" &&
      key != "audio" &&
      key != "microphone" &&
      key != "battery" &&
      key != "power" {
      fail_cli("passport.toml: features field \"\{key}\" is not supported")
    }
  }
  let audio = match obj.get("audio") {
    Some(@toml.TomlBoolean(v)) => Some(v)
    Some(_) => fail_cli("passport.toml: features.audio must be a boolean")
    None => None
  }
  {
    buttons: parse_bool_feature(obj, "buttons", true),
    audio,
    microphone: parse_bool_feature(obj, "microphone", false),
    battery: parse_bool_feature(obj, "battery", true),
    power: parse_bool_feature(obj, "power", false),
  }
}
