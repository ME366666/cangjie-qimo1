package kb

import kb.cli.*
import kb.config.*
import kb.store.*
import kb.domain.*
import std.fs.*
import std.collection.*
import std.env.*

// ============================================================
// kb — 智能终端课表工具 主入口
// ============================================================
main(args: Array<String>): Int64 {
    try {
        // 始终使用全局配置目录 ~/.kb/
        let dataDir = getGlobalConfigDir()
        ensureGlobalDir(dataDir)

        // 尝试从旧 ./kb_data 迁移数据
        tryMigrateOldData(dataDir)

        // 尝试加载已有配置
        let configRepo = ConfigRepository(dataDir)
        let config = match (configRepo.load()) {
            case Some(cfg) => cfg
            case None =>
                // 检查是否是 init 命令
                let hasInit = (args.size >= 1 && isInitArg(args[0])) ||
                              (args.size >= 2 && isInitArg(args[1]))
                if (hasInit) {
                    let initConfig = AppConfig.defaultConfig()
                    let context = AppContext(initConfig, dataDir)
                    let dispatcher = CommandDispatcher(context)
                    dispatcher.dispatch(Command.Init)
                    return 0
                }
                println("欢迎使用 kb — 智能终端课表工具!")
                println("首次使用请运行: kb init")
                return 0
        }

        // 构建应用上下文
        let context = AppContext(config, dataDir)

        // 解析命令行参数
        let parser = CliParser()
        let cmdArgs = getCommandArgs(args)
        let command = parser.parse(cmdArgs)

        // 分发命令
        let dispatcher = CommandDispatcher(context)
        dispatcher.dispatch(command)

        return 0
    } catch (e: Exception) {
        println("错误: ${e.message}")
        return 1
    }
}

// ============================================================
// 全局配置目录: ~/.kb/
// 在 Windows 下为 %USERPROFILE%\.kb
// 在 Unix 下为 $HOME/.kb
// ============================================================
func getGlobalConfigDir(): String {
    // 通过 std.env.getVariable 获取环境变量
    try {
        let userProfile = getVariable("USERPROFILE")
        match (userProfile) {
            case Some(p) =>
                let normalized = normalizePath(p)
                return "${normalized}/.kb"
            case None => ()
        }
    } catch (_) {
        ()
    }
    try {
        let home = getVariable("HOME")
        match (home) {
            case Some(p) =>
                let normalized = normalizePath(p)
                return "${normalized}/.kb"
            case None => ()
        }
    } catch (_) {
        ()
    }
    // 最终回退
    "./kb_data"
}

func normalizePath(p: String): String {
    var result = ""
    for (c in p.runes()) {
        match (c) {
            case '\\' => result += "/"
            case _ => result += "${c}"
        }
    }
    result
}

func ensureGlobalDir(dataDir: String): Unit {
    let dirPath = Path(dataDir)
    if (!exists(dirPath)) {
        try {
            Directory.create(dirPath, recursive: true)
        } catch (_) {
            ()
        }
    }
}

// ============================================================
// 旧数据迁移: 如果当前目录有 ./kb_data/ 且全局目录无 config.txt
// ============================================================
func tryMigrateOldData(globalDir: String): Unit {
    let oldConfigPath = Path("./kb_data/config.txt")
    let newConfigPath = Path("${globalDir}/config.txt")
    if (exists(oldConfigPath) && !exists(newConfigPath)) {
        // 迁移 config.txt
        migrateFile("./kb_data/config.txt", "${globalDir}/config.txt")
        // 迁移 baseline.txt
        migrateFile("./kb_data/baseline.txt", "${globalDir}/baseline.txt")
        // 迁移 edits.txt
        migrateFile("./kb_data/edits.txt", "${globalDir}/edits.txt")
    }
}

func migrateFile(src: String, dst: String): Unit {
    try {
        let bytes = File.readFrom(Path(src))
        File.writeTo(Path(dst), bytes)
    } catch (_) {
        ()
    }
}

// ============================================================
// 命令行参数辅助
// ============================================================
func sliceArgs(arr: Array<String>, start: Int64): Array<String> {
    if (start >= arr.size) {
        return []
    }
    let size = arr.size - start
    var result = Array<String>(size, {_ => ""})
    for (i in 0..size) {
        result[i] = arr[start + i]
    }
    result
}

func isProgramPath(s: String): Bool {
    s.contains(".exe") || s.contains("/") || s.contains("\\")
}

func getCommandArgs(args: Array<String>): Array<String> {
    if (args.size >= 1 && isProgramPath(args[0])) {
        sliceArgs(args, 1)
    } else {
        args
    }
}

func isInitArg(s: String): Bool {
    s == "init" || s == "INIT" || s == "Init"
}
