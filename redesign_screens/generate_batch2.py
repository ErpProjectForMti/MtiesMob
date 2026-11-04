import os
import sys
sys.path.append(os.path.dirname(__file__))
from builder import render_screen, logo_b64

# ==========================================
# SCREEN 06: PROJECTS LIST
# ==========================================
s06_body = '''
<!-- Header with Search & Add -->
<div class="app-header" style="padding-bottom: 4px;">
    <div class="header-user">
        <div class="icon-btn" style="background: var(--surface); color: var(--text-main);">
            <span style="font-size: 16px;">🔍</span>
        </div>
        <div class="header-titles">
            <h1 style="font-size: 17px;">المشاريع الإنشائية</h1>
            <p>12 مشروع نشط • 4 مواقع تحت التنفيذ</p>
        </div>
    </div>
    <div style="display: flex; gap: 8px;">
        <button style="background: var(--primary); color: #fff; border: none; border-radius: 12px; padding: 7px 12px; font-size: 12px; font-weight: 800; display: flex; align-items: center; gap: 4px; box-shadow: 0 3px 10px rgba(29, 78, 216, 0.25);">
            <span>➕</span> مشروع جديد
        </button>
    </div>
</div>

<div class="content-scroll">
    <!-- Search Bar -->
    <div style="background: #FFFFFF; border: 1.5px solid var(--border); border-radius: 14px; padding: 9px 12px; display: flex; align-items: center; gap: 8px; box-shadow: var(--shadow-sm);">
        <span style="color: var(--text-muted); font-size: 14px;">🔎</span>
        <input type="text" placeholder="ابحث باسم المشروع أو المالك أو الكود..." style="border: none; outline: none; width: 100%; font-size: 12px; font-weight: 600; color: var(--text-main); background: transparent;" readonly>
    </div>

    <!-- Filter Chips -->
    <div style="display: flex; gap: 8px; overflow-x: auto; padding-bottom: 2px;">
        <span style="background: var(--primary); color: #fff; padding: 5px 12px; border-radius: 20px; font-size: 11px; font-weight: 800; white-space: nowrap;">الكل (12)</span>
        <span style="background: #FFFFFF; color: var(--text-sub); border: 1px solid var(--border); padding: 5px 12px; border-radius: 20px; font-size: 11px; font-weight: 700; white-space: nowrap;">قيد التنفيذ (8)</span>
        <span style="background: #FFFFFF; color: var(--accent-red); border: 1px solid rgba(220, 38, 38, 0.2); padding: 5px 12px; border-radius: 20px; font-size: 11px; font-weight: 700; white-space: nowrap;">متأخر (1)</span>
        <span style="background: #FFFFFF; color: var(--success); border: 1px solid rgba(5, 150, 105, 0.2); padding: 5px 12px; border-radius: 20px; font-size: 11px; font-weight: 700; white-space: nowrap;">مكتمل (3)</span>
    </div>

    <!-- Project Card 1 (Active) -->
    <div class="apple-card" style="cursor: pointer; border-left: 4px solid var(--primary);">
        <div class="card-title-row">
            <span class="badge badge-blue">PRJ-2026-08</span>
            <span class="badge badge-green">● قيد التنفيذ المباشر</span>
        </div>
        <div>
            <h2 style="font-size: 14px; font-weight: 800; color: var(--text-main); margin-bottom: 2px;">أبراج النيل الإدارية - العاصمة الإدارية</h2>
            <div style="font-size: 11px; color: var(--text-sub); font-weight: 600;">العميل: شركة إعمار مصر • م. المشروع: تامر حسني</div>
        </div>
        
        <!-- Progress Bar -->
        <div style="background: var(--surface-sub); border-radius: 10px; padding: 8px 10px;">
            <div style="display: flex; justify-content: space-between; font-size: 11px; font-weight: 700; margin-bottom: 4px;">
                <span style="color: var(--text-sub);">نسبة الإنجاز الفعلية</span>
                <span style="color: var(--primary); font-weight: 900;">68%</span>
            </div>
            <div style="height: 6px; background: #E2E8F0; border-radius: 10px; overflow: hidden;">
                <div style="width: 68%; height: 100%; background: linear-gradient(90deg, #1D4ED8, #3B82F6); border-radius: 10px;"></div>
            </div>
        </div>

        <!-- Meta Grid -->
        <div style="display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 6px; font-size: 10px; color: var(--text-sub); border-top: 1px solid var(--border); pt: 8px; padding-top: 8px;">
            <div>🏢 <b style="color: var(--text-main);">3 مواقع</b></div>
            <div>👷 <b style="color: var(--text-main);">45 عامل</b></div>
            <div>💰 <b style="color: var(--text-main);">4.2M ج.م</b></div>
        </div>
    </div>

    <!-- Project Card 2 (Critical / Delay) -->
    <div class="apple-card" style="cursor: pointer; border-left: 4px solid var(--accent-red);">
        <div class="card-title-row">
            <span class="badge badge-gray">PRJ-2026-04</span>
            <span class="badge badge-red">⚠️ متأخر 4 أيام عن المخطط</span>
        </div>
        <div>
            <h2 style="font-size: 14px; font-weight: 800; color: var(--text-main); margin-bottom: 2px;">محطة معالجة مياه الشرب - أكتوبر</h2>
            <div style="font-size: 11px; color: var(--text-sub); font-weight: 600;">العميل: هيئة المجتمعات العمرانية • م. أحمد علي</div>
        </div>
        
        <div style="background: var(--surface-sub); border-radius: 10px; padding: 8px 10px;">
            <div style="display: flex; justify-content: space-between; font-size: 11px; font-weight: 700; margin-bottom: 4px;">
                <span style="color: var(--text-sub);">الإنجاز (المخطط: 45%)</span>
                <span style="color: var(--accent-red); font-weight: 900;">38%</span>
            </div>
            <div style="height: 6px; background: #E2E8F0; border-radius: 10px; overflow: hidden;">
                <div style="width: 38%; height: 100%; background: var(--accent-red); border-radius: 10px;"></div>
            </div>
        </div>

        <div style="display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 6px; font-size: 10px; color: var(--text-sub); border-top: 1px solid var(--border); padding-top: 8px;">
            <div>🏢 <b style="color: var(--text-main);">1 موقع</b></div>
            <div>👷 <b style="color: var(--text-main);">28 عامل</b></div>
            <div>💰 <b style="color: var(--text-main);">8.1M ج.م</b></div>
        </div>
    </div>

    <!-- Project Card 3 (Completed) -->
    <div class="apple-card" style="cursor: pointer; border-left: 4px solid var(--success); opacity: 0.9;">
        <div class="card-title-row">
            <span class="badge badge-gray">PRJ-2025-11</span>
            <span class="badge badge-green">✓ منجز ومسلم ابتدائي</span>
        </div>
        <div>
            <h2 style="font-size: 14px; font-weight: 800; color: var(--text-main); margin-bottom: 2px;">مستشفى الكوثر التخصصي - التجمع</h2>
            <div style="font-size: 11px; color: var(--text-sub); font-weight: 600;">العميل: مجموعة الكوثر الطبية • م. هاني سالم</div>
        </div>
        
        <div style="display: flex; justify-content: space-between; align-items: center; font-size: 11px; padding: 4px 0;">
            <span style="color: var(--success); font-weight: 800;">تم التسليم بنجاح (100%)</span>
            <span style="color: var(--primary); font-weight: 700;">عرض محضر الاستلام 📄</span>
        </div>
    </div>
</div>
'''

