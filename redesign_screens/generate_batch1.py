import os
import sys
sys.path.append(os.path.dirname(__file__))
from builder import render_screen, logo_b64

# ==========================================
# SCREEN 01: LOGIN & BIOMETRICS
# ==========================================
s01_body = f'''
<div style="flex: 1; padding: 20px 22px; display: flex; flex-direction: column; justify-content: center; gap: 16px;">
    <!-- Logo & Branding -->
    <div style="text-align: center; margin-bottom: 4px;">
        <div style="width: 72px; height: 72px; margin: 0 auto 12px; border-radius: 20px; overflow: hidden; box-shadow: 0 8px 24px rgba(29, 78, 216, 0.2); border: 2px solid var(--border);">
            <img src="data:image/jpeg;base64,{logo_b64}" style="width: 100%; height: 100%; object-fit: cover;">
        </div>
        <h1 style="font-size: 20px; font-weight: 900; color: var(--text-main);">منظومة MTI الهندسية</h1>
        <p style="font-size: 12px; color: var(--text-sub); font-weight: 600; margin-top: 2px;">إدارة المشروعات والمواقع الميدانية الذكية</p>
    </div>

    <!-- Inputs Box -->
    <div style="display: flex; flex-direction: column; gap: 12px;">
        <div>
            <label style="font-size: 12px; font-weight: 700; color: var(--text-main); margin-bottom: 6px; display: block;">البريد الإلكتروني أو كود المهندس</label>
            <div style="background: #FFFFFF; border: 1.5px solid var(--border); border-radius: 14px; padding: 12px 14px; display: flex; align-items: center; gap: 10px; box-shadow: var(--shadow-sm);">
                <span style="font-size: 16px;">✉️</span>
                <input type="text" value="engineer@mti.com" style="border: none; outline: none; width: 100%; font-size: 13px; font-weight: 600; color: var(--text-main); background: transparent;" readonly>
            </div>
        </div>

        <div>
            <label style="font-size: 12px; font-weight: 700; color: var(--text-main); margin-bottom: 6px; display: block;">كلمة المرور</label>
            <div style="background: #FFFFFF; border: 1.5px solid var(--border); border-radius: 14px; padding: 12px 14px; display: flex; align-items: center; gap: 10px; box-shadow: var(--shadow-sm);">
                <span style="font-size: 16px;">🔒</span>
                <input type="password" value="••••••••••••" style="border: none; outline: none; width: 100%; font-size: 13px; font-weight: 600; color: var(--text-main); background: transparent;" readonly>
                <span style="font-size: 14px; color: var(--text-muted); cursor: pointer;">👁️</span>
            </div>
        </div>
    </div>

    <div style="display: flex; justify-content: flex-start;">
        <span style="font-size: 12px; color: var(--primary); font-weight: 700; cursor: pointer;">نسيت كلمة المرور؟ (استعادة عبر WhatsApp)</span>
    </div>

    <!-- Main Login Button -->
    <button style="background: var(--primary); color: #FFFFFF; border: none; border-radius: 14px; padding: 14px; font-size: 15px; font-weight: 800; cursor: pointer; box-shadow: 0 4px 14px rgba(29, 78, 216, 0.35);">
        تسجيل الدخول
    </button>

    <!-- Divider -->
    <div style="display: flex; align-items: center; gap: 10px; margin: 4px 0;">
        <div style="flex: 1; height: 1px; background: var(--border);"></div>
        <span style="font-size: 11px; color: var(--text-muted); font-weight: 700;">أو الدخول السريع</span>
        <div style="flex: 1; height: 1px; background: var(--border);"></div>
    </div>

    <!-- Biometric Login Card -->
    <div style="background: #FFFFFF; border: 1.5px solid rgba(29, 78, 216, 0.3); border-radius: 16px; padding: 14px 16px; display: flex; align-items: center; gap: 14px; box-shadow: 0 4px 16px rgba(29, 78, 216, 0.08); cursor: pointer;">
        <div style="width: 46px; height: 46px; border-radius: 14px; background: var(--primary-50); display: flex; align-items: center; justify-content: center; font-size: 24px; color: var(--primary); flex-shrink: 0;">
            👆
        </div>
        <div style="flex: 1;">
            <div style="font-size: 13px; font-weight: 800; color: var(--text-main);">الدخول ببصمة الإصبع أو Face ID</div>
            <div style="font-size: 11px; color: var(--success); font-weight: 700; margin-top: 2px;">مسجل لحساب: م. أحمد محمود</div>
        </div>
        <span style="font-size: 16px; color: var(--primary);">❯</span>
    </div>
</div>
'''

