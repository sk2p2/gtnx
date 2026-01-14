GTNX_SUPPORT_SRV = GTNX_SUPPORT_SRV or {}
local Tickets = GTNX_SUPPORT_SRV.Tickets
local Reports = GTNX_SUPPORT_SRV.Reports
local Notes = GTNX_SUPPORT_SRV.Notes

exports('IsStaff', function(src) return GTNX_SUPPORT_SRV.IsStaff(src) end)

exports('CreateTicket', function(src, category, priority, text) return Tickets.Create(src, category, priority, text) end)
exports('CreateReport', function(src, targetId, category, text) return Reports.Create(src, targetId, category, text) end)

exports('ListMyTickets', function(src) return Tickets.ListForPlayer(src) end)
exports('ListOpenTickets', function() return Tickets.ListOpenForStaff() end)

exports('ListMyReports', function(src) return Reports.ListMine(src) end)
exports('ListOpenReports', function() return Reports.ListOpenForStaff() end)

exports('GetTicket', function(src, id) return Tickets.Get(src, id) end)
exports('GetReport', function(src, id) return Reports.Get(src, id) end)

exports('AddSupportNote', function(kind, refId, actorOwnerId, text) return Notes.Add(kind, refId, actorOwnerId, text) end)
exports('ListSupportNotes', function(kind, refId, limit) return Notes.List(kind, refId, limit) end)