# ==========================================
# SCREEN 07: PROJECT DETAILS & SITES
# ==========================================
s07_body = '''
<!-- Hero Bar with Back button -->
<div style="padding: 6px 16px 12px; display: flex; align-items: center; justify-content: space-between; border-bottom: 1px solid var(--border);">
    <div style="display: flex; align-items: center; gap: 10px;">
        <div class="icon-btn" style="width: 34px; height: 34px;">
            <span style="font-size: 14px;">➔</span>
        </div>
        <div>
            <h1 style="font-size: 15px; font-weight: 800; color: var(--text-main);">تفاصيل المشروع والمواقع</h1>
            <p style="font-size: 10px; color: var(--text-sub);">كود: PRJ-2026-08 • العاصمة الإدارية</p>
        </div>
    </div>
    <div class="icon-btn" style="width: 34px; height: 34px;">
        <span style="font-size: 14px;">⚙️</span>
    </div>
</div>

<div class="content-scroll" style="padding-top: 10px;">
    <!-- Project Hero Info Card -->
    <div class="apple-card" style="background: linear-gradient(135deg, #1E40AF 0%, #1D4ED8 100%); color: #fff; border: none; box-shadow: 0 8px 24px rgba(29, 78, 216, 0.25);">
        <div style="display: flex; justify-content: space-between; align-items: flex-start;">
            <div>
                <span style="background: rgba(255,255,255,0.2); padding: 3px 8px; border-radius: 6px; font-size: 10px; font-weight: 700;">القطاع التجاري والإداري</span>
                <h2 style="font-size: 16px; font-weight: 900; margin-top: 6px;">أبراج النيل الإدارية</h2>
                <p style="font-size: 11px; opacity: 0.85;">الاستشاري العام: دار الهندسة (Shair & Partners)</p>
            </div>
            <div style="text-align: left;">
                <div style="font-size: 20px; font-weight: 900;">68%</div>
                <div style="font-size: 9px; opacity: 0.8;">الإنجاز الكلي</div>
            </div>
        </div>

        <div style="display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 8px; background: rgba(0,0,0,0.15); border-radius: 12px; padding: 8px 10px; margin-top: 8px; text-align: center;">
            <div>
                <div style="font-size: 10px; opacity: 0.8;">المواقع الفرعية</div>
                <div style="font-size: 14px; font-weight: 800;">3 مواقع</div>
            </div>
            <div>
                <div style="font-size: 10px; opacity: 0.8;">الميزانية المعتمدة</div>
                <div style="font-size: 14px; font-weight: 800;">4.2M $</div>
            </div>
            <div>
                <div style="font-size: 10px; opacity: 0.8;">المهندسين الميدانيين</div>
                <div style="font-size: 14px; font-weight: 800;">7 مهندسين</div>
            </div>
        </div>
    </div>

    <!-- Segmented Tabs for Project Modules -->
    <div style="display: flex; background: var(--surface-sub); border-radius: 12px; padding: 3px; gap: 4px;">
        <button style="flex: 1; background: #fff; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 800; color: var(--primary); box-shadow: var(--shadow-sm);">المواقع الفرعية</button>
        <button style="flex: 1; background: transparent; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 700; color: var(--text-sub);">المخططات (14)</button>
        <button style="flex: 1; background: transparent; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 700; color: var(--text-sub);">المستخلصات</button>
        <button style="flex: 1; background: transparent; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 700; color: var(--text-sub);">فريق العمل</button>
    </div>

    <!-- Sites Section Header with Add Site button -->
    <div style="display: flex; justify-content: space-between; align-items: center;">
        <span style="font-size: 13px; font-weight: 800; color: var(--text-main);">المواقع الميدانية التابعة (3)</span>
        <button style="background: var(--primary-50); color: var(--primary); border: 1px solid rgba(29,78,216,0.2); border-radius: 8px; padding: 4px 10px; font-size: 11px; font-weight: 800; display: flex; align-items: center; gap: 4px;">
            <span>➕</span> إضافة موقع فرعي
        </button>
    </div>

    <!-- Site 1 -->
    <div class="apple-card" style="padding: 12px 14px;">
        <div style="display: flex; justify-content: space-between; align-items: center;">
            <div style="display: flex; align-items: center; gap: 8px;">
                <div style="width: 32px; height: 32px; border-radius: 10px; background: var(--primary-50); display: flex; align-items: center; justify-content: center; font-size: 14px;">🏗️</div>
                <div>
                    <h3 style="font-size: 13px; font-weight: 800; color: var(--text-main);">البرج A - أعمال الهيكل الخرساني</h3>
                    <p style="font-size: 10px; color: var(--text-sub);">م. الموقع: أحمد محمود • صب سقف الدور 14</p>
                </div>
            </div>
            <span class="badge badge-green">نشط الآن</span>
        </div>
        <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 4px; font-size: 10px; color: var(--text-sub);">
            <span>العمالة الحاضرة: 24 عامل</span>
            <span style="color: var(--primary); font-weight: 800; cursor: pointer;">فتح لوحة الموقع ❯</span>
        </div>
    </div>

    <!-- Site 2 -->
    <div class="apple-card" style="padding: 12px 14px;">
        <div style="display: flex; justify-content: space-between; align-items: center;">
            <div style="display: flex; align-items: center; gap: 8px;">
                <div style="width: 32px; height: 32px; border-radius: 10px; background: var(--warning-50); display: flex; align-items: center; justify-content: center; font-size: 14px;">⚡</div>
                <div>
                    <h3 style="font-size: 13px; font-weight: 800; color: var(--text-main);">البرج B - أعمال الكهروميكانيك MEP</h3>
                    <p style="font-size: 10px; color: var(--text-sub);">م. الموقع: كريم يوسف • تمديد صواعد الكهرباء</p>
                </div>
            </div>
            <span class="badge badge-amber">فحص استشاري</span>
        </div>
        <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 4px; font-size: 10px; color: var(--text-sub);">
            <span>العمالة الحاضرة: 12 فني</span>
            <span style="color: var(--primary); font-weight: 800; cursor: pointer;">فتح لوحة الموقع ❯</span>
        </div>
    </div>
</div>
'''

