#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]
mod monitor;
use std::{
    sync::atomic::{AtomicUsize, Ordering},
    thread,
    time::Duration,
};
use tauri::{
    menu::{CheckMenuItem, Menu, MenuBuilder, SubmenuBuilder},
    tray::TrayIconBuilder,
    Emitter, LogicalSize, Manager, PhysicalPosition, WebviewWindow, Wry,
};

const LANES: [(&str, &str); 3] = [
    ("left", "道路靠左"),
    ("center", "道路中间"),
    ("right", "道路靠右"),
];

struct RoadMenu {
    visible: CheckMenuItem<Wry>,
    lanes: Vec<CheckMenuItem<Wry>>,
}

#[tauri::command]
fn road_settings(road: tauri::State<'_, RoadMenu>) -> (bool, String) {
    let lane = road
        .lanes
        .iter()
        .find(|item| item.is_checked().unwrap_or(false))
        .map(|item| item.id().as_ref())
        .unwrap_or("center");
    (road.visible.is_checked().unwrap_or(true), lane.to_owned())
}

static RUN: AtomicUsize = AtomicUsize::new(0);

#[tauri::command]
fn sprite_ready(window: WebviewWindow) -> Result<(), String> {
    window.show().map_err(|e| e.to_string())?;
    #[cfg(target_os = "macos")]
    {
        let view = window.clone();
        window
            .run_on_main_thread(move || {
                if let Ok(pointer) = view.ns_window() {
                    // AppKit may leave a background-launched accessory window ordered out.
                    let native = unsafe { &*pointer.cast::<objc2_app_kit::NSWindow>() };
                    use objc2_app_kit::NSWindowCollectionBehavior as Behavior;
                    native.orderOut(None);
                    native.setCollectionBehavior(
                        Behavior::CanJoinAllSpaces
                            | Behavior::FullScreenAuxiliary
                            | Behavior::CanJoinAllApplications
                            | Behavior::IgnoresCycle,
                    );
                    native.setHidesOnDeactivate(false);
                    native.orderFrontRegardless();
                }
            })
            .map_err(|error| error.to_string())?;
    }
    Ok(())
}

#[tauri::command]
async fn popup(window: WebviewWindow, menu: tauri::State<'_, Menu<Wry>>) -> Result<(), String> {
    window.popup_menu(menu.inner()).map_err(|e| e.to_string())
}

#[tauri::command]
fn cancel_run() {
    RUN.fetch_add(1, Ordering::Relaxed);
}

#[tauri::command]
fn run_to_cursor(window: WebviewWindow, active: bool) {
    if !active {
        return;
    }
    let id = RUN.fetch_add(1, Ordering::Relaxed) + 1;
    thread::spawn(move || {
        let (Ok(home), Ok(cursor), Ok(Some(monitor)), Ok(size)) = (
            window.outer_position(),
            window.cursor_position(),
            window.current_monitor(),
            window.outer_size(),
        ) else {
            return;
        };
        let area = monitor.work_area();
        let left = area.position.x;
        let right = (left + area.size.width as i32 - size.width as i32).max(left);
        let distance = (cursor.x as i32 - home.x - size.width as i32 / 2).clamp(-300, 300);
        let goal = (home.x + distance).clamp(left, right);
        for frame in 0..=120 {
            if RUN.load(Ordering::Relaxed) != id {
                return;
            }
            if frame <= 25 || frame >= 95 {
                let step = frame.min(120 - frame);
                let x = home.x + (goal - home.x) * step / 25;
                if window
                    .set_position(PhysicalPosition::new(x, home.y))
                    .is_err()
                {
                    return;
                }
            }
            thread::sleep(Duration::from_millis(40));
        }
    });
}

const SIZES: [u32; 9] = [50, 75, 100, 125, 150, 200, 300, 400, 500];

fn resize_pet(window: &WebviewWindow, percent: u32) -> tauri::Result<()> {
    cancel_run();
    let old = window.outer_size()?;
    let origin = window.outer_position()?;
    let monitor = window.current_monitor()?;
    let scale = window.scale_factor()?;
    let mut side = 180 * percent / 100;
    // Leave room for the message above the sprite on smaller displays.
    if let Some(display) = &monitor {
        let available = display.work_area().size;
        let width = (available.width as f64 / scale).floor() as u32;
        let height = (available.height as f64 / scale).floor() as u32;
        side = side.min(width).min(height.saturating_sub(30));
    }
    // Keep enough width for notifications, even with a small sprite.
    let size = LogicalSize::new(side.max(180), side + 30);
    let pixels = size.to_physical::<i32>(scale);
    let mut x = origin.x + (old.width as i32 - pixels.width) / 2;
    let mut y = origin.y + old.height as i32 - pixels.height;
    if let Some(monitor) = monitor {
        let area = monitor.work_area();
        let left = area.position.x;
        let top = area.position.y;
        x = x.clamp(left, left + (area.size.width as i32 - pixels.width).max(0));
        y = y.clamp(top, top + (area.size.height as i32 - pixels.height).max(0));
    }
    window.set_size(size)?;
    window.set_position(PhysicalPosition::new(x, y))
}

fn reset(window: &WebviewWindow) -> tauri::Result<()> {
    cancel_run();
    if let Some(monitor) = window.primary_monitor()? {
        let area = monitor.work_area();
        let size = window.outer_size()?;
        window.set_position(PhysicalPosition::new(
            area.position.x + area.size.width.saturating_sub(size.width + 12) as i32,
            area.position.y + area.size.height.saturating_sub(size.height) as i32,
        ))?;
    }
    Ok(())
}

