package kb.capture

import kb.domain.*
import std.collection.*
import std.convert.*

// ============================================================
// ExtractionResult — 提取结果（含自动检测的元数据）
// ============================================================
public struct ExtractionResult {
    public let semester: Semester
    public let detectedStartDate: ?String
    public let detectedWeekStartDay: Weekday
    public let detectedTotalWeeks: Int64
    public let datasKeys: ArrayList<String>

    public init(semester: Semester, detectedStartDate: ?String,
                detectedWeekStartDay: Weekday, detectedTotalWeeks: Int64,
                datasKeys: ArrayList<String>) {
        this.semester = semester
        this.detectedStartDate = detectedStartDate
        this.detectedWeekStartDay = detectedWeekStartDay
        this.detectedTotalWeeks = detectedTotalWeeks
        this.datasKeys = datasKeys
    }
}

// ============================================================
// NeuScheduleExtractor — 从 NEU API JSON 提取课表
// ============================================================
public class NeuScheduleExtractor {
    public init() {}

    /// 从 getMyScheduleDetail.do 的 JSON 响应提取课表 + 元数据
    public func extract(jsonStr: String): ExtractionResult {
        let parser = JsonParser(jsonStr)
        let root = parser.parse()

        var arrangedList = ArrayList<JsonValue>()
        var datasKeys = ArrayList<String>()
        var detectedStartDate: ?String = None
        var detectedWeekStartDay = Weekday.Sunday
        var detectedTotalWeeks: Int64 = 20

        match (root) {
            case JsonObject(map) =>
                match (map.get("datas")) {
                    case Some(JsonObject(datasMap)) =>
                        // 收集 datas 下所有 key（用于调试和元数据检测）
                        for (key in datasMap.keys()) {
                            datasKeys.add(key)
                        }
                        // NEU API 实际路径: datas.getMyScheduleDetail.arrangedList
                        // 先尝试 getMyScheduleDetail，再尝试其他子对象，最后尝试 datas 直接
                        var detailMap: ?HashMap<String, JsonValue> = None
                        match (datasMap.get("getMyScheduleDetail")) {
                            case Some(JsonObject(inner)) => detailMap = Some(inner)
                            case _ => ()
                        }
                        // 如果 getMyScheduleDetail 不存在，遍历 datas 找第一个包含 arrangedList 的对象
                        match (detailMap) {
                            case None =>
                                for (key in datasMap.keys()) {
                                    match (datasMap.get(key)) {
                                        case Some(JsonObject(inner)) =>
                                            match (inner.get("arrangedList")) {
                                                case Some(_) =>
                                                    detailMap = Some(inner)
                                                case None => ()
                                            }
                                        case _ => ()
                                    }
                                }
                            case _ => ()
                        }
                        // 从找到的子对象中提取数据
                        match (detailMap) {
                            case Some(dm) =>
                                detectedStartDate = tryDetectStartDate(dm)
                                match (getWeekCountFromDatas(dm)) {
                                    case Some(w) => detectedTotalWeeks = w
                                    case None => ()
                                }
                                match (dm.get("arrangedList")) {
                                    case Some(JsonArray(arr)) => arrangedList = arr
                                    case _ => ()
                                }
                            case None =>
                                // 回退：直接在 datas 层查找
                                detectedStartDate = tryDetectStartDate(datasMap)
                                match (getWeekCountFromDatas(datasMap)) {
                                    case Some(w) => detectedTotalWeeks = w
                                    case None => ()
                                }
                                match (datasMap.get("arrangedList")) {
                                    case Some(JsonArray(arr)) => arrangedList = arr
                                    case _ => ()
                                }
                        }
                    case _ => ()
                }
            case _ => ()
        }

        var semesterStartDate = "2025-09-01"
        var totalWeeks: Int64 = detectedTotalWeeks
        var weekStartDay = detectedWeekStartDay

        match (detectedStartDate) {
            case Some(d) => semesterStartDate = d
            case None => ()
        }

        if (arrangedList.size == 0) {
            return ExtractionResult(
                Semester(
                    ArrayList<Course>(),
                    ArrayList<CourseSession>(),
                    getDefaultPeriodTable(),
                    semesterStartDate,
                    totalWeeks,
                    weekStartDay
                ),
                detectedStartDate, detectedWeekStartDay, detectedTotalWeeks, datasKeys
            )
        }

        let courses = ArrayList<Course>()
        let sessions = ArrayList<CourseSession>()
        let courseSet = HashMap<String, Course>()
        var maxWeek: Int64 = 0

        for (item in arrangedList) {
            match (item) {
                case JsonObject(fields) =>
                    var courseCode = getStringField(fields, "courseSerialNo")
                    if (courseCode.size == 0) {
                        courseCode = getStringField(fields, "courseCode")
                        if (courseCode.size == 0) { continue }
                    }
                    let courseName = getStringField(fields, "courseName")
                    let dayOfWeek = getIntField(fields, "dayOfWeek")
                    let beginSection = getIntField(fields, "beginSection")
                    let endSection = getIntField(fields, "endSection")
                    let placeName = getStringField(fields, "placeName")
                    let weeksAndTeachers = getStringField(fields, "weeksAndTeachers")

                    let teacher = extractTeacher(weeksAndTeachers)
                    let weeks = extractWeeks(weeksAndTeachers)
                    let cleanName = cleanCourseName(courseName)
                    let weekday = neuDayToWeekday(dayOfWeek)

                    // 课程去重
                    let course = match (courseSet.get(courseCode)) {
                        case Some(c) => c
                        case None =>
                            let c = Course(cleanName, courseCode, teacher)
                            courseSet.add(courseCode, c)
                            courses.add(c)
                            c
                    }

                    let timeSlot = TimeSlot(weekday, beginSection, endSection)

                    let weekSet = HashSet<Int64>()
                    for (w in weeks) {
                        if (w >= 1 && w <= 30) {
                            weekSet.add(w)
                            if (w > maxWeek) { maxWeek = w }
                        }
                    }
                    let effectiveTotal = if (maxWeek > 0) { maxWeek } else { totalWeeks }
                    let weekPattern = if (weekSet.size > 0) {
                        WeekPattern(weekSet)
                    } else {
                        WeekPattern.fromRange(1, effectiveTotal)
                    }

                    let session = CourseSession(course, timeSlot, placeName, weekPattern)
                    sessions.add(session)
                case _ => ()
            }
        }

        // 如果从数据中推算出了更准确的周数，使用它
        if (maxWeek > detectedTotalWeeks) {
            detectedTotalWeeks = maxWeek
        }
        if (maxWeek > totalWeeks) {
            totalWeeks = maxWeek
        }

        ExtractionResult(
            Semester(
                courses, sessions,
                getDefaultPeriodTable(),
                semesterStartDate, totalWeeks, weekStartDay
            ),
            detectedStartDate, detectedWeekStartDay, detectedTotalWeeks, datasKeys
        )
    }

