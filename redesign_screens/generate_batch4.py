import os
import sys
sys.path.append(os.path.dirname(__file__))
from builder import render_screen

# ==========================================
# SCREEN 17: ATTENDANCE & TIMESHEET
# ==========================================
s17_body = '''
<!-- Header -->
<div class="app-header" style="padding-bottom: 4px;">
    <div class="header-user">
        <div class="avatar-sm" style="background: linear-gradient(135deg, #059669, #10B981);">
            <span>⏱️</span>
        </div>
        <div class="header-titles">
            <h1 style="font-size: 17px;">سجل الحضور الذكي والانصراف</h1>
            <p>التحقق الجغرافي GPS + البصمة الحيوية</p>
        </div>
    </div>
    <div class="icon-btn">
        <span style="font-size: 16px;">📅</span>
    </div>
</div>

<div class="content-scroll">
    <!-- Geofence Site Radar Card -->
    <div class="apple-card" style="padding: 14px; background: #FFFFFF; border: 1.5px solid #BBF7D0;">
        <div style="display: flex; justify-content: space-between; align-items: center;">
            <div style="display: flex; align-items: center; gap: 8px;">
                <span style="font-size: 18px;">📍</span>
                <div>
                    <div style="font-size: 13px; font-weight: 800; color: var(--text-main);">موقع العمل: أبراج النيل الإدارية</div>
                    <div style="font-size: 10px; color: var(--success); font-weight: 700;">✓ داخل نطاق الموقع الجغرافي (على بُعد 15 متر)</div>
                </div>
            </div>
            <span class="badge badge-green">GPS مؤكد</span>
        </div>
    </div>

    <!-- Big Circular Biometric Punch Button -->
    <div style="background: #FFFFFF; border-radius: 20px; border: 1px solid var(--border); padding: 20px 10px; text-align: center; box-shadow: var(--shadow-sm); display: flex; flex-direction: column; align-items: center;">
        <div style="font-size: 24px; font-weight: 900; color: var(--text-main); font-family: monospace;">09:41:28 ص</div>
        <div style="font-size: 11px; color: var(--text-sub); font-weight: 700; margin-top: 2px;">الثلاثاء • 03 نوفمبر 2026</div>

        <!-- Touch Target Pulse Button -->
        <div style="width: 130px; height: 130px; border-radius: 50%; background: linear-gradient(135deg, #1D4ED8 0%, #2563EB 100%); display: flex; flex-direction: column; align-items: center; justify-content: center; color: #fff; margin: 16px 0; box-shadow: 0 10px 30px rgba(29, 78, 216, 0.4); cursor: pointer; border: 4px solid #DBEAFE;">
            <span style="font-size: 38px;">👆</span>
            <span style="font-size: 12px; font-weight: 900; margin-top: 4px;">تسجيل حضور</span>
        </div>

        <span style="font-size: 11px; color: var(--text-sub); font-weight: 600;">المس البصمة للتوثيق الفوري وربطه بالتقرير اليومي</span>
    </div>

    <!-- Monthly Summary Stats Grid -->
    <div style="display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 8px;">
        <div style="background: #FFFFFF; border: 1px solid var(--border); border-radius: 14px; padding: 10px; text-align: center;">
            <div style="font-size: 16px; font-weight: 900; color: var(--primary);">22 يوم</div>
            <div style="font-size: 10px; color: var(--text-sub); font-weight: 700;">أيام الحضور</div>
        </div>
        <div style="background: #FFFFFF; border: 1px solid var(--border); border-radius: 14px; padding: 10px; text-align: center;">
            <div style="font-size: 16px; font-weight: 900; color: var(--success);">184 س</div>
            <div style="font-size: 10px; color: var(--text-sub); font-weight: 700;">ساعات العمل</div>
        </div>
        <div style="background: #FFFFFF; border: 1px solid var(--border); border-radius: 14px; padding: 10px; text-align: center;">
            <div style="font-size: 16px; font-weight: 900; color: var(--warning);">12 س</div>
            <div style="font-size: 10px; color: var(--text-sub); font-weight: 700;">عمل إضافي (OT)</div>
        </div>
    </div>
</div>
'''

