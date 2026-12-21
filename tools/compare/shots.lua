-- Screenshot comparison script: works in A7800 5.2 (MAME 0.188 Lua API) and in A7800-Maximus (current MAME).
-- Takes snapshots 1.png..4.png at fixed frames while pressing the same buttons at the same frames, so two
-- emulators that behave the same produce the same pictures. Same input schedule as Maximus78's tools/screenshots.

local m = type(manager.machine) == "function" and manager:machine() or manager.machine
local ioport = type(m.ioport) == "function" and m:ioport() or m.ioport
local fields = {}
for _, port in pairs(ioport.ports) do
  for name, f in pairs(port.fields) do fields[name] = f end
end
local function find(pat)
  for name, f in pairs(fields) do if string.find(name, pat) then return f end end
end
local fire  = find("P1 Button 1") or find("Button 1")
local reset = fields["Reset"]
local dirs = { find("P1 Up"), find("P1 Down"), find("P1 Left"), find("P1 Right") }
local scr
for _, s in pairs(m.screens) do scr = s end
local frame = 0
local function set(f, v) if f then f:set_value(v) end end
local shots = { [420] = "1", [1300] = "2", [1900] = "3", [2500] = "4" }
-- Own random numbers: MAME 0.188 has Lua 5.3 and current MAME Lua 5.4, whose math.random differ.
local seed = 7800
local function rand(n)
  seed = (seed * 1103515245 + 12345) % 2147483648
  return (seed // 65536) % n + 1
end

-- Current MAME applies a Lua input change one frame later than MAME 0.188 does, so the new build gets
-- each input one frame early: both emulators then see it during the same emulated frame.
local lead = emu.add_machine_frame_notifier and 1 or 0

local function on_frame()
  frame = frame + 1
  if shots[frame] then scr:snapshot(shots[frame] .. ".png") end
  if frame >= 2510 then m:exit() end
  local frame = frame + lead
  for _, t in ipairs({440, 640, 720, 800, 880}) do
    if frame == t then set(fire, 1) elseif frame == t + 10 then set(fire, 0) end
  end
  if frame == 560 then set(reset, 1) elseif frame == 570 then set(reset, 0) end
  if frame > 940 and frame % 20 == 0 then
    for _, d in ipairs(dirs) do set(d, 0) end
    local d = dirs[rand(#dirs)]
    set(d, 1)
    set(fire, (frame % 40 == 0) and 1 or 0)
  end
end

if emu.add_machine_frame_notifier then
  _G.a78_compare_sub = emu.add_machine_frame_notifier(on_frame)
else
  emu.register_frame_done(on_frame)
end