    // ---- 元数据检测 ----

    private func tryDetectStartDate(datasMap: HashMap<String, JsonValue>): ?String {
        // 尝试多种可能的字段名
        let candidates = [
            "semesterStartDate", "beginDate", "startDate", "termStartDate",
            "semesterBeginDate", "xnxqksrq", "XNXQKSRQ", "xqksrq",
            "semesterBegin", "termBegin", "ksrq", "XQKSRQ",
            "startTime", "beginTime", "xnxqkssj", "XNXQKSSJ"
        ]
        for (key in candidates) {
            match (datasMap.get(key)) {
                case Some(JsonString(s)) =>
                    if (isDateLike(s)) {
                        return Some(normalizeDate(s))
                    }
                case _ => ()
            }
        }
        // 尝试从嵌套对象中查找（如 termInfo.startDate）
        for (key in datasMap.keys()) {
            match (datasMap.get(key)) {
                case Some(JsonObject(innerMap)) =>
                    let innerCandidates = [
                        "startDate", "beginDate", "semesterStartDate",
                        "ksrq", "KSRQ", "xqksrq", "XNXQKSRQ"
                    ]
                    for (ik in innerCandidates) {
                        match (innerMap.get(ik)) {
                            case Some(JsonString(s)) =>
                                if (isDateLike(s)) {
                                    return Some(normalizeDate(s))
                                }
                            case _ => ()
                        }
                    }
                case _ => ()
            }
        }
        None
    }

