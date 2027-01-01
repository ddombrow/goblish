if vim.b.did_indent then return end
vim.b.did_indent = 1

-- The code of a line, without the comment after it. Texts become `""`, so nothing in them counts.
local function code_of(line)
  return (line:gsub('\\.', ''):gsub("'\"'", ''):gsub('"[^"]*"', '""'):gsub('//.*$', ''):gsub('%s+$', ''))
end

local opens = { ['='] = true, ['->'] = true, ['<-'] = true, ['then'] = true, ['else'] = true, ['do'] = true }

-- What's in a block only who writes it knows, so a line goes where the one before it is, or a step further after what starts a block.
function _G.goblish_indent()
  local above = vim.fn.prevnonblank(vim.v.lnum - 1)
  if above == 0 then return 0 end
  local indent, code = vim.fn.indent(above), code_of(vim.fn.getline(above))
  local is_open = code:match('[%[({]$') or opens[code:match('[%w_]+$') or code:match('[=<>-]+$') or '']
  if vim.fn.getline(vim.v.lnum):match('^%s*[%])}]') then return math.max(0, is_open and indent or indent - vim.fn.shiftwidth()) end
  return is_open and indent + vim.fn.shiftwidth() or indent
end

vim.bo.indentexpr = 'v:lua.goblish_indent()'
vim.bo.indentkeys = '0],0),0},!^F,o,O'
vim.b.undo_indent = 'setl inde< indk<'
