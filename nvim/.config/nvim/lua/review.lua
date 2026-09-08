-- review.lua — review a pull request inside the whole project.
--
-- GitHub shows you a diff. This shows you the repository, with the pull
-- request painted on top of it: gutter signs, hunk jumps, go-to-definition,
-- and every file that is not in the diff still one keystroke away.
--
-- The mechanism is gitsigns' `base`. By default gitsigns diffs a buffer
-- against the git index. `change_base(<sha>, true)` points it at any
-- revision instead, globally. Set the base to the merge base of the pull
-- request and every buffer in the project becomes a review buffer.

local M = {}

--- @class Review.File
--- @field path string      repo-relative path
--- @field added integer    -1 when binary
--- @field deleted integer  -1 when binary
--- @field oldpath string?  set when the file was renamed

--- @class Review.State
--- @field base string?     merge-base sha we diff against
--- @field label string?    short label for the winbar, e.g. "PR #1234"
--- @field title string?    long name, e.g. the pull request title
--- @field root string?     repository toplevel
--- @field return_branch string?  branch we were on before `gh pr checkout`
--- @field files Review.File[]
local state = { files = {} }

-- ---------------------------------------------------------------- helpers --

--- Run a command and return trimmed stdout, or nil plus stderr.
--- @param cmd string[]
--- @param cwd string?
--- @return string?, string?
local function run(cmd, cwd)
  local res = vim.system(cmd, { text = true, cwd = cwd }):wait()
  if res.code ~= 0 then
    return nil, vim.trim(res.stderr or res.stdout or "command failed")
  end
  return (res.stdout or ""), nil
end

--- @param args string[]
--- @param cwd string?
local function git(args, cwd)
  local cmd = { "git" }
  vim.list_extend(cmd, args)
  return run(cmd, cwd or state.root or vim.uv.cwd())
end

local function err(msg)
  vim.notify("[review] " .. msg, vim.log.levels.ERROR)
end

local function info(msg)
  vim.notify("[review] " .. msg, vim.log.levels.INFO)
end

--- @return string? toplevel
local function repo_root()
  local out = git({ "rev-parse", "--show-toplevel" }, vim.uv.cwd())
  return out and vim.trim(out) or nil
end

--- True when a review is active. Reports the reason when not.
local function require_active()
  if not state.base then
    err("no review active — start one with :Review or <leader>rp")
    return false
  end
  return true
end

-- ------------------------------------------------------- changed-file list --

--- Parse `git diff --numstat -z`. The -z form is used so paths with spaces,
--- quotes or non-ASCII bytes survive intact, and so renames stay renames
--- instead of collapsing into a delete plus an add.
---
--- Record layout per file:
---   "<added>\t<deleted>\t<path>\0"                     normal
---   "<added>\t<deleted>\t\0<oldpath>\0<newpath>\0"     rename or copy
--- Binary files report "-" for both counts.
---
--- @param raw string
--- @return Review.File[]
local function parse_numstat(raw)
  local tokens = vim.split(raw, "\0", { plain = true })
  local files = {}
  local i = 1
  while i <= #tokens do
    local tok = tokens[i]
    if tok == "" then
      i = i + 1
    else
      local added, deleted, rest = tok:match("^([%-%d]+)\t([%-%d]+)\t(.*)$")
      if not added then
        i = i + 1
      else
        local entry = {
          added = tonumber(added) or -1,
          deleted = tonumber(deleted) or -1,
        }
        if rest ~= "" then
          entry.path = rest
          i = i + 1
        else
          -- rename: the next two tokens are the old and the new path
          entry.oldpath = tokens[i + 1]
          entry.path = tokens[i + 2]
          i = i + 3
        end
        if entry.path and entry.path ~= "" then
          table.insert(files, entry)
        end
      end
    end
  end
  return files
end

--- Refresh the changed-file list from the current base.
--- Diffs base against the WORKING TREE, not against HEAD, so the list always
--- agrees with what the gutter signs show.
local function load_files()
  local out = git({ "diff", "--numstat", "-z", "-M", state.base })
  state.files = out and parse_numstat(out) or {}
end

