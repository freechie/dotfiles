local function map(mode, lhs, rhs, opts)
	local options = { noremap = true, silent = true }
	if opts then
		options = vim.tbl_extend("force", options, opts)
	end
	vim.keymap.set(mode, lhs, rhs, options)
end

map("n", "<leader>w", "<cmd>w<cr>", { desc = "Save File" })
map("n", "<leader>q", "<cmd>q<cr>", { desc = "Quit Window" })
map("n", "<leader>Q", "<cmd>qa!<cr>", { desc = "Force Quit All" })
if vim.fn.exists(":restart") == 2 then
	map("n", "<leader>R", function()
		local session = vim.fn.stdpath("state") .. "/restart_session.vim"
		vim.cmd("mksession! " .. vim.fn.fnameescape(session))
		vim.cmd("restart source " .. vim.fn.fnameescape(session))
	end, { desc = "Restart Neovim" })
end

map("n", "<leader><space>", "<cmd>nohlsearch<cr>", { desc = "Clear Search Highlight" })

map("n", "<leader>uw", function()
	vim.wo.wrap = not vim.wo.wrap
	vim.wo.linebreak = vim.wo.wrap
	vim.wo.breakindent = vim.wo.wrap
end, { desc = "Toggle soft word wrap" })

-- Telescope Mappings (ff/fg handled by fff.nvim)
map("n", "<leader>fb", "<cmd>Telescope buffers<cr>", { desc = "[F]ind [B]uffers" })
map("n", "<leader>fh", "<cmd>Telescope help_tags<cr>", { desc = "[F]ind [H]elp Tags" })
map("n", "<leader>fo", "<cmd>Telescope oldfiles<cr>", { desc = "[F]ind [O]ld Files" })
map("n", "<leader>fd", "<cmd>Telescope diagnostics<cr>", { desc = "[F]ind [D]iagnostics" })

map("n", "<leader>cf", function()
	require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "[C]ode [F]ormat" })

map("n", "[d", vim.diagnostic.goto_prev, { desc = "Go to previous diagnostic message" })
map("n", "]d", vim.diagnostic.goto_next, { desc = "Go to next diagnostic message" })
map("n", "<leader>dd", vim.diagnostic.open_float, { desc = "Open floating diagnostic message" })

map("n", "]q", "<cmd>cnext<cr>", { desc = "Next Quickfix Item" })
map("n", "[q", "<cmd>cprev<cr>", { desc = "Previous Quickfix Item" })
map("n", "]Q", "<cmd>clast<cr>", { desc = "Last Quickfix Item" })
map("n", "[Q", "<cmd>cfirst<cr>", { desc = "First Quickfix Item" })

-- Lowercase :lazy opens Lazy
vim.cmd("cnoreabbrev <expr> lazy getcmdtype() == ':' && getcmdline() == 'lazy' ? 'Lazy' : 'lazy'")
