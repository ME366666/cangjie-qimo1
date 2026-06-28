from docx import Document
from docx.shared import Pt, Cm, Inches
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn
from docx.oxml import OxmlElement
import os

def set_run_font(run, font_name_cn="宋体", font_name_en="Times New Roman", size=Pt(12)):
    """Set font for a run with both Chinese and Western fonts."""
    run.font.size = size
    run.font.name = font_name_en
    r = run._element
    rPr = r.find(qn('w:rPr'))
    if rPr is None:
        rPr = OxmlElement('w:rPr')
        r.insert(0, rPr)
    # Set East-Asian font
    rFonts = rPr.find(qn('w:rFonts'))
    if rFonts is None:
        rFonts = OxmlElement('w:rFonts')
        rPr.insert(0, rFonts)
    rFonts.set(qn('w:eastAsia'), font_name_cn)
    rFonts.set(qn('w:ascii'), font_name_en)
    rFonts.set(qn('w:hAnsi'), font_name_en)
    rFonts.set(qn('w:cs'), font_name_en)

def add_subtitle(doc, text):
    """Add a subtitle paragraph - 宋体四号 (14pt), bold."""
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    p.paragraph_format.space_before = Pt(12)
    p.paragraph_format.space_after = Pt(6)
    run = p.add_run(text)
    set_run_font(run, "宋体", "Times New Roman", Pt(14))
    run.bold = True
    return p

def add_body(doc, text):
    """Add a body paragraph - 宋体小四 (12pt)."""
    p = doc.add_paragraph()
    p.paragraph_format.first_line_indent = Pt(24)  # 两个字符缩进
    p.paragraph_format.line_spacing = 1.5
    run = p.add_run(text)
    set_run_font(run, "宋体", "Times New Roman", Pt(12))
    return p

def add_image_centered(doc, image_path, width_cm=14):
    """Add a centered image."""
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run()
    run.add_picture(image_path, width=Cm(width_cm))
    return p

def add_image_caption(doc, text):
    """Add a centered image caption."""
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run(text)
    set_run_font(run, "宋体", "Times New Roman", Pt(10.5))  # 五号
    return p

# Create document
doc = Document()

# Set default margins
for section in doc.sections:
    section.top_margin = Cm(2.54)
    section.bottom_margin = Cm(2.54)
    section.left_margin = Cm(3.18)
    section.right_margin = Cm(3.18)

# ---- Title ----
title_p = doc.add_paragraph()
title_p.alignment = WD_ALIGN_PARAGRAPH.CENTER
title_p.paragraph_format.space_after = Pt(18)
title_run = title_p.add_run("仓颉课表工具（kb）项目报告")
set_run_font(title_run, "宋体", "Times New Roman", Pt(16))
title_run.bold = True

# ==================== 项目背景 ====================
add_subtitle(doc, "一、项目背景")

add_body(doc,
    "东北大学（Northeastern University）的在校学生每学期都需要频繁查询个人课表，"
    "以了解上课时间、地点和课程安排。然而，学校教务系统（jwxt.neu.edu.cn）的操作流程较为繁琐，"
    "学生需要登录网页、多次点击才能查看到当天的课程信息，在移动端或需要快速查阅的场景下体验不佳。"
)

add_body(doc,
    "针对这一痛点，本项目旨在开发一个轻量级的命令行课表查询工具——kb（\"课表\"的拼音缩写），"
    "使学生能够在终端中通过简洁的命令快速查询课表信息。该工具采用华为仓颉（Cangjie）编程语言开发，"
    "充分利用仓颉语言在系统编程领域的优势，打造一个高效、易用的终端应用。"
)

add_body(doc,
    "项目采用\"先设计、后实现\"的开发流程，首先对目标用户需求进行分析和建模，"
    "然后进行面向对象设计（OOD），最后基于设计文档完成代码实现。"
    "整个开发过程遵循软件工程的最佳实践，注重代码质量和架构的可维护性。"
)

# ==================== 项目需求 ====================
add_subtitle(doc, "二、项目需求")

add_body(doc,
    "本项目的核心需求是开发一个命令行课表工具，满足东北大学学生日常查询课表的各类场景。"
    "具体需求包括以下方面："
)

add_body(doc,
    "（1）数据获取：从东北大学教务系统的API接口获取课表原始数据（JSON格式），"
    "通过初始化向导（kb init）将数据导入本地存储。由于教务系统需要登录认证，"
    "工具采用\"浏览器复制JSON + 终端粘贴导入\"的方式完成数据采集，避免直接处理登录逻辑。"
)

add_body(doc,
    "（2）课表查询：提供丰富的查询命令，包括查看当天课表（kb today）、"
    "明天课表（kb tomorrow）、指定日期课表（kb day 2025-09-15）、"
    "指定周次课表（kb week 3）、当前正在上的课（kb current）、"
    "下一节课（kb next）、全学期课表（kb all）、学期元信息（kb meta），"
    "以及关键词搜索（kb search <关键词>）。"
)