# ==========================================
# SCREEN 08: TASKS MANAGEMENT
# ==========================================
s08_body = '''
<!-- Header with Add Task -->
<div class="app-header" style="padding-bottom: 4px;">
    <div class="header-user">
        <div class="avatar-sm" style="background: linear-gradient(135deg, #059669, #10B981);">
            <span>📋</span>
        </div>
        <div class="header-titles">
            <h1 style="font-size: 17px;">المهام الميدانية والتكليفات</h1>
            <p>18 مهمة إجمالية • 4 مهام عاجلة ذات أولوية</p>
        </div>
    </div>
    <button style="background: var(--primary); color: #fff; border: none; border-radius: 12px; padding: 7px 12px; font-size: 12px; font-weight: 800; display: flex; align-items: center; gap: 4px; box-shadow: 0 3px 10px rgba(29, 78, 216, 0.25);">
        <span>➕</span> تكليف جديد
    </button>
</div>

<div class="content-scroll">
    <!-- Tabs: In Progress, Review, Completed -->
    <div style="display: flex; background: var(--surface-sub); border-radius: 12px; padding: 3px; gap: 4px;">
        <button style="flex: 1; background: #fff; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 800; color: var(--primary); box-shadow: var(--shadow-sm);">قيد التنفيذ (9)</button>
        <button style="flex: 1; background: transparent; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 700; color: var(--text-sub);">للمراجعة (5)</button>
        <button style="flex: 1; background: transparent; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 700; color: var(--text-sub);">مكتملة (4)</button>
    </div>

    <!-- Task 1: Urgent Priority -->
    <div class="apple-card" style="border-right: 4px solid var(--accent-red); padding: 12px 14px;">
        <div class="card-title-row">
            <div style="display: flex; align-items: center; gap: 6px;">
                <input type="checkbox" style="width: 18px; height: 18px; accent-color: var(--primary); cursor: pointer;">
                <span style="font-size: 13px; font-weight: 800; color: var(--text-main);">معالجة شروخ هبوط بالكمرة B-12</span>
            </div>
            <span class="badge badge-red">🚨 عاجل جداً</span>
        </div>
        <p style="font-size: 11px; color: var(--text-sub); line-height: 1.4; margin-top: 4px;">
            مطلوب تصوير الشروخ ورفع تقرير عدم مطابقة (NCR) للاستشاري دار الهندسة قبل استكمال صب البلاطة.
        </p>
        <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px solid var(--border); padding-top: 8px; margin-top: 6px; font-size: 10px; color: var(--text-sub);">
            <div>🏢 أبراج النيل • الدور 14</div>
            <div>⏰ التسليم: اليوم 03:00 م</div>
            <div>👤 م. أحمد محمود</div>
        </div>
    </div>

    <!-- Task 2: High Priority -->
    <div class="apple-card" style="border-right: 4px solid var(--warning); padding: 12px 14px;">
        <div class="card-title-row">
            <div style="display: flex; align-items: center; gap: 6px;">
                <input type="checkbox" style="width: 18px; height: 18px; accent-color: var(--primary); cursor: pointer;">
                <span style="font-size: 13px; font-weight: 800; color: var(--text-main);">استلام حديد تسليح لبشة الخزان</span>
            </div>
            <span class="badge badge-amber">أولوية متوسطة</span>
        </div>
        <p style="font-size: 11px; color: var(--text-sub); line-height: 1.4; margin-top: 4px;">
            مطابقة تفريد الحديد ومسافات التكثيف مع المخطط المعتمد R-04 والتأكد من البسكوت الخرساني.
        </p>
        <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px solid var(--border); padding-top: 8px; margin-top: 6px; font-size: 10px; color: var(--text-sub);">
            <div>🏢 محطة معالجة أكتوبر</div>
            <div>⏰ التسليم: غداً 11:00 ص</div>
            <div>👤 م. إسلام طارق</div>
        </div>
    </div>

    <!-- Task 3: Normal Priority -->
    <div class="apple-card" style="border-right: 4px solid var(--primary); padding: 12px 14px;">
        <div class="card-title-row">
            <div style="display: flex; align-items: center; gap: 6px;">
                <input type="checkbox" style="width: 18px; height: 18px; accent-color: var(--primary); cursor: pointer;">
                <span style="font-size: 13px; font-weight: 800; color: var(--text-main);">حصر كابلات الجهد المنخفض الدور الثاني</span>
            </div>
            <span class="badge badge-blue">روتينية</span>
        </div>
        <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px solid var(--border); padding-top: 8px; margin-top: 6px; font-size: 10px; color: var(--text-sub);">
            <div>🏢 مستشفى الكوثر</div>
            <div>⏰ التسليم: الخميس القادم</div>
            <div>👤 م. كريم يوسف</div>
        </div>
    </div>
</div>
'''

