package kb.cli

import kb.domain.*
import kb.calendar.*
import kb.config.*
import kb.fetcher.*
import kb.store.*
import kb.query.*
import kb.editor.*
import kb.render.*
import kb.store.*
import kb.capture.*
import std.collection.*
import std.time.*
import std.env.*
import std.convert.*

// ============================================================
// KbException — 应用异常基类
// ============================================================
public open class KbException <: Exception {
    public init(message: String) {
        super(message)
    }
}

public class ConfigException <: KbException {
    public init(message: String) {
        super(message)
    }
}

// ============================================================
// Command — 命令意图 sealed enum
// ============================================================
public enum Command {
    | Init
    | Today
    | Tomorrow
    | Yesterday
    | Day(String)           // kb day <date>
    | Week(Int64)           // kb week <n>
    | CurrentWeek
    | PrevWeek
    | NextWeek
    | Current              // kb current
    | Next                 // kb next
    | Search(String)       // kb search <keyword>
    | All
    | Meta
    | Edit(String, ArrayList<String>)  // kb edit <subcommand> <args...>
    | Refresh
    | Config(ArrayList<String>)        // kb config [set <key> <value>]
    | Help
}

// ============================================================
// AppContext — 应用上下文 (持有各层服务句柄)
// ============================================================
public class AppContext {
    public var config: AppConfig
    public var configRepository: ConfigRepository
    public var scheduleRepository: ScheduleRepository
    public var adapterRegistry: SchoolAdapterRegistry
    public var calendar: SemesterCalendar
    public var queryEngine: QueryEngine
    public var scheduleEditor: ScheduleEditor
    public var renderer: Renderer
    public var themeRegistry: ThemeRegistry
    public var mascotRegistry: MascotRegistry

    public init(config: AppConfig, dataDir: String) {
        this.config = config
        this.configRepository = ConfigRepository(dataDir)
        this.scheduleRepository = ScheduleRepository(dataDir)
        this.adapterRegistry = SchoolAdapterRegistry()
        this.queryEngine = QueryEngine()
        this.scheduleEditor = ScheduleEditor()
        this.themeRegistry = ThemeRegistry()
        this.mascotRegistry = MascotRegistry()

        // 从配置构建日历
        var totalWeeks: Int64 = 18
        match (scheduleRepository.loadBaseline()) {
            case Some(s) => totalWeeks = s.totalWeeks
            case None => ()
        }
        this.calendar = SemesterCalendar(
            config.semesterStartDate,
            config.weekStartDay,
            totalWeeks
        )

        // 从配置构建渲染器
        let theme = themeRegistry.getTheme(config.themeName)
        let mascot = mascotRegistry.getMascot(config.mascotName)
        this.renderer = Renderer(theme, mascot)
    }

    private func loadTotalWeeks(): Int64 {
        match (scheduleRepository.loadBaseline()) {
            case Some(s) => s.totalWeeks
            case None => 18
        }
    }

    public func reloadRenderer(): Unit {
        let theme = themeRegistry.getTheme(config.themeName)
        let mascot = mascotRegistry.getMascot(config.mascotName)
        this.renderer = Renderer(theme, mascot)
    }

    public func reloadCalendar(): Unit {
        let totalWeeks = loadTotalWeeks()
        this.calendar = SemesterCalendar(
            config.semesterStartDate,
            config.weekStartDay,
            totalWeeks
        )
    }
}

// ============================================================
// CliParser — 命令行解析器
// ============================================================
public class CliParser {
    public init() {}

    public func parse(args: Array<String>): Command {
        if (args.size == 0) {
            return Command.Today
        }

        let cmd = toLowerCli(args[0])

        match (cmd) {
            case "init" => Command.Init
            case "today" => Command.Today
            case "tomorrow" => Command.Tomorrow
            case "yesterday" => Command.Yesterday
            case "day" =>
                if (args.size >= 2) {
                    Command.Day(args[1])
                } else {
                    Command.Today
                }
            case "week" =>
                if (args.size >= 2) {
                    match (Int64.tryParse(args[1])) {
                        case Some(n) => Command.Week(n)
                        case None => Command.CurrentWeek
                    }
                } else {
                    Command.CurrentWeek
                }
            case "current" => Command.Current
            case "next" => Command.Next
            case "search" =>
                if (args.size >= 2) {
                    Command.Search(args[1])
                } else {
                    Command.Help
                }
            case "all" => Command.All
            case "meta" => Command.Meta
            case "edit" =>
                let subArgs = ArrayList<String>()
                for (i in 1..args.size) {
                    subArgs.add(args[i])
                }
                Command.Edit(args.get(1) ?? "", subArgs)
            case "refresh" => Command.Refresh
            case "config" =>
                let subArgs = ArrayList<String>()
                for (i in 1..args.size) {
                    subArgs.add(args[i])
                }
                Command.Config(subArgs)
            case "help" => Command.Help
            case _ => Command.Today   // 默认今天
        }
    }