# ==========================================
# SCREEN 02: APP LOCK BIOMETRIC GATE
# ==========================================
s02_body = f'''
<div style="flex: 1; padding: 24px 22px; display: flex; flex-direction: column; justify-content: center; align-items: center; text-align: center; gap: 20px;">
    <!-- Security Shield -->
    <div style="width: 80px; height: 80px; border-radius: 26px; background: var(--primary-50); border: 2px solid rgba(29, 78, 216, 0.2); display: flex; align-items: center; justify-content: center; font-size: 38px; color: var(--primary); box-shadow: 0 10px 25px rgba(29, 78, 216, 0.15);">
        🛡️
    </div>

    <div>
        <span class="badge badge-blue" style="font-size: 11px; margin-bottom: 8px;">منظومة MTI مؤمنة</span>
        <h1 style="font-size: 21px; font-weight: 900; color: var(--text-main); margin-top: 4px;">مرحباً، م. أحمد محمود</h1>
        <p style="font-size: 12px; color: var(--text-sub); font-weight: 600; max-width: 280px; margin: 4px auto 0; line-height: 1.5;">
            تطبيق إدارة المشروعات مؤمن لحماية المخططات والبيانات الهندسية الميدانية
        </p>
    </div>

    <!-- Pulsing Interactive Fingerprint -->
    <div style="width: 104px; height: 104px; border-radius: 50%; background: #FFFFFF; border: 3px solid var(--primary); display: flex; align-items: center; justify-content: center; font-size: 52px; color: var(--primary); box-shadow: 0 0 0 8px var(--primary-50), 0 12px 30px rgba(29, 78, 216, 0.25); cursor: pointer; margin: 10px 0;">
        👆
    </div>

    <div style="font-size: 13px; font-weight: 800; color: var(--primary);">
        المس مستشعر البصمة لفتح التطبيق
    </div>

    <!-- CTA Unlock Button -->
    <button style="width: 100%; background: var(--primary); color: #FFFFFF; border: none; border-radius: 14px; padding: 14px; font-size: 15px; font-weight: 800; cursor: pointer; box-shadow: 0 4px 14px rgba(29, 78, 216, 0.3); display: flex; align-items: center; justify-content: center; gap: 8px;">
        <span>🔓</span> فتح التطبيق بالبصمة
    </button>

    <!-- Logout / Password Fallback -->
    <button style="background: transparent; color: var(--accent-red); border: none; font-size: 12px; font-weight: 700; cursor: pointer; display: flex; align-items: center; gap: 6px;">
        <span>🚪</span> تسجيل الخروج أو الدخول بكلمة المرور
    </button>
</div>
'''

