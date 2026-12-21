use krun::{DeviceManager, DiskFormat, GpuCapset, KernelFormat};
use std::{
    fs,
    os::{
        fd::AsRawFd,
        unix::{fs::FileTypeExt, net::UnixDatagram},
    },
};
use std::{io, os::fd::AsFd, path::Path};
unsafe extern "C" {
    fn net_run(fd: i32);
}
fn main() -> Result<(), Box<dyn std::error::Error>> {
    unsafe {
        libc::umask(0o077);
    }
    let disk = fs::File::open("disk.raw")?;
    disk.try_lock()?;
    for socket in ["adb.sock", "power.sock", "frames.sock"] {
        if let Ok(meta) = fs::symlink_metadata(socket) {
            if !meta.file_type().is_socket() {
                return Err("invalid socket path".into());
            }
            fs::remove_file(socket)?;
        }
    }
    let out = io::stdout();
    let mut devices = krun::MmioDeviceManager::new();
    let boot = match std::env::var_os("QB_BOOT_CPIO") {
        Some(path) if !path.is_empty() => Path::new(&path).to_path_buf(),
        _ => std::env::current_exe()?
            .parent()
            .unwrap()
            .join("../Resources/boot.cpio"),
    };
    if !boot.is_file() {
        return Err("missing boot.cpio (run first-launch setup)".into());
    }
    let payload = krun::Payload::load_external(
        &Path::new(&std::env::var("QB_INQUILINE_APP")?).join("Contents/Resources/vmlinux"),
        KernelFormat::Raw,
        Some(&boot),
        "root=/dev/vda rw selinux=0 quiet console=ttyAMA0 page_reporting.page_reporting_order=9 sysctl.vm.compaction_proactiveness=100 inquiline.screen=576x1024x256",
    )?;
    devices.add(krun::BlockDevice::new(
        "root",
        Path::new("disk.raw"),
        DiskFormat::Raw,
    )?);
    devices.add(krun::RngDevice::new()?);
    let mut balloon = krun::BalloonDevice::new()?;
    balloon.set_free_page_reporting_mode(krun::FreePageReportingMode::Replace);
    devices.add(balloon);
    let (guest, host) = UnixDatagram::pair()?;
    devices.add(krun::NetDevice::new_unixgram_fd(
        "eth0",
        guest.into(),
        [0x52, 0x54, 0x00, 0x44, 0x00, 0x01],
        0,
        krun::NetFlags::empty(),
    )?);
    std::thread::Builder::new()
        .name("slirp".into())
        .spawn(move || {
            unsafe { net_run(host.as_raw_fd()) }
            eprintln!("Network stopped");
            std::process::exit(1);
        })?;
    let mut gpu = krun::GpuDevice::new(
        GpuCapset::GFXSTREAM_VULKAN | GpuCapset::GFXSTREAM_GLES | GpuCapset::GFXSTREAM_COMPOSER,
    )?;
    gpu.set_shm_size(2 << 30);
    devices.add(gpu);
    let mut builder = krun::VmmBuilder::new();
    builder
        .vcpus(2)?
        .ram_mib(4096)?
        .payload(payload)
        .devices(devices);
    builder.add_serial_console(None, Some(out.as_fd()))?;
    builder.kernel_console("ttyAMA0");
    let error = builder.build()?.run_and_exit().unwrap_err();
    Err(error.into())
}
