" Disable unused providers
let g:loaded_perl_provider = 0
let g:loaded_ruby_provider = 0

:set number
:set relativenumber
:set nowrap
:set autoindent
:set tabstop=4
:set shiftwidth=4
:set smarttab
:set softtabstop=4
:set mouse=a

" Auto-reload files when changed on disk (e.g. another shell or another nvim
" session writes the same file). `autoread` only takes effect when an event
" triggers `:checktime`, so we wire it to focus, buffer-enter, and idle-cursor.
:set autoread
augroup auto_reload_on_external_change
  autocmd!
  autocmd FocusGained,BufEnter,CursorHold,CursorHoldI * silent! checktime
  " Notify (briefly) when the buffer was reloaded from disk
  autocmd FileChangedShellPost * echohl WarningMsg
        \ | echo "File reloaded — disk version is newer"
        \ | echohl None
augroup END

" Treesitter-based folding: collapse functions/classes/blocks to signatures.
" Files open with all folds expanded; use zM/zR/zo/zc to navigate.
:set foldmethod=expr
:set foldexpr=nvim_treesitter#foldexpr()
:set foldlevelstart=99
:set nofoldenable


call plug#begin()

Plug 'http://github.com/tpope/vim-surround' " Surrounding ysw)
Plug 'https://github.com/preservim/nerdtree' " NerdTree
Plug 'https://github.com/vim-airline/vim-airline' " Status bar
Plug 'https://github.com/neoclide/coc.nvim', {'branch': 'release'}  " Auto Completion (use release branch — pre-built, stable)
Plug 'https://github.com/ap/vim-css-color' " CSS Color Preview
Plug 'https://github.com/rafi/awesome-vim-colorschemes' " Retro Scheme
Plug 'https://github.com/ryanoasis/vim-devicons' " Developer Icons
Plug 'https://github.com/nvim-tree/nvim-web-devicons' " Icons for lua plugins (diffview, telescope)
Plug 'https://github.com/github/copilot.vim' " Github Copilot
Plug 'https://github.com/folke/which-key.nvim' " Which Key
Plug 'https://github.com/iamcco/markdown-preview.nvim', { 'do': 'cd app && npx --yes yarn install' } " Markdown Preview
Plug 'https://github.com/MeanderingProgrammer/render-markdown.nvim' " Markdown Renderer
Plug 'norcalli/nvim-colorizer.lua' " Colorizer
Plug 'themaxmarchuk/tailwindcss-colors.nvim' " Tailwind CSS Colors
Plug 'https://github.com/tailwindlabs/tailwindcss-intellisense' " Tailwind CSS IntelliSense
Plug 'neovim/nvim-lspconfig'
Plug 'kabouzeid/nvim-lspinstall'
Plug 'MunifTanjim/nui.nvim' " Dependency for noicevim
Plug 'nvim-treesitter/nvim-treesitter', {'do': ':TSUpdate'}
Plug 'https://github.com/rcarriga/nvim-notify' " Notifications
Plug 'https://github.com/folke/noice.nvim' " Noice Vim
Plug 'nvim-lua/plenary.nvim' " Required dependency for leetcode.nvim
Plug 'nvim-telescope/telescope.nvim' " Required for leetcode.nvim picker
Plug 'https://github.com/kawre/leetcode.nvim' " Leetcode
Plug 'https://github.com/mrcjkb/haskell-tools.nvim' " haskell
Plug 'https://github.com/folke/flash.nvim' " Flash - rapid navigation
Plug 'https://github.com/lewis6991/gitsigns.nvim' " Git signs in gutter + blame
Plug 'https://github.com/sindrets/diffview.nvim' " Side-by-side diff viewer
Plug 'https://github.com/3rd/image.nvim' " Real pixels via Kitty graphics protocol
Plug 'https://github.com/stevearc/aerial.nvim' " Symbol outline / progressive code structure
Plug 'https://github.com/catppuccin/nvim', { 'as': 'catppuccin' } " Catppuccin theme
Plug 'ziglang/zig.vim' " Zig syntax, indentation, and formatting
Plug 'https://github.com/karb94/neoscroll.nvim' " Smooth scrolling
Plug 'https://github.com/sphamba/smear-cursor.nvim' " Animated cursor trail

call plug#end()

lua << EOF
require("nvim-treesitter.configs").setup({
  highlight = {
    enable = true,
  },
  -- A missing parser silently disables treesitter folding AND aerial's
  -- symbol outline, which is what breaks the `{` / `}` symbol jumps.
  -- auto_install grabs a parser the first time you open that filetype.
  auto_install = true,
  ensure_installed = {
    "tsx", "typescript", "javascript", "python", "lua", "vim", "vimdoc",
    "json", "yaml", "toml", "html", "css", "scss", "markdown",
    "markdown_inline", "bash", "regex", "comment", "sql", "prisma",
    "dockerfile", "go", "rust",
  },
})

-- render-markdown.nvim setup (in-buffer rendered Markdown)
require("render-markdown").setup({
  heading = {
    enabled = true,
    sign = true,
    position = "overlay",
    icons = { "󰲡 ", "󰲣 ", "󰲥 ", "󰲧 ", "󰲩 ", "󰲫 " },
  },
  code = {
    enabled = true,
    sign = false,
    style = "full",
  },
  bullet = {
    enabled = true,
  },
  checkbox = {
    enabled = true,
  },
  pipe_table = {
    enabled = true,
    style = "full",
  },
})
EOF


