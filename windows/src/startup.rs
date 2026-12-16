//! Start with Windows: a value under HKCU\...\Run. Windows itself is the source of truth, so the
//! setting also follows changes made in Task Manager > Startup apps.
use windows::core::{w, PCWSTR};
use windows::Win32::Foundation::ERROR_SUCCESS;
use windows::Win32::System::Registry::{
    RegDeleteKeyValueW, RegGetValueW, RegSetKeyValueW, HKEY_CURRENT_USER, REG_SZ, RRF_RT_REG_SZ,
};

const RUN: PCWSTR = w!("Software\\Microsoft\\Windows\\CurrentVersion\\Run");
const NAME: PCWSTR = w!("Klicker");

pub fn enabled() -> bool {
    let found = unsafe { RegGetValueW(HKEY_CURRENT_USER, RUN, NAME, RRF_RT_REG_SZ, None, None, None) };
    found == ERROR_SUCCESS
}

/// Returns the state after the change.
pub fn set(on: bool) -> bool {
    if on {
        if let Ok(exe) = std::env::current_exe() {
            // Quoted, so a path with spaces still starts.
            let cmd: Vec<u16> = format!("\"{}\"", exe.display()).encode_utf16().chain([0]).collect();
            let _ = unsafe {
                RegSetKeyValueW(HKEY_CURRENT_USER, RUN, NAME, REG_SZ.0, Some(cmd.as_ptr().cast()), (cmd.len() * 2) as u32)
            };
        }
    } else {
        let _ = unsafe { RegDeleteKeyValueW(HKEY_CURRENT_USER, RUN, NAME) };
    }
    enabled()
}