--- First changed line of a file, so opening it lands on a change.
--- Read from `git diff -U0` rather than from gitsigns, because gitsigns
--- attaches asynchronously and would lose the race with the jump.
--- @param path string repo-relative
--- @return integer
local function first_hunk_line(path)
  local out = git({ "diff", "-U0", state.base, "--", path })
  if not out then
    return 1
  end
  for line in out:gmatch("[^\n]+") do
    local start = line:match("^@@ %-%d+[,%d]* %+(%d+)")
    if start then
      return math.max(tonumber(start) or 1, 1)
    end
  end
  return 1
end

-- ---------------------------------------------------------- start and stop --

--- Point gitsigns at `sha` for every buffer, and redraw what is already open.
--- @param sha string?
local function set_gitsigns_base(sha)
  local ok, gs = pcall(require, "gitsigns")
  if not ok then
    err("gitsigns is not loaded")
    return false
  end
  gs.change_base(sha, true)
  vim.schedule(function()
    pcall(gs.refresh)
  end)
  return true
end

--- Begin a review of everything this branch adds on top of `base_ref`.
--- @param base_ref string  e.g. "origin/staging"
--- @param label string?  short, for the winbar
--- @param title string?  long, for status messages only
function M.start(base_ref, label, title)
  state.root = repo_root()
  if not state.root then
    err("not inside a git repository")
    return
  end

  local merge_base = git({ "merge-base", base_ref, "HEAD" })
  if not merge_base then
    err(("cannot find a merge base with %s — is the ref fetched?"):format(base_ref))
    return
  end
  merge_base = vim.trim(merge_base)

  state.base = merge_base
  state.label = label or base_ref
  state.title = title
  load_files()

  if not set_gitsigns_base(merge_base) then
    state.base = nil
    return
  end

  M._enable_winbar()
  info(("%s%s — %d files changed (%s)"):format(
    state.label,
    title and ("  " .. title) or "",
    #state.files,
    merge_base:sub(1, 8)
  ))
  if #state.files > 0 then
    M.files()
  end
end

--- Go back to the branch we were on before `gh pr checkout`.
---
--- `git switch` refuses when the move would overwrite an edit you have not
--- committed. That refusal is the point: staying on the PR branch is safer
--- than losing work, so report it and leave the tree alone.
---
--- @param on_exit boolean?  true when nvim is quitting, when notify is not seen
--- @return string? branch  the name we returned to, nil when we did not move
local function restore_branch(on_exit)
  local want = state.return_branch
  state.return_branch = nil
  if not want then
    return nil
  end

  local now = git({ "rev-parse", "--abbrev-ref", "HEAD" })
  if now and vim.trim(now) == want then
    return nil -- already there
  end

  local _, sw_err = git({ "switch", want })
  if sw_err then
    local msg = ("could not switch back to %s: %s"):format(want, sw_err)
    if on_exit then
      vim.api.nvim_err_writeln("[review] " .. msg)
    else
      err(msg)
    end
    return nil
  end

  if not on_exit then
    vim.cmd("silent! checktime")
  end
  return want
end

--- Check out a GitHub pull request, then review it against its own base branch.
--- @param number integer|string
function M.start_pr(number)
  state.root = repo_root()
  if not state.root then
    err("not inside a git repository")
    return
  end
  if vim.fn.executable("gh") ~= 1 then
    err("the gh CLI is not installed")
    return
  end

  local meta, gh_err = run({
    "gh", "pr", "view", tostring(number),
    "--json", "number,title,baseRefName,headRefName",
  }, state.root)
  if not meta then
    err("gh pr view failed: " .. (gh_err or "?"))
    return
  end
  local pr = vim.json.decode(meta)

  -- Remember where we came from, so ending the review can put us back.
  -- A detached HEAD has no name to return to, so do not record one.
  local before = git({ "rev-parse", "--abbrev-ref", "HEAD" })
  before = before and vim.trim(before) or nil
  if before == "HEAD" then
    before = nil
  end

  info(("checking out PR #%d (%s)…"):format(pr.number, pr.headRefName))
  local _, co_err = run({ "gh", "pr", "checkout", tostring(pr.number) }, state.root)
  if co_err then
    err("gh pr checkout failed: " .. co_err)
    return
  end

  state.return_branch = before

  -- `:qa` never calls stop(), so put the branch back on the way out as well.
  local grp = vim.api.nvim_create_augroup("ReviewReturnBranch", { clear = true })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = grp,
    callback = function()
      restore_branch(true)
    end,
  })

  -- The local branch moved under any open buffer, so reload from disk.
  vim.cmd("silent! checktime")

  -- The number is the label, the title is not. The winbar is one row wide and
  -- a long title pushes the key hints off the end of it. #1234 is enough to
  -- know which review you are in; :ReviewStatus prints the title.
  M.start("origin/" .. pr.baseRefName, ("PR #%d"):format(pr.number), pr.title)
