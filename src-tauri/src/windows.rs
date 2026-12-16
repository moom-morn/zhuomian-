use windows_sys::Win32::{
    Foundation::{CloseHandle, HANDLE, WAIT_OBJECT_0},
    System::{SystemInformation::GetTickCount, Threading::*},
    UI::{Input::KeyboardAndMouse::*, WindowsAndMessaging::*},
};

pub fn idle() -> f64 {
    let mut input = LASTINPUTINFO {
        cbSize: size_of::<LASTINPUTINFO>() as u32,
        dwTime: 0,
    };
    unsafe {
        if GetLastInputInfo(&mut input) == 0 {
            return 300.0;
        }
        GetTickCount().wrapping_sub(input.dwTime) as f64 / 1000.0
    }
}

// Ignore mouse clicks and motion. Only aggregate activity is used, never character data.
pub fn typing() -> bool {
    static LAST: std::sync::Mutex<Option<(i32, i32)>> = std::sync::Mutex::new(None);
    let mut cursor = windows_sys::Win32::Foundation::POINT::default();
    unsafe {
        GetCursorPos(&mut cursor);
    }
    let position = (cursor.x, cursor.y);
    let previous = LAST.lock().unwrap().replace(position);
    previous == Some(position)
        && idle() < 0.35
        && unsafe { GetAsyncKeyState(1) >= 0 && GetAsyncKeyState(2) >= 0 }
}

pub fn editor() -> bool {
    let mut pid = 0;
    let mut path = [0u16; 1024];
    let mut length = path.len() as u32;
    unsafe {
        GetWindowThreadProcessId(GetForegroundWindow(), &mut pid);
        let handle = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, 0, pid);
        if handle.is_null() {
            return false;
        }
        let ok = QueryFullProcessImageNameW(handle, 0, path.as_mut_ptr(), &mut length);
        CloseHandle(handle);
        if ok == 0 {
            return false;
        }
    }
    let path = String::from_utf16_lossy(&path[..length as usize]).to_lowercase();
    matches!(
        path.rsplit('\\').next().unwrap_or_default(),
        "code.exe"
            | "cursor.exe"
            | "windsurf.exe"
            | "windowsterminal.exe"
            | "powershell.exe"
            | "pwsh.exe"
            | "wezterm-gui.exe"
            | "webstorm64.exe"
            | "idea64.exe"
            | "pycharm64.exe"
            | "devenv.exe"
            | "sublime_text.exe"
            | "zed.exe"
    )
}

pub struct Events(Vec<(&'static str, HANDLE)>);
impl Events {
    pub fn new() -> Self {
        let mut handles = Vec::new();
        for event in ["building", "success", "failure", "commit", "codex"] {
            let name: Vec<u16> = format!("Local\\MochiCat.{event}\0")
                .encode_utf16()
                .collect();
            let handle = unsafe { CreateEventW(std::ptr::null(), 0, 0, name.as_ptr()) };
            if !handle.is_null() {
                handles.push((event, handle));
            }
        }
        Self(handles)
    }
    pub fn poll(&mut self) -> Vec<&'static str> {
        self.0
            .iter()
            .filter_map(|&(name, handle)| {
                let status = unsafe { WaitForSingleObject(handle, 0) };
                (status == WAIT_OBJECT_0).then_some(name)
            })
            .collect()
    }
}