# ==========================================
# SCREEN 09: CREATE NEW TASK FORM
# ==========================================
s09_body = '''
<!-- Header with Cancel & Save -->
<div style="padding: 10px 16px 12px; display: flex; align-items: center; justify-content: space-between; border-bottom: 1px solid var(--border);">
    <span style="font-size: 13px; font-weight: 700; color: var(--accent-red); cursor: pointer;">إلغاء</span>
    <h1 style="font-size: 15px; font-weight: 900; color: var(--text-main);">إنشاء تكليف / مهمة جديدة</h1>
    <span style="font-size: 13px; font-weight: 800; color: var(--primary); cursor: pointer;">حفظ وتكليف</span>
</div>

<div class="content-scroll" style="padding-top: 12px; gap: 14px;">
    <!-- Task Title -->
    <div>
        <label style="font-size: 12px; font-weight: 800; color: var(--text-main); margin-bottom: 6px; display: block;">عنوان التكليف أو المهمة *</label>
        <div style="background: #FFFFFF; border: 1.5px solid var(--border); border-radius: 12px; padding: 10px 14px; box-shadow: var(--shadow-sm);">
            <input type="text" value="فحص ومطابقة استلام حديد تسليح أعمدة الدور 15" style="border: none; outline: none; width: 100%; font-size: 13px; font-weight: 700; color: var(--text-main); background: transparent;" readonly>
        </div>
    </div>

    <!-- Project and Site Selectors -->
    <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 10px;">
        <div>
            <label style="font-size: 11px; font-weight: 800; color: var(--text-main); margin-bottom: 4px; display: block;">المشروع التابع له</label>
            <div style="background: #FFFFFF; border: 1px solid var(--border); border-radius: 12px; padding: 9px 12px; display: flex; justify-content: space-between; align-items: center;">
                <span style="font-size: 11px; font-weight: 700; color: var(--text-main);">أبراج النيل الإدارية</span>
                <span style="font-size: 10px; color: var(--text-muted);">▼</span>
            </div>
        </div>
        <div>
            <label style="font-size: 11px; font-weight: 800; color: var(--text-main); margin-bottom: 4px; display: block;">الموقع الفرعي</label>
            <div style="background: #FFFFFF; border: 1px solid var(--border); border-radius: 12px; padding: 9px 12px; display: flex; justify-content: space-between; align-items: center;">
                <span style="font-size: 11px; font-weight: 700; color: var(--text-main);">البرج A - مدني</span>
                <span style="font-size: 10px; color: var(--text-muted);">▼</span>
            </div>
        </div>
    </div>

    <!-- Assigned Engineer -->
    <div>
        <label style="font-size: 12px; font-weight: 800; color: var(--text-main); margin-bottom: 6px; display: block;">المهندس المكلف بالمهمة</label>
        <div style="background: #FFFFFF; border: 1.5px solid var(--border); border-radius: 12px; padding: 8px 12px; display: flex; align-items: center; justify-content: space-between;">
            <div style="display: flex; align-items: center; gap: 10px;">
                <div style="width: 32px; height: 32px; border-radius: 10px; background: var(--primary); color: #fff; display: flex; align-items: center; justify-content: center; font-size: 12px; font-weight: 800;">أح</div>
                <div>
                    <div style="font-size: 12px; font-weight: 800; color: var(--text-main);">م. أحمد محمود</div>
                    <div style="font-size: 10px; color: var(--text-sub);">مهندس موقع أول - مدني</div>
                </div>
            </div>
            <span style="font-size: 11px; color: var(--primary); font-weight: 700;">تغيير</span>
        </div>
    </div>

    <!-- Priority Selector -->
    <div>
        <label style="font-size: 12px; font-weight: 800; color: var(--text-main); margin-bottom: 6px; display: block;">مستوى الأولوية</label>
        <div style="display: flex; gap: 8px;">
            <div style="flex: 1; text-align: center; padding: 8px; border-radius: 10px; border: 1.5px solid var(--accent-red); background: var(--accent-red-50); font-size: 11px; font-weight: 800; color: var(--accent-red); cursor: pointer;">
                🚨 عاجل جداً
            </div>
            <div style="flex: 1; text-align: center; padding: 8px; border-radius: 10px; border: 1px solid var(--border); background: #FFFFFF; font-size: 11px; font-weight: 700; color: var(--text-sub); cursor: pointer;">
                ⚠️ متوسط
            </div>
            <div style="flex: 1; text-align: center; padding: 8px; border-radius: 10px; border: 1px solid var(--border); background: #FFFFFF; font-size: 11px; font-weight: 700; color: var(--text-sub); cursor: pointer;">
                ☕ عادي
            </div>
        </div>
    </div>

    <!-- Dates Picker (Start & Due) -->
    <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 10px;">
        <div>
            <label style="font-size: 11px; font-weight: 800; color: var(--text-main); margin-bottom: 4px; display: block;">تاريخ البدء</label>
            <div style="background: #FFFFFF; border: 1px solid var(--border); border-radius: 12px; padding: 9px 12px; font-size: 11px; font-weight: 700; color: var(--text-main);">
                📅 03 نوفمبر 2026
            </div>
        </div>
        <div>
            <label style="font-size: 11px; font-weight: 800; color: var(--text-main); margin-bottom: 4px; display: block;">موعد التسليم النهائي</label>
            <div style="background: #FFFFFF; border: 1px solid var(--border); border-radius: 12px; padding: 9px 12px; font-size: 11px; font-weight: 700; color: var(--accent-red);">
                ⏰ 04 نوفمبر - 02:00 م
            </div>
        </div>
    </div>

    <!-- Attachments Box -->
    <div style="background: #FFFFFF; border: 1.5px dashed var(--border); border-radius: 14px; padding: 14px; text-align: center;">
        <span style="font-size: 24px; display: block; margin-bottom: 4px;">📎</span>
        <div style="font-size: 12px; font-weight: 800; color: var(--text-main);">إرفاق مخططات CAD أو صور الموقع</div>
        <div style="font-size: 10px; color: var(--text-sub); margin-top: 2px;">يدعم DWG, PDF, PNG حتى 50MB</div>
    </div>
</div>
'''

