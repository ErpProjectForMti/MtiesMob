import os
import json

screens_data = [
    {
        "id": "01_login_and_biometric",
        "title": "تسجيل الدخول والتحقق البيومتري",
        "category": "الأمان والدخول",
        "category_id": "auth",
        "summary": "واجهة تسجيل دخول نظيفة جداً مستوحاة من أبل تتيح التبديل الفوري بالبصمة الحيوية/Face ID، وحسابات تجريبية سريعة.",
        "ux_fix": "استبدال الخلفيات الداكنة المعتمة بمساحات ناصعة وأزرار إدخال واضحة جداً تحت ضوء الشمس المباشر في مواقع العمل.",
        "flutter_file": "lib/features/auth/presentation/screens/login_screen.dart",
        "badge": "الأمان"
    },
    {
        "id": "02_app_lock_biometric_gate",
        "title": "شاشة قفل الأمان البيومتري (App Lock)",
        "category": "الأمان والدخول",
        "category_id": "auth",
        "summary": "بوابة أمان فورية لحماية بيانات المشروعات الحساسة عند استئناف التطبيق، تدعم بصمة الإصبع ورمز PIN احتياطي.",
        "ux_fix": "تمنع تلصص العمالة أو غير المصرح لهم على المستندات والأسعار عند ترك الهاتف في الموقع، مع فتح بلمسة واحدة.",
        "flutter_file": "lib/core/security/presentation/biometric_lock_screen.dart",
        "badge": "حماية بيانات"
    },
    {
        "id": "03_otp_forgot_password",
        "title": "استعادة كلمة المرور عبر WhatsApp & OTP",
        "category": "الأمان والدخول",
        "category_id": "auth",
        "summary": "إرسال رمز التحقق المكون من 6 أرقام مباشرة عبر WhatsApp المربوط بحساب المهندس لتفادي مشاكل رسائل SMS المفقودة.",
        "ux_fix": "مهندسو المواقع غالباً يعانون من ضعف شبكة SMS؛ الاعتماد على WhatsApp يوفر وصولاً سريعاً وموثوقاً للكود بنقرة واحدة.",
        "flutter_file": "lib/features/auth/presentation/screens/forgot_password_screen.dart",
        "badge": "استعادة"
    },
    {
        "id": "04_main_dashboard_cockpit",
        "title": "لوحة التحكم والعمليات الميدانية (Cockpit)",
        "category": "لوحة التحكم",
        "category_id": "dashboard",
        "summary": "شاشة القيادة الرئيسية بتصميم Clean Apple Cards، تعرض ملخص حضور الموقع، المؤشرات النشطة، والمشروعات العاجلة.",
        "ux_fix": "تحويل الشاشة من ازدحام ألوان نيون غير مفهومة إلى بطاقات بيضاء مقسمة بصرياً بنسب إنجاز ومؤشرات واضحة بنظرة واحدة.",
        "flutter_file": "lib/features/dashboard/presentation/screens/dashboard_screen.dart",
        "badge": "الرئيسية"
    },
    {
        "id": "05_engineer_workspace",
        "title": "مساحة عمل المهندس الميداني (Site Workspace)",
        "category": "لوحة التحكم",
        "category_id": "dashboard",
        "summary": "لوحة عمليات يومية للمهندس: الإجراءات السريعة (صب، طلب مواد، تقرير، رصد مخالفة)، تسجيل ملاحظة صوتية، والطلبات المعلقة.",
        "ux_fix": "أزرار بحجم لمس كبير (Touch Targets >= 48px) يسهل الضغط عليها حتى أثناء ارتداء قفازات العمل الميداني أو في الحركة.",
        "flutter_file": "lib/features/workspace/presentation/screens/site_workspace_screen.dart",
        "badge": "الميدان"
    },
    {
        "id": "06_projects_list",
        "title": "قائمة المشروعات الإنشائية ومواقع العمل",
        "category": "المشاريع والمواقع",
        "category_id": "projects",
        "summary": "قائمة مشاريع ذكية بشرائح تصفية (قيد التنفيذ، متأخر، مكتمل)، مع نسب الإنجاز والميزانية المعتمدة وعدد المواقع.",
        "ux_fix": "تمييز فوري للمشاريع المتأخرة بلون تحذيري ذكي (Red Alert) لمعالجتها فوراً دون الحاجة للبحث في تقارير ورقية معقدة.",
        "flutter_file": "lib/features/projects/presentation/screens/projects_list_screen.dart",
        "badge": "مشاريع"
    },
    {
        "id": "07_project_details_and_sites",
        "title": "تفاصيل المشروع وإدارة المواقع الفرعية",
        "category": "المشاريع والمواقع",
        "category_id": "projects",
        "summary": "بطاقة المشروع التراكمية، وتبويبات المواقع الفرعية (البرج A، البرج B)، المستخلصات، وزر إضافة موقع فرعي جديد.",
        "ux_fix": "تمكين المهندس من التنقل بين مباني المشروع الواحد دون الخروج للشاشة الرئيسية، مع عرض مباشر لعدد العمالة والمهندس المسؤول.",
        "flutter_file": "lib/features/projects/presentation/screens/project_details_screen.dart",
        "badge": "مواقع فرعية"
    },
    {
        "id": "08_tasks_management",
        "title": "إدارة المهام والتكليفات الميدانية",
        "category": "المهام والتكليفات",
        "category_id": "tasks",
        "summary": "قائمة التكليفات مصنفة بحسب الأولوية والحالة (قيد التنفيذ، للمراجعة، مكتملة) مع مربعات إنجاز وتواريخ تسليم حاسمة.",
        "ux_fix": "تسليط الضوء على المهام الحرجة (شروخ، صب، استلام استشاري) لتجنب توقف صب الخرسانة أو غرامات التأخير.",
        "flutter_file": "lib/features/tasks/presentation/screens/tasks_screen.dart",
        "badge": "تكليفات"
    },
    {
        "id": "09_create_new_task",
        "title": "نافذة إنشاء تكليف ميداني جديد",
        "category": "المهام والتكليفات",
        "category_id": "tasks",
        "summary": "نموذج تكليف سريع: تحديد المشروع، الموقع الفرعي، المهندس المنفذ، مستوى الأولوية بمربعات ملونة، وإرفاق المخططات.",
        "ux_fix": "تعبئة المهام خلال 30 ثانية فقط في الموقع بدلاً من النماذج الطويلة المعقدة، مع إشعار فوري للشخص المكلف.",
        "flutter_file": "lib/features/tasks/presentation/screens/create_task_modal.dart",
        "badge": "إنشاء تكليف"
    },
    {
        "id": "10_daily_reports_feed",
        "title": "سجل التقارير اليومية للمواقع (Daily Reports)",
        "category": "التقارير اليومية",
        "category_id": "reports",
        "summary": "موجز التقارير اليومية المنفذة: درجات الحرارة والطقس، إجمالي العمالة، المعدات، كميات الخرسانة، وأختام اعتماد الاستشاري.",
        "ux_fix": "تصدير فوري للتقرير كملف PDF معتمد بضغطة زر لمشاركته مع المالك والمكتب الاستشاري فور انتهاء يوم العمل.",
        "flutter_file": "lib/features/reports/presentation/screens/daily_reports_screen.dart",
        "badge": "تقارير"
    },
    {
        "id": "11_create_daily_report_form",
        "title": "نموذج إعداد وتعبئة التقرير اليومي الميداني",
        "category": "التقارير اليومية",
        "category_id": "reports",
        "summary": "معالج ذكي لتعبئة التقرير: بيانات الطقس التلقائية، حصر أعداد الحدادين والنجارين والمساعدين، والتقاط صور المعاينة المباشرة.",
        "ux_fix": "استبدال التدوين الورقي المعرض للتلف والغبار في الموقع بإدخال رقمي مرن يرفع الصور مباشرة لكلاود النظام.",
        "flutter_file": "lib/features/reports/presentation/screens/create_daily_report_screen.dart",
        "badge": "توثيق ميداني"
    },
    {
        "id": "12_chat_conversations_directory",
        "title": "دليل محادثات المواقع وغرف المشاريع",
        "category": "المحادثات والـ CAD",
        "category_id": "communication",
        "summary": "دليل المحادثات المباشرة SignalR: قنوات عامة لكل موقع وغرفة للمشروع، ومحادثات ثنائية مع الاستشاري والمهندسين.",
        "ux_fix": "عزل محادثات العمل والمخططات الرسمية عن تطبيق WhatsApp الشخصي، لتفادي ضياع التوجيهات الهندسية الهامة.",
        "flutter_file": "lib/features/chat/presentation/screens/chat_directory_screen.dart",
        "badge": "تواصل فوري"
    },
    {
        "id": "13_chat_room_and_cad_sharing",
        "title": "غرفة المحادثة وتبادل ملفات الـ CAD والصوتيات",
        "category": "المحادثات والـ CAD",
        "category_id": "communication",
        "summary": "واجهة دردشة مهنية تدعم إرفاق ملفات AutoCAD DWG وPDF المعتمدة، تسجيل ملاحظات صوتية فورية، وتأكيد القراءة.",
        "ux_fix": "بطاقة ملف الـ CAD تتيح معاينة فورية للوحة وتنزيلها دون الحاجة لبرامج خارجية معقدة أثناء التواجد في السقالة.",
        "flutter_file": "lib/features/chat/presentation/screens/chat_room_screen.dart",
        "badge": "CAD ودردشة"
    },
    {
        "id": "14_cad_drawings_and_documents",
        "title": "مكتبة المخططات الهندسية ومستندات CAD",
        "category": "المحادثات والـ CAD",
        "category_id": "communication",
        "summary": "أرشيف اللوحات التنفيذية Shop Drawings مصنفة: إنشائي STR، معماري ARC، كهروميكانيك MEP، مع أرقام التعديل (Rev).",
        "ux_fix": "يضمن عدم عمل مهندس الموقع بأي مخطط قديم أو ملغي، بعرض شارة 'معتمد للتنفيذ Rev C' باللون الأخضر الواضح.",
        "flutter_file": "lib/features/cad/presentation/screens/cad_documents_screen.dart",
        "badge": "لوحات تنفيذية"
    },
    {
        "id": "15_technical_office_and_boq",
        "title": "المكتب الفني وجدول الكميات والمستخلصات (BOQ)",
        "category": "المكتب الفني والمخازن",
        "category_id": "technical",
        "summary": "شاشة مالية وهندسية تجمع قيمة العقد، المنفذ المعتمد، المصروف، وبنود المقايسة مع نسب الصرف ومطابقة الفعلي بالعقد.",
        "ux_fix": "تنبيه فوري عند اقتراب أي بند (كالحديد أو الخرسانة) من تجاوز كمية العقد لتفادي الخسائر وغرامات تجاوز المقايسة.",
        "flutter_file": "lib/features/boq/presentation/screens/technical_office_screen.dart",
        "badge": "حصر وكميات"
    },
    {
        "id": "16_materials_and_inventory",
        "title": "إدارة المخازن وتوريدات المواد بالموقع (MR)",
        "category": "المكتب الفني والمخازن",
        "category_id": "technical",
        "summary": "رصد التشوين في الموقع (حديد، أسمنت، كابلات)، تنبيهات نقص المخزون الحرج، وطلبات الصرف المعتمدة للمقاولين.",
        "ux_fix": "منع تعطيل صب الخرسانة أو أعمال الحدادة عبر تنبيهات استباقية بالمواد التي قاربت على النفاد قبل 48 ساعة.",
        "flutter_file": "lib/features/inventory/presentation/screens/materials_inventory_screen.dart",
        "badge": "مخازن وتشوين"
    },
    {
        "id": "17_attendance_and_timesheet",
        "title": "سجل الحضور الذكي بالبصمة الحيوية والـ GPS",
        "category": "الحضور والذكاء والملف الشخصي",
        "category_id": "utilities",
        "summary": "إثبات حضور المهندس بمحيط الموقع الجغرافي (Geofencing) وزر لمس دائري ضخم للبصمة، مع ساعات العمل والـ Overtime.",
        "ux_fix": "إلغاء التوقيعات الدفترية اليدوية وتأكيد تواجد المهندس الفعلي في إحداثيات المشروع قبل اعتماد حضوره.",
        "flutter_file": "lib/features/attendance/presentation/screens/attendance_screen.dart",
        "badge": "بصمة وGPS"
    },
    {
        "id": "18_mti_ai_assistant",
        "title": "مساعد MTI للذكاء الاصطناعي الهندسي",
        "category": "الحضور والذكاء والملف الشخصي",
        "category_id": "utilities",
        "summary": "مساعد ذكي متخصص مدرب على الكود المصري ECP وحسابات الخرسانة، مع إظهار رصيد التوكن واقتراحات فورية لحسابات الموقع.",
        "ux_fix": "إجابة فورية للمهندس في الميدان حول مدد فك الشدات، نسب الخلط، وشروط الاختبارات دون الحاجة لحمل مجلدات الكود الضخمة.",
        "flutter_file": "lib/features/ai_assistant/presentation/screens/ai_chat_screen.dart",
        "badge": "ذكاء اصطناعي"
    },
    {
        "id": "19_notifications_center",
        "title": "مركز الإشعارات والتنبيهات الميدانية الفورية",
        "category": "الحضور والذكاء والملف الشخصي",
        "category_id": "utilities",
        "summary": "مركز تنبيهات تفاعلي يصنف التنبيهات: أمان وسلامة مهنية HSE عاجل، اعتمادات استشاري، وتكليفات مهام جديدة.",
        "ux_fix": "أزرار اتخاذ إجراء فوري (One-Tap Action) داخل بطاقة الإشعار مباشرة (مثل فتح المخالفة، أو تحميل التقرير).",
        "flutter_file": "lib/features/notifications/presentation/screens/notifications_screen.dart",
        "badge": "تنبيهات"
    },
    {
        "id": "20_approvals_center",
        "title": "مركز الاعتمادات لمدير المشروع والاستشاري",
        "category": "الحضور والذكاء والملف الشخصي",
        "category_id": "utilities",
        "summary": "لوحة خاصة لمديري المشاريع والمكاتب الاستشارية للاعتماد أو الرفض الفوري لطلبات التوريد والتقارير اليومية.",
        "ux_fix": "تقليص دورة المستندات الورقية من أيام إلى دقائق، مما يسرع وتيرة الصب وسير العمليات في الموقع دون تعطيل.",
        "flutter_file": "lib/features/approvals/presentation/screens/approvals_screen.dart",
        "badge": "اعتمادات"
    },
    {
        "id": "21_engineer_profile_and_settings",
        "title": "الملف الشخصي للمهندس وإعدادات الأمان",
        "category": "الحضور والذكاء والملف الشخصي",
        "category_id": "utilities",
        "summary": "الملف التعريفي: بيانات الاعتماد والنقابة، مؤشرات الأداء، تفعيل البصمة وFace ID، مهلة القفل، واللغات.",
        "ux_fix": "إدارة كاملة لخيارات الأمان والخصوصية دون تعقيد، مع ربط مباشر برقم كود المهندس الموحد في المنظومة.",
        "flutter_file": "lib/features/profile/presentation/screens/engineer_profile_screen.dart",
        "badge": "الملف الشخصي"
    }
]

