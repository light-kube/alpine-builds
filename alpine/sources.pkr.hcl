source "virtualbox-iso" "alkube" {
  # Packer Build VM Metadata
  vm_name       = "${var.vm_name}-alkube-${local.timestamp}"
  guest_os_type = var.guest_os_type

  iso_url = "${path.root}/${var.iso_url}"
  iso_checksum = var.iso_checksum

  # Answerfile served via Packer's built-in HTTP server (no second CD device)
  http_content = local.http_content

  chipset  = var.chipset
  firmware = var.firmware

  cpus      = var.cpus
  memory    = var.memory
  disk_size = var.disk_size

  hard_drive_interface     = var.hard_drive_interface
  hard_drive_discard       = var.hard_drive_discard
  hard_drive_nonrotational = var.hard_drive_nonrotational
  iso_interface            = var.iso_interface

  nic_type       = var.nic_type
  gfx_controller = var.gfx_controller
  gfx_vram_size  = var.gfx_vram_size
  rtc_time_base  = var.rtc_time_base
  usb            = var.usb
  usb_controller = var.usb_controller
  keyboard       = var.keyboard
  mouse          = var.mouse

  guest_additions_mode = var.guest_additions_mode

  headless = var.headless

  vboxmanage = [
    # Setting up boot order
    ["modifyvm", "{{ .Name }}", "--boot1", "disk", "--boot2", "dvd", "--boot3", "none", "--boot4", "none"],
    # Turning off Audio
    ["modifyvm", "{{ .Name }}", "--audio-enabled", "off"],
    # Remove the IDE controller added by the plugin — IDE is unsupported on ARM VMs
    ["storagectl", "{{ .Name }}", "--name", "IDE", "--remove"],
    # Turning off Remote Display Server
    ["modifyvm", "{{ .Name }}", "--vrde", "off"]
  ]

  boot_wait = var.boot_wait
  boot_command = [
    "<enter><wait5>",
    "root<enter><wait5>",
    "ifconfig eth0 up && udhcpc -i eth0 -q<enter><wait10>",
    # Download answerfile from Packer HTTP server and run setup-alpine without disk install
    "wget -qO /tmp/answerfile ${local.http_url}/answerfile<enter><wait2>",
    "setup-alpine -e -f /tmp/answerfile<enter><wait15>",
    # Stop sshd so Packer can't connect to the live system instead of the installed one
    "rc-service sshd stop<enter><wait2>",
    # Set root password and SSH config on the live system — setup-disk copies /etc to disk
    "echo 'root:${var.sa_root_password}' | chpasswd<enter><wait2>",
    "mkdir -p /etc/ssh/sshd_config.d<enter><wait2>",
    "echo 'PermitRootLogin yes' >> /etc/ssh/sshd_config.d/99-packer.conf<enter><wait2>",
    "echo 'PasswordAuthentication yes' >> /etc/ssh/sshd_config.d/99-packer.conf<enter><wait2>",
    # Install to disk — copies live /etc (with SSH config + root password) to installed system
    "ERASE_DISKS=/dev/sda setup-disk -m sys -s 0 /dev/sda<enter><wait15>",
    # The VirtualBox ARM firmware boots the CD before the disk no matter what the
    # VM's boot order says, so eject the install ISO before rebooting.
    "umount /.modloop /media/cdrom 2>/dev/null || true<enter><wait2>",
    "eject /dev/sr0<enter><wait2>",
    "reboot<enter>"
  ]

  communicator = var.communicator
  ssh_username = var.ssh_username
  ssh_password = var.ssh_password
  ssh_timeout  = var.ssh_timeout

  shutdown_command = var.shutdown_command

  export_opts = [
    "--manifest",
    "--vsys", "0",
    "--vmname", "alkube",
    "--vendor", "alkube",
    "--product", "alkube",
    "--description", "Alpine based OS to run kubernetes",
    "--version", "${var.artifact_version}",
    "--vsys", "0",
    "--manifest",
    "--options", "manifest,nomacs"
  ]
  format           = "ova"
  output_directory = "${var.output_directory}/alkube"
  output_filename  = "alkube-${var.artifact_version}-${var.os_arch}"
}
source "virtualbox-iso" "dns" {
  # Packer Build VM Metadata
  vm_name       = "${var.vm_name}-dns-${local.timestamp}"
  guest_os_type = var.guest_os_type

  iso_url = "${path.root}/${var.iso_url}"
  iso_checksum = var.iso_checksum

  # Answerfile served via Packer's built-in HTTP server (no second CD device)
  http_content = local.http_content

  chipset  = var.chipset
  firmware = var.firmware

  cpus      = var.cpus
  memory    = var.memory
  disk_size = var.disk_size

  hard_drive_interface     = var.hard_drive_interface
  hard_drive_discard       = var.hard_drive_discard
  hard_drive_nonrotational = var.hard_drive_nonrotational
  iso_interface            = var.iso_interface

  nic_type       = var.nic_type
  gfx_controller = var.gfx_controller
  gfx_vram_size  = var.gfx_vram_size
  rtc_time_base  = var.rtc_time_base
  usb            = var.usb
  usb_controller = var.usb_controller
  keyboard       = var.keyboard
  mouse          = var.mouse

  guest_additions_mode = var.guest_additions_mode

  headless = var.headless

  vboxmanage = [
    # Setting up boot order
    ["modifyvm", "{{ .Name }}", "--boot1", "disk", "--boot2", "dvd", "--boot3", "none", "--boot4", "none"],
    # Turning off Audio
    ["modifyvm", "{{ .Name }}", "--audio-enabled", "off"],
    # Remove the IDE controller added by the plugin — IDE is unsupported on ARM VMs
    ["storagectl", "{{ .Name }}", "--name", "IDE", "--remove"],
    # Turning off Remote Display Server
    ["modifyvm", "{{ .Name }}", "--vrde", "off"]
  ]

  boot_wait = var.boot_wait
  boot_command = [
    "<enter><wait5>",
    "root<enter><wait5>",
    "ifconfig eth0 up && udhcpc -i eth0 -q<enter><wait10>",
    # Download answerfile from Packer HTTP server and run setup-alpine without disk install
    "wget -qO /tmp/answerfile ${local.http_url}/answerfile<enter><wait2>",
    "setup-alpine -e -f /tmp/answerfile<enter><wait15>",
    # Stop sshd so Packer can't connect to the live system instead of the installed one
    "rc-service sshd stop<enter><wait2>",
    # Set root password and SSH config on the live system — setup-disk copies /etc to disk
    "echo 'root:${var.sa_root_password}' | chpasswd<enter><wait2>",
    "mkdir -p /etc/ssh/sshd_config.d<enter><wait2>",
    "echo 'PermitRootLogin yes' >> /etc/ssh/sshd_config.d/99-packer.conf<enter><wait2>",
    "echo 'PasswordAuthentication yes' >> /etc/ssh/sshd_config.d/99-packer.conf<enter><wait2>",
    # Install to disk — copies live /etc (with SSH config + root password) to installed system
    "ERASE_DISKS=/dev/sda setup-disk -m sys -s 0 /dev/sda<enter><wait15>",
    # The VirtualBox ARM firmware boots the CD before the disk no matter what the
    # VM's boot order says, so eject the install ISO before rebooting.
    "umount /.modloop /media/cdrom 2>/dev/null || true<enter><wait2>",
    "eject /dev/sr0<enter><wait2>",
    "reboot<enter>"
  ]

  communicator = var.communicator
  ssh_username = var.ssh_username
  ssh_password = var.ssh_password
  ssh_timeout  = var.ssh_timeout

  shutdown_command = var.shutdown_command

  export_opts = [
    "--manifest",
    "--vsys", "0",
    "--vmname", "aldns",
    "--vendor", "aldns",
    "--product", "aldns",
    "--description", "Alpine based OS to run Bind9 DNS",
    "--version", "${var.artifact_version}",
    "--vsys", "0",
    "--manifest",
    "--options", "manifest,nomacs"
  ]
  format           = "ova"
  output_directory = "${var.output_directory}/dns"
  output_filename  = "dns-${var.artifact_version}-${var.os_arch}"
}
source "virtualbox-iso" "envoy" {
  # Packer Build VM Metadata
  vm_name       = "${var.vm_name}-envoy-${local.timestamp}"
  guest_os_type = var.guest_os_type

  iso_url = "${path.root}/${var.iso_url}"
  iso_checksum = var.iso_checksum

  # Answerfile served via Packer's built-in HTTP server (no second CD device)
  http_content = local.http_content

  chipset  = var.chipset
  firmware = var.firmware

  cpus      = var.cpus
  memory    = var.memory
  disk_size = var.disk_size

  hard_drive_interface     = var.hard_drive_interface
  hard_drive_discard       = var.hard_drive_discard
  hard_drive_nonrotational = var.hard_drive_nonrotational
  iso_interface            = var.iso_interface

  nic_type       = var.nic_type
  gfx_controller = var.gfx_controller
  gfx_vram_size  = var.gfx_vram_size
  rtc_time_base  = var.rtc_time_base
  usb            = var.usb
  usb_controller = var.usb_controller
  keyboard       = var.keyboard
  mouse          = var.mouse

  guest_additions_mode = var.guest_additions_mode

  headless = var.headless

  vboxmanage = [
    # Setting up boot order
    ["modifyvm", "{{ .Name }}", "--boot1", "disk", "--boot2", "dvd", "--boot3", "none", "--boot4", "none"],
    # Turning off Audio
    ["modifyvm", "{{ .Name }}", "--audio-enabled", "off"],
    # Remove the IDE controller added by the plugin — IDE is unsupported on ARM VMs
    ["storagectl", "{{ .Name }}", "--name", "IDE", "--remove"],
    # Turning off Remote Display Server
    ["modifyvm", "{{ .Name }}", "--vrde", "off"]
  ]

  boot_wait = var.boot_wait
  boot_command = [
    "<enter><wait5>",
    "root<enter><wait5>",
    "ifconfig eth0 up && udhcpc -i eth0 -q<enter><wait10>",
    # Download answerfile from Packer HTTP server and run setup-alpine without disk install
    "wget -qO /tmp/answerfile ${local.http_url}/answerfile<enter><wait2>",
    "setup-alpine -e -f /tmp/answerfile<enter><wait15>",
    # Stop sshd so Packer can't connect to the live system instead of the installed one
    "rc-service sshd stop<enter><wait2>",
    # Set root password and SSH config on the live system — setup-disk copies /etc to disk
    "echo 'root:${var.sa_root_password}' | chpasswd<enter><wait2>",
    "mkdir -p /etc/ssh/sshd_config.d<enter><wait2>",
    "echo 'PermitRootLogin yes' >> /etc/ssh/sshd_config.d/99-packer.conf<enter><wait2>",
    "echo 'PasswordAuthentication yes' >> /etc/ssh/sshd_config.d/99-packer.conf<enter><wait2>",
    # Install to disk — copies live /etc (with SSH config + root password) to installed system
    "ERASE_DISKS=/dev/sda setup-disk -m sys -s 0 /dev/sda<enter><wait15>",
    # The VirtualBox ARM firmware boots the CD before the disk no matter what the
    # VM's boot order says, so eject the install ISO before rebooting.
    "umount /.modloop /media/cdrom 2>/dev/null || true<enter><wait2>",
    "eject /dev/sr0<enter><wait2>",
    "reboot<enter>"
  ]

  communicator = var.communicator
  ssh_username = var.ssh_username
  ssh_password = var.ssh_password
  ssh_timeout  = var.ssh_timeout

  shutdown_command = var.shutdown_command

  export_opts = [
    "--manifest",
    "--vsys", "0",
    "--vmname", "envoy",
    "--vendor", "envoy",
    "--product", "envoy",
    "--description", "Alpine based OS to run Envoy as private LB",
    "--version", "${var.artifact_version}",
    "--vsys", "0",
    "--manifest",
    "--options", "manifest,nomacs"
  ]
  format           = "ova"
  output_directory = "${var.output_directory}/envoy"
  output_filename  = "envoy-${var.artifact_version}-${var.os_arch}"
}