    private func getWeekCountFromDatas(datasMap: HashMap<String, JsonValue>): ?Int64 {
        let candidates = [
            "totalWeeks", "weekCount", "totalWeek", "weekNum",
            "zongzhoushu", "znqzs", "XNXQZS", "xqzs"
        ]
        for (key in candidates) {
            match (datasMap.get(key)) {
                case Some(JsonNumber(n)) => return Some(n)
                case _ => ()
            }
        }
        // 尝试从嵌套对象获取
        for (key in datasMap.keys()) {
            match (datasMap.get(key)) {
                case Some(JsonObject(innerMap)) =>
                    let innerCandidates = [
                        "totalWeeks", "weekCount", "zongzhoushu", "totalWeek"
                    ]
                    for (ik in innerCandidates) {
                        match (innerMap.get(ik)) {
                            case Some(JsonNumber(n)) => return Some(n)
                            case _ => ()
                        }
                    }
                case _ => ()
            }
        }
        None
    }

    private func isDateLike(s: String): Bool {
        // 匹配 YYYY-MM-DD 或 YYYY/MM/DD 格式
        s.size >= 8 && s.size <= 10
    }

    private func normalizeDate(s: String): String {
        var result = ""
        for (c in s.runes()) {
            match (c) {
                case '/' => result += "-"
                case _ => result += "${c}"
            }
        }
        result
    }

    // ---- 内部辅助 ----

    private func getStringField(map: HashMap<String, JsonValue>, key: String): String {
        match (map.get(key)) {
            case Some(JsonString(s)) => s
            case _ => ""
        }
    }

    private func getIntField(map: HashMap<String, JsonValue>, key: String): Int64 {
        match (map.get(key)) {
            case Some(JsonNumber(n)) => n
            case _ => 1
        }
    }

    // NEU 课表网格: 第1列=周一, 第2列=周二, ..., 第7列=周日
    private func neuDayToWeekday(neuDay: Int64): Weekday {
        match (neuDay) {
            case 1 => Weekday.Monday
            case 2 => Weekday.Tuesday
            case 3 => Weekday.Wednesday
            case 4 => Weekday.Thursday
            case 5 => Weekday.Friday
            case 6 => Weekday.Saturday
            case 7 => Weekday.Sunday
            case _ => Weekday.Monday
        }
    }

    private func cleanCourseName(name: String): String {
        if (name.size == 0) { return name }
        // 检查是否 [实] 开头
        var firstRune: Rune = '\0'
        for (c in name.runes()) {
            firstRune = c
            break
        }
        match (firstRune) {
            case '[' =>
                // 去掉 [...] 前缀
                var result = ""
                var bracketDepth: Int64 = 0
                for (c in name.runes()) {
                    match (c) {
                        case '[' => bracketDepth += 1
                        case ']' =>
                            bracketDepth -= 1
                            if (bracketDepth <= 0) { continue }
                        case _ => ()
                    }
                    if (bracketDepth <= 0) {
                        result += "${c}"
                    }
                }
                result
            case _ => name
        }
    }

    // 从 "1-16周[理论]/赵相国[主讲],王蓓蕾[主讲]" 提取教师名
    private func extractTeacher(weeksAndTeachers: String): String {
        if (weeksAndTeachers.size == 0) { return "" }

        // 取 '/' 后面的教师部分
        var teacherPart = ""
        var foundSlash = false
        for (c in weeksAndTeachers.runes()) {
            match (c) {
                case '/' => foundSlash = true
                case _ =>
                    if (foundSlash) { teacherPart += "${c}" }
            }
        }
        if (!foundSlash) { return "" }

        extractTeacherNames(teacherPart)
    }

