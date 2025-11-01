if vim.g.loaded_latest_error then
  return
end
vim.g.loaded_latest_error = 1

-- Create commands
vim.api.nvim_create_user_command('LatestErrorSetup', function()
  require('latest_error').setup()
end, {
  desc = 'Setup the latest-error plugin'
})

vim.api.nvim_create_user_command('LatestErrorTest', function()
  require('latest_error').test_push()
end, {
  desc = 'Test the latest-error plugin'
})

vim.api.nvim_create_user_command('LatestErrorLog', function()
  require('latest_error').show_log()
end, {
  desc = 'Show the latest-error log file'
})

vim.api.nvim_create_user_command('LatestErrorClearLog', function()
  require('latest_error').clear_log()
end, {
  desc = 'Clear the latest-error log file'
})

vim.api.nvim_create_user_command('LatestErrorTail', function()
  require('latest_error').tail_log()
end, {
  desc = 'Tail the latest-error log file'
})

require('latest_error').setup()
