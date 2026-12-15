packer {
  required_version = ">= 1.11.0"
  required_plugins {
    qemu = {
      version = ">= 1.1.3, < 2.0.0"
      source  = "github.com/hashicorp/qemu"
    }
    ansible = {
      version = ">= 1.1.4, < 2.0.0"
      source  = "github.com/hashicorp/ansible"
    }
  }
}

variable "build_ssh_key" {
  type    = string
  default = ".state/build_ed25519"
}

variable "ubuntu_image_url" {
  type    = string
  default = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
}

variable "ubuntu_image_checksum" {
  type    = string
  default = "file:https://cloud-images.ubuntu.com/noble/current/SHA256SUMS"
}

variable "accelerator" {
  type    = string
  default = "tcg"
}

source "qemu" "flask" {
  iso_url          = var.ubuntu_image_url
  iso_checksum     = var.ubuntu_image_checksum
  disk_image       = true
  format           = "qcow2"
  output_directory = "${path.root}/.state/image"
  vm_name          = "flask-ubuntu-24.04.qcow2"

  accelerator    = var.accelerator
  headless       = true
  disk_size      = "5G"
  memory         = 1536
  cpus           = 2
  disk_interface = "virtio"

  cd_label = "cidata"
  cd_content = {
    "meta-data" = "instance-id: packer-flask-build\nlocal-hostname: packer-flask-build\n"
    "user-data" = "#cloud-config\n${yamlencode({ ssh_authorized_keys = [trimspace(file("${var.build_ssh_key}.pub"))] })}"
  }

  communicator         = "ssh"
  ssh_username         = "ubuntu"
  ssh_private_key_file = var.build_ssh_key
  ssh_timeout          = "10m"
  shutdown_command     = "sudo sh -ec 'cloud-init clean --logs --machine-id --seed && rm -f /home/ubuntu/.ssh/authorized_keys /etc/ssh/ssh_host_* && sync && systemctl poweroff'"
}

build {
  sources = ["source.qemu.flask"]

  provisioner "ansible" {
    playbook_file    = "${path.root}/ansible/provision.yml"
    user             = "ubuntu"
    use_proxy        = false
    ansible_env_vars = ["ANSIBLE_HOST_KEY_CHECKING=False"]
    extra_arguments  = ["--private-key", var.build_ssh_key]
  }
}
