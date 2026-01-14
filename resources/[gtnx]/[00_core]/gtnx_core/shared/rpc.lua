GTNX_RPC = GTNX_RPC or {}

GTNX_RPC.events = {
  c2s_request = 'gtnx:rpc:c2s:req',
  s2c_request = 'gtnx:rpc:s2c:req',
  c2s_response = 'gtnx:rpc:c2s:res',
  s2c_response = 'gtnx:rpc:s2c:res',
}

-- Helpers compartidos (validación liviana)
function GTNX_RPC_isString(x) return type(x) == 'string' and x ~= '' end
function GTNX_RPC_isTable(x) return type(x) == 'table' end