let g:NERDTreeDirArrowExpandable="+"
let g:NERDTreeDirArrowCollapsible="~"
let g:NERDTreeShowHidden=1

" Deep trees. An app-router path is ~14 folders deep, and every level costs
" two columns of indent, so a 31-column pane leaves about ten characters for
" the name. Two settings and three keys fix that:
"
"   C   make the folder under the cursor the top of the tree. All the indent
"       above it goes away. This is the real answer to a deep path.
"   u   go back up one root.   U  same, but keep the folder you were in open.
"   CD  put the root back at the working directory.
"   A   zoom the tree to the full window. Press again to shrink it back.
"
" Single-child folders already cascade onto one line (mark/[submissionId]/),
" which is why the chain is shorter than the path.
let g:NERDTreeWinSize=40
let g:NERDTreeMinimalUI=1

" Auto start NERD tree when opening a directory
autocmd VimEnter * if argc() == 1 && isdirectory(argv()[0]) && !exists("s:std_in") | exe 'NERDTree' argv()[0] | wincmd p | ene | wincmd p | endif

autocmd FileType json syntax match Comment +\/\/.\+$+

nnoremap <SPACE> <Nop>
let mapleader=" "

let g:NERDTreeChDirMode = 0

" <leader>e flips the focus. In a file it jumps to the tree. In the tree it
" jumps back to the file you came from. One key, both directions.
"
" `wincmd p` goes to the previous window, which is the one you were in last.
" That is not always safe. It can be 0 when there is no previous window, and it
" can point at the tree itself after a split. In those cases use `wincmd l`
" instead: the tree sits on the left, so the file is always to its right.
function! s:NERDTreeFlipFocus() abort
  if &filetype !=# 'nerdtree'
    NERDTreeFocus
    return
  endif

  let l:prev = winnr('#')
  if l:prev > 0 && l:prev != winnr() && getwinvar(l:prev, '&filetype') !=# 'nerdtree'
    wincmd p
  else
    wincmd l
  endif
endfunction

nnoremap <silent> <leader>e :call <SID>NERDTreeFlipFocus()<CR>
nnoremap <silent> <leader>t :NERDTreeToggle<CR>

" ---------------------------------------------------------------------------
" NERDTree: hide the test files
"
" Tests sit next to the code they test, so a folder of 6 files reads as 12.
" <leader>T hides them. Press it again to get them back.
"
" NERDTree asks every registered path filter about each path and hides the
" ones that answer 1. The filter answers 0 until <leader>T turns it on, so a
" normal tree is untouched.
"
" The try/catch matters: this runs inside NERDTree's render loop, and an error
" thrown here would break drawing the tree, not just the filter.
" ---------------------------------------------------------------------------
let g:TestFilesHidden = 0

" A file is a test when its own name says so. The separator before "test" or
" "spec" stops this from hiding a file like latest.ts.
let g:TestFilePatterns = [
      \ '[._-]test\.[A-Za-z]\+$',
      \ '[._-]spec\.[A-Za-z]\+$',
      \ '^test_.\+\.py$',
      \ '^conftest\.py$',
      \ ]

" A whole folder of tests goes too, with everything under it.
let g:TestDirNames = ['__tests__', '__snapshots__', '__mocks__', 'tests', 'test']

function! TestFilesNERDTreeFilter(params) abort
  if !g:TestFilesHidden
    return 0
  endif
  try
    let l:path = a:params.path
    let l:name = l:path.getLastPathComponent(0)
    if l:path.isDirectory
      return index(g:TestDirNames, l:name) >= 0 ? 1 : 0
    endif
    for l:pattern in g:TestFilePatterns
      if l:name =~# l:pattern
        return 1
      endif
    endfor
    return 0
  catch
    return 0
  endtry
endfunction

" Register on VimEnter, not here. Vim sources plugin/ scripts AFTER the vimrc,
" so NERDTreeAddPathFilter() does not exist yet at this point in the file.
augroup TestFilesNERDTreeFilterSetup
  autocmd!
  autocmd VimEnter * if exists('*NERDTreeAddPathFilter') |
        \ call NERDTreeAddPathFilter('TestFilesNERDTreeFilter') | endif
augroup END

function! s:TestFilesToggle() abort
  let g:TestFilesHidden = !g:TestFilesHidden
  " A no-op when the tree is closed, and it keeps the cursor where it was.
  silent! NERDTreeRefreshRoot
  echo g:TestFilesHidden ? 'tree: test files hidden' : 'tree: all files'
endfunction

nnoremap <silent> <leader>T :call <SID>TestFilesToggle()<CR>

function! s:IsRealFileBuffer() abort
  return &buftype ==# '' && expand('%:p') !=# '' && filereadable(expand('%:p'))
endfunction

function! s:NERDTreeIsVisible() abort
  return exists('t:NERDTreeBufName') && bufwinnr(t:NERDTreeBufName) != -1
endfunction

function! s:SyncNERDTreeToCurrentFile() abort
  if &filetype ==# 'nerdtree' || !<SID>IsRealFileBuffer() || !<SID>NERDTreeIsVisible()
    return
  endif

  let l:current_win = win_getid()
  silent! NERDTreeFind
  call win_gotoid(l:current_win)
