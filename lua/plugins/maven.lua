return {
  {
    dir = vim.fn.stdpath("config"),
    name = "maven-keymaps",
    lazy = false,
    dependencies = { "akinsho/toggleterm.nvim" },
    config = function()
      local project = require("config.project")
      local run_in_term = project.run_in_term

      -- sh script that builds, then runs the jar the build actually produced
      -- (name-version.jar, a custom finalName, ...), skipping sources/javadoc jars,
      -- Gradle's -plain.jar and the original-*.jar left behind by shade/spring-boot repackaging
      local build_and_run = [[
cd %s || exit 1
echo Building...
%s || exit 1
for j in %s/*.jar; do
  [ -e "$j" ] || continue
  n=$(basename "$j" .jar)
  case "$n" in
    *-sources|*-javadoc|*-plain|original-*) continue ;;
  esac
  echo "Running $(basename "$j")..."
  exec java -jar "$j"
done
echo "No runnable jar found in %s/"
]]

      -- Maven or Gradle task names for each action
      local tasks = {
        build = { maven = "clean package -q", gradle = "clean build -q" },
        test = { maven = "test", gradle = "test" },
        clean = { maven = "clean", gradle = "clean" },
        package = { maven = "package", gradle = "build" },
      }

      -- Run a build task in the project root (wrapper if the project has one)
      local function run_task(action)
        local root, tool = project.require_root()
        if not root then
          return
        end
        run_in_term(project.cd_and(root, project.build_cmd(root, tool) .. " " .. tasks[action][tool]))
      end
      local join = project.join

      local function write_file(path, content)
        vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
        local f, err = io.open(path, "w")
        if not f then
          vim.notify("Failed to write: " .. path .. "\n" .. (err or ""), vim.log.levels.ERROR)
          return
        end
        f:write(content)
        f:close()
      end

      vim.keymap.set("n", "<leader>mn", function()
        local name = vim.fn.input("Project name: ")
        if name == "" then
          return
        end
        local group = vim.fn.input("Group ID (default: com.example): ")
        if group == "" then
          group = "com.example"
        end
        local pkg = group:gsub("%.", "/")
        local cwd = vim.fn.getcwd()
        local base = join(cwd, name)
        local main_file = join(base, "src", "main", "java", pkg, "Main.java")

        write_file(
          join(base, "pom.xml"),
          string.format(
            [[<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0
                             http://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>
    <groupId>%s</groupId>
    <artifactId>%s</artifactId>
    <version>1.0-SNAPSHOT</version>
    <packaging>jar</packaging>
    <properties>
        <maven.compiler.release>25</maven.compiler.release>
        <project.build.sourceEncoding>UTF-8</project.build.sourceEncoding>
        <mainClass>%s.Main</mainClass>
    </properties>
    <dependencies>
        <dependency>
            <groupId>org.junit.jupiter</groupId>
            <artifactId>junit-jupiter</artifactId>
            <version>5.10.2</version>
            <scope>test</scope>
        </dependency>
    </dependencies>
    <build>
        <finalName>%s</finalName>
        <plugins>
            <plugin>
                <groupId>org.apache.maven.plugins</groupId>
                <artifactId>maven-compiler-plugin</artifactId>
                <version>3.13.0</version>
            </plugin>
            <plugin>
                <groupId>org.apache.maven.plugins</groupId>
                <artifactId>maven-surefire-plugin</artifactId>
                <version>3.2.5</version>
            </plugin>
            <plugin>
                <groupId>org.apache.maven.plugins</groupId>
                <artifactId>maven-jar-plugin</artifactId>
                <version>3.4.1</version>
                <configuration>
                    <archive>
                        <manifest>
                            <mainClass>${mainClass}</mainClass>
                        </manifest>
                    </archive>
                </configuration>
            </plugin>
            <plugin>
                <groupId>org.codehaus.mojo</groupId>
                <artifactId>exec-maven-plugin</artifactId>
                <version>3.2.0</version>
                <configuration>
                    <mainClass>${mainClass}</mainClass>
                </configuration>
            </plugin>
        </plugins>
    </build>
</project>]],
            group,
            name,
            group,
            name
          )
        )

        write_file(
          main_file,
          string.format(
            [[package %s;

public class Main {
    public static void main(String[] args) {
        System.out.println("Hello from %s!");
        System.out.println("Java version: " + System.getProperty("java.version"));
    }
}]],
            group,
            name
          )
        )

        write_file(
          join(base, "src", "test", "java", pkg, "MainTest.java"),
          string.format(
            [[package %s;

import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class MainTest {
    @Test
    void sampleTest() {
        assertTrue(true, "Placeholder test passes");
    }
}]],
            group
          )
        )

        write_file(join(base, ".gitignore"), "target/\n*.class\n*.jar\n.idea/\n*.iml\n.vscode/\n")
        vim.fn.mkdir(join(base, "src", "main", "resources"), "p")
        vim.fn.mkdir(join(base, "src", "test", "resources"), "p")
        vim.notify("Project '" .. name .. "' created! Use <leader>mb to build.", vim.log.levels.INFO)
        vim.cmd("edit " .. vim.fn.fnameescape(main_file))
      end, { desc = "Maven: New project" })

      vim.keymap.set("n", "<leader>mb", function()
        local root, tool = project.require_root()
        if not root then
          return
        end
        local build = project.build_cmd(root, tool) .. " " .. tasks.build[tool]
        local jars = tool == "maven" and "target" or join("build", "libs")
        local script = vim.fn.tempname() .. ".sh"
        vim.fn.writefile(vim.split(string.format(build_and_run, project.quote(root), build, jars, jars), "\n"), script)
        run_in_term("sh " .. project.quote(script))
      end, { desc = "Maven: Build & Run" })

      vim.keymap.set("n", "<leader>mr", function()
        local root, tool = project.require_root()
        if not root then
          return
        end
        local task
        if project.is_spring(root) then
          task = tool == "maven" and "spring-boot:run" or "bootRun"
        else
          task = tool == "maven" and "exec:java" or "run"
        end
        run_in_term(project.cd_and(root, project.build_cmd(root, tool) .. " " .. task))
      end, { desc = "Maven: Run" })

      vim.keymap.set("n", "<leader>mt", function()
        run_task("test")
      end, { desc = "Maven: Test" })

      vim.keymap.set("n", "<leader>mc", function()
        run_task("clean")
      end, { desc = "Maven: Clean" })

      vim.keymap.set("n", "<leader>mp", function()
        run_task("package")
      end, { desc = "Maven: Package JAR" })

      local ok, wk = pcall(require, "which-key")
      if ok then
        wk.add({
          { "<leader>m", group = "Maven/Gradle" },
          { "<leader>mn", desc = "New project" },
          { "<leader>mb", desc = "Build & Run" },
          { "<leader>mr", desc = "Run" },
          { "<leader>mt", desc = "Test" },
          { "<leader>mc", desc = "Clean" },
          { "<leader>mp", desc = "Package JAR" },
        })
      end
    end,
  },
}