    private func extractTeacherNames(part: String): String {
        var result = ""
        var currentName = ""
        var inBracket = false

        for (c in part.runes()) {
            match (c) {
                case '[' =>
                    // 遇到 '['，之前的 currentName 可能是姓名
                    if (currentName.size >= 2 && currentName.size <= 4) {
                        if (isChineseName(currentName)) {
                            if (result.size > 0) { result += "," }
                            result += currentName
                        }
                    }
                    currentName = ""
                    inBracket = true
                case ']' =>
                    inBracket = false
                case ',' =>
                    if (currentName.size >= 2 && currentName.size <= 4 && isChineseName(currentName)) {
                        if (result.size > 0) { result += "," }
                        result += currentName
                    }
                    currentName = ""
                case '，' =>
                    if (currentName.size >= 2 && currentName.size <= 4 && isChineseName(currentName)) {
                        if (result.size > 0) { result += "," }
                        result += currentName
                    }
                    currentName = ""
                case _ =>
                    if (!inBracket) {
                        currentName += "${c}"
                    }
            }
        }
        result
    }

    private func isChineseName(s: String): Bool {
        if (s.size < 2 || s.size > 4) { return false }
        for (c in s.runes()) {
            if (!isChineseChar(c)) { return false }
        }
        true
    }

    private func isChineseChar(c: Rune): Bool {
        // 排除 ASCII 可打印字符：剩下的假设是中文字符
        match (c) {
            case 'A' => false
            case 'B' => false
            case 'C' => false
            case 'D' => false
            case 'E' => false
            case 'F' => false
            case 'G' => false
            case 'H' => false
            case 'I' => false
            case 'J' => false
            case 'K' => false
            case 'L' => false
            case 'M' => false
            case 'N' => false
            case 'O' => false
            case 'P' => false
            case 'Q' => false
            case 'R' => false
            case 'S' => false
            case 'T' => false
            case 'U' => false
            case 'V' => false
            case 'W' => false
            case 'X' => false
            case 'Y' => false
            case 'Z' => false
            case 'a' => false
            case 'b' => false
            case 'c' => false
            case 'd' => false
            case 'e' => false
            case 'f' => false
            case 'g' => false
            case 'h' => false
            case 'i' => false
            case 'j' => false
            case 'k' => false
            case 'l' => false
            case 'm' => false
            case 'n' => false
            case 'o' => false
            case 'p' => false
            case 'q' => false
            case 'r' => false
            case 's' => false
            case 't' => false
            case 'u' => false
            case 'v' => false
            case 'w' => false
            case 'x' => false
            case 'y' => false
            case 'z' => false
            case '0' => false
            case '1' => false
            case '2' => false
            case '3' => false
            case '4' => false
            case '5' => false
            case '6' => false
            case '7' => false
            case '8' => false
            case '9' => false
            case ' ' => false
            case '-' => false
            case '_' => false
            case '.' => false
            case ',' => false
            case '/' => false
            case '\\' => false
            case ':' => false
            case ';' => false
            case '(' => false
            case ')' => false
            case '[' => false
            case ']' => false
            case '{' => false
            case '}' => false
            case '<' => false
            case '>' => false
            case '=' => false
            case '+' => false
            case '*' => false
            case '&' => false
            case '^' => false
            case '%' => false
            case '$' => false
            case '#' => false
            case '@' => false
            case '!' => false
            case '~' => false
            case '`' => false
            case '?' => false
            case '|' => false
            case '\'' => false
            case '"' => false
            case '\t' => false
            case '\n' => false
            case '\r' => false
            case _ => true  // 非 ASCII 字符 → 假设是中文
        }
    }