# ==========================================
# SCREEN 18: MTI AI ASSISTANT CHAT
# ==========================================
s18_body = '''
<!-- Header with Token Quota -->
<div class="app-header" style="padding-bottom: 6px; background: #FFFFFF; border-bottom: 1px solid var(--border);">
    <div class="header-user">
        <div class="avatar-sm" style="background: linear-gradient(135deg, #7C3AED, #A855F7);">
            <span>✨</span>
        </div>
        <div class="header-titles">
            <h1 style="font-size: 16px;">مساعد MTI الهندسي الذكي</h1>
            <p>ذكاء اصطناعي مدرب على الأكواد وحسابات الخرسانة</p>
        </div>
    </div>
    <div class="badge badge-blue" style="font-size: 11px; padding: 4px 8px;">
        ⚡ 48,250 توكن متبقي
    </div>
</div>

<div class="content-scroll" style="padding-top: 10px; gap: 10px;">
    <!-- Quick Engineering Prompt Suggestion Chips -->
    <div style="display: flex; gap: 6px; overflow-x: auto; padding-bottom: 2px;">
        <span style="background: var(--surface-sub); border: 1px solid var(--border); color: var(--text-main); font-size: 11px; font-weight: 700; padding: 5px 10px; border-radius: 20px; white-space: nowrap; cursor: pointer;">
            📐 حساب كمية تسليح اللبشة
        </span>
        <span style="background: var(--surface-sub); border: 1px solid var(--border); color: var(--text-main); font-size: 11px; font-weight: 700; padding: 5px 10px; border-radius: 20px; white-space: nowrap; cursor: pointer;">
            ⚖️ شروط اختبار هبوط الخرسانة (Slump)
        </span>
    </div>

    <!-- User Question Bubble -->
    <div style="display: flex; flex-direction: column; align-items: flex-end; max-width: 85%; margin-right: auto;">
        <div style="background: var(--primary); color: #fff; border-radius: 14px 14px 2px 14px; padding: 10px 14px; box-shadow: 0 4px 12px rgba(29, 78, 216, 0.2);">
            <p style="font-size: 12px; font-weight: 600; line-height: 1.4;">
                ما هي اشتراطات الكود المصري لفك شدات الأسقف الخرسانية العادية والكمرات ذات البحور الكبيرة؟
            </p>
            <span style="font-size: 9px; opacity: 0.8; display: block; text-align: left; margin-top: 4px;">10:20 ص</span>
        </div>
    </div>

    <!-- AI Formatted Engineering Answer -->
    <div style="display: flex; gap: 8px; align-items: flex-start; max-width: 92%;">
        <div style="width: 32px; height: 32px; border-radius: 10px; background: linear-gradient(135deg, #7C3AED, #A855F7); color: #fff; display: flex; align-items: center; justify-content: center; font-size: 14px; flex-shrink: 0;">
            ✨
        </div>
        <div style="background: #FFFFFF; border: 1px solid var(--border); border-radius: 14px 14px 14px 2px; padding: 12px 14px; box-shadow: var(--shadow-sm); flex: 1;">
            <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 6px;">
                <span style="font-size: 11px; font-weight: 800; color: #7C3AED;">MTI Engineering AI Engine</span>
                <span class="badge badge-green">الكود المصري ECP 203</span>
            </div>

            <div style="font-size: 12px; color: var(--text-main); line-height: 1.5; display: flex; flex-direction: column; gap: 6px;">
                <p>وفقاً للكود المصري لحساب وتصميم المنشآت الخرسانية، تكون المدد الدنيا لفك الفرم والشدات كالآتي:</p>
                <div style="background: var(--surface-sub); border-radius: 8px; padding: 8px; font-size: 11px;">
                    <b>1. الفرم الرأسية (أعمدة وجوانب كمرات):</b> يومين على الأقل (48 ساعة).<br>
                    <b>2. قيعان الكمرات والأسقف العادية:</b> زمن = (2 × البحر بالأمتار) + يومين، بحد أدنى أسبوع.<br>
                    <b>3. الكوابيل (Cantilevers):</b> زمن = (4 × طول الكابولي) + يومين، بحد أدنى أسبوعين.
                </div>
                <div style="display: flex; gap: 8px; margin-top: 4px;">
                    <button style="background: var(--primary-50); color: var(--primary); border: none; border-radius: 6px; padding: 4px 8px; font-size: 10px; font-weight: 800;">📋 نسخ الإجابة</button>
                    <button style="background: var(--surface-sub); border: 1px solid var(--border); border-radius: 6px; padding: 4px 8px; font-size: 10px; font-weight: 700; color: var(--text-sub);">📎 إرفاق بالتقرير</button>
                </div>
            </div>
            <span style="font-size: 9px; color: var(--text-muted); display: block; text-align: left; margin-top: 6px;">تم الإنشاء خلال 0.6 ثانية</span>
        </div>
    </div>
</div>

<!-- Input Bar -->
<div style="background: #FFFFFF; border-top: 1px solid var(--border); padding: 8px 14px; display: flex; align-items: center; gap: 8px;">
    <div style="flex: 1; background: var(--surface-sub); border-radius: 20px; padding: 8px 12px;">
        <input type="text" placeholder="اسأل الذكاء الاصطناعي عن معادلة، فحص، أو كود..." style="border: none; outline: none; width: 100%; font-size: 12px; font-weight: 600; color: var(--text-main); background: transparent;" readonly>
    </div>
    <div style="width: 36px; height: 36px; border-radius: 50%; background: #7C3AED; color: #fff; display: flex; align-items: center; justify-content: center; font-size: 14px; cursor: pointer; box-shadow: 0 2px 8px rgba(124, 58, 237, 0.3);">
        ➤
    </div>
</div>
'''

