use objc2_app_kit::NSWorkspace;
use std::ffi::CString;
#[link(name = "CoreGraphics", kind = "framework")]
extern "C" {
    fn CGEventSourceSecondsSinceLastEventType(source: i32, event: u32) -> f64;
    fn notify_register_check(name: *const i8, token: *mut i32) -> u32;
    fn notify_check(token: i32, changed: *mut i32) -> u32;
}
pub fn idle() -> f64 {
    unsafe { CGEventSourceSecondsSinceLastEventType(0, u32::MAX) }
}
pub fn typing() -> bool {
    unsafe { CGEventSourceSecondsSinceLastEventType(0, 10) < 0.45 }
}
pub fn editor() -> bool {
    let Some(bundle) = NSWorkspace::sharedWorkspace()
        .frontmostApplication()
        .and_then(|app| app.bundleIdentifier())
    else {
        return false;
    };
    let id = bundle.to_string();
    id.starts_with("com.jetbrains.")
        || matches!(
            id.as_str(),
            "com.microsoft.VSCode"
                | "com.microsoft.VSCodeInsiders"
                | "com.todesktop.230313mzl4w4u92"
                | "com.apple.dt.Xcode"
                | "dev.zed.Zed"
                | "com.apple.Terminal"
                | "com.googlecode.iterm2"
                | "com.mitchellh.ghostty"
                | "com.exafunction.windsurf"
                | "com.sublimetext.4"
        )
}

pub struct Events(Vec<(&'static str, i32)>);
impl Events {
    pub fn new() -> Self {
        let mut tokens = Vec::new();
        for event in ["building", "success", "failure", "commit", "codex"] {
            let name = CString::new(format!("local.desktop.MochiCat.{event}")).unwrap();
            let mut token = 0;
            // Darwin reports an initial change on first check. Discard it at registration.
            unsafe {
                if notify_register_check(name.as_ptr(), &mut token) == 0 {
                    let mut initial = 0;
                    notify_check(token, &mut initial);
                    tokens.push((event, token));
                }
            }
        }
        Self(tokens)
    }
    pub fn poll(&mut self) -> Vec<&'static str> {
        self.0
            .iter()
            .filter_map(|&(event, token)| {
                let mut changed = 0;
                let result = unsafe { notify_check(token, &mut changed) };
                (result == 0 && changed != 0).then_some(event)
            })
            .collect()
    }
}
