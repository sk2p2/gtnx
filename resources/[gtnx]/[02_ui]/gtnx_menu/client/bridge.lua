local function reply(cb, ok, data)
  cb({ ok = ok, data = data })
end

RegisterNUICallback('menu:close', function(_, cb)
  TriggerEvent('gtnx:menu:close')
  reply(cb, true)
end)

RegisterNUICallback('menu:ping', function(_, cb)
  reply(cb, true, { pong=true, ts=os.time() })
end)

-- Open inventory (cuando exista)
RegisterNUICallback('menu:openInventory', function(_, cb)
  if GetResourceState('gtnx_inventory') == 'started' and exports.gtnx_inventory and exports.gtnx_inventory.Open then
    pcall(function() exports.gtnx_inventory:Open() end)
    reply(cb, true)
    return
  end
  reply(cb, false, { err='inventory_not_ready' })
end)

-- Request documents (cuando exista)
RegisterNUICallback('menu:getDocuments', function(_, cb)
  if GetResourceState('gtnx_documents') == 'started' and exports.gtnx_documents and exports.gtnx_documents.ListMy then
    local ok, docs = pcall(function() return exports.gtnx_documents:ListMy() end)
    if ok then reply(cb, true, docs) else reply(cb, false, { err='docs_failed' }) end
    return
  end
  reply(cb, true, { items = {} })
end)

RegisterNUICallback('menu:showDocument', function(data, cb)
  local id = data and data.id
  if GetResourceState('gtnx_documents') == 'started' and exports.gtnx_documents and exports.gtnx_documents.Show then
    pcall(function() exports.gtnx_documents:Show(id) end)
    reply(cb, true)
    return
  end
  reply(cb, false, { err='docs_not_ready' })
end)

-- Animations list (cuando exista)
RegisterNUICallback('menu:getEmotes', function(_, cb)
  if GetResourceState('gtnx_emotes') == 'started' and exports.gtnx_emotes and exports.gtnx_emotes.List then
    local ok, list = pcall(function() return exports.gtnx_emotes:List() end)
    if ok then reply(cb, true, { items = list }) else reply(cb, false, { err='emotes_failed' }) end
    return
  end
  -- fallback: sin emotes todavía
  reply(cb, true, { items = {
    { id='handsup', label='Manos arriba' },
    { id='kneel', label='Arrodillarse' },
    { id='salute', label='Saludar' },
  }})
end)

RegisterNUICallback('menu:playEmote', function(data, cb)
  local id = data and data.id
  if GetResourceState('gtnx_emotes') == 'started' and exports.gtnx_emotes and exports.gtnx_emotes.Play then
    pcall(function() exports.gtnx_emotes:Play(id) end)
    reply(cb, true)
    return
  end
  -- si no existe emotes aún, no rompe
  reply(cb, false, { err='emotes_not_ready' })
end)

-- Settings local (solo NUI storage)
RegisterNUICallback('menu:saveSettings', function(data, cb)
  -- no guardamos en server; queda en localStorage NUI
  reply(cb, true)
end)