endfunction

augroup nerdtree_sync_current_file
  autocmd!
  autocmd BufEnter * call <SID>SyncNERDTreeToCurrentFile()
augroup END

" If we're in NERDTree, jump to the previous window before running Telescope
function! s:GoPrevIfNERDTree() abort
  if &filetype ==# 'nerdtree'
    wincmd p
  endif
endfunction

" image.nvim — real-pixel image rendering via Kitty graphics protocol.
" Uses the magick CLI processor so we don't need the `magick` luarock.
lua << EOF
local ok_image, image = pcall(require, "image")
if ok_image then
  image.setup({
    backend = "kitty",
    processor = "magick_cli",
    integrations = {},  -- Skip auto-render in markdown/neorg/etc.
    max_width = nil,
    max_height = nil,
    max_width_window_percentage = nil,
    max_height_window_percentage = 100,
    window_overlap_clear_enabled = true,
    editor_only_render_when_focused = false,
    -- Auto-hijack on :edit for these extensions. We deliberately omit *.pdf
    -- because image.nvim's magick_cli processor mishandles multi-page PDFs
    -- (ImageMagick splits the output into page-N files, breaking the
    -- expected single-output-path contract). PDFs are pre-converted to PNG
    -- in view_image_in_nvim() instead.
    hijack_file_patterns = {
      "*.png", "*.jpg", "*.jpeg", "*.gif", "*.webp", "*.avif",
      "*.bmp", "*.tiff", "*.tif",
    },
  })
end

-- Open an image or PDF in the current window. Image.nvim's BufWinEnter
-- hijack autocmd (configured above) detects the file extension and renders
-- it inline with Kitty graphics protocol. Press `q` to return to the
-- previous buffer.
--
-- PDFs are pre-rasterised with pdftoppm to a temp PNG because image.nvim's
-- magick_cli processor breaks on multi-page PDFs (ImageMagick splits the
-- output into page-N suffixed files, leaving the expected output path empty).
_G.view_image_in_nvim = function(path)
  if not path or path == "" then return end
  if vim.bo.filetype == "nerdtree" then
    vim.cmd("wincmd p")
  end

  local ext = vim.fn.fnamemodify(path, ":e"):lower()
  if ext == "pdf" then
    local prefix = vim.fn.tempname()
    vim.fn.system({ "pdftoppm", "-f", "1", "-l", "1", "-r", "200", "-png", path, prefix })
    if vim.v.shell_error ~= 0 then
      vim.notify("pdftoppm failed for " .. path, vim.log.levels.ERROR)
      return
    end
    local png = prefix .. "-1.png"
    if vim.fn.filereadable(png) == 0 then
      vim.notify("pdftoppm produced no output for " .. path, vim.log.levels.ERROR)
      return
    end
    path = png
  end

  vim.cmd("edit " .. vim.fn.fnameescape(path))

  local buf = vim.api.nvim_get_current_buf()
  vim.keymap.set("n", "q", function()
    local alt = vim.fn.bufnr("#")
    if alt > 0 and vim.api.nvim_buf_is_valid(alt) then
      vim.api.nvim_set_current_buf(alt)
    else
      vim.cmd("enew")
    end
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
  end, { buffer = buf, nowait = true })
end
EOF

" Kitty-graphics image/PDF previewer for Telescope.
" Falls back to `bat` for non-image, non-PDF files so text previews still work.
lua << EOF
local previewers = require("telescope.previewers")
local actions = require("telescope.actions")
local action_state = require("telescope.actions.state")

local MEDIA_EXTS = {
  png=true, jpg=true, jpeg=true, gif=true, webp=true, bmp=true,
  tiff=true, tif=true, ico=true, svg=true, heic=true, avif=true, pdf=true,
}

-- Attach this to a picker's `attach_mappings` so <CR> on a media file opens
-- it externally (macOS Preview / default app) instead of loading bytes into nvim.
_G.media_attach_mappings = function(prompt_bufnr, map)
  local function smart_open()
    local entry = action_state.get_selected_entry()
    if entry then
      local path = entry.path or entry.filename or entry.value
      local ext = path and vim.fn.fnamemodify(path, ":e"):lower()
      if ext and MEDIA_EXTS[ext] then
        actions.close(prompt_bufnr)
        _G.view_image_in_nvim(path)
        return
      end
    end
    actions.select_default(prompt_bufnr)
  end
  map({ "i", "n" }, "<CR>", smart_open)
  return true
end

local IMAGE_EXTS = {
  png = true, jpg = true, jpeg = true, gif = true, webp = true,
  bmp = true, tiff = true, tif = true, ico = true, svg = true,
  heic = true, avif = true,
}