# ==========================================
# SCREEN 03: OTP FORGOT PASSWORD
# ==========================================
s03_body = f'''
<div style="flex: 1; padding: 16px 20px; display: flex; flex-direction: column; gap: 18px;">
    <!-- App Bar with Back -->
    <div style="display: flex; align-items: center; gap: 12px;">
        <div class="icon-btn" style="font-size: 16px;">❮</div>
        <div>
            <h1 style="font-size: 17px; font-weight: 900; color: var(--text-main);">استعادة كلمة المرور</h1>
            <p style="font-size: 11px; color: var(--text-sub); font-weight: 600;">التحقق من هوية المهندس عبر WhatsApp</p>
        </div>
    </div>

    <!-- Info Box -->
    <div class="apple-card" style="align-items: center; text-align: center; padding: 22px 18px;">
        <div style="width: 60px; height: 60px; border-radius: 20px; background: var(--success-50); color: var(--success); display: flex; align-items: center; justify-content: center; font-size: 28px; margin-bottom: 8px;">
            💬
        </div>
        <h2 style="font-size: 15px; font-weight: 800; color: var(--text-main);">تم إرسال كود التحقق السري (OTP)</h2>
        <p style="font-size: 12px; color: var(--text-sub); margin-top: 4px; line-height: 1.5;">
            تم إرسال كود مكون من 4 أرقام عبر واتساب إلى الرقم المسجل:<br>
            <strong style="color: var(--text-main); font-size: 14px;">+20 101 234 5678</strong>
        </p>
    </div>

    <!-- 4 OTP Input Boxes -->
    <div style="display: flex; justify-content: center; gap: 14px; margin: 10px 0;">
        <div style="width: 58px; height: 64px; border-radius: 16px; border: 2px solid var(--primary); background: #FFFFFF; display: flex; align-items: center; justify-content: center; font-size: 26px; font-weight: 900; color: var(--primary); box-shadow: 0 4px 12px rgba(29, 78, 216, 0.15);">5</div>
        <div style="width: 58px; height: 64px; border-radius: 16px; border: 2px solid var(--primary); background: #FFFFFF; display: flex; align-items: center; justify-content: center; font-size: 26px; font-weight: 900; color: var(--primary); box-shadow: 0 4px 12px rgba(29, 78, 216, 0.15);">8</div>
        <div style="width: 58px; height: 64px; border-radius: 16px; border: 2px solid var(--primary); background: #FFFFFF; display: flex; align-items: center; justify-content: center; font-size: 26px; font-weight: 900; color: var(--primary); box-shadow: 0 4px 12px rgba(29, 78, 216, 0.15);">2</div>
        <div style="width: 58px; height: 64px; border-radius: 16px; border: 2px solid var(--border); background: #FFFFFF; display: flex; align-items: center; justify-content: center; font-size: 26px; font-weight: 900; color: var(--text-muted);">·</div>
    </div>

    <!-- Timer & Resend -->
    <div style="text-align: center;">
        <span style="font-size: 12px; color: var(--text-sub); font-weight: 600;">إعادة إرسال الرمز خلال: </span>
        <span style="font-size: 12px; color: var(--accent-red); font-weight: 800;">00:42</span>
    </div>

    <!-- CTA Button -->
    <button style="background: var(--primary); color: #FFFFFF; border: none; border-radius: 14px; padding: 14px; font-size: 15px; font-weight: 800; cursor: pointer; box-shadow: 0 4px 14px rgba(29, 78, 216, 0.3); margin-top: 10px;">
        تأكيد الرمز والمتابعة
    </button>
</div>
'''

