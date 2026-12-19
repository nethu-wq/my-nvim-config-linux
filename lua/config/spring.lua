-- Spring Boot workflow behind the <leader>j keymaps (plugins/spring.lua): run/debug with profiles,
-- endpoint/bean pickers, Spring Initializr wizard, add starters, dependency tree, HTTP requests.

local project = require("config.project")

local M = {}

local INITIALIZR = "https://start.spring.io"

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "Spring" })
end

local join = project.join

local function same_or_inside(path, dir)
  path = vim.fs.normalize(path)
  dir = vim.fs.normalize(dir)
  return path == dir or vim.startswith(path, dir .. "/")
end

-- The running client of `name` whose root holds `root` (falls back to any client of that name)
local function client_for(name, root)
  local clients = vim.lsp.get_clients({ name = name })
  for _, client in ipairs(clients) do
    if root and client.config.root_dir and same_or_inside(root, client.config.root_dir) then
      return client
    end
  end
  return clients[1]
end

-- Profiles from src/main/resources/application-<profile>.{yml,yaml,properties}
local function profiles(root)
  local names = {}
  for _, file in ipairs(vim.fn.globpath(join(root, "src", "main", "resources"), "application-*", false, true)) do
    local name = vim.fn.fnamemodify(file, ":t"):match("^application%-(.+)%.%a+$")
    if name and not vim.tbl_contains(names, name) then
      table.insert(names, name)
    end
  end
  table.sort(names)
  return names
end

-- Calls cb(profile) with nil for "no profile"; doesn't call it when cancelled
local function pick_profile(root, cb)
  local items = vim.list_extend({ "(none)" }, profiles(root))
  table.insert(items, "Other...")
  vim.ui.select(items, { prompt = "Spring profile" }, function(choice)
    if not choice then
      return
    elseif choice == "(none)" then
      cb(nil)
    elseif choice == "Other..." then
      vim.ui.input({ prompt = "Profiles (comma-separated): " }, function(input)
        if input then
          cb(input ~= "" and input or nil)
        end
      end)
    else
      cb(choice)
    end
  end)
end

-- Files are rewritten byte for byte except for the inserted lines (CRLF kept if the file had it)
local function read_lines(path)
  local lines = vim.fn.readfile(path, "b")
  local crlf = lines[1] ~= nil and lines[1]:sub(-1) == "\r"
  for i, line in ipairs(lines) do
    lines[i] = line:gsub("\r$", "")
  end
  return lines, crlf
end

