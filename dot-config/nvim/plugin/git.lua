vim.pack.add {
    'https://github.com/lewis6991/gitsigns.nvim',
    'https://github.com/akinsho/git-conflict.nvim',
}

-- Show the diff of the commit that last changed the current line through delta, starting at the line
local function blame_commit()
    local file = vim.api.nvim_buf_get_name(0)
    local root = vim.fs.root(0, '.git')
    local lnum = vim.api.nvim_win_get_cursor(0)[1]
    local result = vim.system({ 'git', '-C', root, 'blame', '--porcelain', '-L', lnum .. ',' .. lnum, '--', file })
        :wait()
    if result.code ~= 0 then
        vim.notify(result.stderr, vim.log.levels.ERROR)
        return
    end
    local sha = result.stdout:match '^%x+'
    local path = result.stdout:match '\nfilename ([^\n]+)'
    local cmd = sha:match '^0+$' and { 'git', '-C', root, 'diff', 'HEAD', '--', file }
        or { 'git', '-C', root, 'show', sha, '--', path }
    -- Search for the line: \18 (^R) makes less match it literally, --use-backslash escapes $ in LESS.
    -- -J marks the matching row with a bold * (-DS) in the status column. -G turns off match highlighting, which would
    -- drop delta's background. delta turns tabs into 4 spaces.
    local text = vim.api.nvim_get_current_line():gsub('[\\$]', '\\%0'):gsub('\t', '    ')
    local search = text:match '%S' and ' +/\18' .. text .. '$' or ''
    local less = '--use-backslash -R -j5 --use-color -G -J -DS-.-*' .. search
    Snacks.terminal(cmd, { env = { DELTA_PAGER = 'less', LESS = less }, win = { style = 'blame_line', border = 'single' } })
end

require 'gitsigns'.setup {
    sign_priority = 50,
    on_attach = function(bufnr)
        local gitsigns = require 'gitsigns'
        vim.keymap.set('n', ']h', function() gitsigns.nav_hunk 'next' end, { buffer = bufnr, desc = 'Next hunk' })
        vim.keymap.set('n', '[h', function() gitsigns.nav_hunk 'prev' end, { buffer = bufnr, desc = 'Previous hunk' })
        vim.keymap.set('n', '<leader>b', blame_commit, { buffer = bufnr, desc = 'Blame' })
        vim.keymap.set('n', '<leader>g', gitsigns.setloclist, { buffer = bufnr, desc = 'File hunks' })
        vim.keymap.set('n', '<leader>G', function() gitsigns.setqflist('all') end, { buffer = bufnr, desc = 'All hunks' })
        vim.keymap.set('n', '<leader>hp', gitsigns.preview_hunk, { buffer = bufnr, desc = 'Preview hunk' })
        vim.keymap.set('n', '<leader>hd', gitsigns.toggle_deleted, { buffer = bufnr, desc = 'Toggle deleted hunks' })
        vim.keymap.set('n', '<leader>hr', gitsigns.reset_hunk, { buffer = bufnr, desc = 'Reset hunk' })
        vim.keymap.set('n', '<leader>s', gitsigns.stage_hunk, { buffer = bufnr, desc = 'Stage hunk' })
        vim.keymap.set('n', '<leader>hv', gitsigns.select_hunk, { buffer = bufnr, desc = 'Select hunk' })
        vim.keymap.set({ 'n', 'v' }, '<leader>y', function() Snacks.gitbrowse() end,
            { buffer = bufnr, desc = 'Open in browser' })
        vim.keymap.set('n', '<leader>X', ':GitConflictListQf<CR>',
            { silent = true, buffer = bufnr, desc = 'Git conflicts' })
        require 'which-key'.add { { '<leader>h', desc = 'Git hunk' }, { '<leader>x', desc = 'Git conflict' } }
        -- Load and refresh git-conflict
        require 'git-conflict'
        vim.cmd 'silent! GitConflictRefresh'
    end
}

require 'git-conflict'.setup {
    default_mappings = {
        ours = '<leader>xo',
        theirs = '<leader>xt',
        none = '<leader>xn',
        both = '<leader>xb',
        next = ']x',
        prev = '[x',
    },
    disable_diagnostics = true,
}