# ==========================================
# SCREEN 04: MAIN DASHBOARD COCKPIT
# ==========================================
s04_body = f'''
<!-- App Header -->
<div class="app-header">
    <div class="header-user">
        <div class="avatar-sm">
            أح
            <div class="online-dot"></div>
        </div>
        <div class="header-titles">
            <h1>مرحباً، م. أحمد محمود</h1>
            <p>
                <span>📍 برج العاصمة A1</span>
                <span style="color: var(--primary); font-size: 10px;">▾</span>
            </p>
        </div>
    </div>
    <div style="display: flex; gap: 8px;">
        <div class="icon-btn">🔍</div>
        <div class="icon-btn">
            🔔
            <div class="red-dot"></div>
        </div>
    </div>
</div>

<div class="content-scroll">
    <!-- Hero Attendance Shift Card -->
    <div class="apple-card" style="background: linear-gradient(135deg, #FFFFFF 0%, #F8FAFC 100%); border: 1.5px solid var(--border);">
        <div class="card-title-row">
            <span class="badge badge-green">
                <span style="width: 6px; height: 6px; background: #059669; border-radius: 50%;"></span>
                دوام الموقع نشط
            </span>
            <span style="font-size: 12px; font-weight: 800; color: var(--text-sub);">⏱️ 04:25:18</span>
        </div>
        <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 2px;">
            <div>
                <div style="font-size: 15px; font-weight: 900; color: var(--text-main);">الوردية الصباحية - قطاع A</div>
                <div style="font-size: 11px; color: var(--text-sub); font-weight: 600;">تم تسجيل الحضور 08:00 ص داخل النطاق 📍</div>
            </div>
            <button style="background: #F1F5F9; color: var(--accent-red); border: 1px solid var(--border); border-radius: 10px; padding: 8px 12px; font-size: 12px; font-weight: 800; cursor: pointer;">
                إنهاء الدوام
            </button>
        </div>
    </div>

    <!-- 3 Clean KPIs Grid -->
    <div style="display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 10px;">
        <div class="apple-card" style="padding: 12px 10px; text-align: center; gap: 2px;">
            <div style="font-size: 22px; font-weight: 900; color: var(--accent-red);">4</div>
            <div style="font-size: 11px; font-weight: 700; color: var(--text-sub);">مهام عاجلة</div>
        </div>
        <div class="apple-card" style="padding: 12px 10px; text-align: center; gap: 2px;">
            <div style="font-size: 22px; font-weight: 900; color: var(--primary);">78%</div>
            <div style="font-size: 11px; font-weight: 700; color: var(--text-sub);">إنجاز المشروع</div>
        </div>
        <div class="apple-card" style="padding: 12px 10px; text-align: center; gap: 2px;">
            <div style="font-size: 22px; font-weight: 900; color: var(--success);">جاهز</div>
            <div style="font-size: 11px; font-weight: 700; color: var(--text-sub);">تقرير اليوم</div>
        </div>
    </div>

    <!-- Quick Shortcuts Grid -->
    <div>
        <div style="font-size: 13px; font-weight: 800; color: var(--text-main); margin-bottom: 8px;">إجراءات سريعة</div>
        <div style="display: grid; grid-template-columns: 1fr 1fr 1fr 1fr; gap: 8px;">
            <div class="apple-card" style="padding: 10px 6px; align-items: center; text-align: center; gap: 4px; cursor: pointer;">
                <span style="font-size: 22px;">📝</span>
                <span style="font-size: 11px; font-weight: 800; color: var(--text-main);">تقرير يومي</span>
            </div>
            <div class="apple-card" style="padding: 10px 6px; align-items: center; text-align: center; gap: 4px; cursor: pointer;">
                <span style="font-size: 22px;">📋</span>
                <span style="font-size: 11px; font-weight: 800; color: var(--text-main);">مهمة جديدة</span>
            </div>
            <div class="apple-card" style="padding: 10px 6px; align-items: center; text-align: center; gap: 4px; cursor: pointer;">
                <span style="font-size: 22px;">📐</span>
                <span style="font-size: 11px; font-weight: 800; color: var(--text-main);">مخططات CAD</span>
            </div>
            <div class="apple-card" style="padding: 10px 6px; align-items: center; text-align: center; gap: 4px; cursor: pointer;">
                <span style="font-size: 22px;">🤖</span>
                <span style="font-size: 11px; font-weight: 800; color: var(--text-main);">ذكاء MTI</span>
            </div>
        </div>
    </div>

    <!-- Priorities Today -->
    <div>
        <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px;">
            <span style="font-size: 13px; font-weight: 800; color: var(--text-main);">أولويات اليوم الميدانية</span>
            <span style="font-size: 11px; color: var(--primary); font-weight: 700;">عرض الكل (6) ❯</span>
        </div>
        <div style="display: flex; flex-direction: column; gap: 8px;">
            <div class="apple-card" style="padding: 10px 14px; flex-direction: row; align-items: center; gap: 10px;">
                <div style="width: 20px; height: 20px; border-radius: 6px; border: 2px solid var(--border); display: flex; align-items: center; justify-content: center;"></div>
                <div style="flex: 1;">
                    <div style="font-size: 13px; font-weight: 800; color: var(--text-main);">فحص عينات خرسانة سقف الدور التاسع</div>
                    <div style="font-size: 10px; color: var(--text-sub); font-weight: 600;">11:30 ص • قطاع الأبراج A</div>
                </div>
                <span class="badge badge-red">عاجل</span>
            </div>
            <div class="apple-card" style="padding: 10px 14px; flex-direction: row; align-items: center; gap: 10px;">
                <div style="width: 20px; height: 20px; border-radius: 6px; border: 2px solid var(--border); display: flex; align-items: center; justify-content: center;"></div>
                <div style="flex: 1;">
                    <div style="font-size: 13px; font-weight: 800; color: var(--text-main);">معاينة تمديدات شبكة الإطفاء ومضخات الحريق</div>
                    <div style="font-size: 10px; color: var(--text-sub); font-weight: 600;">02:00 م • مبنى الخدمات</div>
                </div>
                <span class="badge badge-amber">متوسط</span>
            </div>
        </div>
    </div>
</div>
'''

