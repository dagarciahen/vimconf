call plug#begin()

" visual
Plug 'RRethy/nvim-base16'
Plug 'rafi/awesome-vim-colorschemes'
Plug 'vim-airline/vim-airline'
Plug 'ryanoasis/vim-devicons'
Plug 'glepnir/dashboard-nvim'
Plug 'mfussenegger/nvim-dap'
Plug 'rcarriga/nvim-dap-ui'
Plug 'nvim-neotest/nvim-nio'
Plug 'theHamsta/nvim-dap-virtual-text'
Plug 'nvim-neotest/neotest'
Plug 'Issafalcon/neotest-dotnet'
Plug 'neovim/nvim-lspconfig'

" utils
Plug 'preservim/nerdtree', {'on': 'NERDTreeToggle'}
Plug 'tpope/vim-surround'
Plug 'tpope/vim-commentary'
Plug 'mbbill/undotree'
Plug 'dkarter/bullets.vim'

" telescope
Plug 'nvim-lua/plenary.nvim'
Plug 'nvim-telescope/telescope.nvim', { 'tag': '0.1.5' }

" treesitter
Plug 'nvim-treesitter/nvim-treesitter', {'do': ':TSUpdate'}

" lsp
Plug 'williamboman/mason.nvim'
Plug 'hrsh7th/nvim-cmp'
Plug 'hrsh7th/cmp-nvim-lsp'

call plug#end()

set number
set relativenumber
set mouse=a
set autoindent
set tabstop=4
set softtabstop=4
set shiftwidth=4
set smarttab
set encoding=UTF-8
set termguicolors
set hlsearch
set incsearch

" colores
colorscheme base16-onedark
let g:airline_theme='onedark'
let mapleader = " "

" nerdtree
nnoremap <C-b> :NERDTreeToggle<CR>
nnoremap <C-f> :NERDTreeFocus<CR>

" telescope
nnoremap <leader>ff <cmd>Telescope find_files<cr>
nnoremap <leader>fg <cmd>Telescope live_grep<cr>

" lsp keys
nnoremap gd <cmd>lua vim.lsp.buf.definition()<CR>
nnoremap K  <cmd>lua vim.lsp.buf.hover()<CR>
nnoremap <leader>rn <cmd>lua vim.lsp.buf.rename()<CR>
nnoremap <leader>ca <cmd>lua vim.lsp.buf.code_action()<CR>
nnoremap <leader>gr <cmd>lua vim.lsp.buf.references()<CR>
nnoremap <C-c> <Esc>

" Debugging keys
nnoremap <F5> <cmd>lua require'dap'.continue()<CR>
nnoremap <F10> <cmd>lua require'dap'.step_over()<CR>
nnoremap <F11> <cmd>lua require'dap'.step_into()<CR>
nnoremap <F12> <cmd>lua require'dap'.step_out()<CR>
nnoremap <leader>b <cmd>lua require'dap'.toggle_breakpoint()<CR>
nnoremap <leader>B <cmd>lua require'dap'.set_breakpoint(vim.fn.input('Breakpoint condition: '))<CR>

nnoremap <leader>e <cmd>lua vim.diagnostic.open_float()<CR>
nnoremap [d <cmd>lua vim.diagnostic.goto_prev()<CR>
nnoremap ]d <cmd>lua vim.diagnostic.goto_next()<CR>


lua << EOF
-- mason
require('mason').setup()

-- treesitter
local ts_status, ts = pcall(require, 'nvim-treesitter.configs')
if ts_status then
    ts.setup({
        ensure_installed = { "c_sharp", "lua", "vim", "vimdoc" },
        highlight = { enable = true },
    })
end

-- cmp
local cmp = require('cmp')
cmp.setup({
    mapping = cmp.mapping.preset.insert({
        ['<CR>'] = cmp.mapping.confirm({ select = true }),
        ['<Tab>'] = cmp.mapping.select_next_item(),
        ['<S-Tab>'] = cmp.mapping.select_prev_item(),
    }),
    sources = {{ name = 'nvim_lsp' }}
})

local capabilities = require('cmp_nvim_lsp').default_capabilities()

-- csharp_ls: instalar con `dotnet tool install --global csharp-ls`
vim.lsp.config('csharp_ls', {
    capabilities = capabilities,
})
vim.lsp.enable('csharp_ls')

-- :MasonInstall omnisharp
-- vim.lsp.config('omnisharp', {
--     capabilities = capabilities,
--     cmd = { 'dotnet', vim.fn.stdpath('data') .. '/mason/packages/omnisharp/libexec/OmniSharp.dll' },
--     settings = {
--         RoslynExtensionsOptions = { EnableAnalyzersSupport = true },
--     },
-- })
-- vim.lsp.enable('omnisharp')

-- telescope
require('telescope').setup({
    defaults = { file_ignore_patterns = { "bin/.*", "obj/.*" } }
})

local dap = require("dap")
local dapui = require("dapui")

dapui.setup()

-- netcoredbg
dap.adapters.coreclr = {
  type = 'executable',
  command = vim.fn.stdpath("data") .. '/mason/bin/netcoredbg.cmd',
  args = {'--interpreter=vscode'},
  options = {
    detached = false
  }
}

dap.configurations.cs = {
  {
    type = "coreclr",
    name = "launch - netcoredbg",
    request = "launch",
    program = function()
            local cwd = vim.fn.getcwd()
            local pattern = cwd .. '/bin/Debug/net*/**/*.dll'
            local files = vim.fn.glob(pattern, 0, 1)

            -- Filtramos solo las que tienen runtimeconfig (las ejecutables)
            local executable_dlls = {}
            for _, file in ipairs(files) do
                if vim.fn.filereadable(file:gsub("%.dll$", ".runtimeconfig.json")) == 1 then
                    table.insert(executable_dlls, file)
                end
            end

            if #executable_dlls == 0 then
                return vim.fn.input('No se encontro DLL. Ruta manual: ', cwd .. '/bin/Debug/', 'file')
            end

            -- Si hay ejecutables, te los muestra en una lista para que elijas con 1, 2, 3...
            if #executable_dlls > 1 then
                local choices = {"Selecciona la DLL principal:"}
                for i, dll in ipairs(executable_dlls) do
                    table.insert(choices, i .. ". " .. dll)
                end
                local choice = vim.fn.inputlist(choices)
                if choice > 0 and choice <= #executable_dlls then
                    return executable_dlls[choice]
                end
            end

            return executable_dlls[1]
        end,
  },
}
-- debbuger
dap.listeners.after.event_initialized["dapui_config"] = function()
  dapui.open()
end
dap.listeners.before.event_terminated["dapui_config"] = function()
  dapui.close()
end
dap.listeners.before.event_exited["dapui_config"] = function()
  dapui.close()
end
require("nvim-dap-virtual-text").setup()

EOF