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
--- @field label string?    human label, e.g. "PR #1234"
--- @field root string?     repository toplevel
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
--- @param label string?
function M.start(base_ref, label)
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
  load_files()

  if not set_gitsigns_base(merge_base) then
    state.base = nil
    return
  end

  info(("%s — %d files changed (%s)"):format(state.label, #state.files, merge_base:sub(1, 8)))
  if #state.files > 0 then
    M.files()
  end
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

  info(("checking out PR #%d (%s)…"):format(pr.number, pr.headRefName))
  local _, co_err = run({ "gh", "pr", "checkout", tostring(pr.number) }, state.root)
  if co_err then
    err("gh pr checkout failed: " .. co_err)
    return
  end

  -- The local branch moved under any open buffer, so reload from disk.
  vim.cmd("silent! checktime")

  M.start("origin/" .. pr.baseRefName, ("PR #%d %s"):format(pr.number, pr.title))
end

--- End the review and send gitsigns back to diffing against the index.
function M.stop()
  if not state.base then
    info("no review active")
    return
  end
  set_gitsigns_base(nil)
  local label = state.label
  state = { files = {} }
  info("ended review of " .. tostring(label))
end

--- Print what is being reviewed.
function M.status()
  if not state.base then
    info("no review active")
    return
  end
  info(("%s\nbase %s\n%d files changed"):format(state.label, state.base:sub(1, 12), #state.files))
end

--- @return Review.State
function M.state()
  return state
end

-- ------------------------------------------------------------- navigation --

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
