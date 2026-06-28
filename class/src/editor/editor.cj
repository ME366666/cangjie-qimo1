package kb.editor

import kb.domain.*
import kb.store.*
import std.collection.*

// ============================================================
// ConflictReport — 同步冲突结果 sealed abstract class
// ============================================================
sealed abstract class ConflictReport {
    public func description(): String
    public func isConflict(): Bool
}

// ---- 编辑引用的会话在新基线中已消失 ----
public class SessionDisappeared <: ConflictReport {
    let sessionId: String
    let editType: String

    public init(sessionId: String, editType: String) {
        this.sessionId = sessionId
        this.editType = editType
    }

    public override func description(): String {
        "冲突: ${editType}编辑引用的会话 ${sessionId} 在新课表中已不存在"
    }

    public override func isConflict(): Bool { true }
}

// ---- 编辑修改的字段被远端同步变更 ----
public class FieldConflict <: ConflictReport {
    let sessionId: String
    let field: String
    let localValue: String
    let remoteValue: String

    public init(sessionId: String, field: String, localValue: String, remoteValue: String) {
        this.sessionId = sessionId
        this.field = field
        this.localValue = localValue
        this.remoteValue = remoteValue
    }

    public override func description(): String {
        "冲突: 会话 ${sessionId} 的 ${field} 字段: 本地=${localValue}, 远端=${remoteValue}"
    }

    public override func isConflict(): Bool { true }
}

// ---- 无冲突 ----
public class NoConflict <: ConflictReport {
    public override func description(): String {
        "同步无冲突"
    }

    public override func isConflict(): Bool { false }
}

// ============================================================
// EditResult — 编辑操作结果（用于纯计算返回值）
// ============================================================
public enum EditResult {
    | Ok(LocalEdit)
    | Err(String)
}

// ============================================================
// ScheduleEditor — 调课编辑用例编排者 (纯计算)
// ============================================================
public class ScheduleEditor {
    public init() {}

    // ---- 校验并构造 LocalEdit ----

    // 新增排课
    public func createAddSession(session: CourseSession,
                                  effectiveSemester: Semester): EditResult {
        // 检查时间冲突
        for (s in effectiveSemester.sessions) {
            if (s.timeSlot.weekday == session.timeSlot.weekday) {
                // 检查时间是否重叠
                if (session.timeSlot.startPeriod <= s.timeSlot.endPeriod &&
                    session.timeSlot.endPeriod >= s.timeSlot.startPeriod) {
                    // 检查周次是否有重叠
                    for (w in session.weekPattern.weeks) {
                        if (s.weekPattern.contains(w)) {
                            return EditResult.Err("时间冲突: 第${w}周 ${session.timeSlot.weekday.toChinese()} 与 ${s.course.name} 重叠")
                        }
                    }
                }
            }
        }
        EditResult.Ok(AddSession(session))
    }

    // 删除排课
    public func createRemoveSession(sessionId: String,
                                     effectiveSemester: Semester): EditResult {
        match (effectiveSemester.findSessionById(sessionId)) {
            case Some(_) => EditResult.Ok(RemoveSession(sessionId))
            case None => EditResult.Err("未找到会话: ${sessionId}")
        }
    }

    // 修改排课
    public func createModifySession(sessionId: String,
                                     newLocation: ?String,
                                     newTeacher: ?String,
                                     newTimeSlot: ?TimeSlot,
                                     effectiveSemester: Semester): EditResult {
        match (effectiveSemester.findSessionById(sessionId)) {
            case Some(_) =>
                EditResult.Ok(ModifySession(sessionId, newLocation, newTeacher, newTimeSlot))
            case None =>
                EditResult.Err("未找到会话: ${sessionId}")
        }
    }

    // 周次覆盖
    public func createWeekOverride(sessionId: String, week: Int64,
                                    action: String, newLocation: ?String,
                                    effectiveSemester: Semester): EditResult {
        match (effectiveSemester.findSessionById(sessionId)) {
            case Some(s) =>
                if (!s.weekPattern.contains(week)) {
                    return EditResult.Err("该课程在第${week}周原本没有安排")
                }
                EditResult.Ok(WeekOverride(sessionId, week, action, newLocation))
            case None =>
                EditResult.Err("未找到会话: ${sessionId}")
        }
    }

    // ---- 刷新同步冲突检测 ----

    public func detectConflicts(existingEdits: ArrayList<LocalEdit>,
                                 newBaseline: Semester): ArrayList<ConflictReport> {
        let reports = ArrayList<ConflictReport>()

        for (edit in existingEdits) {
            let etype = edit.editTypeName()
            match (edit.targetSessionId()) {
                case Some(sid) =>
                    if (newBaseline.findSessionById(sid).isNone()) {
                        reports.add(SessionDisappeared(sid, etype))
                    }
                case None => ()
            }
        }

        if (reports.size == 0) {
            reports.add(NoConflict())
        }
        reports
    }

    // ---- 计算编辑叠加后的有效课表 ----
    public func applyEditsToBaseline(baseline: Semester,
                                      edits: ArrayList<LocalEdit>): Semester {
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
}