    private func toLowerCli(s: String): String {
        var result = ""
        for (c in s.runes()) {
            match (c) {
                case 'A' => result += "a"
                case 'B' => result += "b"
                case 'C' => result += "c"
                case 'D' => result += "d"
                case 'E' => result += "e"
                case 'F' => result += "f"
                case 'G' => result += "g"
                case 'H' => result += "h"
                case 'I' => result += "i"
                case 'J' => result += "j"
                case 'K' => result += "k"
                case 'L' => result += "l"
                case 'M' => result += "m"
                case 'N' => result += "n"
                case 'O' => result += "o"
                case 'P' => result += "p"
                case 'Q' => result += "q"
                case 'R' => result += "r"
                case 'S' => result += "s"
                case 'T' => result += "t"
                case 'U' => result += "u"
                case 'V' => result += "v"
                case 'W' => result += "w"
                case 'X' => result += "x"
                case 'Y' => result += "y"
                case 'Z' => result += "z"
                case _ => result += "${c}"
            }
        }
        result
    }
}

// ============================================================
// CommandDispatcher — 命令分发器 (编排所有副作用)
// ============================================================
public class CommandDispatcher {
    let context: AppContext

    public init(context: AppContext) {
        this.context = context
    }

    public func dispatch(command: Command): Unit {
        match (command) {
            case Init => handleInit()
            case Today => handleToday()
            case Tomorrow => handleTomorrow()
            case Yesterday => handleYesterday()
            case Day(d) => handleDay(d)
            case Week(w) => handleWeek(w)
            case CurrentWeek => handleCurrentWeek()
            case PrevWeek => handlePrevWeek()
            case NextWeek => handleNextWeek()
            case Current => handleCurrent()
            case Next => handleNext()
            case Search(kw) => handleSearch(kw)
            case All => handleAll()
            case Meta => handleMeta()
            case Edit(sub, args) => handleEdit(sub, args)
            case Refresh => handleRefresh()
            case Config(args) => handleConfig(args)
            case Help => printHelp()
        }
    }

