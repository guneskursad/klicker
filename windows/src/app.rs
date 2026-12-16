use crate::audio::{self, Cmd};
use crate::keys::{self, RepeatFilter};
use crate::pack;
use crate::settings::{Settings, VOLUMES};
use crate::startup;
use std::cell::RefCell;
use std::path::{Path, PathBuf};
use std::sync::mpsc::Sender;
use std::sync::OnceLock;
use tray_icon::menu::{CheckMenuItem, IsMenuItem, Menu, MenuEvent, MenuItem, PredefinedMenuItem, Submenu};
use tray_icon::{Icon, TrayIconBuilder};
use windows::core::w;
use windows::Win32::Foundation::{GetLastError, ERROR_ALREADY_EXISTS, HINSTANCE, LPARAM, LRESULT, WPARAM};
use windows::Win32::System::LibraryLoader::GetModuleHandleW;
use windows::Win32::System::Threading::CreateMutexW;
use windows::Win32::UI::WindowsAndMessaging::{
    CallNextHookEx, DispatchMessageW, GetMessageW, PostQuitMessage, SetWindowsHookExW, TranslateMessage,
    UnhookWindowsHookEx, HC_ACTION, KBDLLHOOKSTRUCT, LLKHF_EXTENDED, MSG, WH_KEYBOARD_LL, WM_KEYDOWN, WM_SYSKEYDOWN,
};

static KEYS: OnceLock<Sender<Cmd>> = OnceLock::new();

thread_local! {
    // The hook runs on the thread that installed it (the main thread), so no lock is needed.
    static FILTER: RefCell<RepeatFilter> = RefCell::default();
}

/// Low-level keyboard hook. Windows needs no permission prompt for it, but it drops a hook that
/// takes too long, so this only sends a message to the audio thread.
unsafe extern "system" fn hook(code: i32, wparam: WPARAM, lparam: LPARAM) -> LRESULT {
    if code == HC_ACTION as i32 {
        let kb = unsafe { &*(lparam.0 as *const KBDLLHOOKSTRUCT) };
        let down = matches!(wparam.0 as u32, WM_KEYDOWN | WM_SYSKEYDOWN);
        let extended = kb.flags.0 & LLKHF_EXTENDED.0 != 0;
        // Windows adds fake extended Shift events around navigation keys with NumLock on; they are not presses.
        let fake_shift = extended && matches!(kb.scanCode, 0x2A | 0x36);
        if !fake_shift {
            if let Some(d) = FILTER.with_borrow_mut(|f| f.direction(kb.scanCode, extended, down)) {
                if let Some(tx) = KEYS.get() {
                    let _ = tx.send(Cmd::Key(keys::name(kb.scanCode, extended), d));
                }
            }
        }
    }
    unsafe { CallNextHookEx(None, code, wparam, lparam) }
}

fn sounds_dir() -> PathBuf {
    std::env::current_exe()
        .ok()
        .and_then(|p| p.parent().map(|d| d.join("sounds")))
        .filter(|d| d.is_dir())
        .unwrap_or_else(|| Path::new("sounds").to_path_buf())
}