# ==========================================
# SCREEN 10: DAILY REPORTS FEED
# ==========================================
s10_body = '''
<!-- Header with New Report Button -->
<div class="app-header" style="padding-bottom: 4px;">
    <div class="header-user">
        <div class="avatar-sm" style="background: linear-gradient(135deg, #D97706, #F59E0B);">
            <span>📝</span>
        </div>
        <div class="header-titles">
            <h1 style="font-size: 17px;">التقارير اليومية الميدانية</h1>
            <p>سجل الأعمال المنجزة والصب والاعتمادات</p>
        </div>
    </div>
    <button style="background: var(--primary); color: #fff; border: none; border-radius: 12px; padding: 7px 12px; font-size: 12px; font-weight: 800; display: flex; align-items: center; gap: 4px; box-shadow: 0 3px 10px rgba(29, 78, 216, 0.25);">
        <span>➕</span> تقرير جديد
    </button>
</div>

<div class="content-scroll">
    <!-- Quick Stats Cards Row -->
    <div style="display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 8px;">
        <div style="background: #FFFFFF; border: 1px solid var(--border); border-radius: 14px; padding: 10px; text-align: center;">
            <div style="font-size: 18px; font-weight: 900; color: var(--text-main);">48</div>
            <div style="font-size: 10px; color: var(--text-sub); font-weight: 700;">تقرير هذا الشهر</div>
        </div>
        <div style="background: #FFFFFF; border: 1px solid var(--border); border-radius: 14px; padding: 10px; text-align: center;">
            <div style="font-size: 18px; font-weight: 900; color: var(--success);">45</div>
            <div style="font-size: 10px; color: var(--success); font-weight: 700;">معتمد استشارياً</div>
        </div>
        <div style="background: #FFFFFF; border: 1px solid var(--border); border-radius: 14px; padding: 10px; text-align: center;">
            <div style="font-size: 18px; font-weight: 900; color: var(--warning);">3</div>
            <div style="font-size: 10px; color: var(--warning); font-weight: 700;">قيد المراجعة</div>
        </div>
    </div>

    <!-- Report Card 1 (Today's Pending/Approved) -->
    <div class="apple-card" style="border-right: 4px solid var(--success); cursor: pointer;">
        <div class="card-title-row">
            <div>
                <span class="badge badge-green">✓ معتمد من الاستشاري</span>
                <span style="font-size: 11px; color: var(--text-muted); margin-right: 6px;">#REP-2026-1102</span>
            </div>
            <span style="font-size: 11px; font-weight: 700; color: var(--text-sub);">أمس • 05:30 م</span>
        </div>
        <div>
            <h3 style="font-size: 13px; font-weight: 800; color: var(--text-main);">تقرير صب سقف الدور 14 - البرج A</h3>
            <p style="font-size: 11px; color: var(--text-sub); margin-top: 2px;">مشروع أبراج النيل • م. أحمد محمود</p>
        </div>

        <div style="background: var(--surface-sub); border-radius: 10px; padding: 8px 10px; font-size: 11px; color: var(--text-main); display: flex; flex-direction: column; gap: 4px;">
            <div style="display: flex; justify-content: space-between;">
                <span>🌡️ الطقس: 26° مئوية (مشمس)</span>
                <span>👷 العمالة: 36 فني وعامل</span>
            </div>
            <div style="display: flex; justify-content: space-between;">
                <span>🚜 المعدات: مضخة 52م + 4 خلاطات</span>
                <span>📦 كمية الخرسانة: 140 م³</span>
            </div>
        </div>

        <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px solid var(--border); padding-top: 8px;">
            <span style="font-size: 11px; color: var(--primary); font-weight: 800;">🖼️ 6 صور مرفقة + مكعبات كسر</span>
            <button style="background: var(--surface-sub); border: 1px solid var(--border); border-radius: 8px; padding: 4px 8px; font-size: 10px; font-weight: 700; color: var(--text-main);">
                📄 تصدير PDF
            </button>
        </div>
    </div>

    <!-- Report Card 2 (Under Review) -->
    <div class="apple-card" style="border-right: 4px solid var(--warning); cursor: pointer;">
        <div class="card-title-row">
            <div>
                <span class="badge badge-amber">⏳ قيد مراجعة الاستشاري</span>
                <span style="font-size: 11px; color: var(--text-muted); margin-right: 6px;">#REP-2026-1101</span>
            </div>
            <span style="font-size: 11px; font-weight: 700; color: var(--text-sub);">01 نوفمبر</span>
        </div>
        <div>
            <h3 style="font-size: 13px; font-weight: 800; color: var(--text-main);">أعمال عزل الأساسات وعزل الرطوبة</h3>
            <p style="font-size: 11px; color: var(--text-sub); margin-top: 2px;">مشروع محطة معالجة أكتوبر • م. إسلام طارق</p>
        </div>

        <div style="background: var(--surface-sub); border-radius: 10px; padding: 8px 10px; font-size: 11px; color: var(--text-main);">
            <div style="display: flex; justify-content: space-between;">
                <span>👷 العمالة: 16 عامل</span>
                <span>📦 دهان بيتومين 45 برميل</span>
            </div>
        </div>

        <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px solid var(--border); padding-top: 8px;">
            <span style="font-size: 11px; color: var(--warning); font-weight: 800;">⚠️ بانتظار فحص الاستشاري للاختبار المائي</span>
            <button style="background: var(--surface-sub); border: 1px solid var(--border); border-radius: 8px; padding: 4px 8px; font-size: 10px; font-weight: 700; color: var(--text-main);">
                📄 تصدير PDF
            </button>
        </div>
    </div>
</div>
'''