fn main() {
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![
            road_settings,
            sprite_ready,
            popup,
            cancel_run,
            run_to_cursor
        ])
        .setup(|app| {
            #[cfg(target_os = "macos")]
            app.set_activation_policy(tauri::ActivationPolicy::Accessory);
            let window = app.get_webview_window("main").unwrap();

            let settings = app.path().app_config_dir()?;
            let size_file = settings.join("pet-size.txt");
            let current = std::fs::read_to_string(&size_file)
                .ok()
                .and_then(|value| value.trim().parse::<u32>().ok())
                .filter(|value| SIZES.contains(value))
                .unwrap_or(100);
            resize_pet(&window, current)?;
            reset(&window)?;
            let mut sizes = SubmenuBuilder::new(app, "宠物大小");
            let mut choices = Vec::new();
            for percent in SIZES {
                let label = if percent == 100 {
                    "100%（默认）".to_owned()
                } else {
                    format!("{percent}%")
                };
                let item = CheckMenuItem::with_id(
                    app,
                    format!("size-{percent}"),
                    label,
                    true,
                    current == percent,
                    None::<&str>,
                )?;
                sizes = sizes.item(&item);
                choices.push((percent, item));
            }
            let sizes = sizes.build()?;
            let skins = SubmenuBuilder::new(app, "桌宠模板")
                .text("cat", "原版小橘")
                .text("photo", "自定义照片")
                .text("walk", "迎面走来")
                .build()?;
            let road_file = settings.join("road.txt");
            let saved = std::fs::read_to_string(&road_file).unwrap_or_default();
            let (visibility, lane) = saved.trim().split_once(' ').unwrap_or(("show", "center"));
            let visible = CheckMenuItem::with_id(
                app,
                "road",
                "显示道路",
                true,
                visibility != "hide",
                None::<&str>,
            )?;
            let mut road_menu = SubmenuBuilder::new(app, "迎面走来设置")
                .item(&visible)
                .separator();
            let mut lanes = Vec::new();
            for (id, label) in LANES {
                let item = CheckMenuItem::with_id(app, id, label, true, id == lane, None::<&str>)?;
                road_menu = road_menu.item(&item);
                lanes.push(item);
            }
            let road_menu = road_menu.build()?;
            app.manage(RoadMenu { visible, lanes });
            let preview = SubmenuBuilder::new(app, "动作预览")
                .text("typing", "跟着敲键盘")
                .text("building", "正在构建")
                .text("success", "构建成功")
                .text("failure", "构建失败")
                .text("commit", "提交成功")
                .text("rest", "喝水休息")
                .text("codex", "Codex 完成本轮")
                .text("hot", "CPU 过热")
                .build()?;
            let pass = CheckMenuItem::with_id(app, "pass", "鼠标穿透", true, false, None::<&str>)?;
            let menu = MenuBuilder::new(app)
                .text("sleep", "睡觉 / 叫醒")
                .item(&pass)
                .item(&skins)
                .item(&road_menu)
                .item(&sizes)
                .item(&preview)
                .text("reset", "回到右下角")
                .separator()
                .text("quit", "退出小橘")
                .build()?;
            TrayIconBuilder::new()
                .icon(app.default_window_icon().unwrap().clone())
                .menu(&menu)
                .tooltip("小橘")
                .build(app)?;
            app.manage(menu);
            app.on_menu_event(move |app, event| match event.id().as_ref() {
                "quit" => app.exit(0),
                "reset" => {
                    let _ = reset(&window);
                    let _ = sprite_ready(window.clone());
                }
                id if id.starts_with("size-") => {
                    let Some(&(percent, _)) =
                        choices.iter().find(|(_, item)| item.id().as_ref() == id)
                    else {
                        return;
                    };
                    if let Err(error) = resize_pet(&window, percent) {
                        eprintln!("调整宠物大小失败 {error}");
                        return;
                    }
                    for (value, item) in &choices {
                        let _ = item.set_checked(*value == percent);
                    }
                    if let Err(error) = std::fs::create_dir_all(&settings)
                        .and_then(|_| std::fs::write(&size_file, percent.to_string()))
                    {
                        eprintln!("保存宠物大小失败 {error}");
                    }
                }
                id @ ("road" | "left" | "center" | "right") => {
                    let road = app.state::<RoadMenu>();
                    if id != "road" {
                        for item in &road.lanes {
                            let _ = item.set_checked(item.id().as_ref() == id);
                        }
                    }
                    let (visible, lane) = road_settings(road);
                    let _ = window.emit("road-changed", (visible, &lane));
                    let mode = if visible { "show" } else { "hide" };
                    if let Err(error) = std::fs::create_dir_all(&settings)
                        .and_then(|_| std::fs::write(&road_file, format!("{mode} {lane}")))
                    {
                        eprintln!("保存道路设置失败 {error}");
                    }
                }
                "pass" => {
                    if let Ok(enabled) = pass.is_checked() {
                        let _ = window.set_ignore_cursor_events(enabled);
                    }
                }
                name => {
                    let _ = window.emit("menu", name);
                }
            });
            monitor::start(app.handle().clone());
            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("无法启动小橘");
}
