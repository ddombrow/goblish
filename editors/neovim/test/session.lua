-- Run by Neovim with the plugin installed: `test/run.sh PATH_OF_GOBLISH`.
local function until_(what, f)
  assert(vim.wait(10000, function() return f() end, 20), 'no ' .. what .. ' after 10 seconds')
end

local function line(n) return vim.fn.getline(n) end

local function ask(method, more)
  local params = vim.tbl_extend('force', vim.lsp.util.make_position_params(0, vim.lsp.get_clients({ bufnr = 0 })[1].offset_encoding), more or {})
  local all = vim.lsp.buf_request_sync(0, method, params, 5000)
  local _, one = next(all or {})
  assert(one and one.result, method .. ' has no answer: ' .. vim.inspect(all))
  return one.result
end

local function main()
  vim.cmd.edit('main.goblish')
  assert(vim.bo.filetype == 'goblish' and vim.bo.shiftwidth == 4 and vim.bo.commentstring == '// %s')

  -- Colours
  assert(vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()], 'no colours')
  vim.treesitter.get_parser():parse(true)
  local function colour(row, text)
    local col = assert(line(row):find(text, 1, true), text) - 1
    local all = vim.treesitter.get_captures_at_pos(0, row - 1, col)
    return all[#all] and all[#all].capture
  end
  for _, one in ipairs({ { 1, 'import', 'keyword.import' }, { 1, 'Tools', 'module' }, { 2, 'let', 'keyword' }, { 2, 'a', 'variable' }, { 2, 'twice', 'function.call' }, { 2, '2', 'number' }, { 3, 'f', 'function' }, { 3, 'x', 'variable.parameter' } }) do
    local got = colour(one[1], one[2])
    assert(got == one[3], one[2] .. ' is ' .. tostring(got) .. ' and not ' .. one[3])
  end
  for _, name in ipairs({ 'highlights', 'locals', 'folds', 'textobjects' }) do assert(vim.treesitter.query.get('goblish', name), name) end

  -- The server
  until_('problem', function() return #vim.diagnostic.get(0) > 0 end)
  local p = vim.diagnostic.get(0)[1]
  assert(line(p.lnum + 1):sub(p.col + 1, p.end_col) == 'nix', vim.inspect(p))
  vim.api.nvim_buf_set_text(0, p.lnum, p.col, p.end_lnum, p.end_col, { '1' })
  until_('end of the problem', function() return #vim.diagnostic.get(0) == 0 end)
  vim.fn.cursor(2, line(2):find('twice'))
  assert(ask('textDocument/hover').contents.value:find('Tools.twice : Int -> Int', 1, true))
  assert(ask('textDocument/definition').uri:find('tools.goblish$'))
  vim.api.nvim_buf_set_lines(0, 2, 3, false, { 'let   f x = x+1' })
  vim.lsp.buf.format({ timeout_ms = 5000 })
  assert(line(3) == 'let f x = x + 1', line(3))

  -- Indenting, as while typing
  local function typed(text)
    vim.cmd('enew!')
    vim.bo.filetype = 'goblish'
    vim.api.nvim_feedkeys(vim.keycode('i' .. text:gsub('<', '<lt>'):gsub('\n', '<CR>') .. '<Esc>'), 'tx', false)
    return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), '\n')
  end
  local got = typed('let g x =\nlet url = "http://a = "\nif x then\n1 // a =\n')
  assert(got == 'let g x =\n    let url = "http://a = "\n    if x then\n        1 // a =\n', got)
  local got = typed('let g = [\nList.map (fun x ->\nx)\n]')
  assert(got == 'let g = [\n    List.map (fun x ->\n        x)\n    ]', got)
  io.stdout:write('goblish: all fine\n')
end

local ok, why = xpcall(main, debug.traceback)
if not ok then io.stderr:write(why .. '\n') end
vim.cmd(ok and 'qall!' or 'cquit! 1')
