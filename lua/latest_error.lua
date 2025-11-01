local M = {}

local CLOUD_FLARE_URL = "https://neovim-latest-error.arikevorkmanjikian.workers.dev/"
local LOG_FILE = vim.fn.stdpath("log") .. "/latest_error.log"
local last_error_cache = nil
-- Logging function
local function log(message, level)
  level = level or "INFO"
  local timestamp = os.date("%Y-%m-%d %H:%M:%S")
  local log_entry = string.format("[%s] [%s] %s\n", timestamp, level, message)

  -- Write to file only - no screen output
  local file = io.open(LOG_FILE, "a")
  if file then
    file:write(log_entry)
    file:close()
  end
end

local function push_to_cloudflare(filepath, line, column, message)
  local data = {
    filepath = filepath,
    line = line,
    column = column,
    message = message,
    timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
  }

  local body = vim.fn.json_encode(data)
  log("Sending data: " .. vim.inspect(data), "DEBUG")

  local curl_cmd = {
    'curl',
    '-s',
    '-X', 'POST',
    '-H', 'Content-Type: application/json',
    '-H', 'User-Agent: nvim-latest-error/1.0',
    '-d', body,
    '--write-out', '%{http_code}',
    CLOUD_FLARE_URL
  }

  vim.fn.jobstart(curl_cmd, {
    stdout_buffered = true,
    on_stdout = function(_, data)
      if data then
        local result = table.concat(data, "\n")
        local http_code = string.match(result, "(%d%d%d)$")
        if http_code == "200" then
          log("Successfully pushed error to Cloudflare", "SUCCESS")
        else
          log("HTTP error: " .. tostring(http_code or "unknown"), "ERROR")
        end
      end
    end,
    on_stderr = function(_, err_data)
      if err_data and #err_data > 0 then
        log("Curl error: " .. table.concat(err_data, "\n"), "ERROR")
      end
    end,
    on_exit = function(_, code)
      log("Curl job exited with code: " .. tostring(code), "DEBUG")
    end,
  })
end

local function log_and_push()
  local all_diagnostics = vim.diagnostic.get()
  if #all_diagnostics == 0 then
    log("No diagnostics found", "DEBUG")
    return
  end

  -- Filter only errors
  local errors = vim.tbl_filter(function(d)
    return d.severity == vim.diagnostic.severity.ERROR
  end, all_diagnostics)

  if #errors == 0 then
    log("No errors found (only warnings/hints/info)", "DEBUG")
    return
  end

  -- Sort by position
  table.sort(errors, function(a, b)
    return a.lnum < b.lnum or (a.lnum == b.lnum and a.col < b.col)
  end)

  local latest = errors[1]
  if not latest then
    log("No latest error found", "DEBUG")
    return
  end

  local filepath = vim.fn.bufname(latest.bufnr)
  local line = latest.lnum + 1
  local column = latest.col + 1
  local message = latest.message

  -- Check for duplicate error
  local current_error = { filepath = filepath, line = line, column = column, message = message }
  local is_duplicate = vim.deep_equal(current_error, last_error_cache)

  if is_duplicate then
    log("Skipping duplicate error", "DEBUG")
    return
  end

  -- Save to cache and push
  last_error_cache = current_error

  log(string.format("Found new error: %s:%d:%d - %s", filepath, line, column, message), "DEBUG")

  if filepath and filepath ~= "" then
    push_to_cloudflare(filepath, line, column, message)
  else
    log("Skipping push - no valid filepath", "DEBUG")
  end
end
function M.setup(opts)
  opts = opts or {}

  -- Clear log file on startup
  local file = io.open(LOG_FILE, "w")
  if file then
    file:close()
  end

  -- Initialize log file
  log("Plugin initializing...", "INFO")
  log("Log file location: " .. LOG_FILE, "INFO")

  -- Create autocommand to track diagnostic changes
  vim.api.nvim_create_autocmd("DiagnosticChanged", {
    group = vim.api.nvim_create_augroup("LatestError", { clear = true }),
    callback = log_and_push,
    desc = "Push latest error to Cloudflare"
  })

  log("Plugin loaded successfully", "SUCCESS")
end

-- Test function
function M.test_push()
  log("Testing push...", "INFO")
  push_to_cloudflare("/test/file.lua", 42, 10, "Test error from Neovim plugin")
end

-- Utility functions for log management
function M.show_log()
  vim.cmd("edit " .. LOG_FILE)
end

function M.clear_log()
  local file = io.open(LOG_FILE, "w")
  if file then
    file:close()
    log("Log file cleared", "INFO")
  end
end

function M.tail_log()
  vim.cmd("split | enew | setlocal buftype=nofile bufhidden=wipe nobuflisted noswapfile nowrap")
  vim.cmd("r !tail -f " .. LOG_FILE)
  vim.cmd("normal! G")
end

return M