html_cards = ""
for item in screens_data:
    screen_id = item["id"]
    html_cards += f'''
    <div class="screen-card" data-category="{item["category_id"]}">
        <div class="mockup-img-wrap" onclick="openModal('{screen_id}', '{item["title"]}', '{item["summary"]}', '{item["ux_fix"]}', '{item["flutter_file"]}')">
            <img src="rendered_screens/{screen_id}.jpg" alt="{item["title"]}" loading="lazy">
            <div class="hover-overlay">
                <span class="preview-btn">🔍 تكبير وفحص التصميم</span>
            </div>
        </div>
        <div class="card-info">
            <div class="card-header-row">
                <span class="screen-num">شاشة {screen_id.split('_')[0]}</span>
                <span class="badge-tag">{item["badge"]}</span>
            </div>
            <h3 class="screen-title">{item["title"]}</h3>
            <p class="screen-desc">{item["summary"]}</p>
            
            <div class="ux-fix-box">
                <span class="ux-fix-title">💡 حل مشكلة تجربة المستخدم (UX):</span>
                <p class="ux-fix-text">{item["ux_fix"]}</p>
            </div>

            <div class="action-row">
                <a href="html_screens/{screen_id}.html" target="_blank" class="code-link">📄 كود الشاشة (HTML)</a>
                <a href="rendered_screens/{screen_id}.png" target="_blank" class="png-link">🖼️ تحميل PNG عالية الدقة</a>
            </div>
        </div>
    </div>
    '''