add_body(doc,
    "（3）课表编辑：支持用户对课表进行本地修改，包括添加课程、删除课程、"
    "修改课程信息，以及针对特定周次的课程调整（如单周停课、补课等）。"
    "编辑操作以叠加层方式存储，不修改原始基线数据，支持编辑历史追踪。"
)

add_body(doc,
    "（4）终端渲染：提供ANSI彩色终端输出，内置多套配色主题（默认、深色、暖色），"
    "以及吉祥物IP形象（猫、狗），在课表查询结果中展示ASCII艺术图案，提升用户体验。"
)

add_body(doc,
    "（5）跨平台支持：工具需支持Windows、Linux、macOS等多个操作系统平台，"
    "全球配置数据存储在用户主目录下的 .kb 文件夹中，实现\"一处配置，全局使用\"。"
)

# ==================== 项目设计 ====================
add_subtitle(doc, "三、项目设计")

add_body(doc,
    "项目采用分层架构设计（Layered Architecture），遵循领域驱动设计（DDD）的核心思想，"
    "将系统划分为清晰独立的模块，各层之间通过接口进行通信，降低耦合度。"
    "系统架构共分为十个核心模块："
)

add_body(doc,
    "（1）领域层（domain/types.cj）：定义核心领域类型，包括Weekday（星期）、"
    "TimeSlot（时间段）、Course（课程）、CourseSession（课程会话）、"
    "Semester（学期）、WeekPattern（周模式）等。这些类型构成了系统的数据基础。"
)

add_body(doc,
    "（2）CLI层（cli/cli.cj）：负责命令行参数的解析和命令的分发调度。"
    "CliParser将用户输入解析为Query枚举值，CommandDispatcher根据查询类型调用相应的处理逻辑，"
    "AppContext作为依赖注入容器管理各组件的生命周期。"
)

add_body(doc,
    "（3）配置层（config/config.cj）：管理应用配置，包括主题、吉祥物、"
    "学期信息等偏好设置，以及教务系统认证凭据。ConfigRepository负责配置的读写持久化。"
)

add_body(doc,
    "（4）持久化层（store/store.cj）：ScheduleRepository负责课表数据的文本文件存储，"
    "采用基线+编辑叠加（baseline + edits = effective schedule）的架构模式，"
    "既保证了数据的完整性，又支持灵活的本地编辑。"
)

add_body(doc,
    "（5）日历层（calendar/calendar.cj）：SemesterCalendar基于Zeller公式计算日期对应的星期，"
    "实现日期与教学周次之间的双向转换，是查询功能的核心计算模块。"
)

add_body(doc,
    "（6）查询层（query/query.cj）：QueryEngine将各类查询（按日期、按周次、搜索等）"
    "转换为统一的QueryResult，屏蔽底层数据结构的差异。"
)

add_body(doc,
    "（7）渲染层（render/render.cj）：Renderer负责将QueryResult格式化为终端输出，"
    "支持三套ANSI配色主题（default、dark、warm）和两种吉祥物（cat、dog），"
    "通过ANSI转义序列实现彩色文本渲染。"
)

add_body(doc,
    "（8）数据抓取层（capture/）：包含手写的递归下降JSON解析器（json.cj）和"
    "东北大学课表数据提取器（extractor.cj），将教务系统的原始JSON响应解析为Semester领域对象。"
    "JSON解析器完全自主实现，不依赖任何第三方库，支持对象、数组、字符串、数字、布尔值、"
    "null及Unicode转义字符的解析。"
)

add_body(doc,
    "（9）编辑层（editor/editor.cj）：ScheduleEditor负责课表编辑操作的管理，"
    "包括冲突检测（如时间重叠检查）和EditResult的生成。"
    "编辑操作以LocalEdit密封类体系表示，支持Add、Remove、Modify、WeekOverride四种操作类型。"
)

add_body(doc,
    "（10）适配器层（fetcher/fetcher.cj）：定义SchoolAdapter接口，"
    "实现NeuAdapter（东北大学适配器），封装学校特定的信息（如作息时间表、校历等），"
    "通过SchoolAdapterRegistry注册表模式支持多学校扩展。"
)

# ==================== 大体实现 ====================
add_subtitle(doc, "四、大体实现")

add_body(doc,
    "项目使用华为仓颉编程语言（Cangjie 1.1.0）开发，构建系统为cjpm（Cangjie Package Manager），"
    "编译输出为原生可执行文件。代码共计12个源文件，约4391行仓颉代码，"
    "编译产物为Windows x64平台的可执行文件main.exe。"
)