# ==========================================
# SCREEN 11: CREATE DAILY REPORT FORM
# ==========================================
s11_body = '''
<!-- Header with Cancel & Submit -->
<div style="padding: 10px 16px 12px; display: flex; align-items: center; justify-content: space-between; border-bottom: 1px solid var(--border);">
    <span style="font-size: 13px; font-weight: 700; color: var(--accent-red); cursor: pointer;">إلغاء</span>
    <h1 style="font-size: 15px; font-weight: 900; color: var(--text-main);">إعداد التقرير اليومي</h1>
    <span style="font-size: 13px; font-weight: 800; color: var(--primary); cursor: pointer;">إرسال للاعتماد</span>
</div>

<div class="content-scroll" style="padding-top: 10px; gap: 12px;">
    <!-- Step Indicator -->
    <div style="display: flex; align-items: center; justify-content: space-between; padding: 0 10px;">
        <span style="font-size: 11px; font-weight: 800; color: var(--primary);">1. بيانات الموقع والطقس</span>
        <span style="font-size: 11px; font-weight: 800; color: var(--primary);">2. العمالة</span>
        <span style="font-size: 11px; font-weight: 800; color: var(--primary);">3. الأعمال المنجزة</span>
        <span style="font-size: 11px; font-weight: 700; color: var(--text-muted);">4. الصور والمرفقات</span>
    </div>

    <!-- Weather & General Site Info -->
    <div class="apple-card" style="padding: 12px 14px;">
        <div class="card-title-row">
            <span class="card-title">بيانات اليوم والطقس</span>
            <span class="badge badge-blue">اليوم: 03 نوفمبر 2026</span>
        </div>
        <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 8px; margin-top: 4px;">
            <div style="background: var(--surface-sub); border-radius: 10px; padding: 8px 10px;">
                <span style="font-size: 10px; color: var(--text-sub); display: block;">حالة الجو بالموقع</span>
                <span style="font-size: 12px; font-weight: 800; color: var(--text-main);">☀️ مشمس ومعتدل (28°C)</span>
            </div>
            <div style="background: var(--surface-sub); border-radius: 10px; padding: 8px 10px;">
                <span style="font-size: 10px; color: var(--text-sub); display: block;">ساعات العمل الفعلية</span>
                <span style="font-size: 12px; font-weight: 800; color: var(--text-main);">⏱️ 08:00 ص - 05:00 م</span>
            </div>
        </div>
    </div>

    <!-- Labor and Staff Count Card -->
    <div class="apple-card" style="padding: 12px 14px;">
        <div class="card-title-row">
            <span class="card-title">حصر العمالة والمقاولين بالموقع</span>
            <span style="font-size: 11px; font-weight: 800; color: var(--primary);">الإجمالي: 42 فرد</span>
        </div>
        <div style="display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 8px; margin-top: 6px; text-align: center;">
            <div style="border: 1px solid var(--border); border-radius: 10px; padding: 6px;">
                <div style="font-size: 15px; font-weight: 900; color: var(--text-main);">18</div>
                <div style="font-size: 10px; color: var(--text-sub);">حداد مسلح</div>
            </div>
            <div style="border: 1px solid var(--border); border-radius: 10px; padding: 6px;">
                <div style="font-size: 15px; font-weight: 900; color: var(--text-main);">14</div>
                <div style="font-size: 10px; color: var(--text-sub);">نجار مسلح</div>
            </div>
            <div style="border: 1px solid var(--border); border-radius: 10px; padding: 6px;">
                <div style="font-size: 15px; font-weight: 900; color: var(--text-main);">10</div>
                <div style="font-size: 10px; color: var(--text-sub);">عمال عاديين ومساعدين</div>
            </div>
        </div>
    </div>

    <!-- Work Description -->
    <div>
        <label style="font-size: 12px; font-weight: 800; color: var(--text-main); margin-bottom: 6px; display: block;">الأعمال المنفذة وملاحظات المهندس *</label>
        <div style="background: #FFFFFF; border: 1.5px solid var(--border); border-radius: 12px; padding: 10px 12px;">
            <textarea style="width: 100%; border: none; outline: none; font-size: 12px; font-weight: 600; color: var(--text-main); height: 55px; resize: none; background: transparent;" readonly>تم الانتهاء من تركيب حديد تسليح سقف الدور 14 واستلام مهندس الاستشاري لأعمال النجارة والتقويات بالكامل مع إعطاء تصريح الصب ليوم الغد.</textarea>
        </div>
    </div>

    <!-- Photo Attachments Grid -->
    <div>
        <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 6px;">
            <label style="font-size: 12px; font-weight: 800; color: var(--text-main);">صور توثيق الموقع (3/6)</label>
            <span style="font-size: 11px; font-weight: 800; color: var(--primary); cursor: pointer;">📷 التقاط صورة بالكاميرا</span>
        </div>
        <div style="display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 8px;">
            <div style="height: 64px; background: #E2E8F0; border-radius: 10px; display: flex; align-items: center; justify-content: center; font-size: 11px; color: var(--text-sub); font-weight: 700;">
                🏗️ صورة السقف
            </div>
            <div style="height: 64px; background: #E2E8F0; border-radius: 10px; display: flex; align-items: center; justify-content: center; font-size: 11px; color: var(--text-sub); font-weight: 700;">
                📏 قياس التكثيف
            </div>
            <div style="height: 64px; border: 1.5px dashed var(--primary); border-radius: 10px; display: flex; align-items: center; justify-content: center; font-size: 20px; color: var(--primary); cursor: pointer;">
                ➕
            </div>
        </div>
    </div>
</div>
'''

print("Rendering Batch 2 (Screens 06 - 11)...")
render_screen("06_projects_list", "قائمة المشاريع الإنشائية", s06_body, active_tab='projects')
render_screen("07_project_details_and_sites", "تفاصيل المشروع والمواقع الفرعية", s07_body, active_tab='projects')
render_screen("08_tasks_management", "إدارة المهام والتكليفات الميدانية", s08_body, active_tab='tasks')
render_screen("09_create_new_task", "إنشاء تكليف ميداني جديد", s09_body, show_bottom_nav=False)
render_screen("10_daily_reports_feed", "سجل التقارير اليومية للمواقع", s10_body, active_tab='reports')
render_screen("11_create_daily_report_form", "إعداد وتعبئة التقرير اليومي", s11_body, show_bottom_nav=False)
print("Batch 2 completed successfully!")

