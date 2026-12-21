data "azurecaf_name" "disk" {
  for_each = {
    for key, value in lookup(var.settings, "data_disks", {}) : key => value
    if try(value.restored_disk_id, null) == null
  }

  name          = each.value.name
  resource_type = "azurerm_managed_disk"
  prefixes      = var.global_settings.prefixes
  random_length = var.global_settings.random_length
  clean_input   = true
  passthrough   = var.global_settings.passthrough
  use_slug      = var.global_settings.use_slug
}

resource "azurerm_managed_disk" "disk" {
  for_each = {
    for key, value in lookup(var.settings, "data_disks", {}) : key => value
    if try(value.restored_disk_id, null) == null
  }

  name                   = data.azurecaf_name.disk[each.key].result
  location               = local.location
  resource_group_name    = local.resource_group_name
  storage_account_type   = each.value.storage_account_type
  create_option          = each.value.create_option
  source_resource_id     = try(each.value.source_resource_id, null)
  disk_size_gb           = each.value.disk_size_gb
  zone                   = try(each.value.zone, each.value.zones[0], null)
  disk_iops_read_write   = try(each.value.disk_iops_read_write, null)
  disk_mbps_read_write   = try(each.value.disk.disk_mbps_read_write, null)
  tags                   = merge(local.tags, try(each.value.tags, {}))
  upload_size_bytes      = try(each.value.upload_size_bytes, null)
  disk_encryption_set_id = can(each.value.disk_encryption_set_id) ? each.value.disk_encryption_set_id : can(each.value.disk_encryption_set_key) ? var.disk_encryption_sets[try(each.value.lz_key, var.client_config.landingzone_key)][each.value.disk_encryption_set_key].id : null
  lifecycle {
    ignore_changes = [
      name, #for ASR disk restores
    ]
  }

}

resource "azurerm_virtual_machine_data_disk_attachment" "disk" {
  for_each = lookup(var.settings, "data_disks", {})

  managed_disk_id           = try(each.value.restored_disk_id, null) != null ? each.value.restored_disk_id : azurerm_managed_disk.disk[each.key].id
  virtual_machine_id        = local.os_type == "linux" ? azurerm_linux_virtual_machine.vm["linux"].id : azurerm_windows_virtual_machine.vm["windows"].id
  lun                       = each.value.lun
  caching                   = lookup(each.value, "caching", "None")
  write_accelerator_enabled = lookup(each.value, "write_accelerator_enabled", false)

}
