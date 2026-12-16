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
    Emitter, Manager, PhysicalPosition, WebviewWindow, Wry,
};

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

fn reset(window: &WebviewWindow) -> tauri::Result<()> {
    cancel_run();
    if let Some(monitor) = window.primary_monitor()? {
        let area = monitor.work_area();
        let size = window.outer_size()?;
        window.set_position(PhysicalPosition::new(
            area.position.x + (area.size.width - size.width) as i32 - 12,
            area.position.y + (area.size.height - size.height) as i32,
        ))?;
    }
    Ok(())
}

fn main() {
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![
            sprite_ready,
            popup,
            cancel_run,
            run_to_cursor
        ])
        .setup(|app| {
            #[cfg(target_os = "macos")]
            app.set_activation_policy(tauri::ActivationPolicy::Accessory);
            let window = app.get_webview_window("main").unwrap();

            reset(&window)?;
            let skins = SubmenuBuilder::new(app, "桌宠模板")
                .text("cat", "原版小橘")
                .text("photo", "自定义照片")
                .text("walk", "迎面走来")
                .build()?;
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