full_html = f'''<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>كتالوج إعادة تصميم واجهات MTI الهندسية | Complete UI/UX Redesign System</title>
    <link href="https://fonts.googleapis.com/css2?family=Cairo:wght@400;500;600;700;800;900&display=swap" rel="stylesheet">
    <style>
        :root {{
            --bg-page: #F8FAFC;
            --surface: #FFFFFF;
            --surface-sub: #F1F5F9;
            --primary: #1D4ED8;
            --primary-dark: #1E40AF;
            --primary-50: #EFF6FF;
            --accent-red: #DC2626;
            --success: #059669;
            --warning: #D97706;
            --text-main: #0F172A;
            --text-sub: #475569;
            --text-muted: #94A3B8;
            --border: #E2E8F0;
            --shadow-card: 0 4px 20px rgba(15, 23, 42, 0.06);
            --shadow-hover: 0 12px 32px rgba(15, 23, 42, 0.12);
        }}

        * {{
            box-sizing: border-box;
            margin: 0;
            padding: 0;
            font-family: 'Cairo', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            -webkit-font-smoothing: antialiased;
        }}

        body {{
            background-color: var(--bg-page);
            color: var(--text-main);
            line-height: 1.6;
            padding-bottom: 80px;
        }}

        /* Hero Header */
        .hero-banner {{
            background: linear-gradient(135deg, #0F172A 0%, #1E3A8A 50%, #1D4ED8 100%);
            color: #FFFFFF;
            padding: 40px 24px;
            text-align: center;
            box-shadow: 0 10px 30px rgba(15, 23, 42, 0.2);
            position: relative;
            overflow: hidden;
        }}

        .hero-content {{
            max-width: 1100px;
            margin: 0 auto;
            position: relative;
            z-index: 2;
        }}

        .hero-badge {{
            display: inline-block;
            background: rgba(255, 255, 255, 0.15);
            backdrop-filter: blur(8px);
            padding: 6px 16px;
            border-radius: 20px;
            font-size: 13px;
            font-weight: 700;
            margin-bottom: 12px;
            border: 1px solid rgba(255, 255, 255, 0.2);
        }}

        .hero-title {{
            font-size: 32px;
            font-weight: 900;
            line-height: 1.3;
            margin-bottom: 8px;
        }}

        .hero-subtitle {{
            font-size: 15px;
            color: #E2E8F0;
            max-width: 800px;
            margin: 0 auto 24px;
            font-weight: 500;
        }}

        /* Stat Pills */
        .stats-row {{
            display: flex;
            justify-content: center;
            gap: 16px;
            flex-wrap: wrap;
        }}

        .stat-pill {{
            background: rgba(255, 255, 255, 0.1);
            backdrop-filter: blur(10px);
            border: 1px solid rgba(255, 255, 255, 0.15);
            border-radius: 14px;
            padding: 10px 18px;
            text-align: center;
            min-width: 140px;
        }}

        .stat-value {{
            font-size: 22px;
            font-weight: 900;
            color: #60A5FA;
        }}

        .stat-label {{
            font-size: 12px;
            color: #CBD5E1;
            font-weight: 600;
        }}

        /* Navigation Filter Bar */
        .filter-section {{
            max-width: 1280px;
            margin: -20px auto 30px;
            padding: 0 20px;
            position: relative;
            z-index: 10;
        }}

        .filter-bar {{
            background: #FFFFFF;
            border-radius: 18px;
            padding: 12px 16px;
            box-shadow: 0 10px 25px rgba(15, 23, 42, 0.08);
            border: 1px solid var(--border);
            display: flex;
            gap: 8px;
            overflow-x: auto;
            align-items: center;
        }}

        .filter-btn {{
            background: var(--surface-sub);
            color: var(--text-sub);
            border: 1px solid transparent;
            padding: 8px 16px;
            border-radius: 12px;
            font-size: 13px;
            font-weight: 700;
            cursor: pointer;
            white-space: nowrap;
            transition: all 0.2s ease;
        }}

        .filter-btn:hover {{
            background: var(--primary-50);
            color: var(--primary);
        }}

        .filter-btn.active {{
            background: var(--primary);
            color: #FFFFFF;
            border-color: var(--primary);
            box-shadow: 0 4px 12px rgba(29, 78, 216, 0.25);
        }}

        /* Screens Grid */
        .screens-container {{
            max-width: 1280px;
            margin: 0 auto;
            padding: 0 20px;
        }}

        .screens-grid {{
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(360px, 1fr));
            gap: 28px;
        }}

        .screen-card {{
            background: var(--surface);
            border-radius: 24px;
            border: 1px solid var(--border);
            box-shadow: var(--shadow-card);
            overflow: hidden;
            display: flex;
            flex-direction: column;
            transition: transform 0.25s ease, box-shadow 0.25s ease;
        }}

        .screen-card:hover {{
            transform: translateY(-4px);
            box-shadow: var(--shadow-hover);
        }}

        .mockup-img-wrap {{
            position: relative;
            background: #E2E8F0;
            padding: 16px 16px 0;
            display: flex;
            justify-content: center;
            align-items: center;
            cursor: pointer;
            overflow: hidden;
        }}

        .mockup-img-wrap img {{
            width: 100%;
            max-width: 310px;
            height: auto;
            border-radius: 24px 24px 0 0;
            box-shadow: 0 -4px 15px rgba(0,0,0,0.08);
            transition: transform 0.3s ease;
            display: block;
        }}

        .mockup-img-wrap:hover img {{
            transform: scale(1.02);
        }}

        .hover-overlay {{
            position: absolute;
            inset: 0;
            background: rgba(15, 23, 42, 0.4);
            backdrop-filter: blur(2px);
            display: flex;
            align-items: center;
            justify-content: center;
            opacity: 0;
            transition: opacity 0.2s ease;
        }}

        .mockup-img-wrap:hover .hover-overlay {{
            opacity: 1;
        }}

        .preview-btn {{
            background: #FFFFFF;
            color: var(--primary);
            padding: 10px 18px;
            border-radius: 12px;
            font-size: 13px;
            font-weight: 800;
            box-shadow: 0 4px 16px rgba(0,0,0,0.2);
        }}

        .card-info {{
            padding: 20px;
            display: flex;
            flex-direction: column;
            flex: 1;
            gap: 12px;
        }}

        .card-header-row {{
            display: flex;
            justify-content: space-between;
            align-items: center;
        }}

        .screen-num {{
            font-size: 12px;
            font-weight: 800;
            color: var(--primary);
            background: var(--primary-50);
            padding: 3px 8px;
            border-radius: 6px;
        }}

        .badge-tag {{
            font-size: 11px;
            font-weight: 700;
            color: var(--text-sub);
            background: var(--surface-sub);
            padding: 3px 8px;
            border-radius: 6px;
        }}

        .screen-title {{
            font-size: 16px;
            font-weight: 900;
            color: var(--text-main);
            line-height: 1.3;
        }}

        .screen-desc {{
            font-size: 12px;
            color: var(--text-sub);
            line-height: 1.5;
        }}

        .ux-fix-box {{
            background: #F0FDF4;
            border: 1px solid #BBF7D0;
            border-radius: 12px;
            padding: 10px 12px;
        }}

        .ux-fix-title {{
            font-size: 11px;
            font-weight: 800;
            color: var(--success);
            display: block;
            margin-bottom: 2px;
        }}

        .ux-fix-text {{
            font-size: 11px;
            color: #166534;
            line-height: 1.4;
        }}

        .action-row {{
            display: flex;
            gap: 8px;
            margin-top: auto;
            border-top: 1px solid var(--border);
            padding-top: 12px;
        }}

        .code-link, .png-link {{
            flex: 1;
            text-align: center;
            padding: 8px;
            border-radius: 10px;
            font-size: 12px;
            font-weight: 700;
            text-decoration: none;
            transition: all 0.2s;
        }}

        .code-link {{
            background: var(--surface-sub);
            color: var(--text-main);
        }}

        .code-link:hover {{
            background: #E2E8F0;
        }}

        .png-link {{
            background: var(--primary-50);
            color: var(--primary);
            font-weight: 800;
        }}

        .png-link:hover {{
            background: #DBEAFE;
        }}

        /* Modal Lightbox */
        .modal {{
            display: none;
            position: fixed;
            inset: 0;
            background: rgba(15, 23, 42, 0.85);
            backdrop-filter: blur(10px);
            z-index: 1000;
            align-items: center;
            justify-content: center;
            padding: 20px;
        }}

        .modal.active {{
            display: flex;
        }}

        .modal-content {{
            background: #FFFFFF;
            border-radius: 28px;
            max-width: 950px;
            width: 100%;
            max-height: 92vh;
            overflow: hidden;
            display: flex;
            box-shadow: 0 25px 60px rgba(0,0,0,0.3);
            position: relative;
        }}

        .modal-img-col {{
            flex: 1.1;
            background: #EEF2F6;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 24px;
            overflow-y: auto;
        }}

        .modal-img-col img {{
            width: 100%;
            max-width: 380px;
            height: auto;
            box-shadow: 0 10px 30px rgba(0,0,0,0.15);
            border-radius: 36px;
        }}

        .modal-info-col {{
            flex: 1;
            padding: 32px 28px;
            display: flex;
            flex-direction: column;
            gap: 16px;
            overflow-y: auto;
        }}

        .close-modal {{
            position: absolute;
            top: 20px;
            left: 20px;
            width: 36px;
            height: 36px;
            border-radius: 50%;
            background: var(--surface-sub);
            border: none;
            font-size: 18px;
            font-weight: 800;
            cursor: pointer;
            display: flex;
            align-items: center;
            justify-content: center;
        }}

        @media (max-width: 800px) {{
            .modal-content {{
                flex-direction: column;
                max-height: 90vh;
            }}
            .screens-grid {{
                grid-template-columns: 1fr;
            }}
        }}
    </style>
</head>
<body>

    <!-- Hero Header -->
    <header class="hero-banner">
        <div class="hero-content">
            <span class="hero-badge">📐 منظومة MTI الهندسية • نظام التصميم الشامل (Design System)</span>
            <h1 class="hero-title">كتالوج إعادة تصميم واجهات تطبيق المهندسين الميدانيين</h1>
            <p class="hero-subtitle">
                حل متكامل لمشاكل تجربة المستخدم السابقة (UI/UX Redesign). تصميم نظيف بطابع Apple Human Interface مع وضوح فائق تحت أشعة الشمس المباشرة، خط القاهرة العربي عالي المقروئية، ومسارات عمل بديهية تلبي متطلبات المهندسين والاستشاريين في مواقع البناء.
            </p>

            <div class="stats-row">
                <div class="stat-pill">
                    <div class="stat-value">21 شاشة</div>
                    <div class="stat-label">تغطية شاملة للنظام</div>
                </div>
                <div class="stat-pill">
                    <div class="stat-value">2x Retina</div>
                    <div class="stat-label">دقة فائقة الوضوح</div>
                </div>
                <div class="stat-pill">
                    <div class="stat-value">Apple Light</div>
                    <div class="stat-label">هوية هندسية ناصعة</div>
                </div>
                <div class="stat-pill">
                    <div class="stat-value">Field-Tested</div>
                    <div class="stat-label">أهداف لمس مريحة بالموقع</div>
                </div>
            </div>
        </div>
    </header>

    <!-- Filters -->
    <div class="filter-section">
        <div class="filter-bar">
            <button class="filter-btn active" onclick="filterCategory('all')">جميع الشاشات (21)</button>
            <button class="filter-btn" onclick="filterCategory('auth')">🔐 الأمان والدخول (3)</button>
            <button class="filter-btn" onclick="filterCategory('dashboard')">📊 لوحة التحكم والميدان (2)</button>
            <button class="filter-btn" onclick="filterCategory('projects')">🏗️ المشروعات والمواقع (2)</button>
            <button class="filter-btn" onclick="filterCategory('tasks')">📋 المهام والتكليفات (2)</button>
            <button class="filter-btn" onclick="filterCategory('reports')">📝 التقارير الميدانية (2)</button>
            <button class="filter-btn" onclick="filterCategory('communication')">📐 المحادثات والـ CAD (3)</button>
            <button class="filter-btn" onclick="filterCategory('technical')">💰 المكتب الفني والمخازن (2)</button>
            <button class="filter-btn" onclick="filterCategory('utilities')">✨ الحضور والـ AI والحساب (5)</button>
        </div>
    </div>

    <!-- Screens Gallery -->
    <main class="screens-container">
        <div class="screens-grid">
            {html_cards}
        </div>
    </main>

    <!-- Lightbox Modal -->
    <div id="screenModal" class="modal" onclick="if(event.target === this) closeModal()">
        <div class="modal-content">
            <button class="close-modal" onclick="closeModal()">✕</button>
            <div class="modal-img-col">
                <img id="modalImg" src="" alt="">
            </div>
            <div class="modal-info-col">
                <div>
                    <span id="modalId" style="font-size: 12px; font-weight: 800; color: var(--primary);"></span>
                    <h2 id="modalTitle" style="font-size: 20px; font-weight: 900; color: var(--text-main); margin-top: 4px;"></h2>
                </div>

                <div>
                    <h4 style="font-size: 13px; font-weight: 800; color: var(--text-sub); margin-bottom: 4px;">وصف الشاشة ووظيفتها:</h4>
                    <p id="modalDesc" style="font-size: 13px; color: var(--text-main); line-height: 1.5;"></p>
                </div>

                <div style="background: #F0FDF4; border: 1px solid #BBF7D0; border-radius: 14px; padding: 14px;">
                    <h4 style="font-size: 12px; font-weight: 800; color: var(--success); margin-bottom: 4px;">💡 القيمة المضافة لحل مشكلة الـ UX السابقة:</h4>
                    <p id="modalUx" style="font-size: 12px; color: #166534; line-height: 1.5;"></p>
                </div>

                <div>
                    <h4 style="font-size: 12px; font-weight: 800; color: var(--text-sub); margin-bottom: 4px;">الملف المقابل في كود فلاتر (Flutter Widget):</h4>
                    <code id="modalFlutter" style="display: block; background: var(--surface-sub); border: 1px solid var(--border); border-radius: 8px; padding: 8px 10px; font-size: 11px; direction: ltr; text-align: left; color: var(--primary); font-family: monospace;"></code>
                </div>

                <div style="display: flex; gap: 10px; margin-top: auto; padding-top: 16px; border-top: 1px solid var(--border);">
                    <a id="modalHtmlLink" href="#" target="_blank" class="code-link" style="padding: 10px;">📄 فتح كود الـ HTML والمصدر</a>
                    <a id="modalPngLink" href="#" target="_blank" class="png-link" style="padding: 10px;">🖼️ فتح الصورة بالحجم الكامل</a>
                </div>
            </div>
        </div>
    </div>

    <script>
        function filterCategory(catId) {{
            const buttons = document.querySelectorAll('.filter-btn');
            buttons.forEach(btn => btn.classList.remove('active'));
            event.target.classList.add('active');

            const cards = document.querySelectorAll('.screen-card');
            cards.forEach(card => {{
                if (catId === 'all' || card.getAttribute('data-category') === catId) {{
                    card.style.display = 'flex';
                }} else {{
                    card.style.display = 'none';
                }}
            }});
        }}

        function openModal(screenId, title, desc, ux, flutterPath) {{
            document.getElementById('modalImg').src = 'rendered_screens/' + screenId + '.png';
            document.getElementById('modalId').innerText = 'المعرف: ' + screenId;
            document.getElementById('modalTitle').innerText = title;
            document.getElementById('modalDesc').innerText = desc;
            document.getElementById('modalUx').innerText = ux;
            document.getElementById('modalFlutter').innerText = flutterPath;
            document.getElementById('modalHtmlLink').href = 'html_screens/' + screenId + '.html';
            document.getElementById('modalPngLink').href = 'rendered_screens/' + screenId + '.png';

            document.getElementById('screenModal').classList.add('active');
            document.body.style.overflow = 'hidden';
        }}

        function closeModal() {{
            document.getElementById('screenModal').classList.remove('active');
            document.body.style.overflow = 'auto';
        }}

        document.addEventListener('keydown', function(e) {{
            if (e.key === 'Escape') closeModal();
        }});
    </script>
</body>
</html>
'''

index_path = os.path.join(os.path.dirname(__file__), 'index.html')
with open(index_path, 'w', encoding='utf-8') as f:
    f.write(full_html)

print(f"Generated index.html with {len(screens_data)} screens catalog successfully!")

