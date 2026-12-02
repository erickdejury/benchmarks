-- SCN env: health part list order me queries
local scn = os.getenv("SCN")
local tokens, n = {}, 0
local threads = {}
function setup(thread) n = n + 1; thread:set("tid", n); table.insert(threads, thread) end
function init(args)
  math.randomseed(os.time() * 1000 + (tid or 0) * 7919)
  if scn == "order" or scn == "me" then for l in io.lines("/b/k6/tokens.txt") do tokens[#tokens + 1] = l end end
end
local J = { ["Content-Type"] = "application/json" }
function request()
  if scn == "health" then return wrk.format("GET", "/health")
  elseif scn == "part" then return wrk.format("GET", "/parts/" .. math.random(100000))
  elseif scn == "list" then return wrk.format("GET", string.format("/parts?brand=brand%02d&page=%d", math.random(20), math.random(50)))
  elseif scn == "queries" then return wrk.format("GET", "/queries?n=20")
  else
    local h = { ["Content-Type"] = "application/json", ["Authorization"] = "Bearer " .. tokens[math.random(#tokens)] }
    if scn == "me" then return wrk.format("GET", "/me/orders", h) end
    return wrk.format("POST", "/orders", h, string.format('{"part_id":%d,"quantity":%d}', math.random(100000), math.random(5)))
  end
end
function done(s, lat, req)
  local e = s.errors
  io.write(string.format('RESULT {"reqs":%d,"secs":%.3f,"non2xx":%d,"sockerr":%d,"p50":%.2f,"p95":%.2f,"p99":%.2f,"max":%.2f}\n',
    s.requests, s.duration / 1e6, e.status, e.connect + e.read + e.write + e.timeout,
    lat:percentile(50) / 1000, lat:percentile(95) / 1000, lat:percentile(99) / 1000, lat.max / 1000))
end