_G.kitty_media_previewer = previewers.new_termopen_previewer({
  get_command = function(entry, status)
    local path = entry.path or entry.filename or entry.value
    if not path or path == "" then return { "echo", "" } end
    local ext = vim.fn.fnamemodify(path, ":e"):lower()

    -- Pull preview-window dimensions directly from Neovim instead of relying on
    -- $COLUMNS / $LINES / tput inside the nested PTY (those are flaky).
    local pwin = status and status.preview_win
    local cols = (pwin and vim.api.nvim_win_is_valid(pwin)) and vim.api.nvim_win_get_width(pwin) or 80
    local rows = (pwin and vim.api.nvim_win_is_valid(pwin)) and vim.api.nvim_win_get_height(pwin) or 24
    -- Leave 1 row of headroom so the "[Process exited 0]" banner doesn't clip the image.
    rows = math.max(rows - 1, 1)

    -- Dense symbol set + corrected font-ratio for Kitty's ~1:2 cell aspect.
    -- sextant/octant symbols give 2x3 / 2x4 sub-cell resolution.
    local CHAFA = "chafa --format=symbols --symbols=block+sextant+wedge+space-wide-inverted "
               .. "--colors=truecolor --dither=diffusion --font-ratio=0.5"

    if ext == "pdf" then
      local cmd = string.format(
        [[tmp=$(mktemp -t tspdf) && pdftoppm -f 1 -l 1 -r 200 -png %s "$tmp" >/dev/null 2>&1 && %s --size=%dx%d "$tmp-1.png"; rm -f "$tmp-1.png"]],
        vim.fn.shellescape(path), CHAFA, cols, rows
      )
      return { "sh", "-c", cmd }
    elseif IMAGE_EXTS[ext] then
      local cmd = string.format(
        [[%s --size=%dx%d %s]],
        CHAFA, cols, rows, vim.fn.shellescape(path)
      )
      return { "sh", "-c", cmd }
    else
      -- Plain text fallback. Use bat if present, else cat.
      if vim.fn.executable("bat") == 1 then
        return { "bat", "--style=plain", "--color=always", "--paging=never", path }
      end
      return { "cat", path }
    end
  end,
})
EOF

function! s:TelescopeSmartFiles() abort
  call <SID>GoPrevIfNERDTree()
  lua << EOF
local pickers = require("telescope.pickers")
local finders = require("telescope.finders")
local conf = require("telescope.config").values
local entry_display = require("telescope.pickers.entry_display")

-- Get recent files (existing files only)
local recent = {}
local seen = {}
for _, file in ipairs(vim.v.oldfiles) do
  if vim.fn.filereadable(file) == 1 and not seen[file] then
    seen[file] = true
    table.insert(recent, {path = file, recent = true})
    if #recent >= 15 then break end
  end
end

-- Run find_files and get results, then merge
local Job = require("plenary.job")
local all_files = {}

Job:new({
  command = "fd",
  args = {"--type", "f", "--hidden", "--follow", "--exclude", ".git"},
  cwd = vim.fn.getcwd(),
  on_exit = function(j, return_val)
    all_files = j:result()
  end,
}):sync(1000)

-- Merge: recent first, then remaining files
for _, file in ipairs(all_files) do
  if not seen[file] then
    table.insert(recent, {path = file, recent = false})
  end
end

-- Create picker with merged results
pickers.new({}, {
  prompt_title = "Smart Files (Recent → All)",
  finder = finders.new_table({
    results = recent,
    entry_maker = function(entry)
      local displayer = entry_display.create({
        separator = " ",
        items = {
          { width = 2 },
          { remaining = true },
        },
      })
      return {
        value = entry.path,
        display = function()
          local icon = entry.recent and "★ " or "  "
          return displayer({ icon, vim.fn.fnamemodify(entry.path, ":~:.") })
        end,
        ordinal = entry.path,
        filename = entry.path,
        path = entry.path,
      }
    end,
  }),
  sorter = conf.file_sorter({}),
  previewer = _G.kitty_media_previewer,
  attach_mappings = _G.media_attach_mappings,
}):find()
EOF
endfunction

function! s:TelescopeFindFiles() abort
  call <SID>GoPrevIfNERDTree()
  lua require('telescope.builtin').find_files({
    cwd = vim.fn.getcwd(),
    previewer = _G.kitty_media_previewer,
    attach_mappings = _G.media_attach_mappings,
  })
endfunction

function! s:TelescopeRecentFiles() abort
  call <SID>GoPrevIfNERDTree()
  lua require('telescope.builtin').oldfiles({
    prompt_title = 'Recent Files',
    cwd_only = false,
    sort_mru = true,
    sort_lastused = true,
    previewer = _G.kitty_media_previewer,
    attach_mappings = _G.media_attach_mappings,
  })
endfunction

function! s:TelescopeLiveGrep() abort
  call <SID>GoPrevIfNERDTree()
  lua require('telescope.builtin').live_grep({ cwd = vim.fn.getcwd() })
endfunction

nnoremap <silent> <leader>ff :call <SID>TelescopeSmartFiles()<CR>
nnoremap <silent> <leader>fr :call <SID>TelescopeRecentFiles()<CR>
nnoremap <silent> <leader>fF :call <SID>TelescopeFindFiles()<CR>
nnoremap <silent> <leader>fg :call <SID>TelescopeLiveGrep()<CR>

" Git lives under <leader>r now. Diffview is still there as :DiffviewOpen and
" as <leader>rd, and Telescope's git pickers as :Telescope git_status etc.

:set completeopt-=preview " For No Previews

:set clipboard+=unnamedplus

" Catppuccin Mocha (loaded after plug#end so the colorscheme is available)
silent! lua require("catppuccin").setup({
\   flavour = "mocha",
\   transparent_background = true,
\   integrations = {
\     cmp = true, gitsigns = true, nvimtree = false, treesitter = true,
\     telescope = { enabled = true }, which_key = true, flash = true,
\     aerial = true, mason = false, native_lsp = { enabled = true },
\     notify = true, noice = false, render_markdown = true, leap = false,
\   },
\ })
silent! colorscheme catppuccin-mocha

