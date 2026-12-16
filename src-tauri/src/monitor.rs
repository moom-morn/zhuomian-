use std::{
    collections::VecDeque,
    thread,
    time::{Duration, Instant},
};
use sysinfo::System;
use tauri::{AppHandle, Emitter};

#[cfg(target_os = "macos")]
#[path = "mac.rs"]
mod platform;
#[cfg(windows)]
#[path = "windows.rs"]
mod platform;

pub fn start(app: AppHandle) {
    thread::spawn(move || {
        let mut events = platform::Events::new();
        let mut cpu = System::new();
        cpu.refresh_cpu_usage();
        let mut work: Option<Instant> = None;
        let mut hot = false;
        let mut high = 0;
        let mut builds = VecDeque::new();
        let mut last_sample = Instant::now();
        let mut editor = false;
        loop {
            thread::sleep(Duration::from_millis(200));
            for event in events.poll() {
                if event == "building" {
                    builds.push_back(Instant::now());
                    continue;
                }
                if matches!(event, "success" | "failure") {
                    builds.pop_front();
                }
                let _ = app.emit("notification", event);
            }
            if last_sample.elapsed() >= Duration::from_secs(1) {
                last_sample = Instant::now();
                editor = platform::editor();
                cpu.refresh_cpu_usage();
                let load = cpu.global_cpu_usage();
                high = if load >= 85.0 { high + 1 } else { 0 };
                if high >= 5 {
                    hot = true;
                }
                if load < 70.0 {
                    hot = false;
                }
                let idle = platform::idle();
                if idle >= 300.0 {
                    work = None;
                }
                if idle < 2.0 {
                    work.get_or_insert(Instant::now());
                }
                if idle < 10.0 && work.is_some_and(|start| start.elapsed().as_secs() >= 3600) {
                    let _ = app.emit("notification", "rest");
                    work = Some(Instant::now());
                }
                builds.retain(|time| time.elapsed().as_secs() < 7200);
            }
            let state = if !builds.is_empty() {
                "building"
            } else if hot {
                "hot"
            } else if editor && platform::typing() {
                "typing"
            } else {
                "idle"
            };
            let _ = app.emit("background", state);
        }
    });
}
