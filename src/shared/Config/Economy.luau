--!strict
-- Economy numbers shared by server and client. Draft values (*tune*).

local Economy = {}

-- Plot income stops accruing after this many seconds without collecting
-- (online or offline). The Offline Cap upgrade will raise it.
Economy.INCOME_CAP_SECONDS = 2 * 60 * 60

return Economy