hi Normal guibg=NONE ctermbg=NONE

" Some servers have issues with backup files, see #649
set nobackup
set nowritebackup

" Having longer updatetime (default is 4000 ms = 4s) leads to noticeable
" delays and poor user experience
set updatetime=300

" Always show the signcolumn, otherwise it would shift the text each time
" diagnostics appear/become resolved
set signcolumn=yes

" Use tab for trigger completion with characters ahead and navigate
" NOTE: There's always complete item selected by default, you may want to enable
" no select by `"suggest.noselect": true` in your configuration file
" NOTE: Use command ':verbose imap <tab>' to make sure tab is not mapped by
" other plugin before putting this into your config
inoremap <silent><expr> <TAB>
      \ coc#pum#visible() ? coc#pum#next(1) :
      \ CheckBackspace() ? "\<Tab>" :
      \ coc#refresh()
inoremap <expr><S-TAB> coc#pum#visible() ? coc#pum#prev(1) : "\<C-h>"

" Make <CR> to accept selected completion item or notify coc.nvim to format
" <C-g>u breaks current undo, please make your own choice
inoremap <silent><expr> <CR> coc#pum#visible() ? coc#pum#confirm()
                              \: "\<C-g>u\<CR>\<c-r>=coc#on_enter()\<CR>"

function! CheckBackspace() abort
  let col = col('.') - 1
  return !col || getline('.')[col - 1]  =~# '\s'
endfunction

" Use <c-space> to trigger completion
if has('nvim')
  inoremap <silent><expr> <c-space> coc#refresh()
else
  inoremap <silent><expr> <c-@> coc#refresh()
endif

" Use `[g` and `]g` to navigate diagnostics
" Use `:CocDiagnostics` to get all diagnostics of current buffer in location list
nmap <silent> [g <Plug>(coc-diagnostic-prev)
nmap <silent> ]g <Plug>(coc-diagnostic-next)

" GoTo code navigation
nmap <silent> gd <Plug>(coc-definition)
nmap <silent> gy <Plug>(coc-type-definition)
nmap <silent> gi <Plug>(coc-implementation)
nmap <silent> gr <Plug>(coc-references)

" Use K to show documentation in preview window
nnoremap <silent> K :call ShowDocumentation()<CR>

function! ShowDocumentation()
  if CocAction('hasProvider', 'hover')
    call CocActionAsync('doHover')
  else
    call feedkeys('K', 'in')
  endif
endfunction

" Prettier is :CocCommand prettier.formatFile. Leetcode is :Leet.

" lua require("noice").setup()
lua require("which-key").setup()

" Which-key descriptions: press the prefix, wait, see the menu.
"   <leader>      → all your leader mappings
"   z             → folds & scrolling
"   g             → goto / coc navigation
"   ]   [         → next/prev (diagnostics, hunks, folds, symbols)
lua << EOF
local wk = require("which-key")
wk.add({
  -- Folds (z-prefix)
  { "z",  group = "fold/scroll" },
  { "zM", desc = "Close ALL folds (collapse to signatures)" },
  { "zR", desc = "Open ALL folds" },
  { "za", desc = "Toggle fold under cursor" },
  { "zo", desc = "Open fold under cursor" },
  { "zc", desc = "Close fold under cursor" },
  { "zA", desc = "Toggle fold recursively" },
  { "zO", desc = "Open fold recursively" },
  { "zC", desc = "Close fold recursively" },
  { "zj", desc = "Jump to next fold" },
  { "zk", desc = "Jump to previous fold" },
  { "zz", desc = "Center current line on screen" },
  { "zt", desc = "Scroll current line to top" },
  { "zb", desc = "Scroll current line to bottom" },

  -- Goto (CoC)
  { "g",  group = "goto" },
  { "gd", desc = "Goto definition" },
  { "gy", desc = "Goto type definition" },
  { "gi", desc = "Goto implementation" },
  { "gr", desc = "Goto references" },

  -- Next / previous
  { "]",  group = "next" },
  { "[",  group = "previous" },
  { "]g", desc = "Next diagnostic" },
  { "[g", desc = "Previous diagnostic" },
  { "]c", desc = "Next git hunk" },
  { "[c", desc = "Previous git hunk" },


  -- Leader groups
  { "<leader>f", group = "find (telescope)" },

  -- Individual leader mappings
  { "<leader>s",  desc = "Flash: jump to any word on screen" },
  { "<leader>fs", desc = "Find symbols (aerial)" },
  { "<leader>e",  desc = "NERDTree: focus, or back to the file" },
  { "<leader>t",  desc = "NERDTree: toggle" },
  { "<leader>T",  desc = "NERDTree: hide the test files (toggle)" },
})
EOF

