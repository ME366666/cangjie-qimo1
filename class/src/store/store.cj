package kb.store

import kb.domain.*
import std.collection.*
import std.fs.*
import std.convert.*

// ============================================================
// StoreException
// ============================================================
public open class StoreException <: Exception {
    public init(message: String) {
        super(message)
    }
}

// ============================================================
// LocalEdit — 编辑操作封闭抽象基类 (sealed)
// ============================================================
sealed abstract class LocalEdit {
    public func apply(sessions: ArrayList<CourseSession>): ArrayList<CourseSession>
    public func serialize(): String
    public func targetSessionId(): ?String
    public func editTypeName(): String
}

// ---- AddSession: 新增一条课程 ----
public class AddSession <: LocalEdit {
    let session: CourseSession

    public init(session: CourseSession) {
        this.session = session
    }

    public override func apply(sessions: ArrayList<CourseSession>): ArrayList<CourseSession> {
        let result = ArrayList<CourseSession>(sessions)
        result.add(session)
        result
    }

    public override func serialize(): String {
        "ADD|${sessionEncode(session)}"
    }

    public override func targetSessionId(): ?String { None }

    public override func editTypeName(): String { "添加" }
}

// ---- RemoveSession: 删除某条排课 ----
public class RemoveSession <: LocalEdit {
    let sessionId: String

    public init(sessionId: String) {
        this.sessionId = sessionId
    }

    public override func apply(sessions: ArrayList<CourseSession>): ArrayList<CourseSession> {
        let result = ArrayList<CourseSession>()
        for (s in sessions) {
            if (s.sessionId != sessionId) {
                result.add(s)
            }
        }
        result
    }

    public override func serialize(): String {
        "REMOVE|${sessionId}"
    }

    public override func targetSessionId(): ?String { Some(sessionId) }

    public override func editTypeName(): String { "删除" }
}

// ---- ModifySession: 修改某条排课 ----
public class ModifySession <: LocalEdit {
    let sessionId: String
    let newLocation: ?String
    let newTeacher: ?String
    let newTimeSlot: ?TimeSlot

    public init(sessionId: String, newLocation: ?String, newTeacher: ?String, newTimeSlot: ?TimeSlot) {
        this.sessionId = sessionId
        this.newLocation = newLocation
        this.newTeacher = newTeacher
        this.newTimeSlot = newTimeSlot
    }

    public override func apply(sessions: ArrayList<CourseSession>): ArrayList<CourseSession> {
        let result = ArrayList<CourseSession>()
        for (s in sessions) {
            if (s.sessionId == sessionId) {
                let newLoc = newLocation ?? s.location
                let newTch = newTeacher ?? s.course.teacher
                let newTs = newTimeSlot ?? s.timeSlot
                let newCourse = Course(s.course.name, s.course.code, newTch)
                let newSession = CourseSession(newCourse, newTs, newLoc, s.weekPattern)
                result.add(newSession)
            } else {
                result.add(s)
            }
        }
        result
    }

    public override func serialize(): String {
        let loc = match (newLocation) {
            case Some(v) => v
            case None => ""
        }
        let tch = match (newTeacher) {
            case Some(v) => v
            case None => ""
        }
        let tsStr = match (newTimeSlot) {
            case Some(v) => "${v.weekday.toIndex()}|${v.startPeriod}|${v.endPeriod}"
            case None => "||"
        }
        "MODIFY|${sessionId}|${loc}|${tch}|${tsStr}"
    }

    public override func targetSessionId(): ?String { Some(sessionId) }

    public override func editTypeName(): String { "修改" }
}

// ---- WeekOverride: 特定周次一次性调整 ----
public class WeekOverride <: LocalEdit {
    let sessionId: String
    let week: Int64
    let action: String   // "cancel", "move", "substitute"
    let newLocation: ?String

    public init(sessionId: String, week: Int64, action: String, newLocation: ?String) {
        this.sessionId = sessionId
        this.week = week
        this.action = action
        this.newLocation = newLocation
    }

    public override func apply(sessions: ArrayList<CourseSession>): ArrayList<CourseSession> {
        let result = ArrayList<CourseSession>()
        for (s in sessions) {
            if (s.sessionId == sessionId) {
                if (action == "cancel") {
                    var newWeeks = HashSet<Int64>()
                    for (w in s.weekPattern.weeks) {
                        if (w != week) {
                            newWeeks.add(w)
                        }
                    }
                    let newPattern = WeekPattern(newWeeks)
                    let newSession = CourseSession(s.course, s.timeSlot, s.location, newPattern)
                    result.add(newSession)
                } else {
                    let newLoc = newLocation ?? s.location
                    let newSession = CourseSession(s.course, s.timeSlot, newLoc, s.weekPattern)
                    result.add(newSession)
                }
            } else {
                result.add(s)
            }
        }
        result
    }

