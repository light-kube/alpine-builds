variable "vm_name" {
  type        = string
  description = "Name of the packer build vm and of exported artifact"
}

variable "guest_os_type" {
  type        = string
  description = "Operating system type as per VirtualBox. List the type with `VBoxManage list ostypes`"
}

variable "iso_version" {
  type        = string
  description = "Alpine Linux ISO Version"
  default = env("ALPINE_ISO_VERSION")
}

variable "iso_url" {
  type        = string
  description = "Path or URL to the Alpine Linux ISO."
}

variable "iso_checksum" {
  type        = string
  description = "Checksum of the ISO, in the form <type>:<value>."
  default     = "none"
}

variable "chipset" {
  type        = string
  description = "System Chipset"
}

variable "firmware" {
  type        = string
  description = "System Firmware. EFI Or BIOS"
}

variable "cpus" {
  type        = number
  description = "No of CPUs"
  default     = 1
}

variable "memory" {
  type        = number
  description = "Primary Memory in MB"
  default     = 512
}

variable "disk_size" {
  type        = number
  description = "VM Disk Size in MB"
  default     = 1024
}

variable "hard_drive_interface" {
  type        = string
  description = "Interface to attach HDD"
  default     = "virtio"
}

variable "hard_drive_discard" {
  type        = bool
  description = "Delete disk after build"
  default     = true
}

variable "hard_drive_nonrotational" {
  type    = bool
  default = true
}

variable "iso_interface" {
  type        = string
  description = "Interface to attach ISO file"
  default     = "virtio"
}

variable "nic_type" {
  type        = string
  description = "Network Type. Default is Intel PRO/1000 MT Desktop as per VirtualBox"
  default     = "82540EM"
}

variable "gfx_controller" {
  type        = string
  description = "Display Graphics Controller"
  default     = "vmsvga"
}

variable "gfx_vram_size" {
  type        = number
  description = "Display Graphics VRAM size in MB"
  validation {
    condition     = var.gfx_vram_size >= 4 && var.gfx_vram_size <= 128
    error_message = "VRAM size must be between 4 and 128."
  }
}

variable "rtc_time_base" {
  type        = string
  description = "Timezone"
  default     = "UTC"
}

variable "usb" {
  type        = bool
  description = "Enable USB connection"
  default     = true
}

variable "usb_controller" {
  type        = string
  description = "USB Controller interface"
  default     = "xhci"
}

variable "keyboard" {
  type        = string
  description = "Keyboard connection type"
  default     = "usb"
}

variable "mouse" {
  type        = string
  description = "Mouse connection type"
  default     = "usbtablet"
}

variable "guest_additions_mode" {
  type        = string
  description = "Enable Guest Addition"
  default     = "disable"
}

variable "headless" {
  type        = bool
  description = "Headless launch"
  default     = true
}

variable "output_directory" {
  type        = string
  description = "Artifact output location"
  default     = "output"
}

variable "artifact_name" {
  type        = string
  description = "Artifact name"
  default     = "alkube"
}

variable "artifact_description" {
  type        = string
  description = "Alpine build image for kubernetes"
  default     = ""
}

variable "artifact_version" {
  type        = string
  description = "Artifact version"
}

variable "os_arch" {
  type        = string
  description = "Release artifact arch type"
}

variable "boot_wait" {
  type        = string
  description = "Time to wait after VM start before typing into the GRUB menu."
  default     = "10s"
}

# variable "boot_command" {
#   type = list(string)
#   description = "List of commands to be execute once VM is up"
# }

variable "communicator" {
  type        = string
  description = "Packer communicator type"
  default     = "ssh"
}

variable "ssh_username" {
  type        = string
  description = "Communicator user name"
  default     = "root"
}

variable "ssh_password" {
  type        = string
  description = "Communicator user password"
  sensitive   = true
  default     = env("ALPINE_ROOT_PASSWORD")
}

variable "ssh_timeout" {
  type        = string
  description = "SSH connection timeout"
  default     = "15m"
}

variable "shutdown_command" {
  type        = string
  description = "System shutdown command"
  default     = "poweroff"
}

### VM user account
variable "vm_username" {
  type        = string
  description = "Non-root admin user created on every image"
  default     = "alkube"
}

variable "vm_password" {
  type        = string
  description = "Password for the non-root admin user"
  sensitive   = true
  default     = env("VM_PASSWORD")
}

### Answer file variables
variable "sa_keymap_opt" {
  type        = string
  description = "[setup-alpine] Key mapping"
}

variable "sa_hostname_opt" {
  type        = string
  description = "[setup-alpine] Hostname"
}

variable "sa_dev_manager_opt" {
  type        = string
  description = "[setup-alpine] Device Manager"
}

variable "sa_tz_opt" {
  type        = string
  description = "[setup-alpine] Timezone"
}

variable "sa_proxy_opt" {
  type        = string
  description = "[setup-alpine] Proxy"
}

variable "sa_apk_opt" {
  type        = string
  description = "[setup-alpine] APK repository"
}

variable "sa_root_password" {
  type        = string
  description = "[setup-alpine] Configure Root password"
  default     = env("ALPINE_ROOT_PASSWORD")
}

variable "sa_user_opt" {
  type        = string
  description = "[setup-alpine] User"
}

variable "sa_ssh_opt" {
  type        = string
  description = "[setup-alpine] SSH Configuration"
}

variable "sa_ntp_opt" {
  type        = string
  description = "[setup-alpine] Timezone"
}

variable "sa_disk_opt" {
  type        = string
  description = "[setup-alpine] Disk configurations"
}

variable "sa_media_mount_opt" {
  type        = string
  description = "[setup-alpine] Media Mount configurations"
}

variable "sa_apk_cache_opt" {
  type        = string
  description = "[setup-alpine] apk cache configurations"
}