" NERDTree: name its own keys inside the tree buffer, so <leader>? lists them
" with a description instead of a bare letter.
lua << EOF
vim.api.nvim_create_autocmd("FileType", {
  pattern = "nerdtree",
  callback = function(args)
    local ok, wk = pcall(require, "which-key")
    if not ok then
      return
    end
    wk.add({
      buffer = args.buf,
      { "C", desc = "Root: make this folder the top of the tree" },
      { "u", desc = "Root: up one folder" },
      { "U", desc = "Root: up one folder, keep this one open" },
      { "CD", desc = "Root: back to the working directory" },
      { "A", desc = "Zoom the tree to full width (press again to shrink)" },
      { "p", desc = "Go to the parent folder" },
      { "P", desc = "Go to the root" },
      { "x", desc = "Close this folder" },
      { "X", desc = "Close everything under this folder" },
      { "R", desc = "Refresh the tree" },
      { "I", desc = "Show or hide dotfiles" },
    })
  end,
})
EOF

" Gitsigns configuration
lua << EOF
require("gitsigns").setup({
  signs = {
    add = { text = "+" },
    change = { text = "~" },
    delete = { text = "_" },
    topdelete = { text = "‾" },
    changedelete = { text = "~" },
  },
  current_line_blame = true,  -- Show inline git blame
  current_line_blame_opts = {
    delay = 200,
    virt_text_pos = "eol",
  },
  on_attach = function(bufnr)
    local gs = package.loaded.gitsigns
    
    -- Navigation
    vim.keymap.set("n", "]c", gs.next_hunk, { buffer = bufnr, desc = "Next hunk" })
    vim.keymap.set("n", "[c", gs.prev_hunk, { buffer = bufnr, desc = "Previous hunk" })
    
    -- The old <leader>h* actions are gone. :Gitsigns stage_hunk, reset_hunk,
    -- preview_hunk, blame_line and diffthis still work by name.
  end,
})

-- Diffview setup
require("diffview").setup({
  use_icons = true,
})
EOF

" Flash.nvim configuration
lua << EOF
require("flash").setup({
  modes = {
    search = {
      enabled = true,  -- Enable labeled search navigation
    },
    char = {
      enabled = true,
      config = function(opts)
        opts.autohide = true
      end,
    },
  },
})
EOF

" Flash keymaps (using lua functions since <Plug> can be unreliable)
"   <leader>s      type chars, pick a label, jump there
"
" Bare s and S are left alone: they are vim's substitute-character and
" substitute-line. Flash used to take both.
"
" One key is enough. Flash searches forward but wraps (search.wrap defaults to
" true) and reads every open window (search.multi_window), so a match above the
" cursor gets a label too. No continue = true here: that reuses the last
" search, which left the previous word sitting in the prompt.
"
" This has to be a lua callback, not `:lua require("flash").jump()<CR>`.
" Flash decides "this is a repeat" by watching every key for a `.` (that is how
" the `.` command repeats a jump). A string right-hand side is fed back as
" keys, and `require("flash")` contains a dot, so the mapping told flash it was
" repeating itself and flash handed back the previous search. Flash clears the
" flag on the next tick, but the jump runs first, inside the same keypress.
lua << EOF
vim.keymap.set("n", "<leader>s", function()
  require("flash").jump()
end, { silent = true, desc = "Flash: jump to any word on screen" })
EOF


" Leetcode.nvim configuration
lua << EOF
require("leetcode").setup({
    lang = "python3",
})
EOF

" Aerial: symbol outline / progressive disclosure of code structure.
" <leader>o     toggle the outline pane (right side)
" <leader>O     fuzzy-pick a symbol via Telescope
" {  }          jump to prev/next symbol (works in all buffers when aerial is loaded)
lua << EOF
require("aerial").setup({
  backends = { "treesitter", "lsp", "markdown", "man" },
  layout = {
    default_direction = "right",
    placement = "edge",
    min_width = 30,
  },
  attach_mode = "global",       -- one outline tracks the active window
  show_guides = true,
  filter_kind = false,           -- show every symbol kind (functions, branches, etc.)
  highlight_on_hover = true,
  autojump = true,
  on_attach = function(bufnr)
    vim.keymap.set("n", "{", "<cmd>AerialPrev<CR>", { buffer = bufnr, desc = "Aerial prev symbol" })
    vim.keymap.set("n", "}", "<cmd>AerialNext<CR>", { buffer = bufnr, desc = "Aerial next symbol" })
  end,
})

-- Telescope integration: <leader>O fuzzy-finds symbols across the file.
pcall(function() require("telescope").load_extension("aerial") end)

