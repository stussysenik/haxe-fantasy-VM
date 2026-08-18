#!/usr/bin/env lua
-- ── run-tests.lua — Test runner for Fennel VM ──────────────────

-- Add Fennel paths
local fennel = require("fennel")

-- Add .fnl files to package searchers (before the default searchers)
local fnl_searcher = function(module_name)
  -- Try .fnl file
  local fname = module_name:gsub("%.", "/") .. ".fnl"
  local f = io.open(fname, "r")
  if f then
    f:close()
    local src = io.open(fname, "r"):read("*a")
    local ok, fn = pcall(fennel.compileString, src, {filename = fname})
    if ok then
      return fn
    else
      return "\n\tcompile error: " .. tostring(fn)
    end
  end
  -- Try init.fnl
  local iname = module_name:gsub("%.", "/") .. "/init.fnl"
  local f2 = io.open(iname, "r")
  if f2 then
    f2:close()
    local src = io.open(iname, "r"):read("*a")
    local ok, fn = pcall(fennel.compileString, src, {filename = iname})
    if ok then
      return fn
    else
      return "\n\tcompile error: " .. tostring(fn)
    end
  end
  return nil
end

-- Insert at the beginning so it's checked first
table.insert(package.searchers, 1, fnl_searcher)

-- Now require and run tests
local ok, err = pcall(function()
  local t = require("test.test")
  return t.run-all()
end)

if not ok then
  print("ERROR: " .. tostring(err))
  os.exit(1)
end