# ==========================================
# SCREEN 19: NOTIFICATIONS CENTER
# ==========================================
s19_body = '''
<!-- Header with Mark all Read -->
<div class="app-header" style="padding-bottom: 4px;">
    <div class="header-user">
        <div class="avatar-sm" style="background: linear-gradient(135deg, #DC2626, #EF4444);">
            <span>🔔</span>
        </div>
        <div class="header-titles">
            <h1 style="font-size: 17px;">مركز الإشعارات والتنبيهات</h1>
            <p>5 إشعارات جديدة تتطلب اتخاذ إجراء</p>
        </div>
    </div>
    <span style="font-size: 11px; font-weight: 800; color: var(--primary); cursor: pointer;">قراءة الكل ✓✓</span>
</div>

<div class="content-scroll">
    <!-- Filter Chips -->
    <div style="display: flex; gap: 8px; overflow-x: auto; padding-bottom: 2px;">
        <span style="background: var(--primary); color: #fff; padding: 5px 12px; border-radius: 20px; font-size: 11px; font-weight: 800; white-space: nowrap;">الكل (5)</span>
        <span style="background: #FFFFFF; color: var(--accent-red); border: 1px solid rgba(220, 38, 38, 0.2); padding: 5px 12px; border-radius: 20px; font-size: 11px; font-weight: 700; white-space: nowrap;">تنبيهات حرجة (1)</span>
        <span style="background: #FFFFFF; color: var(--text-sub); border: 1px solid var(--border); padding: 5px 12px; border-radius: 20px; font-size: 11px; font-weight: 700; white-space: nowrap;">اعتمادات (2)</span>
        <span style="background: #FFFFFF; color: var(--text-sub); border: 1px solid var(--border); padding: 5px 12px; border-radius: 20px; font-size: 11px; font-weight: 700; white-space: nowrap;">مهمات (2)</span>
    </div>

    <!-- Notification 1: Urgent Site Alert -->
    <div class="apple-card" style="border-right: 4px solid var(--accent-red); padding: 12px 14px; background: #FFF8F8;">
        <div class="card-title-row">
            <div style="display: flex; align-items: center; gap: 6px;">
                <span style="font-size: 16px;">🚨</span>
                <span style="font-size: 12px; font-weight: 800; color: var(--accent-red);">تنبيه سلامة وأمان مهني (HSE)</span>
            </div>
            <span style="font-size: 10px; color: var(--text-sub); font-weight: 600;">منذ 15 دقيقة</span>
        </div>
        <p style="font-size: 11px; color: var(--text-main); line-height: 1.4; margin-top: 4px;">
            توقف فوري لصب الأعمدة بموقع البرج B حتى تركيب شبكات الحماية الجانبية وسقالات الأمان.
        </p>
        <div style="display: flex; justify-content: flex-end; gap: 8px; margin-top: 6px;">
            <button style="background: var(--accent-red); color: #fff; border: none; border-radius: 8px; padding: 4px 10px; font-size: 10px; font-weight: 800;">فتح تفاصيل المخالفة</button>
        </div>
    </div>

    <!-- Notification 2: Consultant Report Approval -->
    <div class="apple-card" style="border-right: 4px solid var(--success); padding: 12px 14px;">
        <div class="card-title-row">
            <div style="display: flex; align-items: center; gap: 6px;">
                <span style="font-size: 16px;">✅</span>
                <span style="font-size: 12px; font-weight: 800; color: var(--success);">تم اعتماد التقرير اليومي #1102</span>
            </div>
            <span style="font-size: 10px; color: var(--text-sub); font-weight: 600;">منذ ساعة</span>
        </div>
        <p style="font-size: 11px; color: var(--text-main); line-height: 1.4; margin-top: 4px;">
            اعتمد الاستشاري دار الهندسة تقرير صب سقف الدور 14 مع تصريح أعمال الدور التالي.
        </p>
        <div style="display: flex; justify-content: flex-end; gap: 8px; margin-top: 6px;">
            <button style="background: var(--surface-sub); border: 1px solid var(--border); border-radius: 8px; padding: 4px 10px; font-size: 10px; font-weight: 800; color: var(--text-main);">عرض شهادة الاعتماد 📄</button>
        </div>
    </div>

    <!-- Notification 3: New Task Assigned -->
    <div class="apple-card" style="border-right: 4px solid var(--primary); padding: 12px 14px;">
        <div class="card-title-row">
            <div style="display: flex; align-items: center; gap: 6px;">
                <span style="font-size: 16px;">📋</span>
                <span style="font-size: 12px; font-weight: 800; color: var(--primary);">تكليف ميداني جديد</span>
            </div>
            <span style="font-size: 10px; color: var(--text-sub); font-weight: 600;">08:30 ص</span>
        </div>
        <p style="font-size: 11px; color: var(--text-main); line-height: 1.4; margin-top: 4px;">
            قام مدير المشروع م. تامر حسني بتكليفك بمهمة: "فحص حديد أعمدة الدور 15".
        </p>
    </div>
</div>
'''