end

-- ------------------------------------------------------------- file tree --

-- NERDTree, narrowed to the files this review touches.
--
-- NERDTree lets a plugin register a path filter: a function asked about one
-- path at a time, answering true to hide it. So the whole feature is a set of
-- allowed paths plus a toggle. No window is opened, closed or moved, so hunk
-- jumps, <leader>d and every other key keep behaving exactly as before.

--- @type boolean
local tree_filter = false

--- @type table<string, true>  absolute paths the tree may show
local tree_allow = {}

--- Build the allow set: every changed file, plus every folder above it up to
--- the repository root. Without the folders the files have nothing to hang
--- from, and NERDTree would hide them before you ever saw them.
local function build_tree_allow()
  tree_allow = {}
  if not state.root then
    return
  end
  for _, f in ipairs(state.files) do
    -- A rename has two names. Show both: the old one is what you knew it as.
    for _, rel in ipairs({ f.path, f.oldpath }) do
      local abs = state.root .. "/" .. rel
      tree_allow[abs] = true
      local dir = vim.fs.dirname(abs)
      while dir and #dir >= #state.root do
        tree_allow[dir] = true
        if dir == state.root then
          break
        end
        dir = vim.fs.dirname(dir)
      end
    end
  end
end

--- Turn the NERDTree filter off and put the tree back to normal.
local function tree_unfilter()
  if not tree_filter then
    return
  end
  tree_filter = false
  tree_allow = {}
  vim.cmd("silent! NERDTreeRefreshRoot")
end

--- Should NERDTree hide this path? Called once per node per redraw, so this
--- has to stay a single table lookup.
--- @param path string  absolute path
--- @return boolean hide
function M.tree_hides(path)
  if not tree_filter then
    return false
  end
  return tree_allow[(path:gsub("/+$", ""))] == nil
end