    // ============ 初始化 ============
    private func handleInit(): Unit {
        println(context.mascotRegistry.getMascot(context.config.mascotName).greeting())
        println("=== kb 课表初始化向导 ===\n")

        // ====== 第一步：获取课表数据 ======
        println("第一步：获取课表数据")
        println("──────────────────────────────────────────")
        println("请按以下步骤操作：")
        println("")
        println("  1. 打开浏览器，访问教务系统:")
        println("     https://jwxt.neu.edu.cn")
        println("")
        println("  2. 使用统一身份认证登录")
        println("")
        println("  3. 进入「我的课表」页面")
        println("")
        println("  4. 按 F12 打开开发者工具")
        println("")
        println("  5. 切换到 Network（网络）标签")
        println("")
        println("  6. 在筛选框中输入: getMyScheduleDetail")
        println("")
        println("  7. 点击找到的请求 → 右侧 Response（响应）标签")
        println("")
        println("  8. 复制全部响应内容 (Ctrl+A → Ctrl+C)")
        println("")
        println("  9. 将内容粘贴到下方，然后连续按两次回车表示结束:")
        println("──────────────────────────────────────────")

        // 读取多行 JSON 输入，直到连续两次回车（空行）
        var jsonContent = ""
        var prevLineEmpty = false
        var done = false
        while (!done) {
            match (getStdIn().readln()) {
                case Some(line) =>
                    let trimmed = line.trimEnd()
                    if (trimmed.size == 0 && jsonContent.size > 0 && prevLineEmpty) {
                        // 连续两个空行 → 结束输入
                        done = true
                    } else if (trimmed.size == 0 && jsonContent.size > 0) {
                        prevLineEmpty = true
                    } else if (trimmed.size > 0) {
                        if (prevLineEmpty) {
                            // 之前的空行保留为换行
                            jsonContent += "\n"
                        }
                        jsonContent += trimmed
                        prevLineEmpty = false
                    }
                case None => done = true
            }
        }

        if (jsonContent.size == 0) {
            println("\n未检测到输入，初始化取消")
            println("您可以稍后重新运行 kb init")
            return
        }

        // 解析 JSON 并提取课表
        println("\n正在解析课表数据...")
        let extractor = NeuScheduleExtractor()

        var extractionResult = ExtractionResult(
            Semester.empty(),
            None, Weekday.Sunday, 20,
            ArrayList<String>()
        )
        try {
            extractionResult = extractor.extract(jsonContent)
        } catch (e: Exception) {
            println("课表数据解析失败: ${e.message}")
            println("请检查粘贴的内容是否为完整的 JSON 响应")
            println("您可以稍后重新运行 kb init")
            return
        }

        var semester = extractionResult.semester
        var startDate = "2025-09-01"
        var totalWeeks = extractionResult.detectedTotalWeeks
        var weekStartDay = Weekday.Sunday

        // 显示 JSON 中 datas 下的字段
        if (extractionResult.datasKeys.size > 0) {
            var keyList = ""
            for (k in extractionResult.datasKeys) {
                if (keyList.size > 0) { keyList += ", " }
                keyList += k
            }
            println("检测到数据字段: ${keyList}")
        }
        println("周首日: ${weekStartDay.toChinese()}")
        println("学期总周数: ${totalWeeks} (从课表数据推算)")

        // 判断是否解析到了有效数据
        if (semester.sessionCount() == 0) {
            println("警告: 未能从数据中解析到排课信息")
            println("请确认:")
            println("  1. 是否复制了 getMyScheduleDetail.do 的完整响应")
            println("  2. 响应中是否包含 arrangedList 数据")
            println("")
            println("是否继续仅保存配置? (y/n) [y]: ")
            let cont = readLineOr("y")
            if (toLowerCli(cont) == "n") {
                println("初始化取消")
                return
            }
        } else {
            println("解析成功! 共 ${semester.sessionCount()} 条排课, ${semester.courseCount()} 门课程")
        }

        // 询问学期第一天
        println("")
        print("学期第一周第一天 (例: 2025-09-01): ")
        startDate = readLineOr(startDate)

        // ====== 界面设置 ======
        println("\n界面设置")
        println("──────────────────────────────────────────")
        print("主题 (default/dark/warm) [default]: ")
        let themeName = readLineOr("default")

        print("吉祥物 (cat/dog) [cat]: ")
        let mascotName = readLineOr("cat")

        // ====== 构建并保存配置 ======
        // 获取学校标识（从现有配置或默认 NEU）
        let schoolId = "NEU"
        let scheduleUrl = "https://jwxt.neu.edu.cn/jwapp/sys/homeapp/home/index.html"

        let config = AppConfig(
            schoolId,
            scheduleUrl,
            "",     // 不再存储学号
            "",     // 不再存储密码
            startDate,
            weekStartDay,
            themeName,
            mascotName
        )

        // 获取全局数据目录（从 ConfigRepository 反推）
        // ConfigRepository 已经在 AppContext 中持有，直接保存即可
        match (context.configRepository.save(config)) {
            case true => println("\n配置已保存")
            case false =>
                println("\n配置保存失败!")
                return
        }

        // 如果有解析到的课表，保存基线
        if (semester.sessionCount() > 0) {
            // 用正确的学期参数重建 Semester
            let finalSemester = Semester(
                semester.courses,
                semester.sessions,
                semester.periodTable,
                startDate,
                totalWeeks,
                weekStartDay
            )
            context.scheduleRepository.saveBaseline(finalSemester)
        }

        context.config = config
        context.reloadRenderer()
        context.reloadCalendar()

        println("初始化完成!")
        println("数据存储在全局目录，现在可以在任意目录输入 kb 查看课表")
        println("试试: kb today  /  kb week 1  /  kb all")
    }

    // ============ 查询命令 ============
    private func handleToday(): Unit {
        let semester = context.scheduleRepository.loadEffectiveSemester()
        let today = todayString()
        let result = context.queryEngine.execute(
            Query.Today, semester, context.calendar, today, nowTimeString()
        )
        println(context.renderer.render(result))
    }

