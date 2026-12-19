local dseams = require("dseams")

local ice = dseams.read("input/traj/mW_cubic.lammpstrj", {type = 1})
assert(ice.nop > 0, "expected non-empty cubic ice trajectory")

dseams.chill(ice, {type = 1, cutoff = 3.5})
local chill_plus = dseams.chill_plus(ice, {type = 1, cutoff = 3.5})
assert(#chill_plus == ice.nop, string.format("CHILL+ length %d, want %d", #chill_plus, ice.nop))

local cubic = 0
for i, label in ipairs(chill_plus) do
  if label == "cubic" then
    cubic = cubic + 1
  else
    error(string.format("atom %d classified as %s, want cubic", i, tostring(label)))
  end
end
assert(cubic == ice.nop, string.format("CHILL+ cubic count %d, want %d", cubic, ice.nop))

print(string.format(
  "dseams_determinism nop=%d cubic=%d product=%s sum=%s",
  ice.nop,
  cubic,
  os.getenv("SEAMS_PRODUCT") or "default",
  os.getenv("SEAMS_SUM") or "default"
))