# ==========================================
# SCREEN 20: APPROVALS CENTER (PM / CONSULTANT)
# ==========================================
s20_body = '''
<!-- Header with Pending Approvals Counter -->
<div class="app-header" style="padding-bottom: 4px;">
    <div class="header-user">
        <div class="avatar-sm" style="background: linear-gradient(135deg, #059669, #0284C7);">
            <span>✍️</span>
        </div>
        <div class="header-titles">
            <h1 style="font-size: 17px;">مركز الاعتمادات والقرارات</h1>
            <p>لوحة مدير المشروع والاستشاري للاعتماد المباشر</p>
        </div>
    </div>
    <div class="badge badge-amber" style="font-size: 12px; padding: 4px 10px; font-weight: 800;">
        7 معلق
    </div>
</div>

<div class="content-scroll">
    <!-- Tabs: Reports, Materials MR, Submittals RFI -->
    <div style="display: flex; background: var(--surface-sub); border-radius: 12px; padding: 3px; gap: 4px;">
        <button style="flex: 1; background: #fff; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 800; color: var(--primary); box-shadow: var(--shadow-sm);">التقارير (3)</button>
        <button style="flex: 1; background: transparent; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 700; color: var(--text-sub);">طلبات المواد (2)</button>
        <button style="flex: 1; background: transparent; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 700; color: var(--text-sub);">الاعتمادات الفنية (2)</button>
    </div>

    <!-- Approval Card 1 (Actionable One-Tap) -->
    <div class="apple-card" style="padding: 12px 14px;">
        <div class="card-title-row">
            <span class="badge badge-blue">طلب توريد مواد #MR-89</span>
            <span style="font-size: 10px; color: var(--text-sub); font-weight: 600;">اليوم • 08:30 ص</span>
        </div>
        <h3 style="font-size: 13px; font-weight: 800; color: var(--text-main); margin-top: 2px;">توريد 25 طن حديد عز 16 مم</h3>
        <p style="font-size: 11px; color: var(--text-sub);">مشروع أبراج النيل • مقدم من: م. أحمد محمود • التكلفة: 975,000 ج.م</p>
        
        <div style="display: flex; gap: 8px; margin-top: 8px;">
            <button style="flex: 1; background: var(--success); color: #fff; border: none; border-radius: 10px; padding: 8px; font-size: 12px; font-weight: 800; cursor: pointer; box-shadow: 0 2px 8px rgba(5, 150, 105, 0.25);">
                ✓ موافقة واعتماد
            </button>
            <button style="flex: 1; background: var(--surface-sub); color: var(--accent-red); border: 1px solid rgba(220, 38, 38, 0.3); border-radius: 10px; padding: 8px; font-size: 12px; font-weight: 800; cursor: pointer;">
                ✕ رفض أو تعديل
            </button>
        </div>
    </div>

    <!-- Approval Card 2 (Site Report Sign-off) -->
    <div class="apple-card" style="padding: 12px 14px;">
        <div class="card-title-row">
            <span class="badge badge-amber">تقرير أعمال عزل #REP-1101</span>
            <span style="font-size: 10px; color: var(--text-sub); font-weight: 600;">أمس</span>
        </div>
        <h3 style="font-size: 13px; font-weight: 800; color: var(--text-main); margin-top: 2px;">اختبار الغمر المائي لخزان مياه أكتوبر</h3>
        <p style="font-size: 11px; color: var(--text-sub);">محطة المعالجة • مقدم من: م. إسلام طارق • مرفق 4 صور للفحص</p>
        
        <div style="display: flex; gap: 8px; margin-top: 8px;">
            <button style="flex: 1; background: var(--success); color: #fff; border: none; border-radius: 10px; padding: 8px; font-size: 12px; font-weight: 800; cursor: pointer;">
                ✓ توقيع الاستشاري
            </button>
            <button style="flex: 1; background: var(--surface-sub); color: var(--text-main); border: 1px solid var(--border); border-radius: 10px; padding: 8px; font-size: 12px; font-weight: 800; cursor: pointer;">
                🔍 مراجعة الصور
            </button>
        </div>
    </div>
</div>
'''