    public override func serialize(): String {
        let loc = match (newLocation) {
            case Some(v) => v
            case None => ""
        }
        "WEEKOVERRIDE|${sessionId}|${week}|${action}|${loc}"
    }

    public override func targetSessionId(): ?String { Some(sessionId) }

    public override func editTypeName(): String { "周次覆盖" }
}

// ============================================================
// 文本序列化/反序列化辅助 (pipe 分隔)
// ============================================================

// Session 格式: sessionId|courseName|courseCode|teacher|location|weekdayIdx|startPeriod|endPeriod|w1,w2,...
func sessionEncode(s: CourseSession): String {
    var weekStr = ""
    var first = true
    for (w in s.weekPattern.weeks) {
        if (!first) { weekStr += "," }
        first = false
        weekStr += "${w}"
    }
    "${s.sessionId}|${s.course.name}|${s.course.code}|${s.course.teacher}|${s.location}|${s.timeSlot.weekday.toIndex()}|${s.timeSlot.startPeriod}|${s.timeSlot.endPeriod}|${weekStr}"
}

func sessionDecode(parts: ArrayList<String>): ?CourseSession {
    if (parts.size < 9) {
        return None
    }
    let courseName = parts[1]
    let courseCode = parts[2]
    let teacher = parts[3]
    let location = parts[4]
    let wdIdx = Int64.parse(parts[5])
    let sp = Int64.parse(parts[6])
    let ep = Int64.parse(parts[7])

    let course = Course(courseName, courseCode, teacher)
    let ts = TimeSlot(Weekday.fromIndex(wdIdx), sp, ep)
    var weeks = HashSet<Int64>()
    let weekParts = parts[8].split(",")
    for (wp in weekParts) {
        if (wp.size > 0) {
            weeks.add(Int64.parse(wp))
        }
    }
    let wp = WeekPattern(weeks)
    Some(CourseSession(course, ts, location, wp))
}

// Edit 格式:
//   ADD|sessionId|courseName|...
//   REMOVE|sessionId
//   MODIFY|sessionId|newLocation|newTeacher|wdIdx|sp|ep
//   WEEKOVERRIDE|sessionId|week|action|newLocation
func editDecode(line: String): ?LocalEdit {
    let parts = line.split("|")
    if (parts.size < 1) {
        return None
    }
    match (parts[0]) {
        case "ADD" =>
            if (parts.size < 10) { return None }
            let sessionParts = ArrayList<String>()
            for (i in 1..parts.size) {
                sessionParts.add(parts[i])
            }
            match (sessionDecode(sessionParts)) {
                case Some(s) => Some(AddSession(s))
                case None => None
            }
        case "REMOVE" =>
            if (parts.size >= 2) {
                Some(RemoveSession(parts[1]))
            } else {
                None
            }
        case "MODIFY" =>
            if (parts.size < 7) { return None }
            let sid = parts[1]
            var loc: ?String = None
            if (parts[2].size > 0) { loc = Some(parts[2]) }
            var tch: ?String = None
            if (parts[3].size > 0) { tch = Some(parts[3]) }
            var ts: ?TimeSlot = None
            if (parts[4].size > 0 && parts[5].size > 0 && parts[6].size > 0) {
                let wd = Int64.parse(parts[4])
                let sp = Int64.parse(parts[5])
                let ep = Int64.parse(parts[6])
                ts = Some(TimeSlot(Weekday.fromIndex(wd), sp, ep))
            }
            Some(ModifySession(sid, loc, tch, ts))
        case "WEEKOVERRIDE" =>
            if (parts.size < 4) { return None }
            let sid = parts[1]
            let wk = Int64.parse(parts[2])
            let act = parts[3]
            var loc: ?String = None
            if (parts.size >= 5 && parts[4].size > 0) { loc = Some(parts[4]) }
            Some(WeekOverride(sid, wk, act, loc))
        case _ => None
    }
}

// ============================================================
// ScheduleRepository — 本地数据中枢
// ============================================================
public class ScheduleRepository {
    let dataDir: String

    public init(dataDir: String) {
        this.dataDir = dataDir
    }

    // ---- 基线课表 ----

    public func loadBaseline(): ?Semester {
        let path = "${dataDir}/baseline.txt"
        try {
            let bytes = File.readFrom(path)
            let content = String.fromUtf8(bytes)
            semesterDecode(content)
        } catch (_) {
            None
        }
    }

    public func saveBaseline(semester: Semester): Bool {
        let path = "${dataDir}/baseline.txt"
        let content = semesterEncode(semester)
        ensureDir()
        try {
            File.writeTo(Path(path), content.toArray())
            true
        } catch (_) {
            false
        }
    }

