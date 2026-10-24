resource "azurerm_bot_connection" "this" {
  for_each = { for connection in var.connections : connection.name => connection }

  name                = each.value.name
  bot_name            = azurerm_bot_service_azure_bot.this.name
  resource_group_name = azurerm_bot_service_azure_bot.this.resource_group_name
  location            = azurerm_bot_service_azure_bot.this.location

  service_provider_name = each.value.service_provider_name
  client_id             = each.value.client_id
  client_secret         = each.value.client_secret
  scopes                = each.value.scopes

  # THE SCOPE LIST IS STORED TWICE AND ONLY ONE COPY IS READ.
  #
  # A connection carries its scopes in `properties.scopes` — which the Azure portal,
  # `az bot authsetting show` and this provider's own state all display — and again in
  # `properties.parameters[].scopes`, which is what the Bot Framework token service
  # actually puts in the authorize request.
  #
  # The provider writes the first on both create and update, and the second only on
  # CREATE. So ADDING a scope to an existing connection applies cleanly, shows up in
  # every place a person would look, and does not change the token anybody is issued.
  # A later plan reports no drift either, because the stale value lives inside a field
  # the provider treats as opaque. Observed on a live connection that advertised eight
  # scopes and requested seven for days.
  #
  # Merging it into `parameters` makes the EFFECTIVE copy a tracked attribute, so a
  # change to `scopes` becomes a change the provider has to send. `scopes` stays the
  # single place a caller declares the list — this derives the second copy rather than
  # asking anyone to maintain it twice, which would just move the drift.
  #
  # Caller-supplied parameters win: an explicit `scopes` key is honoured as given.
  parameters = each.value.scopes == null ? each.value.parameters : merge(
    { scopes = each.value.scopes },
    each.value.parameters,
  )

  timeouts {
    create = try(
      local.metadata.resource_timeouts["azurerm_bot_connection"]["create"],
      local.metadata.resource_timeouts["default"]["create"]
    )
    read = try(
      local.metadata.resource_timeouts["azurerm_bot_connection"]["read"],
      local.metadata.resource_timeouts["default"]["read"]
    )
    update = try(
      local.metadata.resource_timeouts["azurerm_bot_connection"]["update"],
      local.metadata.resource_timeouts["default"]["update"]
    )
    delete = try(
      local.metadata.resource_timeouts["azurerm_bot_connection"]["delete"],
      local.metadata.resource_timeouts["default"]["delete"]
    )
  }
}
