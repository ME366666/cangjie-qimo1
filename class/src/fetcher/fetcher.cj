package kb.fetcher

import kb.domain.*
import kb.config.*
import std.collection.*

// ============================================================
// FetchException — 抓取异常
// ============================================================
public open class FetchException <: Exception {
    public init(message: String) {
        super(message)
    }
}

public class LoginException <: FetchException {
    public init(message: String) {
        super(message)
    }
}

public class ParseException <: FetchException {
    public init(message: String) {
        super(message)
    }
}

// ============================================================
// SchoolAdapter — 学校适配器接口
// ============================================================
public interface SchoolAdapter {
    func getDefaultPeriodTable(): ArrayList<ClassPeriod>
    func getDefaultTotalWeeks(): Int64
    func getSchoolName(): String
}

// ============================================================
// NeuAdapter — NEU 教务系统适配器
// ============================================================
public class NeuAdapter <: SchoolAdapter {

    public init() {}

    public func getSchoolName(): String {
        "NEU - 东北大学"
    }

    /// 获取默认节次表
    public func getDefaultPeriodTable(): ArrayList<ClassPeriod> {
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

    public func getDefaultTotalWeeks(): Int64 {
        20
    }
}

// ============================================================
// SchoolAdapterRegistry — 学校适配器注册表
// ============================================================
public class SchoolAdapterRegistry {
    let adapters: HashMap<String, SchoolAdapter>

    public init() {
        this.adapters = HashMap<String, SchoolAdapter>()
        adapters.add("NEU", NeuAdapter())
    }

    public func getAdapter(schoolId: String): ?SchoolAdapter {
        adapters.get(schoolId)
    }

    public func register(schoolId: String, adapter: SchoolAdapter): Unit {
        adapters.add(schoolId, adapter)
    }

    public func supportedSchools(): ArrayList<String> {
        let schools = ArrayList<String>()
        for (key in adapters.keys()) {
            schools.add(key)
        }
        schools
    }
}
