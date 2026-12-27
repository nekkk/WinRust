use frame_desktop_host::*;
use windows::Win32::{Foundation::*, Graphics::Gdi::*, UI::WindowsAndMessaging::*};
fn main() {
    let mut host = DesktopHost::new(DesktopHostConfig { composition_hint: SurfaceCompositionHint::LayeredChild, ..DesktopHostConfig::default() }).expect("host");
    println!("{:?}\n{}", host.embed_target().mode, host.embed_target().snapshot);
    let end = std::time::Instant::now() + std::time::Duration::from_secs(25);
    while std::time::Instant::now() < end {
        let _ = host.poll_events(true);
        for w in host.windows() { unsafe {
            let h = w.hwnd();
            if GetWindowLongPtrW(h, GWL_EXSTYLE) as u32 & WS_EX_LAYERED.0 != 0 { let _ = SetLayeredWindowAttributes(h, COLORREF(0), 255, LWA_ALPHA); }
            let dc = GetDC(Some(h));
            for i in 0..48 { let b = CreateSolidBrush(COLORREF(0x502000 + (i * 4 << 8) as u32)); FillRect(dc, &RECT { left: 0, top: i * 24, right: 4000, bottom: i * 24 + 24 }, b); let _ = DeleteObject(b.into()); }
            ReleaseDC(Some(h), dc);
        } }
        std::thread::sleep(std::time::Duration::from_millis(400));
    }
}