-- Aerial ships one tree-sitter query per language, and a query names node types.
-- When the parser you have installed does not know a node the query names, the
-- WHOLE query is rejected and nvim throws a stack trace the moment you open such
-- a file. Two installed parsers drift today: the sql query wants create_policy,
-- the swift query wants init_declaration. Neither node exists in these parsers.
--
-- Losing a whole outline over one bad line is too blunt, and copying the query
-- into this repo goes stale the next time aerial updates. So parse the query,
-- and when one pattern is rejected, blank out that pattern and parse again. The
-- error text carries the line number, so nothing is hard-coded per language.
-- Blanking rather than deleting keeps every later line number true to the file.
do
  local helpers_ok, helpers = pcall(require, "aerial.backends.treesitter.helpers")
  if helpers_ok then
    local repaired_cache = {}
    local MAX_DROPS = 20

    --- The line range of the pattern that holds `lnum`. Patterns in these files
    --- start at column 0 and are separated by blank lines.
    --- @return integer first, integer last
    local function pattern_range(lines, lnum)
      local first, last = lnum, lnum
      while first > 1 and lines[first - 1]:match("%S") do
        first = first - 1
      end
      while last < #lines and lines[last + 1]:match("%S") do
        last = last + 1
      end
      return first, last
    end

    --- The aerial query for `lang` with every rejected pattern removed.
    --- nil when nothing parses.
    local function repair(lang)
      local files = vim.treesitter.query.get_files(lang, "aerial")
      if #files == 0 then
        return nil
      end

      local lines = {}
      for _, f in ipairs(files) do
        vim.list_extend(lines, vim.fn.readfile(f))
      end

      local seen, dropped = {}, 0
      for _ = 1, MAX_DROPS do
        local ok, res = pcall(vim.treesitter.query.parse, lang, table.concat(lines, "\n"))
        if ok then
          if dropped > 0 then
            vim.notify(
              ("aerial: the %s query is ahead of your parser; dropped %d pattern(s)")
                :format(lang, dropped),
              vim.log.levels.WARN
            )
          end
          return res
        end

        -- Every tree-sitter query error reads "... at <line>:<col>. ...".
        local lnum = tonumber(tostring(res):match("at (%d+):%d+"))
        if not lnum or not lines[lnum] or seen[lnum] then
          return nil -- not a pattern we can name, or we already tried it
        end
        seen[lnum] = true

        local first, last = pattern_range(lines, lnum)
        for i = first, last do
          lines[i] = ""
        end
        dropped = dropped + 1
      end
      return nil
    end

    local get_query = helpers.get_query
    helpers.get_query = function(lang)
      local ok, q = pcall(get_query, lang)
      if ok then
        return q
      end
      if repaired_cache[lang] == nil then
        repaired_cache[lang] = repair(lang) or false
      end
      return repaired_cache[lang] or nil
    end
  end
end
EOF

" The outline pane is :AerialToggle. The symbol jumps { and } need no key.
nnoremap <silent> <leader>fs :Telescope aerial<CR>


" Neoscroll: animate <C-u>/<C-d>/<C-b>/<C-f>/<C-e>/<C-y> and zt/zz/zb.
" Nothing to learn — the same keys just glide instead of jumping.
lua << EOF
local ok_neoscroll, neoscroll = pcall(require, "neoscroll")
if ok_neoscroll then
neoscroll.setup({
  mappings = {
    "<C-u>", "<C-d>", "<C-b>", "<C-f>",
    "<C-y>", "<C-e>", "zt", "zz", "zb",
  },
  hide_cursor = true,          -- hide the real cursor mid-scroll
  stop_eof = true,             -- stop at the last line, no overscroll
  respect_scrolloff = false,
  cursor_scrolls_alone = true, -- keep moving the cursor when the window cannot scroll
  duration_multiplier = 0.6,   -- lower = snappier
  easing = "quadratic",
  performance_mode = false,
})
end
EOF

" Smear-cursor: draw a trail behind the cursor when it jumps.
" `transparent_bg_fallback_color` is needed because catppuccin runs with
" transparent_background, so the plugin cannot read a real background colour.
lua << EOF
local ok_smear, smear = pcall(require, "smear_cursor")
if ok_smear then
smear.setup({
  smear_between_buffers = true,
  smear_between_neighbor_lines = true,
  scroll_buffer_space = true,
  legacy_computing_symbols_support = false, -- set true only if your font has them
  smear_insert_mode = true,
  transparent_bg_fallback_color = "#1e1e2e", -- catppuccin mocha base
  stiffness = 0.8,
  trailing_stiffness = 0.5,
  trailing_exponent = 0,
  distance_stop_animating = 0.5,
})
end
EOF

" ---------------------------------------------------------------------------
" PR review inside the whole project (lua/review.lua)
"
" GitHub shows a diff. This shows the repository with the diff painted on it.
" It works by pointing gitsigns' diff base at the pull request's merge base,
" so every buffer you open shows that PR's changes in the gutter.
"
"   <leader>rp   pick an open PR, check it out, start reviewing
"   <leader>rr   review this branch against a ref (default origin/staging)
"   <leader>rf   changed files in this review (Telescope, delta preview)
"   <leader>rh   every hunk of every file -> quickfix
"   <leader>rd   side-by-side Diffview of the whole range
"   <leader>rt   NERDTree shows only the changed files. Press it again
"                for the normal tree. Nothing else about the window moves.
"   <leader>rs   what am I reviewing?
"   <leader>rq   stop reviewing. gitsigns goes back to the index, and
"                <leader>rp puts you back on the branch you started from.
"                :ReviewEnd! stops but stays on the PR branch.
"
"   <leader>d    toggle the full diff paint on the file you are reading:
"                deleted lines, the old text of a changed line, and the words
"                inside it that differ. This is the part GitHub shows that a
"                gutter sign cannot.
"
"   <C-j> <C-k>  next / previous changed FILE. One press per file.
"
"   <C-n> <C-p>  next / previous change ANYWHERE in the PR.
"                One key, not two: when this file has no further change it
"                walks on to the next changed file by itself, and wraps.
"
" Still there if you want them, but you no longer need to remember them:
"   ]c  [c       next / previous hunk, this file only
"   ]q  [q       next / previous quickfix entry
" ---------------------------------------------------------------------------
command! -nargs=1 ReviewPR lua require("review").start_pr(<q-args>)
command! -nargs=? Review lua require("review").start(<q-args> == "" and "origin/staging" or <q-args>)
command! -bang ReviewEnd lua require("review").stop({ keep = "<bang>" == "!" })
command! ReviewStatus lua require("review").status()
command! ReviewFiles lua require("review").files()
command! ReviewHunks lua require("review").hunks()