    private func handleTomorrow(): Unit {
        let semester = context.scheduleRepository.loadEffectiveSemester()
        let today = todayString()
        let result = context.queryEngine.execute(
            Query.Tomorrow, semester, context.calendar, today, nowTimeString()
        )
        println(context.renderer.render(result))
    }

    private func handleYesterday(): Unit {
        let semester = context.scheduleRepository.loadEffectiveSemester()
        let today = todayString()
        let result = context.queryEngine.execute(
            Query.Yesterday, semester, context.calendar, today, nowTimeString()
        )
        println(context.renderer.render(result))
    }

    private func handleDay(date: String): Unit {
        let semester = context.scheduleRepository.loadEffectiveSemester()
        let result = context.queryEngine.execute(
            Query.Day(date), semester, context.calendar, date, "12:00"
        )
        println(context.renderer.render(result))
    }

    private func handleWeek(week: Int64): Unit {
        let semester = context.scheduleRepository.loadEffectiveSemester()
        let today = todayString()
        let result = context.queryEngine.execute(
            Query.Week(week), semester, context.calendar, today, nowTimeString()
        )
        println(context.renderer.render(result))
    }

    private func handleCurrentWeek(): Unit {
        let semester = context.scheduleRepository.loadEffectiveSemester()
        let today = todayString()
        let result = context.queryEngine.execute(
            Query.CurrentWeek, semester, context.calendar, today, nowTimeString()
        )
        println(context.renderer.render(result))
    }

    private func handlePrevWeek(): Unit {
        let semester = context.scheduleRepository.loadEffectiveSemester()
        let today = todayString()
        let result = context.queryEngine.execute(
            Query.PrevWeek, semester, context.calendar, today, nowTimeString()
        )
        println(context.renderer.render(result))
    }

    private func handleNextWeek(): Unit {
        let semester = context.scheduleRepository.loadEffectiveSemester()
        let today = todayString()
        let result = context.queryEngine.execute(
            Query.NextWeek, semester, context.calendar, today, nowTimeString()
        )
        println(context.renderer.render(result))
    }

    private func handleCurrent(): Unit {
        let semester = context.scheduleRepository.loadEffectiveSemester()
        let today = todayString()
        let result = context.queryEngine.execute(
            Query.CurrentClass(nowTimeString()), semester, context.calendar, today, nowTimeString()
        )
        println(context.renderer.render(result))
    }

    private func handleNext(): Unit {
        let semester = context.scheduleRepository.loadEffectiveSemester()
        let today = todayString()
        let result = context.queryEngine.execute(
            Query.NextClass(nowTimeString()), semester, context.calendar, today, nowTimeString()
        )
        println(context.renderer.render(result))
    }

    private func handleSearch(keyword: String): Unit {
        let semester = context.scheduleRepository.loadEffectiveSemester()
        let today = todayString()
        let result = context.queryEngine.execute(
            Query.Search(keyword), semester, context.calendar, today, nowTimeString()
        )
        println(context.renderer.render(result))
    }

    private func handleAll(): Unit {
        let semester = context.scheduleRepository.loadEffectiveSemester()
        let today = todayString()
        let result = context.queryEngine.execute(
            Query.All, semester, context.calendar, today, nowTimeString()
        )
        println(context.renderer.render(result))
    }

    private func handleMeta(): Unit {
        let semester = context.scheduleRepository.loadEffectiveSemester()
        let today = todayString()
        let result = context.queryEngine.execute(
            Query.Meta, semester, context.calendar, today, nowTimeString()
        )
        println(context.renderer.render(result))
    }

