vm_name       = "packer"
guest_os_type = "Other_arm64"

chipset  = "armv8virtual"
firmware = "efi"

gfx_controller = "vmsvga"
gfx_vram_size  = 128

headless = false  # Disabled for testing

rtc_time_base = "UTC"

artifact_version = "1.0.0"

ssh_timeout="5m"
