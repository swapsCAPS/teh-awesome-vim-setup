local language_servers = {
  "ansiblels",
  "bashls",
  "clangd",
  "docker_compose_language_service",
  "dockerls",
  "emmet_language_server",
  "gopls",
  "helm_ls",
  "jinja_lsp",
  "jsonls",
  "lua_ls",
  "marksman",
  "pyright",
  "rust_analyzer",
  "ts_ls",
  "yamlls",
}

return {
  "mason-org/mason-lspconfig.nvim",
  event = "VeryLazy",
  opts = {
    ensure_installed = language_servers,
    -- pylsp is still installed in Mason; don't run it next to pyright.
    automatic_enable = { exclude = { "pylsp" } },
  },
  dependencies = {
    {
      "mason-org/mason.nvim",
      opts = {
        -- Security: left unpinned, Mason refreshes this registry every 24h and
        -- ensure_installed silently re-resolves to whatever upstream published.
        -- Bump this string deliberately, the same way you bump lazy-lock.json.
        registries = { "github:mason-org/mason-registry@2026-10-27-human-horror" },
        -- socket.dev scanning for the npm/pypi/cargo install paths.
        firewall = { enabled = true },
      },
    },
    {
      "neovim/nvim-lspconfig",
      config = function()
        -- Point pyright at the project's virtualenv (uv puts it in .venv) so it
        -- sees installed packages instead of the global python on PATH.
        -- Order: an activated $VIRTUAL_ENV, then the nearest .venv at or above
        -- the project root (covers uv workspaces, where .venv sits at the top).
        local function find_python(root_dir)
          local candidates = {}
          if vim.env.VIRTUAL_ENV then
            table.insert(candidates, vim.env.VIRTUAL_ENV)
          end
          local venv = root_dir
            and vim.fs.find(".venv", { path = root_dir, upward = true, type = "directory" })[1]
          if venv then
            table.insert(candidates, venv)
          end
          for _, dir in ipairs(candidates) do
            local python = dir .. "/bin/python"
            if vim.uv.fs_stat(python) then
              return python
            end
          end
        end

        vim.lsp.config("pyright", {
          on_init = function(client)
            local python = find_python(client.root_dir)
            if python then
              client.settings.python = vim.tbl_deep_extend("force", client.settings.python or {}, {
                pythonPath = python,
              })
              client:notify("workspace/didChangeConfiguration", { settings = client.settings })
            end
          end,
        })

        vim.lsp.config("yamlls", {
          settings = {
            yaml = {
              schemaStore = { enable = true },
              schemas = {
                ["https://json.schemastore.org/github-workflow.json"] = "/.github/workflows/*",
              },
            },
          },
        })

        vim.lsp.config("helm_ls", {
          settings = {
            ["helm-ls"] = {
              yamlls = {
                path = "yaml-language-server",
              },
            },
          },
        })

        return {}
      end,
    },
  },
}
