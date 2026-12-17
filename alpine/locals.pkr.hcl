locals {
  timestamp = formatdate("YYMMDDhhmmss", timestamp())
  http_url  = "http://{{ .HTTPIP }}:{{ .HTTPPort }}"

  # Files served to the guest by Packer's built-in HTTP server.
  http_content = {
    "/answerfile" = templatefile("${path.root}/${var.iso_version}/cd/answerfile.pkrtpl", {
      keymap_opt      = var.sa_keymap_opt,
      hostname_opt    = var.sa_hostname_opt,
      dev_manager_opt = var.sa_dev_manager_opt,
      tz_opt          = var.sa_tz_opt,
      proxy_opt       = var.sa_proxy_opt,
      apk_opt         = var.sa_apk_opt,
      user_opt        = var.sa_user_opt,
      ssh_opt         = var.sa_ssh_opt,
      ntp_opt         = var.sa_ntp_opt,
      disk_opt        = var.sa_disk_opt,
      media_mount_opt = var.sa_media_mount_opt,
      apk_cache_opt   = var.sa_apk_cache_opt
    })
  }
}