build {
  name = "alpine-build"
  sources = [
    "source.virtualbox-iso.alkube",
    "source.virtualbox-iso.dns",
    "source.virtualbox-iso.envoy"
  ]

  # Initial Updates
  provisioner "shell" {
    scripts = [
      "${path.root}/scripts/init.sh"
    ]
    execute_command = "chmod +x '{{ .Path }}' && {{.Vars}} /bin/sh -c '{{ .Path }}'"
  }

  # --- Kubernetes dual-stack provisioning scripts ---
  # Executed in numeric order: packages → kernel → containerd → CNI → kubelet → services
  provisioner "shell" {
    only = ["virtualbox-iso.alkube"]
    environment_vars = [
      "VM_USERNAME=${var.vm_username}",
      "VM_PASSWORD=${var.vm_password}"
    ]
    scripts = [
      "${path.root}/scripts/alkube/00-setup-user.sh",
      "${path.root}/scripts/alkube/10-packages.sh",
      "${path.root}/scripts/alkube/20-kernel.sh",
      "${path.root}/scripts/alkube/30-containerd.sh",
      "${path.root}/scripts/alkube/40-cni.sh",
      "${path.root}/scripts/alkube/50-kubelet.sh",
      "${path.root}/scripts/alkube/60-services.sh",
      "${path.root}/scripts/alkube/100-cleanup.sh"
    ]
    execute_command = "chmod +x '{{ .Path }}' && {{.Vars}} /bin/sh -c '{{ .Path }}'"
  }

  # --- Envoy Gateway node provisioning scripts ---
  # Base k8s setup (alkube) + gateway-specific network tuning overlay
  # Script order: user → packages → kernel → gateway-tuning → containerd → CNI → kubelet → services → cleanup
  provisioner "shell" {
    only = ["virtualbox-iso.envoy"]
    environment_vars = [
      "VM_USERNAME=${var.vm_username}",
      "VM_PASSWORD=${var.vm_password}"
    ]
    scripts = [
      "${path.root}/scripts/alkube/00-setup-user.sh",
      "${path.root}/scripts/alkube/10-packages.sh",
      "${path.root}/scripts/alkube/20-kernel.sh",
      "${path.root}/scripts/envoy/25-gateway-tuning.sh",
      "${path.root}/scripts/alkube/30-containerd.sh",
      "${path.root}/scripts/alkube/40-cni.sh",
      "${path.root}/scripts/alkube/50-kubelet.sh",
      "${path.root}/scripts/alkube/60-services.sh",
      "${path.root}/scripts/alkube/100-cleanup.sh"
    ]
    execute_command = "chmod +x '{{ .Path }}' && {{.Vars}} /bin/sh -c '{{ .Path }}'"
  }

  # --- DNS (BIND9) provisioning scripts ---
  # Executed in numeric order: packages → configure → services
  provisioner "shell" {
    only = ["virtualbox-iso.dns"]
    environment_vars = [
      "VM_USERNAME=${var.vm_username}",
      "VM_PASSWORD=${var.vm_password}"
    ]
    scripts = [
      "${path.root}/scripts/dns/00-setup-user.sh",
      "${path.root}/scripts/dns/10-packages.sh",
      "${path.root}/scripts/dns/20-configure.sh",
      "${path.root}/scripts/dns/30-services.sh",
      "${path.root}/scripts/dns/100-cleanup.sh"
    ]
    execute_command = "chmod +x '{{ .Path }}' && {{.Vars}} /bin/sh -c '{{ .Path }}'"
  }

  # --- Shared cleanup (runs last for all builds) ---
  provisioner "shell" {
    scripts = [
      "${path.root}/scripts/cleanup.sh"
    ]
    execute_command = "chmod +x '{{ .Path }}' && {{.Vars}} /bin/sh -c '{{ .Path }}'"
  }
}