--- Flip NERDTree between "only what this review changed" and every file.
function M.tree_toggle()
  if tree_filter then
    tree_unfilter()
    info("tree: all files")
    return
  end
  if not require_active() then
    return
  end
  if #state.files == 0 then
    info("nothing changed in this review; leaving the tree alone")
    return
  end

  tree_filter = true
  build_tree_allow()
  -- A no-op when the tree is closed, and it puts the cursor back where it was.
  vim.cmd("silent! NERDTreeRefreshRoot")
  info(("tree: %d changed files only"):format(#state.files))
end

--- @return boolean  true while NERDTree is narrowed to the review
function M.tree_filtered()
  return tree_filter
end

--- End the review, send gitsigns back to the index, and go back to the branch
--- you were on before the review checked one out.
---
--- @param opts { keep: boolean? }?  keep = true stays on the PR branch
function M.stop(opts)
  opts = opts or {}
  local was_active = state.base ~= nil

  if was_active then
    set_gitsigns_base(nil)
    M._disable_winbar()
  end

  tree_unfilter()

  local back
  if not opts.keep then
    back = restore_branch()
  end

  local label = state.label
  state = { files = {} }
  pcall(vim.api.nvim_del_augroup_by_name, "ReviewReturnBranch")

  if was_active then
    info(("ended review of %s%s"):format(
      tostring(label),
      back and (" — back on " .. back) or ""
    ))
  elseif back then
    info("back on " .. back)
  else
    info("no review active")
  end
end

--- Print what is being reviewed.
function M.status()
  if not state.base then
    info("no review active")
    return
  end
  info(("%s%s\nbase %s\n%d files changed"):format(
    state.label,
    state.title and ("  " .. state.title) or "",
    state.base:sub(1, 12),
    #state.files
  ))
end

--- @return Review.State
function M.state()
  return state
end

-- ------------------------------------------------------------- navigation --

--- Index of `path` in the changed-file list, or nil.
--- @param rel string repo-relative path
--- @return integer?
local function file_index(rel)
  for i, f in ipairs(state.files) do
    if f.path == rel then
      return i
    end
  end
  return nil
end

--- Repo-relative path of the current buffer, or nil when it is not a file
--- inside the repository under review.
--- @return string?
local function current_rel()
  if not state.root then
    return nil
  end
  local name = vim.api.nvim_buf_get_name(0)
  if name == "" or vim.bo.buftype ~= "" then
    return nil
  end
  local abs = vim.fn.fnamemodify(name, ":p")
  local root = state.root .. "/"
  if abs:sub(1, #root) ~= root then
    return nil
  end
  return abs:sub(#root + 1)
end

--- Hunks of the current buffer, sorted by line. Empty when gitsigns has not
--- attached yet, which is normal for the first moments after :edit.
--- @return table[]
local function buf_hunks()
  local ok, gs = pcall(require, "gitsigns")
  if not ok then
    return {}
  end
  local hunks = gs.get_hunks(0) or {}
  table.sort(hunks, function(a, b)
    return a.added.start < b.added.start
  end)
  return hunks
end

--- Step out of the file tree before opening a file.
---
--- `:edit` loads the file into the CURRENT window. When the cursor sits in the
--- NERDTree pane, the tree is replaced by the file and the sidebar is gone. The
--- Telescope keys already dodge this with GoPrevIfNERDTree(); these pickers are
--- lua and need their own guard.
---
--- Prefer the window you came from. If there is none — you ran `nvim .`, so the
--- tree is the only window you have touched — take any other normal window.
--- Floating windows are skipped: a preview is not a place to open a file.
local function leave_tree()
  if vim.bo.filetype ~= "nerdtree" then
    return
  end

  local cur = vim.api.nvim_get_current_win()

  --- @param win integer
  --- @return boolean
  local function usable(win)
    if win == 0 or win == cur or not vim.api.nvim_win_is_valid(win) then
      return false
    end
    if vim.api.nvim_win_get_config(win).relative ~= "" then
      return false -- floating
    end
    return vim.bo[vim.api.nvim_win_get_buf(win)].filetype ~= "nerdtree"
  end

  local prev = vim.fn.win_getid(vim.fn.winnr("#"))
  if usable(prev) then
    vim.api.nvim_set_current_win(prev)
    return
  end

  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if usable(win) then
      vim.api.nvim_set_current_win(win)
      return
    end
  end

  -- The tree is all there is. Make somewhere to land.
  vim.cmd("botright vsplit")
  vim.cmd("enew")
end

--- Open a changed file at one of its ends.
--- @param idx integer index into state.files
--- @param which 'first'|'last'
local function open_file_at(idx, which)
  local f = state.files[idx]
  if not f then
    return false
  end
  local abs = state.root .. "/" .. f.path
  if vim.fn.filereadable(abs) == 0 then
    return false -- deleted in this change; there is no buffer to land in
  end
  leave_tree()
  vim.cmd("edit " .. vim.fn.fnameescape(abs))

  -- gitsigns attaches asynchronously, so ask git for the line instead.
  local out = git({ "diff", "-U0", state.base, "--", f.path })
  local starts = {}
  for line in (out or ""):gmatch("[^\n]+") do
    local n = line:match("^@@ %-%d+[,%d]* %+(%d+)")
    if n then
      starts[#starts + 1] = math.max(tonumber(n) or 1, 1)
    end
  end
  local lnum = which == "last" and starts[#starts] or starts[1]
  pcall(vim.api.nvim_win_set_cursor, 0, { lnum or 1, 0 })
  vim.cmd("normal! zz")
  return true
end

--- Step to the next or previous change in the whole review.
---
--- This is deliberately ONE motion rather than the usual two (`]c` inside a
--- file, `]q` across files). When the current file has no further hunk it
--- walks on to the next changed file by itself, and wraps at the end. So a
--- reviewer only ever needs one key.
---
--- @param dir 1|-1
--- Jump to the next or previous changed FILE, skipping ones we cannot open.
---
--- This is the second half of step(). step() looks inside the current file
--- first, so it costs one press per hunk. This one always leaves the file,
--- which is what you want on a wide pull request.
--- @param dir 1|-1
--- @return boolean handled
local function step_file(dir)
  if #state.files == 0 then
    info("nothing changed in this review")
    return true
  end

  local rel = current_rel()
  local idx = rel and file_index(rel)
  if not idx then
    -- Cursor is outside the review. Enter it at the appropriate end.
    idx = dir == 1 and 0 or (#state.files + 1)
  end

  for _ = 1, #state.files do
    idx = idx + dir
    if idx > #state.files then
      idx = 1
    elseif idx < 1 then
      idx = #state.files
    end
    if open_file_at(idx, dir == 1 and "first" or "last") then
      info(("%s  (%d/%d)"):format(state.files[idx].path, idx, #state.files))
      return true
    end
  end
  info("no other file in this review can be opened")
  return true
end

local function step(dir)
  if not state.base then
    -- No review running: behave like the key normally does.
    return false
  end

  local rel = current_rel()
  local hunks = rel and buf_hunks() or {}
  local line = vim.api.nvim_win_get_cursor(0)[1]

  -- 1. Try to stay inside this file.
  if dir == 1 then
    for _, h in ipairs(hunks) do
      if h.added.start > line then
        pcall(vim.api.nvim_win_set_cursor, 0, { math.max(h.added.start, 1), 0 })
        vim.cmd("normal! zz")
        return true
      end
    end
  else
    for i = #hunks, 1, -1 do
      local h = hunks[i]
      if h.added.start < line then
        pcall(vim.api.nvim_win_set_cursor, 0, { math.max(h.added.start, 1), 0 })
        vim.cmd("normal! zz")
        return true
      end
    end
  end

  -- 2. Walk to another changed file.
  return step_file(dir)
end

--- Next change anywhere in the review.
function M.next_change()
  return step(1)
end

--- Previous change anywhere in the review.
function M.prev_change()
  return step(-1)
end

--- Next changed file. Lands on its first hunk. Wraps at the end.
--- @return boolean handled  false when no review is running
function M.next_file()
  if not state.base then
    return false
  end
  return step_file(1)
end

--- Previous changed file. Lands on its last hunk. Wraps at the start.
--- @return boolean handled  false when no review is running
function M.prev_file()
  if not state.base then
    return false
  end
  return step_file(-1)
end

--- Where am I? Used by the winbar.
--- @return integer? file_idx, integer file_count, integer? hunk_idx, integer hunk_count
function M.position()
  local rel = current_rel()
  local idx = rel and file_index(rel)
  local hunks = buf_hunks()
  local line = vim.api.nvim_win_get_cursor(0)[1]
  local hidx
  for i, h in ipairs(hunks) do
    local last = h.added.start + math.max(h.added.count, 1) - 1
    if line >= h.added.start and line <= last then
      hidx = i
      break
    end
  end
  return idx, #state.files, hidx, #hunks
end

--- Longest label the winbar will print before it cuts one.
local LABEL_MAX = 24

--- Below this window width the key hints are dropped.
local HINT_MIN_WIDTH = 90

--- Winbar shown while a review is running.
---
--- It exists so nothing has to be remembered: the label says what is under
--- review, the counters say where you are, and the tail names the two keys
--- that move you. Returns "" for anything that is not a reviewed file, so
--- pickers and the file tree stay clean.
--- @return string
function M.winbar()
  if not state.base then
    return ""
  end
  local rel = current_rel()
  if not rel then
    return ""
  end
  local fidx, fcount, hidx, hcount = M.position()
  -- The winbar is one row. A long label eats the key hints at the far end, so
  -- cut it here rather than let the row truncate and drop them. "%" would be
  -- read as a statusline item, so it is escaped.
  local label = tostring(state.label)
  if vim.fn.strchars(label) > LABEL_MAX then
    label = vim.fn.strcharpart(label, 0, LABEL_MAX - 1) .. "…"
  end
  local parts = {
    "%#DiffText# " .. label:gsub("%%", "%%%%") .. " %#Normal#",
    fidx and ("  file %d/%d"):format(fidx, fcount) or ("  (not in this review, %d files)"):format(fcount),
  }
  if hcount > 0 then
    parts[#parts + 1] = hidx and ("  hunk %d/%d"):format(hidx, hcount)
      or ("  %d hunks"):format(hcount)
  end
  -- Two literal spaces before %=: the separator collapses to nothing on a
  -- narrow window, which ran "3 hunks" straight into "^N next".
  --
  -- A narrow window cannot hold the counters and the hints. The counters win:
  -- they say where you are, and <leader>? still lists every key on demand.
  if vim.api.nvim_win_get_width(0) >= HINT_MIN_WIDTH then
    parts[#parts + 1] = "  %=%#Comment#^N next  ^P prev  <leader>d diff  <leader>? all keys %#Normal#"
  end
  return table.concat(parts)
end

local WINBAR = "%{%v:lua.require'review'.winbar()%}"
local winbar_group

--- Put the review winbar only on windows that show a reviewed file.
--- Setting the option globally would cost every window a row, including
--- NERDTree and the Telescope preview, so it is applied per window.
function M._enable_winbar()
  winbar_group = vim.api.nvim_create_augroup("ReviewWinbar", { clear = true })
  local function apply()
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_call(win, function()
          local want = state.base ~= nil and current_rel() ~= nil
          local cur = vim.wo[win].winbar
          if want and cur ~= WINBAR then
            vim.wo[win].winbar = WINBAR
          elseif not want and cur == WINBAR then
            vim.wo[win].winbar = ""
          end
        end)
      end
    end
  end
  vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter", "WinNew", "BufEnter" }, {
    group = winbar_group,
    callback = vim.schedule_wrap(apply),
  })
  apply()
end

--- Take the winbar off every window again.
function M._disable_winbar()
  if winbar_group then
    pcall(vim.api.nvim_del_augroup_by_id, winbar_group)
    winbar_group = nil
  end
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    pcall(function()
      if vim.wo[win].winbar == WINBAR then
        vim.wo[win].winbar = ""
      end
    end)
  end
end

--- Paint the full diff onto the buffer, and take it off again.
---
--- A gutter sign says a line changed. It cannot say what the line USED to say,
--- which is the half of the review GitHub gives you. These three gitsigns
--- options put that half back without leaving the real file:
---
---   show_deleted  the old lines, drawn under the new ones as virtual text
---   linehl        paints the whole added or changed line
---   word_diff     marks the exact words that differ inside a changed line
---
--- The paint follows whatever base gitsigns is on. During a review that is the
--- pull request; the rest of the time it is the git index.
---
--- It is a toggle because the deleted lines push the real code down the
--- screen. Turn it on to read a change, off to read the file.
local painted = false

function M.toggle_diff()
  local ok, gs = pcall(require, "gitsigns")
  if not ok then
    err("gitsigns is not loaded")
    return false
  end
  painted = not painted
  gs.toggle_deleted(painted)
  gs.toggle_linehl(painted)
  gs.toggle_word_diff(painted)
  -- No refresh() call: gitsigns subscribes to these three config keys and
  -- repaints by itself. Calling refresh() here would redo that work.
  if painted then
    info(("diff painted (vs %s)"):format(state.label or "the index"))
  else
    info("diff paint off")
  end
  return painted
end

--- @return boolean
function M.diff_painted()
  return painted
end

--- Telescope picker over the files this review touches.
--- Selecting one opens the real file at its first change, in the real project.
function M.files()
  if not require_active() then
    return
  end
  if #state.files == 0 then
    info("no files changed against " .. state.base:sub(1, 8))
    return
  end

  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local previewers = require("telescope.previewers")
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")
  local entry_display = require("telescope.pickers.entry_display")

  local displayer = entry_display.create({
    separator = " ",
    items = { { width = 5 }, { width = 5 }, { remaining = true } },
  })

  local previewer = previewers.new_termopen_previewer({
    get_command = function(entry, status)
      local pwin = status and status.preview_win
      local cols = (pwin and vim.api.nvim_win_is_valid(pwin)) and vim.api.nvim_win_get_width(pwin) or 100
      local cmd = ("git -C %s diff %s -- %s"):format(
        vim.fn.shellescape(state.root),
        vim.fn.shellescape(state.base),
        vim.fn.shellescape(entry.value.path)
      )
      if vim.fn.executable("delta") == 1 then
        cmd = cmd .. (" | delta --paging=never --width=%d"):format(cols)
      end
      return { "sh", "-c", cmd }
    end,
  })

  pickers
    .new({}, {
      prompt_title = "Review: " .. tostring(state.label),
      finder = finders.new_table({
        results = state.files,
        entry_maker = function(f)
          local label = f.oldpath and (f.path .. "  ← " .. f.oldpath) or f.path
          return {
            value = f,
            ordinal = label,
            path = state.root .. "/" .. f.path,
            display = function()
              local plus = f.added < 0 and "bin" or ("+" .. f.added)
              local minus = f.deleted < 0 and "" or ("-" .. f.deleted)
              return displayer({
                { plus, "DiffAdd" },
                { minus, "DiffDelete" },
                label,
              })
            end,
          }
        end,
      }),
      sorter = conf.file_sorter({}),
      previewer = previewer,
      attach_mappings = function(prompt_bufnr)
        actions.select_default:replace(function()
          local entry = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          if not entry then
            return
          end
          local rel = entry.value.path
          local abs = state.root .. "/" .. rel
          leave_tree()
          if vim.fn.filereadable(abs) == 0 then
            info(rel .. " was deleted in this change — showing the diff instead")
            vim.cmd("DiffviewOpen " .. state.base .. " -- " .. vim.fn.fnameescape(rel))
            return
          end
          vim.cmd("edit " .. vim.fn.fnameescape(abs))
          local lnum = first_hunk_line(rel)
          pcall(vim.api.nvim_win_set_cursor, 0, { lnum, 0 })
          vim.cmd("normal! zz")
        end)
        return true
      end,
    })
    :find()
end

--- Put every hunk of every changed file into the quickfix list.
--- This is the "walk the whole pull request" list: `]q` and `[q` step through
--- each change, opening each real file at the changed line.
function M.hunks()
  if not require_active() then
    return
  end
  local gs = require("gitsigns")
  gs.setqflist("all", { open = true }, function(e)
    if e then
      err("could not build the hunk list: " .. tostring(e))
    end
  end)
end

--- Classic side-by-side diff of the whole review range, when you want it.
function M.diffview()
  if not require_active() then
    return
  end

  -- Diffview closes the windows in this tab to build its own layout, and a
  -- window holding an unsaved buffer refuses to close. Unguarded that arrives
  -- as an E37 stack trace, which says nothing useful. Name the file instead.
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_config(win).relative == "" then
      local buf = vim.api.nvim_win_get_buf(win)
      if vim.bo[buf].modified then
        local name = vim.api.nvim_buf_get_name(buf)
        err(("save first — %s has unsaved changes"):format(
          name ~= "" and vim.fn.fnamemodify(name, ":.") or "an unnamed buffer"))
        return
      end
    end
  end

  vim.cmd("DiffviewOpen " .. state.base)
end

--- Telescope picker over the open pull requests, to pick one to review.
function M.pick_pr()
  state.root = repo_root()
  if not state.root then
    err("not inside a git repository")
    return
  end
  if vim.fn.executable("gh") ~= 1 then
    err("the gh CLI is not installed")
    return
  end

  local out, gh_err = run({
    "gh", "pr", "list", "--limit", "50",
    "--json", "number,title,author,headRefName,baseRefName,isDraft",
  }, state.root)
  if not out then
    err("gh pr list failed: " .. (gh_err or "?"))
    return
  end

  local prs = vim.json.decode(out)
  if #prs == 0 then
    info("no open pull requests")
    return
  end

  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local previewers = require("telescope.previewers")
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")
  local entry_display = require("telescope.pickers.entry_display")

  local displayer = entry_display.create({
    separator = " ",
    items = { { width = 6 }, { width = 14 }, { remaining = true } },
  })

  pickers
    .new({}, {
      prompt_title = "Pull requests",
      finder = finders.new_table({
        results = prs,
        entry_maker = function(pr)
          local author = pr.author and pr.author.login or "?"
          local title = (pr.isDraft and "[draft] " or "") .. pr.title
          return {
            value = pr,
            ordinal = pr.number .. " " .. title .. " " .. author,
            display = function()
              return displayer({ { "#" .. pr.number, "Number" }, author, title })
            end,
          }
        end,
      }),
      sorter = conf.generic_sorter({}),
      previewer = previewers.new_termopen_previewer({
        get_command = function(entry)
          return { "gh", "pr", "view", tostring(entry.value.number), "--comments" }
        end,
      }),
      attach_mappings = function(prompt_bufnr)
        actions.select_default:replace(function()
          local entry = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          if entry then
            M.start_pr(entry.value.number)
          end
        end)
        return true
      end,
    })
    :find()
end

return M
