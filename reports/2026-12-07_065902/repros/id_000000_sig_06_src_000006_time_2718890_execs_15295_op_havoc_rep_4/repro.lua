vim.o.swapfile = false
vim.o.shadafile = "NONE"
local api = vim.api
local function safe(fn, ...) return pcall(fn, ...) end

local function make_varied_stub(variants)
  local counter = 0
  local stub
  stub = function(...)
    counter = counter + 1
    local idx = ((counter * 31) % #variants) + 1
    local v = variants[idx]
    if v then v(stub, counter, ...) end
  end
  return stub
end

local _stub_cb_winleave
local _stub_cb_winclosed
local _stub_cb_winclosed_buf
local _stub_cb_bufunload
local _stub_cb_on_lines
local _stub_cb_winleave = make_varied_stub({
  function(_self, n)
    local b = api.nvim_create_buf(false, true)
    pcall(api.nvim_open_win, b, false, {
      relative = "editor", row = (n % 5), col = (n % 7),
      width = ((n % 10) + 5), height = ((n % 4) + 3),
    })
  end,
  function()
    pcall(api.nvim_win_close, 0, true)
  end,
  function()
    local bs = api.nvim_list_bufs()
    if #bs > 1 then pcall(api.nvim_buf_delete, bs[#bs], { force = true }) end
  end,
  function(_self, n)
    pcall(api.nvim_buf_set_lines, 0, 0, 0, true, { "fz" .. tostring(n) })
  end,
  function() end,
  function()
    pcall(vim.cmd, "tabnew")
  end,
  function(_self, n)
    -- scenario fragment: open float + install WinClosed cb that closes parent
    local b = api.nvim_create_buf(false, true)
    local ok, w = pcall(api.nvim_open_win, b, false, {
      relative = "editor", row = 0, col = 0, width = 12, height = 4,
    })
    if ok and type(w) == "number" then
      pcall(api.nvim_create_autocmd, "WinClosed", {
        pattern = tostring(w), nested = true,
        callback = function() pcall(api.nvim_win_close, 0, true) end,
      })
    end
  end,
  function()
    -- install on_lines callback that recursively mutates (bounded)
    local bs = api.nvim_list_bufs()
    if #bs > 0 then
      local fired = 0
      pcall(api.nvim_buf_attach, bs[1], false, {
        on_lines = function(_, b)
          fired = fired + 1
          if fired > 2 then return end
          pcall(api.nvim_buf_set_lines, b, 0, 0, true, { "fzwl_inl" })
        end,
      })
    end
  end,
  function()
    -- open_term + on_input that mutates buf
    local bs = api.nvim_list_bufs()
    if #bs > 0 then
      local ok, ch = pcall(api.nvim_open_term, bs[1], {
        on_input = function(_, _t, b, _d)
          pcall(api.nvim_buf_set_lines, b, 0, -1, false, { "fzwl_tin" })
        end,
      })
      if ok and ch then pcall(api.nvim_chan_send, ch, "x") end
    end
  end,
  function()
    -- set decoration provider with on_line mutating
    local ns = api.nvim_create_namespace("fz_stub")
    pcall(api.nvim_set_decoration_provider, ns, {
      on_line = function(_, _w, b, row)
        pcall(api.nvim_buf_set_extmark, b, ns, row, 0, { sign_text = "X" })
      end,
    })
  end,
  function()
    -- timer that mutates later
    pcall(vim.fn.timer_start, 0, function()
      pcall(api.nvim_buf_set_lines, 0, 0, 0, true, { "fzwl_tm" })
    end)
  end,
  function()
    -- user command recursive (bounded)
    local name = "FzS" .. tostring(math.random(99999))
    pcall(api.nvim_create_user_command, name, function(a)
      local d = tonumber(a.args) or 0
      if d > 2 then return end
      pcall(api.nvim_cmd, { cmd = name, args = { tostring(d + 1) } }, {})
    end, { nargs = "1" })
    pcall(api.nvim_cmd, { cmd = name, args = { "0" } }, {})
  end,
  function()
    -- install recursive WinClosed callback (cross-event)
    pcall(api.nvim_create_autocmd, "WinClosed", {
      nested = true, callback = _stub_cb_winclosed,
    })
  end,
})

local _stub_cb_winclosed = make_varied_stub({
  function()
    pcall(api.nvim_win_close, 0, true)
  end,
  function(_self, n)
    local ws = api.nvim_list_wins()
    if #ws > 1 then pcall(api.nvim_win_close, ws[1 + (n % #ws)], true) end
  end,
  function()
    for _, b in ipairs(api.nvim_list_bufs()) do
      if api.nvim_buf_is_valid(b) and not api.nvim_buf_is_loaded(b) then
        pcall(api.nvim_buf_delete, b, { force = true, unload = true })
        return
      end
    end
  end,
  function() end,
  function(_self, n)
    pcall(api.nvim_buf_set_lines, 0, 0, 0, true, { "fw" .. tostring(n) })
  end,
  function() pcall(vim.cmd, "tabnew") end,
  function()
    -- install recursive WinLeave callback (cross-event)
    pcall(api.nvim_create_autocmd, "WinLeave", {
      nested = true, callback = _stub_cb_winleave,
    })
  end,
  function()
    -- install on_lines callback that mutates buf
    local bs = api.nvim_list_bufs()
    if #bs > 0 then
      pcall(api.nvim_buf_attach, bs[1], false, {
        on_lines = function(_, b)
          pcall(api.nvim_buf_set_lines, b, 0, 0, true, { "fzwc_inl" })
        end,
      })
    end
  end,
  function()
    -- open_term + on_input that mutates buf
    local bs = api.nvim_list_bufs()
    if #bs > 0 then
      local ok, ch = pcall(api.nvim_open_term, bs[1], {
        on_input = function(_, _t, b, _d)
          pcall(api.nvim_buf_set_lines, b, 0, -1, false, { "fzwc_tin" })
        end,
      })
      if ok and ch then pcall(api.nvim_chan_send, ch, "y") end
    end
  end,
  function()
    -- decoration provider
    local ns = api.nvim_create_namespace("fz_stub_wc")
    pcall(api.nvim_set_decoration_provider, ns, {
      on_buf = function(_, b, tick)
        pcall(api.nvim_buf_set_extmark, b, ns, 0, 0, { sign_text = "Y" })
        return tick
      end,
    })
  end,
  function()
    -- timer
    pcall(vim.fn.timer_start, 0, function()
      pcall(api.nvim_buf_set_lines, 0, 0, 0, true, { "fzwc_tm" })
    end)
  end,
})

local _stub_cb_winclosed_buf = make_varied_stub({
  function(_self, n)
    local bs = api.nvim_list_bufs()
    if #bs > 1 then pcall(api.nvim_buf_delete, bs[1 + (n % #bs)], { force = true }) end
  end,
  function()
    for _, b in ipairs(api.nvim_list_bufs()) do
      if api.nvim_buf_is_valid(b) and not api.nvim_buf_is_loaded(b) then
        pcall(api.nvim_buf_delete, b, { force = true, unload = true })
        return
      end
    end
  end,
  function() end,
  function()
    pcall(api.nvim_buf_set_lines, 0, 0, 0, true, { "x" })
  end,
  function()
    -- install recursive WinLeave (cross-event)
    pcall(api.nvim_create_autocmd, "WinLeave", {
      nested = true, callback = _stub_cb_winleave,
    })
  end,
  function()
    -- open_term + on_input
    local bs = api.nvim_list_bufs()
    if #bs > 0 then
      local ok, ch = pcall(api.nvim_open_term, bs[1], {
        on_input = function(_, _t, b, _d)
          pcall(api.nvim_buf_set_lines, b, 0, -1, false, { "fwcb_tin" })
        end,
      })
      if ok and ch then pcall(api.nvim_chan_send, ch, "z") end
    end
  end,
  function()
    -- timer + mutate
    pcall(vim.fn.timer_start, 0, function()
      local bs = api.nvim_list_bufs()
      if #bs > 1 then pcall(api.nvim_buf_delete, bs[#bs], { force = true }) end
    end)
  end,
})

local _stub_cb_bufunload = make_varied_stub({
  function()
    local bs = api.nvim_list_bufs()
    if #bs >= 2 then pcall(api.nvim_buf_delete, bs[#bs], { force = true }) end
  end,
  function()
    pcall(api.nvim_win_close, 0, true)
  end,
  function()
    local bs = api.nvim_list_bufs()
    if #bs >= 2 then pcall(api.nvim_buf_delete, bs[1], { force = true }) end
  end,
  function() end,
  function()
    pcall(api.nvim_buf_set_lines, 0, 0, 0, true, { "u" })
  end,
  function()
    -- install on_lines that recursively mutates
    local bs = api.nvim_list_bufs()
    if #bs > 0 then
      local fired = 0
      pcall(api.nvim_buf_attach, bs[1], false, {
        on_lines = function(_, b)
          fired = fired + 1
          if fired > 2 then return end
          pcall(api.nvim_buf_set_lines, b, -1, -1, false, { "fzbu_inl" })
        end,
      })
    end
  end,
  function()
    -- open_term + on_input
    local bs = api.nvim_list_bufs()
    if #bs > 0 then
      local ok, ch = pcall(api.nvim_open_term, bs[1], {
        on_input = function(_, _t, b, _d)
          pcall(api.nvim_buf_set_lines, b, 0, -1, false, { "fzbu_tin" })
        end,
      })
      if ok and ch then pcall(api.nvim_chan_send, ch, "u") end
    end
  end,
  function()
    -- decoration provider
    local ns = api.nvim_create_namespace("fz_stub_bu")
    pcall(api.nvim_set_decoration_provider, ns, {
      on_line = function(_, _w, b, row)
        pcall(api.nvim_buf_set_extmark, b, ns, row, 0, { sign_text = "U" })
      end,
    })
  end,
  function()
    -- timer
    pcall(vim.fn.timer_start, 0, function()
      local bs = api.nvim_list_bufs()
      if #bs > 1 then pcall(api.nvim_buf_delete, bs[1], { force = true }) end
    end)
  end,
})

local _stub_cb_on_lines = make_varied_stub({
  function()
    pcall(api.nvim_win_close, 0, true)
  end,
  function()
    local b = api.nvim_create_buf(false, true)
    pcall(api.nvim_open_win, b, false, {
      relative = "editor", row = 0, col = 0, width = 10, height = 5,
    })
  end,
  function(_self, n)
    pcall(api.nvim_buf_set_lines, 0, 0, 0, true, { "zol" .. tostring(n) })
  end,
  function() end,
  function()
    local bs = api.nvim_list_bufs()
    if #bs > 1 then pcall(api.nvim_buf_delete, bs[#bs], { force = true }) end
  end,
  function()
    -- install recursive BufUnload callback (cross-event)
    pcall(api.nvim_create_autocmd, "BufUnload", {
      nested = true, callback = _stub_cb_bufunload,
    })
  end,
  function()
    -- open_term + on_input
    local bs = api.nvim_list_bufs()
    if #bs > 0 then
      local ok, ch = pcall(api.nvim_open_term, bs[1], {
        on_input = function(_, _t, b, _d)
          pcall(api.nvim_buf_set_lines, b, 0, -1, false, { "fzol_tin" })
        end,
      })
      if ok and ch then pcall(api.nvim_chan_send, ch, "o") end
    end
  end,
  function()
    -- decoration provider
    local ns = api.nvim_create_namespace("fz_stub_ol")
    pcall(api.nvim_set_decoration_provider, ns, {
      on_line = function(_, _w, b, row)
        pcall(api.nvim_buf_set_extmark, b, ns, row, 0, { sign_text = "O" })
      end,
    })
  end,
  function()
    -- timer
    pcall(vim.fn.timer_start, 0, function()
      pcall(api.nvim_buf_set_lines, 0, 0, 0, true, { "fzol_tm" })
    end)
  end,
})

local floats = {}

local function open_float(cfg, enter)
  local _buf = api.nvim_create_buf(false, true)
  local ok, win = pcall(api.nvim_open_win, _buf, enter, cfg)
  if ok and type(win) == "number" then floats[#floats + 1] = win end
end


local function teardown_round()
  local curtab = api.nvim_get_current_tabpage()
  for _, t in ipairs(api.nvim_list_tabpages()) do
    if t ~= curtab then
      for _, w in ipairs(api.nvim_tabpage_list_wins(t)) do
        pcall(api.nvim_win_close, w, true)
      end
      pcall(api.nvim_tabpage_close, t, true)
    end
  end
  for i = #floats, 1, -1 do
    pcall(api.nvim_win_close, floats[i], true)
    floats[i] = nil
  end
  for _, b in ipairs(api.nvim_list_bufs()) do
    if api.nvim_buf_is_valid(b) and not api.nvim_buf_is_loaded(b) then
      pcall(api.nvim_buf_delete, b, { force = true })
    end
  end
end


do  -- round 1
safe(vim.api.nvim_set_option_value, "wildmenu", true, {})
safe(vim.api.nvim_set_option_value, "wildoptions", "pum", {})
safe(vim.api.nvim_input, "i<S-Tab>")
safe(vim.cmd, "redrawstatus")
end
do  -- round 3
safe(vim.api.nvim_list_wins)
end
do  -- round 4
safe(vim.api.nvim_create_namespace, "fzchvrrys")
safe(vim.api.nvim_set_decoration_provider, 4, {["on_buf"]=_stub_cb,["on_win"]=_stub_cb,["on_range"]=_stub_cb,["on_line"]=_stub_cb,["on_end"]=_stub_cb,["on_start"]=_stub_cb})
safe(vim.api.nvim_list_bufs)
safe(vim.cmd, "redrawstatus")
safe(vim.api.nvim_buf_set_extmark, 1, 4, 0, 0, {["sign_text"]="o",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 0, 0, {["ephemeral"]=true,["hl_group"]="Error",["end_col"]=0,["end_row"]=1})
end
do  -- round 5
safe(vim.api.nvim_list_bufs)
safe(vim.cmd, "redrawstatus")
end
do  -- round 6
safe(vim.api.nvim_set_option_value, "signcolumn", "yes", {})
end
do  -- round 7
safe(vim.api.nvim_list_bufs)
safe(vim.api.nvim_create_autocmd, {[2]="BufFilePost",[1]="BufRead"}, {["nested"]=false,["once"]=false,["command"]="split"})
end
do  -- round 8
safe(vim.api.nvim_set_var, "fz_jjhtvq", false)
end
do  -- round 9
safe(vim.api.nvim_list_bufs)
safe(vim.api.nvim_create_autocmd, {[1]="BufFilePost"}, {["pattern"]="*.txt",["once"]=false,["nested"]=true,["desc"]="sdxislwlps",["command"]="call nvim_buf_set_lines(0,0,-1,false,[\"\"])"})
end
do  -- round 10
safe(vim.api.nvim_create_namespace, "fzcredlyl")
safe(vim.api.nvim_set_decoration_provider, 5, {["on_buf"]=_stub_cb,["on_win"]=_stub_cb,["on_range"]=_stub_cb,["on_line"]=_stub_cb,["on_end"]=_stub_cb,["on_start"]=_stub_cb})
safe(vim.api.nvim_list_bufs)
safe(vim.cmd, "redrawstatus")
safe(vim.api.nvim_buf_set_extmark, 1, 4, 0, 0, {["sign_text"]="g",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 5, 0, 0, {["sign_text"]="i",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 0, 0, {["ephemeral"]=true,["hl_group"]="Comment",["end_col"]=0,["end_row"]=1})
safe(vim.api.nvim_buf_set_extmark, 1, 5, 0, 0, {["ephemeral"]=true,["hl_group"]="Comment",["end_col"]=0,["end_row"]=1})
safe(vim.api.nvim_input, "uaa<Esc><CR><CR>p<Esc>idax<CR><Esc>adxapppaa<CR>ap<CR><Esc>da<Esc>d<CR>diiada<CR>p<CR>pddpiu<CR>i<CR>ixuxa<CR>u<CR>p<CR><CR><Esc><Esc><CR>a<CR><Esc>iuauaxi<Esc>duua<CR>xa<Esc>aadax<Esc>udau<CR>dddpxpdx<CR>dddu<Esc>p<CR>iaaapup<Esc>u<Esc>u<Esc>up<Esc>ux<Esc>d<Esc>x<CR>a<CR>xaudi<CR>uuiu<CR>pp<CR><Esc>ixiidxipx<Esc>pudxai<Esc>pauid<CR>xa<CR><Esc>uauu<Esc><CR><CR><CR>udxppdiuxap<Esc><CR>x<CR>xpxa<CR>xxa<Esc>xauaxdxid<CR>x<CR>idix<CR>u<Esc><Esc>idapxiaaaid<Esc>pxd<CR>p<Esc><CR>pid<CR>dxuiu<Esc>xa<CR>xdddidiudapx<CR><CR>auu<Esc>xx")
safe(vim.cmd, "redrawstatus")
end
do  -- round 11
safe(vim.api.nvim_list_wins)
end
do  -- round 12
safe(vim.api.nvim_create_autocmd, "DirChanged", {["nested"]=true,["callback"]=_stub_cb})
safe(vim.cmd, "cd /")
safe(vim.cmd, "cd /tmp")
safe(vim.cmd, "redrawstatus")
end
do  -- round 13
safe(vim.api.nvim_list_bufs)
end
do  -- round 14
safe(vim.api.nvim_set_decoration_provider, 5, {["on_buf"]=_stub_cb,["on_end"]=_stub_cb,["on_win"]=_stub_cb,["on_range"]=_stub_cb})
safe(vim.api.nvim_input, "p<Esc>xa<CR>daxappdd<CR>u<CR>upxu<Esc>x<Esc>ipax<CR>x<CR>uu<Esc>a<Esc>iux<Esc>apaidauddxxaxap<Esc>uuip<CR>p<CR>xxuia<CR><CR>xu<Esc>x<Esc><Esc>xxxxi<Esc>axaadi<Esc>uppa<CR>ixxi<Esc>xapd<CR>aaixipuaa<Esc>aaa<CR>d<Esc>aaud<CR><Esc><Esc>xidui<CR><CR>a<CR><CR>uxidu<CR>u<CR><CR>pixix<Esc>iuiaupxapudxd<CR>xd<Esc>dux<CR>px<Esc>iuxx<CR>uaa<Esc><CR><CR>p<Esc>idax<CR><Esc>adxapppaa<CR>ap<CR><Esc>da<Esc>d<CR>diiada<CR>p<CR>pddpiu<CR>i<CR>ixuxa<CR>u<CR>p<CR><CR><Esc><Esc><CR>a<CR><Esc>iuauaxi<Esc>duua<CR>xa<Esc>aa")
end
do  -- round 15
safe(vim.api.nvim_list_wins)
safe(vim.cmd, "redrawstatus")
safe(vim.api.nvim_buf_set_extmark, 1, 4, 0, 0, {["sign_text"]="n",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 0, 0, {["ephemeral"]=true,["hl_group"]="Error",["end_col"]=0,["end_row"]=1})
safe(vim.api.nvim_buf_set_extmark, 1, 5, 0, 0, {["ephemeral"]=true,["hl_group"]="Search",["end_col"]=0,["end_row"]=1})
end
do  -- round 16
safe(vim.api.nvim_list_bufs)
end
do  -- round 17
safe(vim.api.nvim_list_bufs)
safe(vim.api.nvim_list_bufs)
end
do  -- round 18
safe(vim.api.nvim_list_bufs)
end
do  -- round 19
safe(vim.api.nvim_list_bufs)
safe(vim.api.nvim_open_term, 1, {})
safe(vim.api.nvim_chan_send, 3, "\6\25\22\11\12\9\19\25\5\19\11\28\7\9\11\14\31\26\26\16\22\18\6\18\7\27\30\6\3\22\20\8\22\11\31\17\16\14\26\4\23\29\12\5\28\3\17\
\30\14\8\20\6\15\25\2\1\2\25\3\21\21\19\1\12\30\9\14\20\21\12\20\22\31\9\
\11\1\19\4\26\16\18\26\2\24\18\8\4\6\24\8\12\13\27\30\6\13\27\25\4\13\19\22\29\23\1\31\17\27\31\26\5\29\31\27\26\2\29\8\18\9\30\6\15\12\5\9\17\21\12\
\14\6\16\31\18\11\5\15\2\3\26\27\19\23\13\30\18\1\11\15\22\29\20\7\23\15\11\5\22\24\4\9\14\1\15\26\18\6\24\17\22\26\31\14\14\7\8\12\21\25\18\22\5\19\4\6\8\15\18\19\26\20\18\
\30\13\20\8\4\22\22\14\11\19\9\3\19\15\18\4\11\1\30\12\21\12\31\9\19\5\7\18\
\15\7\26\
\29\9\21\21\1\7\5\9\6\22\4\13\7\7\17\29\12\28\17\26\15\2\22\26\2\4\17\11\8\19\7\1\28\2\1\13\17\30\24\27\26\17\21\6\9\16\29\11\6\
\22\8\22\20\25\13\23\3\31\7\22\21\28\16\
\24\17\4\12\1\4\11\20\30\29\3\9\21\13\23\27\25\4\
\26\29\19\
\3\11\4\27\3\14\4\11\8\29\28\20\26\4\3\7\16\12\22\25\19\20\27\2\17\4\9\28\20\3\6\4\3\26\13\28\24\9\20\31\27\27\15\8\29\22\14\21\12\21\3\9\16\12\23\31\20\28\16\20\20\30\12\14\17\21\15\11\6\22\19\6\19\6\25\7\31\12\16\29\25\21\12\23\24\27\23\4\31\19\15\2\18\16")
end
do  -- round 20
safe(vim.api.nvim_create_namespace, "fzcbvtgdm")
safe(vim.api.nvim_set_decoration_provider, 7, {["on_line"]=_stub_cb,["on_buf"]=_stub_cb})
safe(vim.api.nvim_list_bufs)
safe(vim.cmd, "redrawstatus")
safe(vim.api.nvim_buf_set_extmark, 1, 4, 0, 0, {["ephemeral"]=true,["virt_text"]={[1]={[2]="Normal",[1]="'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~xyz{|}~"}}})
safe(vim.api.nvim_buf_set_extmark, 1, 5, 0, 0, {["virt_text_pos"]="eol",["ephemeral"]=true,["virt_text"]={[1]={[2]="Comment",[1]="456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~opqrstuvwxyz{|}~STUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~"}}})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 0, 0, {["ephemeral"]=true,["virt_text"]={[1]={[2]="Comment",[1]="XYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~"}}})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 0, 0, {["sign_text"]="h",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 0, 0, {["sign_text"]="n",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 0, 0, {["ephemeral"]=true,["hl_group"]="Search",["end_col"]=0,["end_row"]=1})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 1, 0, {["sign_text"]="p",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 1, 0, {["sign_text"]="l",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 1, 0, {["ephemeral"]=true,["hl_group"]="Comment",["end_col"]=0,["end_row"]=2})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 2, 0, {["sign_text"]="a",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 2, 0, {["sign_text"]="v",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 2, 0, {["ephemeral"]=true,["hl_group"]="Error",["end_col"]=0,["end_row"]=3})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 3, 0, {["sign_text"]="m",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 3, 0, {["sign_text"]="g",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 3, 0, {["ephemeral"]=true,["hl_group"]="Error",["end_col"]=0,["end_row"]=4})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 4, 0, {["sign_text"]="g",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 4, 0, {["sign_text"]="c",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 4, 0, {["ephemeral"]=true,["hl_group"]="Error",["end_col"]=0,["end_row"]=5})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 5, 0, {["sign_text"]="q",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 5, 0, {["sign_text"]="w",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 5, 0, {["ephemeral"]=true,["hl_group"]="Error",["end_col"]=0,["end_row"]=6})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 6, 0, {["sign_text"]="k",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 6, 0, {["sign_text"]="j",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 6, 0, {["ephemeral"]=true,["hl_group"]="Search",["end_col"]=0,["end_row"]=7})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 7, 0, {["sign_text"]="o",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 7, 0, {["sign_text"]="i",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 7, 0, {["ephemeral"]=true,["hl_group"]="Search",["end_col"]=0,["end_row"]=8})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 8, 0, {["sign_text"]="d",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 8, 0, {["sign_text"]="f",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 8, 0, {["ephemeral"]=true,["hl_group"]="Error",["end_col"]=0,["end_row"]=9})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 9, 0, {["sign_text"]="n",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 9, 0, {["sign_text"]="g",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 9, 0, {["ephemeral"]=true,["hl_group"]="Comment",["end_col"]=0,["end_row"]=10})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 10, 0, {["sign_text"]="f",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 10, 0, {["sign_text"]="g",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 10, 0, {["ephemeral"]=true,["hl_group"]="Error",["end_col"]=0,["end_row"]=11})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 11, 0, {["sign_text"]="p",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 11, 0, {["sign_text"]="a",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 11, 0, {["ephemeral"]=true,["hl_group"]="Search",["end_col"]=0,["end_row"]=12})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 12, 0, {["sign_text"]="s",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 12, 0, {["sign_text"]="b",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 12, 0, {["ephemeral"]=true,["hl_group"]="Search",["end_col"]=0,["end_row"]=13})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 13, 0, {["sign_text"]="i",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 13, 0, {["sign_text"]="z",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 13, 0, {["ephemeral"]=true,["hl_group"]="Search",["end_col"]=0,["end_row"]=14})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 14, 0, {["sign_text"]="r",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 14, 0, {["sign_text"]="l",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 14, 0, {["ephemeral"]=true,["hl_group"]="Search",["end_col"]=0,["end_row"]=15})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 15, 0, {["sign_text"]="o",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 15, 0, {["sign_text"]="m",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 15, 0, {["ephemeral"]=true,["hl_group"]="Comment",["end_col"]=0,["end_row"]=16})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 16, 0, {["sign_text"]="m",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 16, 0, {["sign_text"]="m",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 16, 0, {["ephemeral"]=true,["hl_group"]="Error",["end_col"]=0,["end_row"]=17})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 17, 0, {["sign_text"]="h",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 17, 0, {["sign_text"]="n",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 17, 0, {["ephemeral"]=true,["hl_group"]="Search",["end_col"]=0,["end_row"]=18})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 18, 0, {["sign_text"]="s",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 18, 0, {["sign_text"]="r",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 18, 0, {["ephemeral"]=true,["hl_group"]="Search",["end_col"]=0,["end_row"]=19})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 19, 0, {["sign_text"]="l",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 19, 0, {["sign_text"]="r",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 19, 0, {["ephemeral"]=true,["hl_group"]="Comment",["end_col"]=0,["end_row"]=20})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 20, 0, {["sign_text"]="e",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 20, 0, {["sign_text"]="r",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 20, 0, {["ephemeral"]=true,["hl_group"]="Comment",["end_col"]=0,["end_row"]=21})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 21, 0, {["sign_text"]="d",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 7, 21, 0, {["sign_text"]="h",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 1, 4, 21, 0, {["ephemeral"]=true,["hl_group"]="Search",["end_col"]=0,["end_row"]=22})
safe(vim.cmd, "redrawstatus")
end
do  -- round 21
safe(vim.api.nvim_create_autocmd, "WinLeave", {["callback"]=_stub_cb_winleave})
safe(vim.api.nvim_list_tabpages)
safe(vim.cmd, "tabnew")
safe(vim.api.nvim_buf_set_lines, 0, 0, 0, true, {[1]="fzwl1"})
safe(vim.cmd, "redrawstatus")
safe(vim.api.nvim_buf_set_extmark, 2, 4, 0, 0, {["sign_text"]="x",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 2, 7, 0, 0, {["sign_text"]="h",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 2, 4, 0, 0, {["ephemeral"]=true,["hl_group"]="Comment",["end_col"]=0,["end_row"]=1})
end
do  -- round 22
safe(vim.api.nvim_create_buf, false, true)
safe(vim.api.nvim_buf_set_name, 3, "/tmp/fz_lqekucwc.txt")
end
do  -- round 23
safe(vim.api.nvim_echo, {[1]={[1]=")*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~NOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~vwxyz{|}~"}}, true, {["kind"]="progress"})
safe(vim.api.nvim_set_option_value, "guicursor", "a:blinkon0", {})
safe(vim.api.nvim__redraw, {["flush"]=true})
safe(vim.api.nvim_buf_set_extmark, 2, 4, 0, 0, {["sign_text"]="v",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 2, 7, 0, 0, {["sign_text"]="q",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 2, 4, 0, 0, {["ephemeral"]=true,["hl_group"]="Search",["end_col"]=0,["end_row"]=1})
safe(vim.api.nvim_buf_set_extmark, 2, 5, 0, 0, {["ephemeral"]=true,["hl_group"]="Search",["end_col"]=0,["end_row"]=1})
safe(vim.api.nvim_buf_set_extmark, 3, 4, 0, 0, {["sign_text"]="m",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 3, 7, 0, 0, {["sign_text"]="u",["ephemeral"]=true})
safe(vim.api.nvim_buf_set_extmark, 3, 4, 0, 0, {["ephemeral"]=true,["hl_group"]="Comment",["end_col"]=0,["end_row"]=1})
safe(vim.cmd, "messages")
end
do  -- round 24
safe(vim.api.nvim_create_autocmd, "DirChanged", {["nested"]=true,["callback"]=_stub_cb})
safe(vim.cmd, "cd /")
safe(vim.cmd, "cd /tmp")
safe(vim.cmd, "cd /tmp")
safe(vim.cmd, "redrawstatus")
end
do  -- round 25
safe(vim.api.nvim_list_bufs)
safe(vim.api.nvim_buf_attach, 1, false, {["on_lines"]=_stub_cb})
safe(vim.api.nvim_buf_set_lines, 1, 0, 0, true, {[1]="x"})
safe(vim.cmd, "redrawstatus")
safe(vim.cmd, "redrawstatus")
safe(vim.api.nvim_buf_is_valid, 3)
safe(vim.api.nvim_buf_delete, 3, {["force"]=true})
safe(vim.api.nvim_del_autocmd, 40)
safe(vim.api.nvim_del_autocmd, 39)
safe(vim.cmd, "redrawstatus")
end

do  -- extra round 1 (round 25 replayed)
safe(vim.api.nvim_list_bufs)
safe(vim.api.nvim_buf_attach, 1, false, {["on_lines"]=_stub_cb})
safe(vim.api.nvim_buf_set_lines, 1, 0, 0, true, {[1]="x"})
safe(vim.cmd, "redrawstatus")
safe(vim.cmd, "redrawstatus")
safe(vim.api.nvim_buf_is_valid, 3)
safe(vim.api.nvim_buf_delete, 3, {["force"]=true})
safe(vim.api.nvim_del_autocmd, 40)
safe(vim.api.nvim_del_autocmd, 39)
safe(vim.cmd, "redrawstatus")
end
do  -- extra round 2 (round 25 replayed)
safe(vim.api.nvim_list_bufs)
safe(vim.api.nvim_buf_attach, 1, false, {["on_lines"]=_stub_cb})
safe(vim.api.nvim_buf_set_lines, 1, 0, 0, true, {[1]="x"})
safe(vim.cmd, "redrawstatus")
safe(vim.cmd, "redrawstatus")
safe(vim.api.nvim_buf_is_valid, 3)
safe(vim.api.nvim_buf_delete, 3, {["force"]=true})
safe(vim.api.nvim_del_autocmd, 40)
safe(vim.api.nvim_del_autocmd, 39)
safe(vim.cmd, "redrawstatus")
end
do  -- extra round 3 (round 25 replayed)
safe(vim.api.nvim_list_bufs)
safe(vim.api.nvim_buf_attach, 1, false, {["on_lines"]=_stub_cb})
safe(vim.api.nvim_buf_set_lines, 1, 0, 0, true, {[1]="x"})
safe(vim.cmd, "redrawstatus")
safe(vim.cmd, "redrawstatus")
safe(vim.api.nvim_buf_is_valid, 3)
safe(vim.api.nvim_buf_delete, 3, {["force"]=true})
safe(vim.api.nvim_del_autocmd, 40)
safe(vim.api.nvim_del_autocmd, 39)
safe(vim.cmd, "redrawstatus")
end

for _, b in ipairs(api.nvim_list_bufs()) do
  if api.nvim_buf_is_valid(b) and not api.nvim_buf_is_loaded(b) then
    pcall(api.nvim_buf_delete, b, { force = true, unload = true })
  end
end
for _, w in ipairs(api.nvim_list_wins()) do
  pcall(api.nvim_win_close, w, true)
end
safe(vim.cmd, "redrawstatus")
os.exit(0)
-- 
-- Source crash: afl-findings/daily-2026-12-07/default/crashes/id:000000,sig:06,src:000006,time:2718890,execs:15295,op:havoc,rep:4 (962 bytes)
-- Run with (from repo root):
--   ASAN_OPTIONS="detect_leaks=0:abort_on_error=1:symbolize=0:allocator_may_return_null=1" \
--   deps/neovim/build-afl/bin/nvim --headless --clean -i NONE -n \
--     -l <this-repro>
-- Expected: rc=134 and an AddressSanitizer report.