# ==========================================
# SCREEN 05: ENGINEER WORKSPACE
# ==========================================
s05_body = f'''
<!-- App Header -->
<div class="app-header">
    <div>
        <h1 style="font-size: 18px; font-weight: 900; color: var(--text-main);">مساحة عملي الميدانية</h1>
        <p style="font-size: 11px; color: var(--text-sub); font-weight: 600;">الثلاثاء، 3 نوفمبر 2026 • جدول أعمال المهندس</p>
    </div>
    <div class="icon-btn">📅</div>
</div>

<div class="content-scroll">
    <!-- Active Shift Banner -->
    <div class="apple-card" style="background: linear-gradient(135deg, var(--primary) 0%, #2563EB 100%); color: #FFFFFF; border: none; box-shadow: 0 6px 20px rgba(29, 78, 216, 0.25);">
        <div style="display: flex; justify-content: space-between; align-items: center;">
            <span style="background: rgba(255,255,255,0.2); padding: 3px 8px; border-radius: 6px; font-size: 11px; font-weight: 700;">الوردية الصباحية</span>
            <span style="font-size: 11px; font-weight: 700;">08:00 ص - 04:30 م</span>
        </div>
        <div style="font-size: 16px; font-weight: 900; margin-top: 4px;">موقع: برج العاصمة الإدارية A1</div>
        <div style="font-size: 11px; opacity: 0.9; margin-top: 1px;">مهندس مسؤول: صب الخرسانة ومطابقة شبكات الكابلات</div>
    </div>

    <!-- Section 1: Today's Tasks -->
    <div>
        <div style="font-size: 13px; font-weight: 800; color: var(--text-main); margin-bottom: 8px;">مهامي المعينة اليوم (3)</div>
        <div style="display: flex; flex-direction: column; gap: 8px;">
            <div class="apple-card" style="padding: 12px 14px; border-right: 4px solid var(--accent-red);">
                <div style="display: flex; justify-content: space-between; align-items: flex-start;">
                    <div>
                        <div style="font-size: 13px; font-weight: 800; color: var(--text-main);">فحص حديد تسليح أعمدة الدور الرابع</div>
                        <div style="font-size: 11px; color: var(--text-sub); margin-top: 2px;">مشروع برج العاصمة • استحقاق: 11:30 ص</div>
                    </div>
                    <span class="badge badge-red">عاجل</span>
                </div>
            </div>

            <div class="apple-card" style="padding: 12px 14px; border-right: 4px solid var(--primary);">
                <div style="display: flex; justify-content: space-between; align-items: flex-start;">
                    <div>
                        <div style="font-size: 13px; font-weight: 800; color: var(--text-main);">مطابقة عينات الخرسانة مع اختبار الهبوط</div>
                        <div style="font-size: 11px; color: var(--text-sub); margin-top: 2px;">محطة بنبان للطاقة • استحقاق: 01:00 م</div>
                    </div>
                    <span class="badge badge-blue">جاري</span>
                </div>
            </div>
        </div>
    </div>

    <!-- Section 2: Quick Field Note / Voice Memo -->
    <div class="apple-card" style="background: #FFFFFF; border: 1.5px dashed var(--border);">
        <div style="display: flex; align-items: center; justify-content: space-between;">
            <div style="display: flex; align-items: center; gap: 10px;">
                <span style="font-size: 22px;">🎙️</span>
                <div>
                    <div style="font-size: 13px; font-weight: 800; color: var(--text-main);">تسجيل ملاحظة صوتية ميدانية</div>
                    <div style="font-size: 10px; color: var(--text-sub);">تفريغ بالذكاء الاصطناعي وإرفاق بالتقرير</div>
                </div>
            </div>
            <span style="font-size: 12px; font-weight: 800; color: var(--primary);">بدء التسجيل ❯</span>
        </div>
    </div>

    <!-- Section 3: Pending Site Requests -->
    <div>
        <div style="font-size: 13px; font-weight: 800; color: var(--text-main); margin-bottom: 8px;">طلباتي المعلقة للموقع (2)</div>
        <div class="apple-card" style="padding: 10px 14px; flex-direction: row; justify-content: space-between; align-items: center;">
            <div>
                <div style="font-size: 12px; font-weight: 800; color: var(--text-main);">طلب صرف 20 لفة كابلات مسلحة 35 مم</div>
                <div style="font-size: 10px; color: var(--text-sub);">تم التقديم: أمس 04:00 م</div>
            </div>
            <span class="badge badge-amber">قيد الاعتماد</span>
        </div>
    </div>
</div>
'''

print("Rendering Batch 1 (Screens 01 - 05)...")
render_screen("01_login_and_biometric", "تسجيل الدخول والأمان الحيوي", s01_body, show_bottom_nav=False)
render_screen("02_app_lock_biometric_gate", "قفل الأمان البيومتري", s02_body, show_bottom_nav=False)
render_screen("03_otp_forgot_password", "استعادة كلمة المرور OTP", s03_body, show_bottom_nav=False)
render_screen("04_main_dashboard_cockpit", "لوحة التحكم الرئيسية (Cockpit)", s04_body, active_tab='home')
render_screen("05_engineer_workspace", "مساحة عمل المهندس الميداني", s05_body, active_tab='home')
print("Batch 1 completed successfully!")

