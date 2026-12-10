locals {
  location            = can(var.settings.location) ? var.settings.location : var.remote_objects.resource_groups[try(var.settings.resource_group.lz_key, var.client_config.landingzone_key)][var.settings.resource_group.key].location
  resource_group_name = can(var.settings.resource_group_name) || can(var.settings.resource_group.name) ? try(var.settings.resource_group_name, var.settings.resource_group.name) : var.remote_objects.resource_groups[try(var.settings.resource_group.lz_key, var.client_config.landingzone_key)][var.settings.resource_group.key].name
  base_tags           = try(var.global_settings.inherit_tags, false) ? var.remote_objects.resource_groups[try(var.settings.resource_group.lz_key, var.client_config.landingzone_key)][var.settings.resource_group.key].tags : {}
  tags = var.base_tags ? merge(
    var.global_settings.tags,
    try(var.resource_group.tags, null),
    try(var.settings.tags, null)
  ) : try(var.settings.tags, null)

  private_endpoints_acl = merge(
    try(var.settings.network_acl.private_endpoints, {}),
    {
      for pe_key, pe in module.private_endpoint : pe_key => {
        id                    = pe.id
        allowed_request_types = try(var.settings.network_acl.private_endpoints[pe_key].allowed_request_types, try(var.private_endpoints[pe_key].allowed_request_types, ["ServerConnection", "ClientConnection", "RESTAPI", "Trace"]))
        denied_request_types  = try(var.settings.network_acl.private_endpoints[pe_key].denied_request_types, try(var.private_endpoints[pe_key].denied_request_types, null))
      }
    }
  )
}