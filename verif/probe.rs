//! Janela do frame-rust de verdade (DesktopHost) com um swapchain D3D11 em modo flip, como o wgpu faz.
use frame_desktop_host::*;
use windows::{Win32::{Foundation::*, Graphics::{Direct3D::*, Direct3D11::*, Dxgi::{*, Common::*}}}, core::Interface};
fn main() {
    let mut host = DesktopHost::new(DesktopHostConfig::default()).expect("host");
    println!("{:?}\n{}", host.embed_target().mode, host.embed_target().snapshot);
    unsafe {
        let (mut dev, mut ctx) = (None, None);
        D3D11CreateDevice(None, D3D_DRIVER_TYPE_WARP, HMODULE::default(), D3D11_CREATE_DEVICE_BGRA_SUPPORT, None, D3D11_SDK_VERSION, Some(&mut dev), None, Some(&mut ctx)).unwrap();
        let (dev, ctx) = (dev.unwrap(), ctx.unwrap());
        let f: IDXGIFactory2 = dev.cast::<IDXGIDevice>().unwrap().GetAdapter().unwrap().GetParent().unwrap();
        let desc = DXGI_SWAP_CHAIN_DESC1 { Width: 0, Height: 0, Format: DXGI_FORMAT_B8G8R8A8_UNORM, SampleDesc: DXGI_SAMPLE_DESC { Count: 1, Quality: 0 }, BufferUsage: DXGI_USAGE_RENDER_TARGET_OUTPUT, BufferCount: 2, SwapEffect: DXGI_SWAP_EFFECT_FLIP_DISCARD, AlphaMode: DXGI_ALPHA_MODE_IGNORE, ..Default::default() };
        let chains: Vec<_> = host.windows().iter().map(|w| f.CreateSwapChainForHwnd(&dev, w.hwnd(), &desc, None, None).unwrap()).collect();
        println!("chains {}", chains.len());
        let end = std::time::Instant::now() + std::time::Duration::from_secs(25);
        while std::time::Instant::now() < end {
            let _ = host.poll_events(true);
            for c in &chains {
                let t: ID3D11Texture2D = c.GetBuffer(0).unwrap();
                let mut v = None;
                dev.CreateRenderTargetView(&t, None, Some(&mut v)).unwrap();
                ctx.ClearRenderTargetView(v.as_ref().unwrap(), &[0.05, 0.55, 0.45, 1.0]);
                let _ = c.Present(1, DXGI_PRESENT(0)).ok();
            }
            std::thread::sleep(std::time::Duration::from_millis(100));
        }
    }
}