    // 从 "1-16周[理论]/..." 提取周次列表
    private func extractWeeks(weeksAndTeachers: String): ArrayList<Int64> {
        let weeks = ArrayList<Int64>()
        if (weeksAndTeachers.size == 0) { return weeks }

        // 取 '/' 之前的部分
        var weekPart = ""
        for (c in weeksAndTeachers.runes()) {
            match (c) {
                case '/' => break
                case _ => weekPart += "${c}"
            }
        }

        // 去掉 [...] 标记
        var cleanPart = ""
        var inBracket2 = false
        for (c in weekPart.runes()) {
            match (c) {
                case '[' => inBracket2 = true
                case ']' => inBracket2 = false
                case _ =>
                    if (!inBracket2) { cleanPart += "${c}" }
            }
        }

        parseWeekRanges(cleanPart, weeks)
        weeks
    }

    private func parseWeekRanges(input: String, weeks: ArrayList<Int64>): Unit {
        var segment = ""
        let seen = HashSet<Int64>()

        for (c in input.runes()) {
            match (c) {
                case ',' => parseOneSegment(segment, seen); segment = ""
                case '，' => parseOneSegment(segment, seen); segment = ""
                case _ => segment += "${c}"
            }
        }
        if (segment.size > 0) { parseOneSegment(segment, seen) }

        for (w in seen) {
            weeks.add(w)
        }
    }

    private func parseOneSegment(seg: String, seen: HashSet<Int64>): Unit {
        if (seg.size == 0) { return }

        // 检查单双周标记 "(单)" / "(双)"
        var isOdd = false
        var isEven = false
        var clean = ""
        var inParen = false
        var parenContent = ""

        for (c in seg.runes()) {
            match (c) {
                case '(' => inParen = true
                case ')' =>
                    inParen = false
                    if (parenContent == "单") { isOdd = true }
                    if (parenContent == "双") { isEven = true }
                    parenContent = ""
                case _ =>
                    if (inParen) {
                        parenContent += "${c}"
                    } else {
                        clean += "${c}"
                    }
            }
        }

        // 去掉 "周" 字
        var nums = ""
        for (c in clean.runes()) {
            match (c) {
                case '周' => ()
                case _ => nums += "${c}"
            }
        }

        // 解析范围 "1-16" 或 "12"
        var hasDash = false
        var firstNum = ""
        var secondNum = ""
        var onSecond = false

        for (c in nums.runes()) {
            match (c) {
                case '-' => hasDash = true; onSecond = true
                case _ =>
                    if (onSecond) { secondNum += "${c}" }
                    else { firstNum += "${c}" }
            }
        }

        if (hasDash) {
            let start = Int64.tryParse(firstNum) ?? 0
            let end = Int64.tryParse(secondNum) ?? 0
            if (start > 0 && end >= start) {
                var w: Int64 = start
                while (w <= end) {
                    if (isOdd && w % 2 == 0) { w += 1; continue }
                    if (isEven && w % 2 == 1) { w += 1; continue }
                    if (w > 0) { seen.add(w) }
                    w += 1
                }
            }
        } else {
            let w = Int64.tryParse(firstNum) ?? 0
            if (w > 0) { seen.add(w) }
        }
    }

    private func getDefaultPeriodTable(): ArrayList<ClassPeriod> {
        let periods = ArrayList<ClassPeriod>()
        periods.add(ClassPeriod(1, "08:00", "08:50"))
        periods.add(ClassPeriod(2, "09:00", "09:50"))
        periods.add(ClassPeriod(3, "10:10", "11:00"))
        periods.add(ClassPeriod(4, "11:10", "12:00"))
        periods.add(ClassPeriod(5, "14:00", "14:50"))
        periods.add(ClassPeriod(6, "15:00", "15:50"))
        periods.add(ClassPeriod(7, "16:10", "17:00"))
        periods.add(ClassPeriod(8, "17:10", "18:00"))
        periods.add(ClassPeriod(9, "19:00", "19:50"))
        periods.add(ClassPeriod(10, "20:00", "20:50"))
        periods.add(ClassPeriod(11, "21:00", "21:50"))
        periods.add(ClassPeriod(12, "22:00", "22:50"))
        periods
    }
}
