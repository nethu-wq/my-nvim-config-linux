-- Builds on the lang.java extra (jdtls, debugging, test runner, refactor keymaps),
-- plus the Spring Boot language server. Spring run/debug keymaps are in spring.lua.

local java_bin = "/bin/java"

-- Newest installed JDK 25, so Java updates (25.0.2 -> 25.0.3) don't need a config change:
-- apt's /usr/lib/jvm (openjdk-25-jdk, temurin-25-jdk), SDKMAN's 25.* candidates, or $JAVA_HOME
-- when it is a JDK 25.
local function find_jdk25()
  local dirs = {}
  vim.list_extend(dirs, vim.fn.glob("/usr/lib/jvm/*-25*", false, true))
  vim.list_extend(dirs, vim.fn.glob("~/.sdkman/candidates/java/25*", false, true))
  local home = vim.env.JAVA_HOME
  if home and home ~= "" and vim.fs.basename(home):find("25") then
    table.insert(dirs, home)
  end
  dirs = vim.tbl_filter(function(dir)
    return vim.fn.executable(dir .. java_bin) == 1
  end, dirs)
  -- jdk-25.0.2, java-25-openjdk-amd64, 25.0.1-tem: the version is the first run of digits and dots
  local function version(dir)
    local v = vim.fs.basename(dir):match("%d+[%d%.]*")
    return v and vim.version.parse(v, { strict = false }) or vim.version.parse("0")
  end
  table.sort(dirs, function(a, b)
    return vim.version.gt(version(a), version(b))
  end)
  return dirs[1] and vim.fs.normalize(dirs[1])
end

local jdk25 = find_jdk25()

