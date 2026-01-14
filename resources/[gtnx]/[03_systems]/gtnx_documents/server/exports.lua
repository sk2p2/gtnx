GTNX_DOCS_SRV = GTNX_DOCS_SRV or {}
local ID = GTNX_DOCS_SRV.ID
local Licenses = GTNX_DOCS_SRV.Licenses
local Records = GTNX_DOCS_SRV.Records
local API = GTNX_DOCS_SRV.API

exports('EnsureIdentityForSrc', function(src) return ID.EnsureForSrc(src) end)
exports('GetIdentity', function(ownerId) return ID.Get(ownerId) end)
exports('SetIdentity', function(actorSrc, ownerId, patch) return ID.Set(actorSrc, ownerId, patch) end)

exports('ListLicenses', function(ownerId) return Licenses.List(ownerId) end)
exports('GetLicense', function(ownerId, kind) return Licenses.Get(ownerId, kind) end)
exports('GrantLicense', function(actorSrc, ownerId, kind, expiresDays, meta) return Licenses.Grant(actorSrc, ownerId, kind, expiresDays, meta) end)
exports('RevokeLicense', function(actorSrc, ownerId, kind, reason) return Licenses.Revoke(actorSrc, ownerId, kind, reason) end)
exports('AddLicensePoints', function(actorSrc, ownerId, kind, points) return Licenses.AddPoints(actorSrc, ownerId, kind, points) end)

exports('ListRecords', function(ownerId, limit) return Records.List(ownerId, limit) end)
exports('AddRecord', function(actorSrc, ownerId, recType, title, details, meta) return Records.Add(actorSrc, ownerId, recType, title, details, meta) end)
exports('DeleteRecord', function(actorSrc, recId) return Records.Delete(actorSrc, recId) end)

exports('ShowToTarget', function(fromSrc, targetSrc, docType) return API.ShowToTarget(fromSrc, targetSrc, docType) end)
exports('BuildPayload', function(ownerId, viewerSrc, docType, extra) return API.Build(ownerId, viewerSrc, docType, extra) end)
