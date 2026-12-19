VIM SHORTCUTS (leader = Space)
Forgot one? <leader>sk searches every shortcut in this config.

  Editing basics
  - x — delete the character under the cursor
  - p — paste (x then p = cut & paste)
  - yy — copy line, 3yy — copy this line and the two below it
  - yiw — copy word
  - dd — delete line
  - diw — delete word, ciw — change word
  - cf + letter — delete up to and including that letter, then insert mode
  - o / O — open a new line below / above
  - r — replace the character under the cursor, R — keep replacing
  - Ctrl + r — redo
  - gcc — comment / uncomment a line
  - * then cw, type the new word, Esc, then n and . — change every match one at a time (n skips to the next one)
  - <leader>p — yank history (pick something you copied earlier)
  - [y / ]y — after pasting, cycle through older / newer yanks
  - Ctrl + s — save

  Insert mode / completion
  - jk — exit insert mode (NOT in the terminal)
  - Ctrl + n / Ctrl + p — next / previous item in the completion menu
  - Ctrl + y — accept the completion suggestion
  - Ctrl + m — acts as the Enter key

  Moving around
  - w / b — forward / back by word
  - f + character — jump to that character on the line, ; repeats, , goes back
  - s + first 2 characters — jump anywhere (flash): type the label letter shown to land there
  - / — search forward, n / N — next / previous match
  - zz — center the screen on the cursor line
  - Ctrl + d / Ctrl + u — scroll half a page down / up
  - gx — open the link or file path under the cursor

  Files, buffers, windows
  - <leader><space> (or <leader>ff) — find files
  - <leader>fr — recent files
  - <leader>e — file explorer
  - Shift + h / Shift + l — previous / next buffer (the tabs at the top)
  - <leader>bd or :bd — delete this buffer only
  - :ls — list all buffers, then :bd <number> deletes that one
  - :e %:h/(file name) — create a file next to the file you're working on
  - :e (file path) — open a file by path if the normal way doesn't work
  - <leader>fo — open the current file in its default app (e.g. a PDF in your PDF viewer)
  - <leader>fd — cd to the folder of the file you're editing (new terminals open there)
  - opening a .pdf / .docx / .pptx / .odt shows it as read-only text (<leader>fo for the real file)
  - <leader>- / <leader>| — split window below / right
  - Ctrl + h/j/k/l — move between split windows
  - Ctrl + Alt + h/j/k/l — move between splits AND WezTerm panes
  - Ctrl + Alt + arrows — resize the split / WezTerm pane
  - <leader>qq — quit everything

  Search
  - <leader>sg (or <leader>/) — grep the project
  - <leader>sk — search all shortcuts

  Code (LSP)
  - gd — go to definition, gr — references, K — hover docs
  - <leader>ca — code actions: fixes and suggestions at the cursor (VERY IMPORTANT)
  - <leader>cr — rename a symbol everywhere it's used in the project
  - <leader>cf — format now (any file type)
  - <leader>cs — sidebar with all classes, methods and functions in the file (aerial)
  - [a / ]a — previous / next symbol (aerial)
  - <leader>xs — symbol list (Trouble)
  - <leader>cp — color picker / color wheel

  Errors
  - ]d / [d — next / previous error
  - <leader>cd — show the full error for this line
  - <leader>xx — all errors in the project, <leader>xX — errors in this file only

  Refactor
  - <leader>re — extract function: wraps the selection into a new function (visual)
  - <leader>rv — extract variable: pulls a value into a named variable (visual)
  - <leader>ri — inline variable: the opposite, puts the value back
  - <leader>rb — extract block

  Surround
  - ysiw + character — surround word
  - yss( — surround line
  - cs"' — change surround (here " to ')
  - ds( — delete surround
  - visual mode + S or <leader>XX + character — surround the selected text

  Multi-cursor
  - Ctrl + n — select word under cursor, keep pressing to select the next match
  - Ctrl + Up / Ctrl + Down — add cursor above / below

  Git
  - <leader>gg — Lazygit
  - <leader>gd — full-screen side-by-side diff of every changed file (diffview), <leader>gq closes it
  - <leader>gH — entire git history of the current file (capital H)
  - <leader>gv — git diff hunks picker (jump between changed lines)
  - <leader>gD — git diff against origin
  - <leader>gh — git hunk actions menu (stage / reset / preview a hunk)

  Terminal
  - Ctrl + \ — toggle floating terminal
  - <leader>ft — terminal in the project root
  - Esc Esc — exit terminal mode (jk does NOT work in the terminal, so typing in Claude Code isn't interrupted)
  - <leader>rr — run the current Python file (only in Python files)

  Focus
  - <leader>z — zen mode
  - <leader>tw — twilight (dim everything except the code you're on)

  Claude Code
  - <leader>ac — toggle Claude Code
  - <leader>af — focus Claude Code
  - <leader>ar — resume session
  - <leader>ab — add current buffer
  - <leader>as — send selection (visual)
  - <leader>aa / <leader>ad — accept / deny diff

  Harpoon (pin files like bookmarks)
  - <leader>ha — pin the current file (as many as you like)
  - <leader>hh — pinned files menu
  - Alt + 1/2/3/4 — jump to pinned file 1-4

  Maven / Gradle (uses mvnw / gradlew when the project has them)
  - <leader>mn — new plain Java project (prompts for name + group ID)
  - <leader>mb — build & run (clean package/build → java -jar)
  - <leader>mr — run (exec:java / run; spring-boot:run / bootRun in Spring projects)
  - <leader>mt — test
  - <leader>mc — clean
  - <leader>mp — package JAR
  - naming Java projects: use lowercase letters and hyphens (-), no spaces or underscores

  Spring Boot (<leader>j)
  - <leader>jn — new Spring project (Spring Initializr wizard: name, group, Maven/Gradle,
    Boot version, Java version, packaging, then <Tab> to mark dependencies, <CR> to create)
  - <leader>jr — run the app (spring-boot:run / bootRun)
  - <leader>jp — run with a profile (lists application-<profile>.yml files)
  - <leader>jR — run with debug port 5005 open, then <leader>ja to attach
  - <leader>jd — debug the app (breakpoints, asks for a profile)
  - <leader>ja — attach debugger to port 5005
  - <leader>js — stop the app
  - <leader>jo — show / hide the app's output
  - <leader>je — list endpoints (@GetMapping etc.), jump to one
  - <leader>jb — list beans
  - <leader>jS — all Spring symbols
  - <leader>jA — add starters to pom.xml / build.gradle (<Tab> marks several)
  - <leader>jD — dependency tree
  - <leader>jh — open requests.http for the project (port read from application.properties / .yml / .yaml)
  - :SpringBoot — pick Beans / RequestMappings / Annotations / Prototype (plugin's own command)
  - in application.yml / .properties: completion, hover docs, errors for unknown keys
  - gd on a ${property} in @Value jumps to it in application.yml
  - snippets: restcontroller, service, repository, entity, getmapping, postmapping,
    putmapping, deletemapping, configprops, configuration, bean, controlleradvice,
    springboottest, webmvctest, datajpatest, value, logger

  HTTP client (kulala, in .http files)
  - <leader>Rs — send request under cursor
  - <leader>Rr — replay last request
  - <leader>Rt — toggle headers / body
  - <leader>Re — pick environment
  - <leader>Rc — copy as curl, <leader>RC — paste from curl

  Database (dadbod)
  - <leader>D — toggle database UI (add a connection with A, open a query buffer)
    (<leader>D is also the start of the penguin keys: pause after it to open the database UI)
  - <leader>S in a query buffer — run the query

  Debugging (DAP)
  - <leader>db — toggle breakpoint
  - <leader>dB — breakpoint with condition
  - <leader>dc — run / continue
  - <leader>da — run with args
  - <leader>dC — run to cursor
  - <leader>dg — go to line (no execute)
  - <leader>di — step into
  - <leader>do — step out
  - <leader>dO — step over
  - <leader>dj — down stack frame
  - <leader>dk — up stack frame
  - <leader>dl — run last
  - <leader>dP — pause
  - <leader>dr — toggle REPL
  - <leader>ds — session
  - <leader>dt — terminate
  - <leader>dw — hover widgets
  - <leader>du — toggle debug UI (dap-ui)
  - <leader>de — eval expression (normal/visual)

  Test Runner (neotest; first time run :NeotestJava setup)
  - <leader>tt — run all tests in current file
  - <leader>tr — run nearest test
  - <leader>tT — run all test files
  - <leader>td — debug nearest test
  - <leader>tl — run last
  - <leader>ts — test tree / summary panel
  - <leader>to — show output, <leader>tO — output panel
  - <leader>tS — stop
  - <leader>tW — watch file (re-run on save)
  - pass / fail signs show in the gutter

  Java Test Runner (jdtls, in Java files)
  - <leader>tj — run nearest test
  - <leader>tJ — run all tests in current class
  - <leader>tp — pick a test to run

  Java (jdtls) — in Java files
  - <leader>co — organize imports
  - <leader>cxv — extract variable (normal/visual)
  - <leader>cxc — extract constant (normal/visual)
  - <leader>cxm — extract method (visual)
  - <leader>cgs — go to super implementation
  - <leader>cgS — go to test subjects
  - saving a Java file auto-formats it (google-java-format, 4-space AOSP style)
  - completion never suggests java.awt.*, com.sun.*, sun.*, jdk.* (no more java.awt.List)
  - breakpoints (<leader>db) work in test files too, then <leader>td (neotest) or <leader>tj / <leader>tJ (jdtls) to debug the test

  Plugins / tools
  - <leader>l — Lazy (plugin manager: update, check)
  - <leader>cm — Mason (install LSPs, formatters, linters)

  Fun
  - <leader>Dd — hatch penguin (capital D; lowercase <leader>d is the debugger)
  - <leader>DK — cook penguin
  - <leader>DA — cook all penguins
  - <leader>fml — make it rain
  - <leader>fmg — game of life

  Outside vim (Windows / Chrome)
  - Alt + Tab — switch apps in Windows
  - Ctrl + Tab / Ctrl + Shift + Tab — next / previous tab in Chrome
