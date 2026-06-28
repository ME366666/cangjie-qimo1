package kb.domain

import std.collection.*
import std.deriving.*
import std.sort.*

// ============================================================
// Weekday — 星期枚举
// ============================================================
@Derive[Equatable]
public enum Weekday {
    | Sunday | Monday | Tuesday | Wednesday | Thursday | Friday | Saturday

    public func toChinese(): String {
        match (this) {
            case Sunday => "周日"
            case Monday => "周一"
            case Tuesday => "周二"
            case Wednesday => "周三"
            case Thursday => "周四"
            case Friday => "周五"
            case Saturday => "周六"
        }
    }

    public func toShortChinese(): String {
        match (this) {
            case Sunday => "日"
            case Monday => "一"
            case Tuesday => "二"
            case Wednesday => "三"
            case Thursday => "四"
            case Friday => "五"
            case Saturday => "六"
        }
    }

    public func toIndex(): Int64 {
        match (this) {
            case Sunday => 0
            case Monday => 1
            case Tuesday => 2
            case Wednesday => 3
            case Thursday => 4
            case Friday => 5
            case Saturday => 6
        }
    }

    public static func fromIndex(index: Int64): Weekday {
        match (index % 7) {
            case 0 => Sunday
            case 1 => Monday
            case 2 => Tuesday
            case 3 => Wednesday
            case 4 => Thursday
            case 5 => Friday
            case 6 => Saturday
            case _ => Sunday
        }
    }
}

// ============================================================
// WeekPattern — 周次模式（HashSet 不实现 Hashable，仅 Derive Equatable）
// ============================================================
@Derive[Equatable]
public struct WeekPattern {
    public let weeks: HashSet<Int64>

    public init(weeks: HashSet<Int64>) {
        this.weeks = weeks
    }

    public static func fromRange(start: Int64, end: Int64): WeekPattern {
        let weeks = HashSet<Int64>()
        for (i in start..=end) {
            weeks.add(i)
        }
        WeekPattern(weeks)
    }

    public static func oddWeeks(start: Int64, end: Int64): WeekPattern {
        let weeks = HashSet<Int64>()
        for (i in start..=end) {
            if (i % 2 == 1) {
                weeks.add(i)
            }
        }
        WeekPattern(weeks)
    }

    public static func evenWeeks(start: Int64, end: Int64): WeekPattern {
        let weeks = HashSet<Int64>()
        for (i in start..=end) {
            if (i % 2 == 0) {
                weeks.add(i)
            }
        }
        WeekPattern(weeks)
    }

    public static func specificWeeks(w: HashSet<Int64>): WeekPattern {
        WeekPattern(w)
    }

    public func contains(week: Int64): Bool {
        weeks.contains(week)
    }

    public func weekList(): ArrayList<Int64> {
        let list = ArrayList<Int64>()
        for (w in weeks) {
            list.add(w)
        }
        list
    }

    public func isEmpty(): Bool {
        weeks.size == 0
    }

    public func toString(): String {
        if (weeks.size == 0) {
            return "无"
        }
        let sorted = ArrayList<Int64>()
        for (w in weeks) {
            sorted.add(w)
        }
        sort(sorted)

        var result = ""
        var i = 0
        while (i < sorted.size) {
            let start = sorted[i]
            var end = start
            while (i + 1 < sorted.size && sorted[i + 1] == end + 1) {
                i += 1
                end = sorted[i]
            }
            if (result.size > 0) {
                result += ","
            }
            if (start == end) {
                result += "${start}"
            } else {
                result += "${start}-${end}"
            }
            i += 1
        }
        result + "周"
    }
}

// ============================================================
// ClassPeriod — 节次定义
// ============================================================
@Derive[Equatable]
public struct ClassPeriod {
    public let periodNumber: Int64
    public let startTime: String
    public let endTime: String

    public init(periodNumber: Int64, startTime: String, endTime: String) {
        this.periodNumber = periodNumber
        this.startTime = startTime
        this.endTime = endTime
    }
}

// ============================================================
// TimeSlot — 时间槽
// ============================================================
@Derive[Equatable]
public struct TimeSlot {
    public let weekday: Weekday
    public let startPeriod: Int64
    public let endPeriod: Int64

    public init(weekday: Weekday, startPeriod: Int64, endPeriod: Int64) {
        this.weekday = weekday
        this.startPeriod = startPeriod
        this.endPeriod = endPeriod
    }

    public init(weekday: Weekday, period: Int64) {
        this.weekday = weekday
        this.startPeriod = period
        this.endPeriod = period
    }

    public func periodCount(): Int64 {
        endPeriod - startPeriod + 1
    }

    public func toString(): String {
        "${weekday.toChinese()} 第${startPeriod}-${endPeriod}节"
    }

    public func toShortString(): String {
        "${weekday.toShortChinese()}${startPeriod}-${endPeriod}"
    }
}

// ============================================================
// Course — 课程
// ============================================================
@Derive[Equatable]
public struct Course {
    public let name: String
    public let code: String
    public let teacher: String

    public init(name: String, code: String, teacher: String) {
        this.name = name
        this.code = code
        this.teacher = teacher
    }

    public init(name: String, code: String) {
        this.name = name
        this.code = code
        this.teacher = ""
    }

    public func toString(): String {
        if (teacher.size > 0) {
            "${name}(${code}) - ${teacher}"
        } else {
            "${name}(${code})"
        }
    }
}

// ============================================================
// CourseSession — 排课安排单元
// ============================================================
@Derive[Equatable]
public struct CourseSession {
    public let sessionId: String
    public let course: Course
    public let timeSlot: TimeSlot
    public let location: String
    public let weekPattern: WeekPattern

    public init(course: Course, timeSlot: TimeSlot, location: String, weekPattern: WeekPattern) {
        this.course = course
        this.timeSlot = timeSlot
        this.location = location
        this.weekPattern = weekPattern
        this.sessionId = "${course.code}_${timeSlot.weekday.toIndex()}_${timeSlot.startPeriod}_${timeSlot.endPeriod}_${weekPattern.toString()}"
    }

    public func isActiveOn(week: Int64): Bool {
        weekPattern.contains(week)
    }

    public func toString(): String {
        "${course.name} ${timeSlot.toString()} ${location} [${weekPattern.toString()}]"
    }
}

// ============================================================
// Semester — 学期课表聚合根
// ============================================================
public class Semester {
    public let courses: ArrayList<Course>
    public let sessions: ArrayList<CourseSession>
    public let periodTable: ArrayList<ClassPeriod>
    public let semesterStartDate: String
    public let totalWeeks: Int64
    public let weekStartDay: Weekday

    public init(
        courses: ArrayList<Course>,
        sessions: ArrayList<CourseSession>,
        periodTable: ArrayList<ClassPeriod>,
        semesterStartDate: String,
        totalWeeks: Int64,
        weekStartDay: Weekday
    ) {
        this.courses = courses
        this.sessions = sessions
        this.periodTable = periodTable
        this.semesterStartDate = semesterStartDate
        this.totalWeeks = totalWeeks
        this.weekStartDay = weekStartDay
    }

    public func sessionCount(): Int64 {
        sessions.size
    }

    public func courseCount(): Int64 {
        courses.size
    }

    public func findSessionById(id: String): ?CourseSession {
        for (s in sessions) {
            if (s.sessionId == id) {
                return Some(s)
            }
        }
        None
    }

    public static func empty(): Semester {
        Semester(
            ArrayList<Course>(),
            ArrayList<CourseSession>(),
            ArrayList<ClassPeriod>(),
            "2025-01-01",
            20,
            Weekday.Monday
        )
    }
}
