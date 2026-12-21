// 仅在一次性 initramfs 内运行。Fedora 将 virtio-mmio 单列为模块。
use std::{
    ffi::{CStr, c_char},
    fs, io,
    os::unix::process::CommandExt,
    process::Command,
    ptr, thread,
    time::Duration,
};

unsafe extern "C" {
    fn init_module(bytes: *const u8, len: usize, params: *const c_char) -> i32;
    fn mount(
        src: *const c_char,
        target: *const c_char,
        kind: *const c_char,
        flags: usize,
        options: *const c_char,
    ) -> i32;
    fn chroot(root: *const c_char) -> i32;
}
fn check(ret: i32) -> io::Result<()> {
    if ret == 0 {
        Ok(())
    } else {
        Err(io::Error::last_os_error())
    }
}
fn attach(src: &CStr, target: &CStr, kind: &CStr, flags: usize) -> io::Result<()> {
    check(unsafe {
        mount(
            src.as_ptr(),
            target.as_ptr(),
            kind.as_ptr(),
            flags,
            ptr::null(),
        )
    })
}
fn main() -> io::Result<()> {
    let driver = fs::read("/virtio_mmio.ko")?;
    if driver.is_empty() {
        return Err(io::Error::new(
            io::ErrorKind::InvalidData,
            "missing /virtio_mmio.ko",
        ));
    }
    check(unsafe { init_module(driver.as_ptr(), driver.len(), c"".as_ptr()) })?;
    fs::create_dir_all("/dev")?;
    attach(c"devtmpfs", c"/dev", c"devtmpfs", 0)?;
    for _ in 0..100 {
        if fs::metadata("/dev/vda").is_ok() {
            break;
        }
        thread::sleep(Duration::from_millis(50));
    }
    fs::create_dir("/rootfs")?;
    attach(c"/dev/vda", c"/rootfs", c"ext4", 0)?;
    std::env::set_current_dir("/rootfs")?;
    attach(c".", c"/", c"", 8192)?; // MS_MOVE
    check(unsafe { chroot(c".".as_ptr()) })?;
    eprintln!("ZJR: rootfs mounted");
    Err(Command::new("/sbin/init").exec())
}