add_body(doc,
    "在实现过程中，重点解决了以下几个技术难点："
)

add_body(doc,
    "第一，自研JSON解析器。由于仓颉生态尚在完善中，没有成熟的第三方JSON库可用，"
    "因此自主实现了一个完整的递归下降JSON解析器。该解析器支持完整的JSON语法规范，"
    "包括嵌套对象、数组、Unicode转义序列等，能够正确处理东北大学教务系统返回的复杂JSON响应。"
)

add_body(doc,
    "第二，日期与周次转换。基于Zeller公式（蔡勒公式）实现公历日期到星期的计算，"
    "再结合学期起始日期和校历规则，完成日期与教学周次之间的双向映射。"
    "这一计算不依赖任何外部日历库，保证了跨平台的一致性。"
)

add_body(doc,
    "第三，编辑器叠加模型。课表编辑采用\"基线 + 编辑记录 = 有效课表\"的叠加架构："
    "baseline.txt存储从教务系统获取的原始课表数据，edits.txt记录所有本地编辑操作，"
    "查询时动态叠加两者生成有效课表。这种设计既保护了原始数据的完整性，"
    "又使得编辑操作可追溯、可回滚。"
)

add_body(doc,
    "第四，终端彩色渲染。利用ANSI转义序列实现跨平台的终端彩色输出，"
    "设计了多套配色主题，确保在不同终端背景色下都有良好的可读性。"
    "同时，通过ASCII艺术绘制吉祥物（猫/狗）作为输出装饰，增添了产品的趣味性。"
)

add_body(doc,
    "下图展示了工具查看当天课表的效果："
)

# Insert 查看当天课表.png
base_dir = os.path.dirname(os.path.abspath(__file__))
img1 = os.path.join(base_dir, "查看当天课表.png")
if os.path.exists(img1):
    add_image_centered(doc, img1, width_cm=13)
    add_image_caption(doc, "图1 查看当天课表运行效果")

add_body(doc,
    "下图展示了工具查看一周课表的效果："
)

img2 = os.path.join(base_dir, "查看一周课表.png")
if os.path.exists(img2):
    add_image_centered(doc, img2, width_cm=13)
    add_image_caption(doc, "图2 查看一周课表运行效果")

# ==================== 收获与反思 ====================
add_subtitle(doc, "五、收获与反思")

add_body(doc,
    "通过本项目的开发，获得了以下收获与反思："
)

add_body(doc,
    "第一，深入掌握了仓颉编程语言。仓颉作为华为推出的新一代编程语言，"
    "融合了现代编程语言的诸多先进特性（如代数数据类型、模式匹配、密封类等）。"
    "在本项目的开发过程中，充分运用了仓颉语言的类型系统、模块化机制和函数式编程特性，"
    "对仓颉语言的设计理念和编程范式有了更深刻的理解。"
)

add_body(doc,
    "第二，实践了领域驱动设计（DDD）。项目的分层架构严格按照领域驱动设计的核心原则进行组织，"
    "领域层独立于基础设施层，各层职责清晰、边界明确。"
    "这种设计使得代码结构清晰、易于理解和维护，也方便后续的功能扩展（如支持更多学校）。"
)

add_body(doc,
    "第三，体验了\"设计先行\"的开发理念。项目采用\"需求分析→OOD设计→编码实现\"的流程，"
    "先完成详细的设计文档，再进行代码实现。这种做法的好处是降低了返工风险，"
    "设计阶段即可发现潜在问题；但同时也需要设计者对领域有足够的理解，"
    "否则设计可能脱离实际实现。平衡\"设计\"与\"迭代\"是实践中需要持续探索的课题。"
)

add_body(doc,
    "第四，认识到生态完善度对开发效率的影响。仓颉语言作为新语言，"
    "其标准库和第三方生态尚在完善中，开发过程中许多基础功能（如JSON解析、"
    "HTTP请求等）需要自行实现，虽增加了开发工作量，但也加深了对底层原理的理解。"
    "随着仓颉生态的持续发展，未来的开发效率将进一步提升。"
)

add_body(doc,
    "第五，用户交互设计的价值。尽管kb是一个命令行工具，但通过ANSI彩色渲染、"
    "吉祥物IP形象等设计，显著提升了用户体验。这启示我们，"
    "即使是技术导向的产品，用户体验设计同样至关重要，好的交互设计能让工具更受欢迎。"
)

add_body(doc,
    "总而言之，本项目不仅产出了一个实用的课表查询工具，"
    "更是一次完整的软件工程实践，覆盖了需求分析、架构设计、编码实现和文档撰写的全流程，"
    "对软件工程的各个环节有了更全面的认识和体验。"
)

# Save
output_path = os.path.join(base_dir, "项目报告.docx")
doc.save(output_path)
print(f"Document saved to: {output_path}")