pub fn run() {
    // One instance only: a second copy would play every click twice. The handle stays open until exit.
    unsafe {
        let _ = CreateMutexW(None, true, w!("Local\\io.github.guneskursad.klicker"));
        if GetLastError() == ERROR_ALREADY_EXISTS {
            return;
        }
    }

    let packs = pack::list(&sounds_dir());
    let settings_path = Settings::path();
    let mut settings = Settings::load(settings_path.as_deref());
    if !packs.iter().any(|p| p.id == settings.pack) {
        if let Some(first) = packs.first() {
            settings.pack = first.id.clone();
        }
    }
    let tx = audio::spawn(settings.volume, settings.enabled);
    if let Some(p) = packs.iter().find(|p| p.id == settings.pack) {
        let _ = tx.send(Cmd::Pack(p.clone(), false));
    }
    let _ = KEYS.set(tx.clone());

    let module = unsafe { GetModuleHandleW(None) }.ok().map(|m| HINSTANCE(m.0));
    let hook = unsafe { SetWindowsHookExW(WH_KEYBOARD_LL, Some(hook), module, 0) }.ok();

    // Menu: packs, volume, on/off, start with Windows, language, credits, quit. Texts are set by `relabel`.
    let menu = Menu::new();
    let no_packs = MenuItem::new("", false, None);
    let pack_items: Vec<CheckMenuItem> =
        packs.iter().map(|p| CheckMenuItem::new(&p.name, true, p.id == settings.pack, None)).collect();
    let volume = Submenu::new("", true);
    let volume_items: Vec<CheckMenuItem> = VOLUMES
        .iter()
        .map(|v| CheckMenuItem::new(format!("{}%", (v * 100.0) as u32), true, *v == settings.volume, None))
        .collect();
    let on = CheckMenuItem::new("", true, settings.enabled, None);
    let autostart = CheckMenuItem::new("", true, startup::enabled(), None);
    let language = Submenu::new("", true);
    let english = CheckMenuItem::new("English", true, settings.language == "en", None);
    let turkish = CheckMenuItem::new("Türkçe", true, settings.language == "tr", None);
    let credits = MenuItem::new("", false, None);
    let quit = MenuItem::new("", true, None);

    for item in &volume_items {
        let _ = volume.append(item);
    }
    let _ = language.append_items(&[&english, &turkish]);
    if packs.is_empty() {
        let _ = menu.append(&no_packs);
    }
    for item in &pack_items {
        let _ = menu.append(item);
    }
    let rest: [&dyn IsMenuItem; 8] =
        [&PredefinedMenuItem::separator(), &volume, &on, &autostart, &language, &PredefinedMenuItem::separator(), &credits, &quit];
    let _ = menu.append_items(&rest);

    let relabel = |s: &Settings| {
        no_packs.set_text(s.t("No sound packs found", "Ses paketi bulunamadı"));
        volume.set_text(s.t("Volume", "Ses"));
        on.set_text(s.t("On", "Açık"));
        autostart.set_text(s.t("Start with Windows", "Windows ile başlat"));
        language.set_text(s.t("Language", "Dil"));
        credits.set_text(format!("{}: Mechvibes (CC BY 4.0), kbsim (MIT), Freesound (CC0), Klicker", s.t("Sounds", "Sesler")));
        quit.set_text(s.t("Quit", "Çıkış"));
    };
    relabel(&settings);

    let mut builder = TrayIconBuilder::new().with_menu(Box::new(menu)).with_tooltip("Klicker");
    // Resource 1 is the icon that build.rs embeds into the exe.
    if let Ok(icon) = Icon::from_resource(1, Some((32, 32))) {
        builder = builder.with_icon(icon);
    }
    let _tray = builder.build();

    // Windows toggles a check item on click; set every check state ourselves so groups act like radio buttons.
    let check_only = |items: &[&CheckMenuItem], chosen: usize| {
        for (i, item) in items.iter().enumerate() {
            item.set_checked(i == chosen);
        }
    };

    let mut msg = MSG::default();
    while unsafe { GetMessageW(&mut msg, None, 0, 0) }.0 > 0 {
        unsafe {
            let _ = TranslateMessage(&msg);
            DispatchMessageW(&msg);
        }
        while let Ok(event) = MenuEvent::receiver().try_recv() {
            let id = &event.id;
            if let Some(i) = pack_items.iter().position(|p| p.id() == id) {
                settings.pack = packs[i].id.clone();
                check_only(&pack_items.iter().collect::<Vec<_>>(), i);
                let _ = tx.send(Cmd::Pack(packs[i].clone(), true));
            } else if let Some(i) = volume_items.iter().position(|v| v.id() == id) {
                settings.volume = VOLUMES[i];
                check_only(&volume_items.iter().collect::<Vec<_>>(), i);
                let _ = tx.send(Cmd::Volume(settings.volume));
            } else if on.id() == id {
                settings.enabled = !settings.enabled;
                on.set_checked(settings.enabled);
                let _ = tx.send(Cmd::Enabled(settings.enabled));
            } else if autostart.id() == id {
                // Not in settings.json: the Run key is the setting.
                autostart.set_checked(startup::set(!startup::enabled()));
                continue;
            } else if english.id() == id || turkish.id() == id {
                settings.language = if turkish.id() == id { "tr" } else { "en" }.into();
                check_only(&[&english, &turkish], usize::from(settings.language == "tr"));
                relabel(&settings);
            } else if quit.id() == id {
                unsafe { PostQuitMessage(0) };
                continue;
            } else {
                continue;
            }
            settings.save(settings_path.as_deref());
        }
    }

    if let Some(h) = hook {
        let _ = unsafe { UnhookWindowsHookEx(h) };
    }
}