nnoremap <silent> <leader>rp :lua require("review").pick_pr()<CR>
nnoremap <silent> <leader>rf :lua require("review").files()<CR>
nnoremap <silent> <leader>rh :lua require("review").hunks()<CR>
nnoremap <silent> <leader>rd :lua require("review").diffview()<CR>

" NERDTree, narrowed to the pull request.
"
" NERDTree asks every registered filter about each path and hides the ones that
" answer yes. review.lua owns the list of changed files; this is the bridge to
" it. The filter is inert until <leader>rt turns it on, so a normal NERDTree is
" untouched when no review is running.
"
" The try/catch matters: this runs inside NERDTree's render loop, and an error
" thrown here would break drawing the tree, not just the filter.
function! ReviewNERDTreeFilter(params) abort
  try
    return luaeval('require("review").tree_hides(_A)', a:params.path.str()) ? 1 : 0
  catch
    return 0
  endtry
endfunction

" Register on VimEnter, not here. Vim sources plugin/ scripts AFTER the vimrc,
" so NERDTreeAddPathFilter() does not exist yet at this point in the file.
augroup ReviewNERDTreeFilterSetup
  autocmd!
  autocmd VimEnter * if exists('*NERDTreeAddPathFilter') |
        \ call NERDTreeAddPathFilter('ReviewNERDTreeFilter') | endif
augroup END

nnoremap <silent> <leader>rt :lua require("review").tree_toggle()<CR>
nnoremap <silent> <leader>rs :lua require("review").status()<CR>
nnoremap <silent> <leader>rq :lua require("review").stop()<CR>
nnoremap <leader>rr :Review origin/staging

" One key for "next change", wherever it is. Falls through to the built-in
" line motion when no review is running, so nothing is lost.
nnoremap <silent> <C-n> <Cmd>lua if not require("review").next_change() then vim.cmd("normal! j") end<CR>
nnoremap <silent> <C-p> <Cmd>lua if not require("review").prev_change() then vim.cmd("normal! k") end<CR>
nnoremap <silent> <leader>rn <Cmd>lua require("review").next_change()<CR>
nnoremap <silent> <leader>rN <Cmd>lua require("review").prev_change()<CR>

" One file per press, not one hunk per press. On a wide pull request <C-n>
" makes you walk every hunk of a file before it moves on; these skip straight
" to the next changed file. Same fallback rule as <C-n>: with no review
" running they behave like plain j and k.
nnoremap <silent> <C-j> <Cmd>lua if not require("review").next_file() then vim.cmd("normal! j") end<CR>
nnoremap <silent> <C-k> <Cmd>lua if not require("review").prev_file() then vim.cmd("normal! k") end<CR>

" Show every key that works in THIS buffer, right now. This is the answer to
" "what was that shortcut again?" — it reads the live keymap, so it can
" never go stale the way a hand-written cheatsheet does.
nnoremap <silent> <leader>? :lua require("which-key").show({ global = false })<CR>

" Render the whole diff on top of the file: the removed lines, the old text of
" a changed line, and the words inside it that differ. Press it again to get a
" clean file back. Works during a review and on plain uncommitted work.
nnoremap <silent> <leader>d <Cmd>lua require("review").toggle_diff()<CR>

" Walk the quickfix list. Wraps at both ends so a long review never dead-ends.
nnoremap <silent> ]q :try <Bar> cnext <Bar> catch <Bar> cfirst <Bar> endtry<CR>
nnoremap <silent> [q :try <Bar> cprev <Bar> catch <Bar> clast <Bar> endtry<CR>

lua << EOF
local ok_wk, wk = pcall(require, "which-key")
if ok_wk then
  wk.add({
    { "<leader>r",  group = "review (PR)" },
    { "<leader>rp", desc = "Pick an open PR and review it" },
    { "<leader>rr", desc = "Review this branch against a ref" },
    { "<leader>rf", desc = "Changed files in this review" },
    { "<leader>rh", desc = "All hunks in this review -> quickfix" },
    { "<leader>rd", desc = "Diffview of the whole review range" },
    { "<leader>rt", desc = "NERDTree: only the changed files (toggle)" },
    { "<leader>rs", desc = "Review status" },
    { "<leader>rq", desc = "Stop reviewing, and switch back to your branch" },
    { "<leader>rn", desc = "Next change anywhere in the PR" },
    { "<leader>rN", desc = "Previous change anywhere in the PR" },
    { "<leader>d",  desc = "Toggle full diff paint (deleted + old lines)" },
    { "<leader>?",  desc = "Show every key that works in this buffer" },
    { "<C-n>", desc = "Next change in the PR (crosses files)" },
    { "<C-p>", desc = "Previous change in the PR (crosses files)" },
    { "<C-j>", desc = "Next changed FILE in the PR" },
    { "<C-k>", desc = "Previous changed FILE in the PR" },
    { "]q", desc = "Next quickfix entry" },
    { "[q", desc = "Previous quickfix entry" },
  })
end
EOF