    // ============ 编辑命令 ============
    private func handleEdit(sub: String, args: ArrayList<String>): Unit {
        let semester = context.scheduleRepository.loadEffectiveSemester()
        let editor = context.scheduleEditor

        match (sub) {
            case "add" =>
                if (args.size < 7) {
                    println("用法: kb edit add <课程名> <课程代码> <教师> <星期(0-6)> <开始节次> <结束节次> <地点> [周次范围]")
                    return
                }
                let name = args[0]
                let code = args[1]
                let teacher = args[2]
                let wd = Weekday.fromIndex(Int64.tryParse(args[3]) ?? 1)
                let sp = Int64.tryParse(args[4]) ?? 1
                let ep = Int64.tryParse(args[5]) ?? 2
                let loc = args[6]

                let course = Course(name, code, teacher)
                let ts = TimeSlot(wd, sp, ep)
                let wp = if (args.size >= 9) {
                    let ws = Int64.tryParse(args[7]) ?? 1
                    let we = Int64.tryParse(args[8]) ?? 18
                    WeekPattern.fromRange(ws, we)
                } else {
                    WeekPattern.fromRange(1, 18)
                }
                let session = CourseSession(course, ts, loc, wp)

                match (editor.createAddSession(session, semester)) {
                    case EditResult.Ok(edit) =>
                        let edits = context.scheduleRepository.loadEdits()
                        edits.add(edit)
                        context.scheduleRepository.saveEdits(edits)
                        println("已添加课程: ${name}")
                    case EditResult.Err(msg) =>
                        println("添加失败: ${msg}")
                }

            case "remove" =>
                if (args.size < 1) {
                    println("用法: kb edit remove <sessionId>")
                    return
                }
                match (editor.createRemoveSession(args[0], semester)) {
                    case EditResult.Ok(edit) =>
                        let edits = context.scheduleRepository.loadEdits()
                        edits.add(edit)
                        context.scheduleRepository.saveEdits(edits)
                        println("已删除排课: ${args[0]}")
                    case EditResult.Err(msg) =>
                        println("删除失败: ${msg}")
                }

            case "modify" =>
                if (args.size < 2) {
                    println("用法: kb edit modify <sessionId> <field> <value>")
                    return
                }
                let sid = args[0]
                let field = toLowerCli(args[1])
                let value = args.get(2) ?? ""

                var newLocation: ?String = None
                if (field == "location") { newLocation = Some(value) }
                var newTeacher: ?String = None
                if (field == "teacher") { newTeacher = Some(value) }

                match (editor.createModifySession(sid, newLocation, newTeacher, None, semester)) {
                    case EditResult.Ok(edit) =>
                        let edits = context.scheduleRepository.loadEdits()
                        edits.add(edit)
                        context.scheduleRepository.saveEdits(edits)
                        println("已修改排课: ${sid}")
                    case EditResult.Err(msg) =>
                        println("修改失败: ${msg}")
                }

            case "week" =>
                if (args.size < 3) {
                    println("用法: kb edit week <sessionId> <week> <action> [newLocation]")
                    return
                }
                let sid = args[0]
                let wk = Int64.tryParse(args[1]) ?? 0
                let act = args[2]
                var newLoc: ?String = None
                if (args.size >= 4) { newLoc = Some(args[3]) }

                match (editor.createWeekOverride(sid, wk, act, newLoc, semester)) {
                    case EditResult.Ok(edit) =>
                        let edits = context.scheduleRepository.loadEdits()
                        edits.add(edit)
                        context.scheduleRepository.saveEdits(edits)
                        println("已设置第${wk}周覆盖: ${act}")
                    case EditResult.Err(msg) =>
                        println("周次覆盖失败: ${msg}")
                }

            case _ =>
                println("编辑子命令: add / remove / modify / week")
                println("  kb edit add <name> <code> <teacher> <weekday> <start> <end> <location>")
                println("  kb edit remove <sessionId>")
                println("  kb edit modify <sessionId> <field> <value>")
                println("  kb edit week <sessionId> <week> <action>")
        }
    }

    // ============ 刷新 ============
    private func handleRefresh(): Unit {
        println("刷新课表需要重新获取教务系统数据")
        println("请运行 kb init 并重新粘贴课表 JSON 数据来完成刷新")
        println("")
        println("或者，如果您有 getMyScheduleDetail.do 的最新响应 JSON：")
        println("  1. 在浏览器中登录教务系统")
        println("  2. 进入课表页面")
        println("  3. F12 → Network → getMyScheduleDetail → Response")
        println("  4. 复制响应内容")
        println("")
        println("然后运行: kb refresh --json <粘贴内容>")
    }