# ==========================================
# SCREEN 21: ENGINEER PROFILE & SETTINGS
# ==========================================
s21_body = '''
<!-- Header -->
<div class="app-header" style="padding-bottom: 4px;">
    <h1 style="font-size: 17px; font-weight: 900; color: var(--text-main);">الملف الشخصي والإعدادات</h1>
    <div class="icon-btn">
        <span style="font-size: 16px;">⚙️</span>
    </div>
</div>

<div class="content-scroll">
    <!-- Engineer Profile Hero Card -->
    <div class="apple-card" style="text-align: center; padding: 18px 14px; position: relative;">
        <div style="width: 76px; height: 76px; border-radius: 24px; background: linear-gradient(135deg, #1D4ED8 0%, #2563EB 100%); color: #FFFFFF; font-size: 32px; font-weight: 900; display: flex; align-items: center; justify-content: center; margin: 0 auto 10px; box-shadow: 0 8px 20px rgba(29, 78, 216, 0.3); border: 3px solid #FFFFFF;">
            أح
        </div>
        <h2 style="font-size: 16px; font-weight: 900; color: var(--text-main);">م. أحمد محمود إبراهيم</h2>
        <div style="font-size: 11px; color: var(--primary); font-weight: 800; margin-top: 2px;">مهندس موقع أول - إدارة المشروعات الإنشائية</div>
        <div style="font-size: 10px; color: var(--text-sub); margin-top: 2px;">كود المهندس: MTI-ENG-094 • نقابة المهندسين المصرية</div>

        <!-- Quick Stats Pill Row -->
        <div style="display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 8px; background: var(--surface-sub); border-radius: 12px; padding: 8px 10px; margin-top: 14px;">
            <div>
                <div style="font-size: 14px; font-weight: 900; color: var(--text-main);">142</div>
                <div style="font-size: 9px; color: var(--text-sub); font-weight: 700;">تقرير معتمد</div>
            </div>
            <div>
                <div style="font-size: 14px; font-weight: 900; color: var(--success);">98.4%</div>
                <div style="font-size: 9px; color: var(--text-sub); font-weight: 700;">نسبة الالتزام</div>
            </div>
            <div>
                <div style="font-size: 14px; font-weight: 900; color: var(--primary);">4</div>
                <div style="font-size: 9px; color: var(--text-sub); font-weight: 700;">مشروعات منجزة</div>
            </div>
        </div>
    </div>

    <!-- Security & Biometric Settings Group -->
    <div class="apple-card" style="padding: 12px 14px; gap: 12px;">
        <span style="font-size: 12px; font-weight: 900; color: var(--text-sub);">الأمان والتحقق البيومتري</span>

        <!-- Biometric Toggle -->
        <div style="display: flex; justify-content: space-between; align-items: center;">
            <div style="display: flex; align-items: center; gap: 10px;">
                <span style="font-size: 18px;">👆</span>
                <div>
                    <div style="font-size: 12px; font-weight: 800; color: var(--text-main);">بصمة الإصبع و Face ID</div>
                    <div style="font-size: 10px; color: var(--text-sub);">قفل التطبيق وتسجيل الحضور المباشر</div>
                </div>
            </div>
            <div style="width: 44px; height: 24px; background: var(--success); border-radius: 14px; position: relative; cursor: pointer;">
                <div style="width: 20px; height: 20px; background: #fff; border-radius: 50%; position: absolute; top: 2px; left: 2px;"></div>
            </div>
        </div>

        <!-- Auto-Lock Duration -->
        <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px solid var(--border); padding-top: 10px;">
            <div style="display: flex; align-items: center; gap: 10px;">
                <span style="font-size: 18px;">⏳</span>
                <div>
                    <div style="font-size: 12px; font-weight: 800; color: var(--text-main);">مهلة القفل التلقائي</div>
                    <div style="font-size: 10px; color: var(--text-sub);">قفل فوري عند مغادرة التطبيق</div>
                </div>
            </div>
            <span style="font-size: 11px; font-weight: 700; color: var(--primary);">فوري ❯</span>
        </div>
    </div>

    <!-- App Actions List -->
    <div class="apple-card" style="padding: 10px 14px; gap: 10px;">
        <div style="display: flex; justify-content: space-between; align-items: center; cursor: pointer;">
            <div style="display: flex; align-items: center; gap: 8px;">
                <span>🌐</span>
                <span style="font-size: 12px; font-weight: 700; color: var(--text-main);">لغة التطبيق (العربية)</span>
            </div>
            <span style="font-size: 11px; color: var(--text-sub);">العربية ❯</span>
        </div>
        <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px solid var(--border); padding-top: 8px; cursor: pointer;">
            <div style="display: flex; align-items: center; gap: 8px;">
                <span style="color: var(--accent-red);">🚪</span>
                <span style="font-size: 12px; font-weight: 800; color: var(--accent-red);">تسجيل الخروج من الحساب</span>
            </div>
            <span style="font-size: 11px; color: var(--accent-red);">❯</span>
        </div>
    </div>
</div>
'''

print("Rendering Batch 4 (Screens 17 - 21)...")
render_screen("17_attendance_and_timesheet", "سجل الحضور الذكي والبصمة", s17_body, active_tab='profile')
render_screen("18_mti_ai_assistant", "مساعد MTI للذكاء الاصطناعي الهندسي", s18_body, show_bottom_nav=False)
render_screen("19_notifications_center", "مركز الإشعارات والتنبيهات الميدانية", s19_body, active_tab='home')
render_screen("20_approvals_center", "مركز الاعتمادات لمدير المشروع والاستشاري", s20_body, active_tab='home')
render_screen("21_engineer_profile_and_settings", "الملف الشخصي للمهندس وإعدادات الأمان", s21_body, active_tab='profile')
print("Batch 4 completed successfully!")