return {
  -- google-java-format on save, AOSP style (4-space indent)
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        java = { "google-java-format" },
      },
      formatters = {
        ["google-java-format"] = { prepend_args = { "--aosp" } },
      },
    },
  },

  {
    "mfussenegger/nvim-jdtls",
    -- loaded first so its jdtls extension jars can be added to the bundles below
    dependencies = { "JavaHello/spring-boot.nvim" },
    opts = function(_, opts)
      if jdk25 then
        -- Run jdtls itself on JDK 25, and compile projects against Java 25
        table.insert(opts.cmd, "--java-executable=" .. jdk25 .. java_bin)
        opts.settings = vim.tbl_deep_extend("force", opts.settings or {}, {
          java = {
            configuration = {
              runtimes = {
                { name = "JavaSE-25", path = jdk25, default = true },
              },
            },
          },
        })
      else
        vim.notify(
          "No JDK 25 found in /usr/lib/jvm (sudo apt install openjdk-25-jdk); jdtls will use the default java",
          vim.log.levels.WARN
        )
      end

      opts.settings = vim.tbl_deep_extend("force", opts.settings or {}, {
        java = {
          completion = {
            -- never suggest/auto-import java.awt.List and friends
            filteredTypes = { "java.awt.*", "com.sun.*", "sun.*", "jdk.*" },
          },
        },
      })

      -- Add the Spring Boot jdtls extension jars to the debug/test bundles the extra collected.
      -- Done as a function: deep-merging a bundles list would replace those jars by index.
      -- Copied, not extended in place: the extra hands every attach the same bundles table.
      opts.jdtls = function(config)
        local ok, spring_boot = pcall(require, "spring_boot")
        if ok then
          -- the extra globs java-test/*.jar, which includes two jars that aren't OSGi bundles
          -- and make jdtls report "Failed to load extension bundles"
          local excluded = { "com.microsoft.java.test.runner-jar-with-dependencies.jar", "jacocoagent.jar" }
          local bundles = vim.tbl_filter(function(jar)
            return not vim.tbl_contains(excluded, vim.fn.fnamemodify(jar, ":t"))
          end, config.init_options.bundles)
          config.init_options.bundles = vim.list_extend(bundles, spring_boot.java_extensions())
        end
        return config
      end

      -- In Java buffers the extra maps <leader>tt/tr/tT to the jdtls test runner, hiding the
      -- neotest ones (results tree, gutter signs). Give those keys to neotest, keep jdtls on tj/tJ/tp.
      opts.on_attach = function(args)
        local function map(lhs, rhs, desc)
          vim.keymap.set("n", lhs, rhs, { buffer = args.buf, desc = desc })
        end
        -- stylua: ignore start
        map("<leader>tt", function() require("neotest").run.run(vim.fn.expand("%")) end, "Run File (Neotest)")
        map("<leader>tr", function() require("neotest").run.run() end, "Run Nearest (Neotest)")
        map("<leader>tT", function() require("neotest").run.run(vim.uv.cwd()) end, "Run All Test Files (Neotest)")
        map("<leader>tj", function() require("jdtls.dap").test_nearest_method() end, "Run Nearest (jdtls)")
        map("<leader>tJ", function() require("jdtls.dap").test_class() end, "Run Class (jdtls)")
        map("<leader>tp", function() require("jdtls.dap").pick_test() end, "Pick Test (jdtls)")
        -- stylua: ignore end
      end
    end,
  },

  -- neotest adapter for JUnit (Maven & Gradle, picks up application-test.yml).
  -- Needs the JUnit console jar once: :NeotestJava setup
  {
    "nvim-neotest/neotest",
    optional = true,
    dependencies = { "rcasia/neotest-java" },
    opts = {
      adapters = {
        ["neotest-java"] = { incremental_build = true },
      },
    },
    keys = {
      -- <leader>tw stays Twilight; watch moves to <leader>tW
      { "<leader>tw", false },
      {
        "<leader>tW",
        function()
          require("neotest").watch.toggle(vim.fn.expand("%"))
        end,
        desc = "Toggle Watch (Neotest)",
      },
    },
  },

  -- pom.xml completion/validation (lemminx), and parsers for the files a Spring project has
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        lemminx = {},
      },
    },
  },
  -- listed here too: mason-lspconfig never queued its install
  { "mason-org/mason.nvim", opts = { ensure_installed = { "lemminx" } } },
  {
    "nvim-treesitter/nvim-treesitter",
    opts = {
      ensure_installed = { "properties", "xml", "groovy", "kotlin" },
    },
  },

  -- Spring Boot language server (the one VS Code's Spring Tools use): application.yml /
  -- .properties completion, validation and navigation, bean/endpoint symbols, Spring code actions,
  -- :SpringBoot. The plugin starts one server per project root (needs Neovim 0.12+).
  {
    "JavaHello/spring-boot.nvim",
    ft = { "java", "yaml", "jproperties" },
    dependencies = {
      { "mason-org/mason.nvim", opts = { ensure_installed = { "vscode-spring-boot-tools" } } },
    },
    opts = {
      -- Mason's share/vscode-spring-boot-tools/language-server.jar is a lone copy of this jar,
      -- but its manifest classpath points at lib/ next to it, which only exists in the package
      ls_path = vim.fn.glob(
        vim.fn.stdpath("data")
          .. "/mason/packages/vscode-spring-boot-tools/extension/language-server/spring-boot-language-server-*-exec.jar",
        false,
        true
      )[1],
      java_cmd = jdk25 and jdk25 .. java_bin,
      log_file = vim.fn.stdpath("log") .. "/spring-boot-ls.log",
      -- only Spring Boot projects get a server (it's a 1 GB JVM); also checks sub-modules
      project_filter = function(root_dir)
        return require("spring_boot.util").has_spring_boot_dependency(root_dir)
      end,
    },
    config = function(_, opts)
      -- Same roots as jdtls. The plugin's own markers (.git, mvnw, gradlew) fall back to the
      -- cwd for a plain Maven project, which would point the server at the wrong folder.
      require("spring_boot.launch").root_markers = require("config.project").root_markers
      require("spring_boot").setup(opts)
    end,
  },

}