    // ============ 配置 ============
    private func handleConfig(args: ArrayList<String>): Unit {
        if (args.size == 0) {
            // 显示当前配置
            println("=== 当前配置 ===")
            println("学校: ${context.config.schoolId}")
            println("课表网址: ${context.config.scheduleUrl}")
            println("账号: ${context.config.credentials.masked()}")
            println("学期开始: ${context.config.semesterStartDate}")
            println("周首日: ${context.config.weekStartDay.toChinese()}")
            println("主题: ${context.config.themeName}")
            println("吉祥物: ${context.config.mascotName}")
            return
        }

        if (args[0] == "set" && args.size >= 3) {
            let key = args[1]
            let value = args[2]
            match (key) {
                case "theme" =>
                    context.config.themeName = value
                    context.reloadRenderer()
                case "mascot" =>
                    context.config.mascotName = value
                    context.reloadRenderer()
                case "weekStartDay" =>
                    context.config.weekStartDay = if (value == "周日") { Weekday.Sunday } else { Weekday.Monday }
                    context.reloadCalendar()
                case "semesterStartDate" =>
                    context.config.semesterStartDate = value
                    context.reloadCalendar()
                case _ =>
                    println("可配置项: theme, mascot, weekStartDay, semesterStartDate")
                    return
            }
            context.configRepository.save(context.config)
            println("配置已更新: ${key} = ${value}")
        } else if (args[0] == "themes") {
            println("可用主题:")
            for (t in context.themeRegistry.availableThemes()) {
                println("  - ${t}")
            }
        } else if (args[0] == "mascots") {
            println("可用吉祥物:")
            for (m in context.mascotRegistry.availableMascots()) {
                println("  - ${m}")
            }
        } else {
            println("用法: kb config [set <key> <value>] [themes] [mascots]")
        }
    }

    // ============ 帮助 ============
    private func printHelp(): Unit {
        println(context.mascotRegistry.getMascot(context.config.mascotName).greeting())
        println("kb — 智能终端课表工具\n")
        println("查询命令:")
        println("  kb                查看今天课表")
        println("  kb today          查看今天课表")
        println("  kb tomorrow       查看明天课表")
        println("  kb yesterday      查看昨天课表")
        println("  kb day <date>     查看指定日期课表")
        println("  kb week [n]       查看第n周课表(默认当前周)")
        println("  kb current        查看当前正在上的课")
        println("  kb next           查看下一节课")
        println("  kb search <kw>    搜索课程/教师/地点")
        println("  kb all            查看全部课表")
        println("  kb meta           查看学期信息")
        println("")
        println("编辑命令:")
        println("  kb edit add <name> <code> <teacher> <weekday> <start> <end> <location>")
        println("  kb edit remove <sessionId>")
        println("  kb edit modify <sessionId> <field> <value>")
        println("  kb edit week <sessionId> <week> <action>")
        println("")
        println("管理命令:")
        println("  kb init           初始化配置")
        println("  kb refresh        刷新课表")
        println("  kb config         查看配置")
        println("  kb config set <k> <v>  修改配置")
        println("  kb help           显示帮助")
    }

    // ============ 辅助方法 ============

    private func todayString(): String {
        let full = DateTime.now().toString()
        let parts = full.split("T")
        parts[0]
    }

    private func nowTimeString(): String {
        let now = DateTime.now()
        let hour = now.hour
        let min = now.minute
        let hStr = if (hour < 10) { "0${hour}" } else { "${hour}" }
        let mStr = if (min < 10) { "0${min}" } else { "${min}" }
        "${hStr}:${mStr}"
    }

    private func readLineOr(default_: String): String {
        match (getStdIn().readln()) {
            case Some(line) =>
                if (line.size == 0) { default_ } else { line }
            case None => default_
        }
    }

    private func toLowerCli(s: String): String {
        var result = ""
        for (c in s.runes()) {
            match (c) {
                case 'A' => result += "a"
                case 'B' => result += "b"
                case 'C' => result += "c"
                case 'D' => result += "d"
                case 'E' => result += "e"
                case 'F' => result += "f"
                case 'G' => result += "g"
                case 'H' => result += "h"
                case 'I' => result += "i"
                case 'J' => result += "j"
                case 'K' => result += "k"
                case 'L' => result += "l"
                case 'M' => result += "m"
                case 'N' => result += "n"
                case 'O' => result += "o"
                case 'P' => result += "p"
                case 'Q' => result += "q"
                case 'R' => result += "r"
                case 'S' => result += "s"
                case 'T' => result += "t"
                case 'U' => result += "u"
                case 'V' => result += "v"
                case 'W' => result += "w"
                case 'X' => result += "x"
                case 'Y' => result += "y"
                case 'Z' => result += "z"
                case _ => result += "${c}"
            }
        }
        result
    }
}