    // ---- 编辑叠加 ----

    public func loadEdits(): ArrayList<LocalEdit> {
        let path = "${dataDir}/edits.txt"
        let edits = ArrayList<LocalEdit>()
        try {
            let bytes = File.readFrom(path)
            let content = String.fromUtf8(bytes)
            let lines = content.split("\n")
            for (line in lines) {
                if (line.size > 0) {
                    match (editDecode(line)) {
                        case Some(edit) => edits.add(edit)
                        case None => ()
                    }
                }
            }
        } catch (_) {
            ()
        }
        edits
    }

    public func saveEdits(edits: ArrayList<LocalEdit>): Bool {
        let path = "${dataDir}/edits.txt"
        var content = ""
        for (e in edits) {
            content += e.serialize() + "\n"
        }
        ensureDir()
        try {
            File.writeTo(Path(path), content.toArray())
            true
        } catch (_) {
            false
        }
    }

    // ---- 有效课表 = 基线 ⊕ 编辑叠加 ----

    public func loadEffectiveSemester(): Semester {
        match (loadBaseline()) {
            case Some(baseline) =>
                let edits = loadEdits()
                applyEdits(baseline, edits)
            case None =>
                Semester.empty()
        }
    }

    private func applyEdits(baseline: Semester, edits: ArrayList<LocalEdit>): Semester {
        var sessions = baseline.sessions
        for (edit in edits) {
            sessions = edit.apply(sessions)
        }
        Semester(
            baseline.courses,
            sessions,
            baseline.periodTable,
            baseline.semesterStartDate,
            baseline.totalWeeks,
            baseline.weekStartDay
        )
    }

    // ---- 刷新：用新基线替换旧基线 ----

    public func replaceBaseline(newSemester: Semester): Unit {
        saveBaseline(newSemester)
    }

    // ---- 内部 ----

    private func ensureDir(): Unit {
        let dirPath = Path(dataDir)
        if (!exists(dirPath)) {
            try {
                Directory.create(dirPath, recursive: true)
            } catch (_) {
                ()
            }
        }
    }
}

// ============================================================
// Semester 文本序列化
// 格式:
//   SEMESTER|startDate|totalWeeks|weekStartDayChinese
//   COURSE|name|code|teacher
//   SESSION|sessionId|courseName|courseCode|teacher|location|wdIdx|sp|ep|w1,w2,...
//   PERIOD|periodNumber|startTime|endTime
// ============================================================
func semesterEncode(s: Semester): String {
    var content = ""
    content += "SEMESTER|${s.semesterStartDate}|${s.totalWeeks}|${s.weekStartDay.toChinese()}\n"

    for (c in s.courses) {
        content += "COURSE|${c.name}|${c.code}|${c.teacher}\n"
    }

    for (sess in s.sessions) {
        content += "SESSION|${sessionEncode(sess)}\n"
    }

    for (p in s.periodTable) {
        content += "PERIOD|${p.periodNumber}|${p.startTime}|${p.endTime}\n"
    }

    content
}

func semesterDecode(content: String): ?Semester {
    var startDate = "2025-01-01"
    var totalWeeks: Int64 = 18
    var weekStartDay = Weekday.Monday
    var courses = ArrayList<Course>()
    var sessions = ArrayList<CourseSession>()
    var periodTable = ArrayList<ClassPeriod>()

    let lines = content.split("\n")
    for (line in lines) {
        let parts = line.split("|")
        if (parts.size < 1) {
            continue
        }
        match (parts[0]) {
            case "SEMESTER" =>
                if (parts.size >= 4) {
                    startDate = parts[1]
                    totalWeeks = Int64.parse(parts[2])
                    weekStartDay = if (parts[3] == "周日") { Weekday.Sunday } else { Weekday.Monday }
                }
            case "COURSE" =>
                if (parts.size >= 4) {
                    courses.add(Course(parts[1], parts[2], parts[3]))
                }
            case "SESSION" =>
                if (parts.size >= 10) {
                    let sessionParts = ArrayList<String>()
                    for (i in 1..parts.size) {
                        sessionParts.add(parts[i])
                    }
                    match (sessionDecode(sessionParts)) {
                        case Some(s) => sessions.add(s)
                        case None => ()
                    }
                }
            case "PERIOD" =>
                if (parts.size >= 4) {
                    let pn = Int64.parse(parts[1])
                    periodTable.add(ClassPeriod(pn, parts[2], parts[3]))
                }
            case _ => ()
        }
    }

    Some(Semester(courses, sessions, periodTable, startDate, totalWeeks, weekStartDay))
}