local function write_lines(path, lines, crlf)
  if crlf then
    lines = vim.tbl_map(function(line)
      return line .. "\r"
    end, lines)
    if lines[#lines] == "\r" then
      lines[#lines] = "" -- the final newline, not a line
    end
  end
  vim.fn.writefile(lines, path, "b")
end

local function find_line(lines, pattern, from)
  for i = from or 1, #lines do
    if lines[i]:match(pattern) then
      return i
    end
  end
end

local function insert_lines(lines, at, new)
  for i, line in ipairs(new) do
    table.insert(lines, at + i - 1, line)
  end
end

--------------------------------------------------------------------------------
-- Run / debug
--------------------------------------------------------------------------------

local app -- toggleterm Terminal of the app started with <leader>jr / jp / jR

local JDWP = "-agentlib:jdwp=transport=dt_socket,server=y,suspend=n,address=*:5005"

---@param opts {profile?: string, debug_port?: boolean}
local function run_app(opts)
  local root, tool = project.require_root()
  if not root then
    return
  end
  if app then
    app:shutdown() -- one instance at a time, it would fight over the port anyway
    app = nil
  end
  local cmd = project.build_cmd(root, tool)
  if tool == "maven" then
    cmd = cmd .. " spring-boot:run"
    if opts.debug_port then
      cmd = cmd .. ' -Dspring-boot.run.jvmArguments="' .. JDWP .. '"'
    end
  else
    cmd = cmd .. " bootRun"
    if opts.debug_port then
      cmd = cmd .. " --debug-jvm" -- port 5005; Gradle waits for the debugger to attach
    end
  end
  app = project.run_in_term(project.cd_and(root, cmd), {
    env = opts.profile and { SPRING_PROFILES_ACTIVE = opts.profile } or nil,
  })
  if opts.profile then
    notify("Profile: " .. opts.profile)
  end
end

function M.run()
  run_app({})
end

function M.run_with_profile()
  local root = project.require_root()
  if root then
    pick_profile(root, function(profile)
      run_app({ profile = profile })
    end)
  end
end

function M.run_debug_port()
  run_app({ debug_port = true })
  notify("Debug port 5005 open. <leader>ja attaches the debugger.")
end

function M.stop()
  if not app then
    notify("No app running from <leader>jr", vim.log.levels.WARN)
    return
  end
  app:shutdown()
  app = nil
  notify("App stopped")
end

function M.toggle_output()
  if not app then
    notify("No app running from <leader>jr", vim.log.levels.WARN)
    return
  end
  app:toggle()
end

local function has_spring_annotation(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  return ok and table.concat(lines, "\n"):find("@SpringBootApplication") ~= nil
end

-- Launch the @SpringBootApplication class under nvim-dap (breakpoints, hot code replace)
function M.debug()
  local root = project.require_root()
  if not root then
    return
  end
  local client = client_for("jdtls", root)
  if not client then
    notify("jdtls isn't running. Open a Java file of the project first.", vim.log.levels.WARN)
    return
  end
  local bufnr = next(client.attached_buffers)
  pick_profile(root, function(profile)
    require("jdtls.util").execute_command({ command = "vscode.java.resolveMainClass" }, function(err, mains)
      if err or not mains or #mains == 0 then
        notify("No main class found (compile errors or still importing?)", vim.log.levels.ERROR)
        return
      end
      local spring = vim.tbl_filter(function(main)
        return main.filePath and has_spring_annotation(main.filePath)
      end, mains)
      local candidates = #spring > 0 and spring or mains

      local function launch(main)
        require("dap").run({
          type = "java",
          request = "launch",
          name = "Spring Boot: " .. main.mainClass,
          mainClass = main.mainClass,
          projectName = main.projectName,
          cwd = client.config.root_dir, -- picks the jdtls instance of this project
          console = "integratedTerminal",
          vmArgs = profile and ("-Dspring.profiles.active=" .. profile) or nil,
        })
      end

      if #candidates == 1 then
        launch(candidates[1])
      else
        vim.ui.select(candidates, {
          prompt = "Main class",
          format_item = function(main)
            return main.mainClass
          end,
        }, function(main)
          if main then
            launch(main)
          end
        end)
      end
    end, bufnr)
  end)
end

-- Attach to an app listening on 5005 (<leader>jR, or started outside nvim with jdwp)
function M.attach()
  local root = project.find_root()
  local client = client_for("jdtls", root)
  require("dap").run({
    type = "java",
    request = "attach",
    name = "Attach :5005",
    hostName = "127.0.0.1",
    port = 5005,
    cwd = client and client.config.root_dir,
  })
end

--------------------------------------------------------------------------------
-- Endpoints / beans (Spring Boot language server workspace symbols)
--------------------------------------------------------------------------------

local function spring_symbols(query, title)
  local client = client_for("spring-boot", project.find_root())
  if not client then
    notify(
      "Spring Boot language server isn't running. Open a Java or application.yml file of a Spring Boot project.",
      vim.log.levels.WARN
    )
    return
  end
  client:request("workspace/symbol", { query = query }, function(err, result)
    if err then
      notify("Symbol query failed: " .. err.message, vim.log.levels.ERROR)
      return
    end
    local items = {}
    for _, symbol in ipairs(result or {}) do
      local loc = symbol.location
      if loc and loc.uri then
        table.insert(items, {
          text = symbol.name,
          file = vim.uri_to_fname(loc.uri),
          pos = loc.range and { loc.range.start.line + 1, loc.range.start.character } or nil,
        })
      end
    end
    if #items == 0 then
      notify("Nothing found. The server may still be indexing; try again in a few seconds.", vim.log.levels.WARN)
      return
    end
    Snacks.picker({
      title = title,
      items = items,
      format = function(item)
        return { { item.text, "SnacksPickerLabel" }, { "  " }, { vim.fn.fnamemodify(item.file, ":t"), "Comment" } }
      end,
      preview = "file",
      confirm = "jump",
    })
  end)
end

function M.endpoints()
  spring_symbols("@/", "Request Mappings")
end

function M.beans()
  spring_symbols("@+", "Beans")
end

function M.annotations()
  spring_symbols("@", "Spring Symbols")
end

--------------------------------------------------------------------------------
-- Spring Initializr metadata
--------------------------------------------------------------------------------

local function fetch_json(url, cb)
  vim.system(
    { "curl", "-sSfL", "-H", "Accept: application/vnd.initializr.v2.2+json", url },
    { text = true },
    vim.schedule_wrap(function(res)
      if res.code ~= 0 then
        notify("Request to " .. url .. " failed:\n" .. (res.stderr or ""), vim.log.levels.ERROR)
        return
      end
      local ok, data = pcall(vim.json.decode, res.stdout)
      if not ok then
        notify("Unexpected response from " .. url, vim.log.levels.ERROR)
        return
      end
      cb(data)
    end)
  )
end

local metadata -- cached for the session

local function with_metadata(cb)
  if metadata then
    return cb(metadata)
  end
  notify("Fetching Spring Initializr metadata...")
  fetch_json(INITIALIZR, function(data)
    metadata = data
    cb(data)
  end)
end

local function parse_version(v)
  return v and v ~= "" and vim.version.parse(v, { strict = false }) or nil
end

-- Maven-style ranges used by Initializr: "4.0.0" (minimum), "[4.0.0,4.2.0-M1)", ...
local function in_range(version, range)
  local v = parse_version(version)
  if not range or not v then
    return true
  end
  local open, lo, hi, close = range:match("^([%[%(])([^,]*),([^%]%)]*)([%]%)])$")
  if not open then
    local min = parse_version(range)
    return not min or vim.version.cmp(v, min) >= 0
  end
  local lo_v, hi_v = parse_version(lo), parse_version(hi)
  if lo_v then
    local c = vim.version.cmp(v, lo_v)
    if c < 0 or (c == 0 and open == "(") then
      return false
    end
  end
  if hi_v then
    local c = vim.version.cmp(v, hi_v)
    if c > 0 or (c == 0 and close == ")") then
      return false
    end
  end
  return true
end

-- Multi-select picker (<Tab> marks entries) of the dependencies available for `boot_version`
local function pick_dependencies(meta, boot_version, title, cb)
  local items = {}
  for _, group in ipairs(meta.dependencies.values) do
    for _, dep in ipairs(group.values) do
      if in_range(boot_version, dep.versionRange) then
        table.insert(items, {
          text = dep.name .. " " .. group.name .. " " .. dep.id,
          id = dep.id,
          name = dep.name,
          group = group.name,
          preview = { text = dep.name .. "\n\n" .. (dep.description or "") .. "\n\nid: " .. dep.id },
        })
      end
    end
  end
  Snacks.picker({
    title = title,
    items = items,
    format = function(item)
      return { { item.name, "SnacksPickerLabel" }, { "  " }, { item.group, "Comment" } }
    end,
    preview = "preview",
    confirm = function(picker)
      local selected = picker:selected({ fallback = true })
      picker:close()
      cb(vim.tbl_map(function(item)
        return item.id
      end, selected))
    end,
  })
end

-- vim.ui.select over an Initializr field ({ default, values = {{id, name}} }), default first
local function select_value(field, prompt, default, cb, allowed)
  local values = {}
  for _, v in ipairs(field.values) do
    if not allowed or vim.tbl_contains(allowed, v.id) then
      table.insert(values, v.id == default and 1 or #values + 1, v)
    end
  end
  vim.ui.select(values, {
    prompt = prompt,
    format_item = function(v)
      return v.name .. (v.id == default and "  (default)" or "")
    end,
  }, function(choice)
    if choice then
      cb(choice.id)
    end
  end)
end

--------------------------------------------------------------------------------
-- New project (Spring Initializr)
--------------------------------------------------------------------------------

local function url_encode(s)
  return (s:gsub("[^%w%-%._~]", function(c)
    return string.format("%%%02X", c:byte())
  end))
end

-- Command that unpacks `zip` into `dest`. GNU tar can't read zips: unzip, or bsdtar if present.
local function unzip_cmd(zip, dest)
  if vim.fn.executable("unzip") == 1 then
    return { "unzip", "-q", zip, "-d", dest }
  elseif vim.fn.executable("bsdtar") == 1 then
    return { "bsdtar", "-xf", zip, "-C", dest }
  end
end

local function generate(params, dir)
  local query = {}
  for k, v in pairs(params) do
    table.insert(query, k .. "=" .. url_encode(v))
  end
  local url = INITIALIZR .. "/starter.zip?" .. table.concat(query, "&")
  local zip = vim.fn.tempname() .. ".zip"
  notify("Generating " .. params.artifactId .. "...")

  vim.system({ "curl", "-sSL", "-o", zip, url }, {}, vim.schedule_wrap(function(res)
    local body = vim.fn.filereadable(zip) == 1 and vim.fn.readfile(zip, "b") or {}
    if res.code ~= 0 or (body[1] or ""):sub(1, 2) ~= "PK" then
      -- Initializr answers bad combinations with a JSON error instead of a zip
      local ok, err = pcall(vim.json.decode, table.concat(body, "\n"))
      local msg = ok and type(err) == "table" and err.message or res.stderr or "unknown error"
      vim.fn.delete(zip)
      notify("Spring Initializr failed: " .. msg, vim.log.levels.ERROR)
      return
    end
    local cmd = unzip_cmd(zip, vim.fn.fnamemodify(dir, ":h"))
    if not cmd then
      vim.fn.delete(zip)
      notify("Can't unpack the project: install unzip (sudo apt install unzip)", vim.log.levels.ERROR)
      return
    end
    vim.system(cmd, {}, vim.schedule_wrap(function(unzip)
      vim.fn.delete(zip)
      if unzip.code ~= 0 then
        notify("Unpacking failed: " .. (unzip.stderr or ""), vim.log.levels.ERROR)
        return
      end
      local main = vim.fs.find(function(name)
        return name:match("Application%.java$") ~= nil
      end, { path = join(dir, "src", "main"), type = "file", limit = 1 })[1]
      vim.cmd.edit(vim.fn.fnameescape(main or dir))
      notify("Project '" .. params.artifactId .. "' created. <leader>jr runs it, <leader>jd debugs it.")
    end))
  end))
end

function M.new_project()
  with_metadata(function(meta)
    vim.ui.input({ prompt = "Project name (lowercase-with-hyphens): ", default = meta.artifactId.default }, function(name)
      if not name or name == "" then
        return
      end
      local dir = join(vim.fn.getcwd(), name)
      if vim.fn.isdirectory(dir) == 1 then
        notify(dir .. " already exists", vim.log.levels.ERROR)
        return
      end
      vim.ui.input({ prompt = "Group ID: ", default = meta.groupId.default }, function(group)
        if not group or group == "" then
          return
        end
        local build_types = { "maven-project", "gradle-project", "gradle-project-kotlin" }
        select_value(meta.type, "Build tool", "maven-project", function(build_type)
          select_value(meta.bootVersion, "Spring Boot version", meta.bootVersion.default, function(boot)
            local java_default = meta.javaVersion.default
            for _, v in ipairs(meta.javaVersion.values) do
              if v.id == "25" then
                java_default = "25" -- the JDK this config runs jdtls on
              end
            end
            select_value(meta.javaVersion, "Java version", java_default, function(java)
              select_value(meta.packaging, "Packaging", meta.packaging.default, function(packaging)
                local title = "Dependencies: <Tab> marks several, <CR> confirms (DevTools is always added)"
                pick_dependencies(meta, boot, title, function(deps)
                  if not vim.tbl_contains(deps, "devtools") then
                    table.insert(deps, "devtools") -- automatic restart when classes change
                  end
                  generate({
                    type = build_type,
                    language = "java",
                    bootVersion = boot,
                    javaVersion = java,
                    packaging = packaging,
                    groupId = group,
                    artifactId = name,
                    name = name,
                    baseDir = name,
                    packageName = (group .. "." .. name):gsub("[^%w%.]", ""):lower(),
                    dependencies = table.concat(deps, ","),
                  }, dir)
                end)
              end)
            end)
          end)
        end, build_types)
      end)
    end)
  end)
end

--------------------------------------------------------------------------------
-- Add starters to pom.xml / build.gradle
--------------------------------------------------------------------------------

local function boot_version(lines)
  local text = table.concat(lines, "\n")
  local v = text:match("<artifactId>spring%-boot%-starter%-parent</artifactId>%s*<version>([^<]+)</version>")
    or text:match("<artifactId>spring%-boot%-dependencies</artifactId>%s*<version>([^<]+)</version>")
    or text:match("org%.springframework%.boot[\"']%)?%s*version%s*[\"']([^\"']+)[\"']")
  if v and not v:find("%$") then -- skip ${property} versions
    return vim.trim(v)
  end
end

local function maven_dependency(dep, indent, unit)
  local inner = indent .. unit
  local out = {
    indent .. "<dependency>",
    inner .. "<groupId>" .. dep.groupId .. "</groupId>",
    inner .. "<artifactId>" .. dep.artifactId .. "</artifactId>",
  }
  if dep.version then
    table.insert(out, inner .. "<version>" .. dep.version .. "</version>")
  end
  if dep.type then
    table.insert(out, inner .. "<type>" .. dep.type .. "</type>")
  end
  local scope = dep.scope
  if scope == "runtime" or scope == "test" or scope == "provided" or scope == "import" then
    table.insert(out, inner .. "<scope>" .. scope .. "</scope>")
  elseif scope == "annotationProcessor" then
    table.insert(out, inner .. "<optional>true</optional>")
  end
  table.insert(out, indent .. "</dependency>")
  return out
end

local function maven_has(lines, artifact_id)
  return find_line(lines, "<artifactId>" .. vim.pesc(artifact_id) .. "</artifactId>") ~= nil
end

-- Indent of <project>'s children (and one indent step)
local function maven_indent(lines)
  local i = find_line(lines, "^%s*<modelVersion>")
  local base = i and lines[i]:match("^(%s*)") or "    "
  return base, base ~= "" and base or "    "
end

local function maven_add(lines, dep)
  local base, unit = maven_indent(lines)
  local open = find_line(lines, "^" .. vim.pesc(base) .. "<dependencies>%s*$")
  local close = open and find_line(lines, "^" .. vim.pesc(base) .. "</dependencies>", open)
  if close then
    insert_lines(lines, close, maven_dependency(dep, base .. unit, unit))
    return
  end
  local at = find_line(lines, "^" .. vim.pesc(base) .. "<build>") or find_line(lines, "^%s*</project>")
  local block = { base .. "<dependencies>" }
  vim.list_extend(block, maven_dependency(dep, base .. unit, unit))
  table.insert(block, base .. "</dependencies>")
  insert_lines(lines, at, block)
end

local function maven_add_bom(lines, bom)
  local base, unit = maven_indent(lines)
  local dep = vim.tbl_extend("force", bom, { type = "pom", scope = "import" })
  local managed = find_line(lines, "^" .. vim.pesc(base) .. "<dependencyManagement>")
  local close = managed and find_line(lines, "^" .. vim.pesc(base .. unit) .. "</dependencies>", managed)
  if close then
    insert_lines(lines, close, maven_dependency(dep, base .. unit .. unit, unit))
    return
  end
  local at = find_line(lines, "^" .. vim.pesc(base) .. "<dependencies>")
    or find_line(lines, "^" .. vim.pesc(base) .. "<build>")
    or find_line(lines, "^%s*</project>")
  local block = { base .. "<dependencyManagement>", base .. unit .. "<dependencies>" }
  vim.list_extend(block, maven_dependency(dep, base .. unit .. unit, unit))
  vim.list_extend(block, { base .. unit .. "</dependencies>", base .. "</dependencyManagement>" })
  insert_lines(lines, at, block)
end

local gradle_configurations = {
  compile = { "implementation" },
  runtime = { "runtimeOnly" },
  test = { "testImplementation" },
  provided = { "compileOnly" },
  annotationProcessor = { "compileOnly", "annotationProcessor" },
}

local function gradle_add(lines, dep, kts)
  local coord = dep.groupId .. ":" .. dep.artifactId .. (dep.version and (":" .. dep.version) or "")
  local open = find_line(lines, "^dependencies%s*{")
  local close = open and find_line(lines, "^}", open + 1)
  local indent = open and lines[open + 1] and lines[open + 1]:match("^(%s+)%S") or "\t"
  local new = {}
  for _, configuration in ipairs(gradle_configurations[dep.scope] or { "implementation" }) do
    local line = kts and string.format('%s("%s")', configuration, coord) or string.format("%s '%s'", configuration, coord)
    table.insert(new, indent .. line)
  end
  if close then
    insert_lines(lines, close, new)
  else
    vim.list_extend(lines, { "", "dependencies {" })
    vim.list_extend(lines, new)
    table.insert(lines, "}")
  end
end

-- Ask jdtls to re-read the build file so the new jars are on the classpath
local function refresh_jdtls(root)
  local client = client_for("jdtls", root)
  local buf = client and next(client.attached_buffers)
  if buf then
    pcall(vim.api.nvim_buf_call, buf, function()
      require("jdtls").update_projects_config({ select_mode = "all" })
    end)
  end
end

function M.add_starters()
  local root, tool = project.require_root()
  if not root then
    return
  end
  local build_file, kts
  if tool == "maven" then
    build_file = join(root, "pom.xml")
  else
    kts = vim.fn.filereadable(join(root, "build.gradle.kts")) == 1
    build_file = join(root, kts and "build.gradle.kts" or "build.gradle")
  end
  local boot = boot_version(read_lines(build_file))

  with_metadata(function(meta)
    local url = INITIALIZR .. "/dependencies" .. (boot and ("?bootVersion=" .. url_encode(boot)) or "")
    fetch_json(url, function(info)
      local title = "Add to " .. vim.fn.fnamemodify(build_file, ":t") .. ": <Tab> marks several, <CR> confirms"
      pick_dependencies(meta, boot or meta.bootVersion.default, title, function(ids)
        local lines, crlf = read_lines(build_file)
        local added, notes = {}, {}
        for _, id in ipairs(ids) do
          local dep = info.dependencies[id]
          if not dep then
            table.insert(notes, id .. ": not available for Spring Boot " .. (boot or "?"))
          elseif tool == "maven" then
            if not maven_has(lines, dep.artifactId) then
              maven_add(lines, dep)
              table.insert(added, dep.artifactId)
            end
            local bom = dep.bom and info.boms and info.boms[dep.bom]
            if bom and not maven_has(lines, bom.artifactId) then
              maven_add_bom(lines, bom)
              table.insert(added, bom.artifactId .. " (BOM)")
            end
            if dep.scope == "annotationProcessor" then
              table.insert(notes, dep.artifactId .. " is an annotation processor: on JDK 23+ list it under maven-compiler-plugin <annotationProcessorPaths>")
            end
          else
            if not find_line(lines, vim.pesc(dep.groupId .. ":" .. dep.artifactId)) then
              gradle_add(lines, dep, kts)
              table.insert(added, dep.artifactId)
            end
            local bom = dep.bom and info.boms and info.boms[dep.bom]
            if bom then
              table.insert(notes, string.format("%s needs its BOM: dependencyManagement { imports { mavenBom \"%s:%s:%s\" } }", dep.artifactId, bom.groupId, bom.artifactId, bom.version))
            end
          end
          if dep and dep.repository then
            table.insert(notes, dep.artifactId .. " comes from the '" .. dep.repository .. "' repository; add it to the build file")
          end
        end
        if #added > 0 then
          write_lines(build_file, lines, crlf)
          vim.cmd.checktime()
          refresh_jdtls(root)
        end
        local msg = #added > 0 and ("Added: " .. table.concat(added, ", ")) or "Nothing added (already present)"
        if #notes > 0 then
          msg = msg .. "\n\n" .. table.concat(notes, "\n")
        end
        notify(msg, #notes > 0 and vim.log.levels.WARN or vim.log.levels.INFO)
      end)
    end)
  end)
end

--------------------------------------------------------------------------------
-- Dependency tree / HTTP requests
--------------------------------------------------------------------------------

function M.dependency_tree()
  local root, tool = project.require_root()
  if not root then
    return
  end
  local task = tool == "maven" and "dependency:tree" or "dependencies --configuration runtimeClasspath"
  project.run_in_term(project.cd_and(root, project.build_cmd(root, tool) .. " " .. task))
end

-- A port value: 8081, "8081", or a placeholder with a default, ${PORT:8081}
local function port_value(value)
  value = vim.trim(value or ""):gsub("%s+#.*$", ""):gsub("^[\"'](.*)[\"']$", "%1")
  return value:match("^(%d+)$") or value:match("^%${[^:}]+:(%d+)}$")
end

local function properties_port(lines)
  for _, line in ipairs(lines) do
    local value = line:match("^%s*server%.port%s*[=:]%s*(.-)%s*$")
    if value then
      return port_value(value)
    end
  end
end

-- Only the first YAML document (before any ---): later ones are usually profile-specific
local function yaml_port(lines)
  local in_server, child_indent
  for _, line in ipairs(lines) do
    if line:match("^%-%-%-") then
      break
    end
    if not (line:match("^%s*$") or line:match("^%s*#")) then
      local indent = #line:match("^(%s*)")
      local flat = line:match("^server%.port%s*:%s*(.-)%s*$")
      if flat then
        return port_value(flat)
      elseif indent == 0 then
        in_server, child_indent = line:match("^server%s*:%s*$") ~= nil, nil
      elseif in_server then
        child_indent = child_indent or indent
        local value = indent == child_indent and line:match("^%s*port%s*:%s*(.-)%s*$")
        if value then
          return port_value(value)
        end
      end
    end
  end
end

-- server.port from application.properties / .yml / .yaml, else 8080
local function server_port(root)
  local resources = join(root, "src", "main", "resources")
  local sources = {
    { "application.properties", properties_port },
    { "application.yml", yaml_port },
    { "application.yaml", yaml_port },
  }
  for _, source in ipairs(sources) do
    local ok, lines = pcall(vim.fn.readfile, join(resources, source[1]))
    local port = ok and source[2](lines)
    if port then
      return port
    end
  end
  return "8080"
end

-- Open the project's requests.http (kulala: <leader>Rs sends the request under the cursor)
function M.http_requests()
  local root = project.require_root()
  if not root then
    return
  end
  local file = join(root, "requests.http")
  if vim.fn.filereadable(file) == 0 then
    local base = "http://localhost:" .. server_port(root)
    vim.fn.writefile({
      "# Requests for this project. Put the cursor in a request and press <leader>Rs to send it.",
      "# <leader>je lists the app's endpoints.",
      "",
      "### Health (needs spring-boot-starter-actuator)",
      "GET " .. base .. "/actuator/health",
      "",
      "### Example POST",
      "POST " .. base .. "/api/example",
      "Content-Type: application/json",
      "",
      "{",
      '  "name": "test"',
      "}",
    }, file)
  end
  vim.cmd.edit(vim.fn.fnameescape(file))
end

return M
