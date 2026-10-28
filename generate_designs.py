import os
import subprocess
import base64

chrome_path = r'C:\Program Files\Google\Chrome\Application\chrome.exe'
logo_path = r'E:\mtiengineeringSolution\design_mockups\mti_logo.jpg'

with open(logo_path, 'rb') as f:
    logo_b64 = base64.b64encode(f.read()).decode()

common_head = f'''<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
<meta charset="UTF-8">
<link href="https://fonts.googleapis.com/css2?family=Cairo:wght@400;500;600;700;800;900&family=Outfit:wght@400;500;600;700;800&display=swap" rel="stylesheet">
<style>
  * {{ box-sizing: border-box; margin: 0; padding: 0; }}
  body {{
    background: #02050E;
    font-family: 'Cairo', sans-serif;
    color: #F8FAFC;
    display: flex;
    justify-content: center;
    align-items: center;
    min-height: 100vh;
    padding: 16px;
  }}
  .phone-frame {{
    width: 412px;
    height: 890px;
    background: linear-gradient(175deg, #0B111E 0%, #050811 100%);
    border-radius: 46px;
    border: 3px solid #1E293B;
    box-shadow: 0 25px 60px rgba(0, 180, 216, 0.22), 0 0 0 1px rgba(255,255,255,0.08);
    position: relative;
    overflow: hidden;
    display: flex;
    flex-direction: column;
  }}
  .notch {{
    width: 110px;
    height: 22px;
    background: #000;
    border-radius: 20px;
    position: absolute;
    top: 10px;
    left: 50%;
    transform: translateX(-50%);
    z-index: 100;
  }}
  .status-bar {{
    height: 38px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 0 24px;
    font-size: 13px;
    font-family: 'Outfit';
    color: #94A3B8;
    z-index: 90;
  }}
  .blueprint-bg {{
    position: absolute;
    inset: 0;
    background-image: 
      linear-gradient(rgba(0, 180, 216, 0.04) 1px, transparent 1px),
      linear-gradient(90deg, rgba(0, 180, 216, 0.04) 1px, transparent 1px);
    background-size: 20px 20px;
    pointer-events: none;
  }}
  .glow-cyan {{
    position: absolute;
    width: 250px;
    height: 250px;
    background: radial-gradient(circle, rgba(0, 180, 216, 0.16) 0%, transparent 70%);
    top: 6%;
    right: -40px;
    filter: blur(45px);
    pointer-events: none;
  }}
  .glow-red {{
    position: absolute;
    width: 220px;
    height: 220px;
    background: radial-gradient(circle, rgba(220, 38, 38, 0.12) 0%, transparent 70%);
    bottom: 8%;
    left: -40px;
    filter: blur(45px);
    pointer-events: none;
  }}
  .app-header {{
    padding: 10px 18px 12px 18px;
    display: flex;
    align-items: center;
    justify-content: space-between;
    z-index: 10;
  }}
  .header-left {{
    display: flex;
    align-items: center;
    gap: 10px;
  }}
  .logo-small {{
    width: 38px;
    height: 38px;
    border-radius: 10px;
    overflow: hidden;
    box-shadow: 0 4px 14px rgba(0, 180, 216, 0.4), 0 0 0 1px rgba(0, 180, 216, 0.4);
  }}
  .logo-small img {{ width: 100%; height: 100%; object-fit: cover; }}
  .header-titles {{
    display: flex;
    flex-direction: column;
  }}
  .header-main-title {{
    font-size: 16px;
    font-weight: 800;
    color: #FFF;
    line-height: 1.2;
  }}
  .header-sub-title {{
    font-size: 11px;
    color: #94A3B8;
  }}
  .header-icon-btn {{
    width: 36px;
    height: 36px;
    border-radius: 10px;
    background: rgba(15, 23, 42, 0.7);
    border: 1px solid rgba(255, 255, 255, 0.08);
    display: flex;
    justify-content: center;
    align-items: center;
    color: #00B4D8;
    font-size: 16px;
    position: relative;
  }}
  .header-icon-btn .badge-dot {{
    position: absolute;
    top: 6px;
    left: 6px;
    width: 8px;
    height: 8px;
    background: #FF3B30;
    border-radius: 50%;
    border: 2px solid #0B111E;
  }}
  .content-scroll {{
    flex: 1;
    overflow-y: hidden;
    padding: 0 16px 14px 16px;
    display: flex;
    flex-direction: column;
    gap: 11px;
    z-index: 10;
  }}
  .nav-bar {{
    height: 62px;
    background: rgba(10, 15, 26, 0.96);
    border-top: 1px solid rgba(255, 255, 255, 0.08);
    backdrop-filter: blur(14px);
    display: flex;
    justify-content: space-around;
    align-items: center;
    padding: 0 8px;
    z-index: 20;
  }}
  .nav-item {{
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 3px;
    font-size: 10px;
    color: #64748B;
    font-weight: 600;
  }}
  .nav-item.active {{
    color: #00B4D8;
  }}
  .nav-icon {{ font-size: 18px; }}
  .glass-card {{
    background: rgba(15, 23, 42, 0.72);
    border: 1px solid rgba(255, 255, 255, 0.08);
    backdrop-filter: blur(12px);
    border-radius: 18px;
    padding: 13px 15px;
  }}
  .badge-tag {{
    font-size: 11px;
    font-weight: 700;
    padding: 3px 9px;
    border-radius: 8px;
    display: inline-flex;
    align-items: center;
    gap: 4px;
  }}
  .badge-cyan {{ background: rgba(0, 180, 216, 0.15); color: #00B4D8; border: 1px solid rgba(0, 180, 216, 0.3); }}
  .badge-red {{ background: rgba(239, 68, 68, 0.15); color: #EF4444; border: 1px solid rgba(239, 68, 68, 0.3); }}
  .badge-green {{ background: rgba(16, 185, 129, 0.15); color: #10B981; border: 1px solid rgba(16, 185, 129, 0.3); }}
  .badge-amber {{ background: rgba(245, 158, 11, 0.15); color: #F59E0B; border: 1px solid rgba(245, 158, 11, 0.3); }}
  .progress-track {{
    width: 100%;
    height: 6px;
    background: rgba(255, 255, 255, 0.08);
    border-radius: 4px;
    overflow: hidden;
    margin-top: 7px;
  }}
  .progress-fill-cyan {{ height: 100%; background: linear-gradient(90deg, #0077B6, #00B4D8); border-radius: 4px; }}
  .progress-fill-red {{ height: 100%; background: linear-gradient(90deg, #D90429, #FF3B30); border-radius: 4px; }}
  .progress-fill-green {{ height: 100%; background: linear-gradient(90deg, #059669, #10B981); border-radius: 4px; }}
</style>
</head>
<body>
'''

def render_screen(html_body, filename):
    full_html = common_head + html_body + "\n</body>\n</html>"
    temp_file = f"temp_{filename}.html"
    with open(temp_file, "w", encoding="utf-8") as f:
        f.write(full_html)
    
    html_url = 'file:///' + os.path.abspath(temp_file).replace('\\', '/')
    out_png = os.path.abspath(os.path.join('design_mockups', filename))
    
    cmd = [
        chrome_path,
        '--headless=new',
        '--disable-gpu',
        f'--screenshot={out_png}',
        '--window-size=480,960',
        '--force-device-scale-factor=2',
        '--hide-scrollbars',
        html_url
    ]
    subprocess.run(cmd, check=True)
    if os.path.exists(temp_file):
        os.remove(temp_file)
    print(f"Generated: {filename} ({os.path.getsize(out_png)} bytes)")

# ==========================================
# SCREEN 1: LOGIN SCREEN
# ==========================================
s1 = f'''
<div class="phone-frame">
  <div class="notch"></div>
  <div class="blueprint-bg"></div>
  <div class="glow-cyan"></div>
  <div class="glow-red"></div>
  <div class="status-bar">
    <span>10:30</span>
    <span>MTI 5G • 100%</span>
  </div>
  <div style="flex: 1; padding: 24px; display: flex; flex-direction: column; justify-content: center; align-items: center; z-index: 10;">
    <div style="width: 108px; height: 108px; border-radius: 26px; overflow: hidden; box-shadow: 0 12px 35px rgba(0, 180, 216, 0.4), 0 0 0 2px rgba(0, 180, 216, 0.5); margin-bottom: 18px;">
      <img src="data:image/jpeg;base64,{logo_b64}" style="width: 100%; height: 100%; object-fit: cover;">
    </div>
    <div style="font-size: 23px; font-weight: 900; color: #FFF; text-align: center;">MTI <span style="color: #00B4D8;">ENGINEERING</span></div>
    <div style="font-size: 11px; font-family: 'Outfit'; letter-spacing: 2px; color: #94A3B8; text-transform: uppercase; margin-bottom: 26px;">Solutions • Field Engineer Portal</div>
    
    <div class="glass-card" style="width: 100%; padding: 13px 16px; margin-bottom: 12px; display: flex; align-items: center; gap: 12px;">
      <div style="font-size: 20px; color: #00B4D8;">📧</div>
      <div>
        <div style="font-size: 10px; color: #64748B;">البريد الهندسي المعتمد</div>
        <div style="font-size: 14px; color: #FFF; font-weight: 600;">engineer@mti.com</div>
      </div>
    </div>
    
    <div class="glass-card" style="width: 100%; padding: 13px 16px; margin-bottom: 18px; display: flex; align-items: center; gap: 12px;">
      <div style="font-size: 20px; color: #00B4D8;">🔒</div>
      <div style="flex: 1;">
        <div style="font-size: 10px; color: #64748B;">كلمة المرور المشفرة</div>
        <div style="font-size: 15px; color: #FFF; font-family: 'Outfit';">••••••••••••••</div>
      </div>
      <span style="font-size: 16px; color: #64748B;">👁️</span>
    </div>
    
    <div style="width: 100%; padding: 15px; background: linear-gradient(135deg, #00B4D8 0%, #0077B6 100%); border-radius: 16px; font-size: 16px; font-weight: 800; color: #030712; text-align: center; box-shadow: 0 10px 25px rgba(0, 180, 216, 0.35); margin-bottom: 16px;">
      تسجيل الدخول الميداني
    </div>
    
    <div style="display: flex; align-items: center; gap: 8px; color: #94A3B8; font-size: 12px;">
      <span style="font-size: 16px;">👆</span>
      <span>تسجيل الدخول السريع بالبصمة الحيوية (Biometrics)</span>
    </div>
    
    <div style="margin-top: 26px; font-size: 10px; font-family: 'Outfit'; color: #475569; letter-spacing: 1.5px; border: 1px solid rgba(255,255,255,0.06); padding: 4px 12px; border-radius: 12px;">
      MTI GROUP • ENTERPRISE ENGINEERING SOLUTIONS
    </div>
  </div>
</div>
'''
render_screen(s1, "01_login_screen.png")

# ==========================================
# SCREEN 2: DASHBOARD SCREEN
# ==========================================
s2 = f'''
<div class="phone-frame">
  <div class="notch"></div>
  <div class="blueprint-bg"></div>
  <div class="glow-cyan"></div>
  <div class="status-bar">
    <span>10:30</span>
    <span>MTI 5G • 100%</span>
  </div>
  
  <div class="app-header">
    <div class="header-left">
      <div class="logo-small"><img src="data:image/jpeg;base64,{logo_b64}"></div>
      <div class="header-titles">
        <span class="header-main-title">م. أحمد حسن</span>
        <span class="header-sub-title">مهندس موقع تنفيذي • موقع A1</span>
      </div>
    </div>
    <div class="header-icon-btn">
      🔔
      <div class="badge-dot"></div>
    </div>
  </div>
  
  <div class="content-scroll">
    <!-- Weather & Site Shift Widget -->
    <div class="glass-card" style="background: linear-gradient(135deg, rgba(0, 180, 216, 0.12) 0%, rgba(15, 23, 42, 0.8) 100%); border-color: rgba(0, 180, 216, 0.3);">
      <div style="display: flex; justify-content: space-between; align-items: center;">
        <div>
          <div style="font-size: 11px; color: #00B4D8; font-weight: 700;">الموقع النشط حالياً</div>
          <div style="font-size: 15px; font-weight: 800; color: #FFF;">برج العاصمة الإدارية MTI Tower</div>
          <div style="font-size: 11px; color: #94A3B8; margin-top: 2px;">وردية الصباح • مشمس 28°C - رياح هادئة</div>
        </div>
        <div style="font-size: 28px;">☀️</div>
      </div>
    </div>
    
    <!-- 4 Metric KPI Cards -->
    <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 10px;">
      <div class="glass-card" style="border-left: 3px solid #00B4D8;">
        <div style="font-size: 11px; color: #94A3B8;">المشاريع النشطة</div>
        <div style="font-size: 22px; font-weight: 900; font-family: 'Outfit'; color: #00B4D8; margin-top: 2px;">12</div>
        <div style="font-size: 10px; color: #10B981; font-weight: 600;">3 مواقع تحت إشرافك</div>
      </div>
      <div class="glass-card" style="border-left: 3px solid #FF3B30;">
        <div style="font-size: 11px; color: #94A3B8;">المهام الميدانية</div>
        <div style="font-size: 22px; font-weight: 900; font-family: 'Outfit'; color: #FF3B30; margin-top: 2px;">18</div>
        <div style="font-size: 10px; color: #EF4444; font-weight: 600;">4 مهام عاجلة جداً</div>
      </div>
      <div class="glass-card" style="border-left: 3px solid #10B981;">
        <div style="font-size: 11px; color: #94A3B8;">التقارير اليومية</div>
        <div style="font-size: 22px; font-weight: 900; font-family: 'Outfit'; color: #10B981; margin-top: 2px;">26</div>
        <div style="font-size: 10px; color: #10B981; font-weight: 600;">تم اعتماد اليوم ✅</div>
      </div>
      <div class="glass-card" style="border-left: 3px solid #F59E0B;">
        <div style="font-size: 11px; color: #94A3B8;">ساعات العمل</div>
        <div style="font-size: 22px; font-weight: 900; font-family: 'Outfit'; color: #F59E0B; margin-top: 2px;">07:45</div>
        <div style="font-size: 10px; color: #94A3B8;">تسجيل حضور الموقع</div>
      </div>
    </div>
    
    <!-- Progress Gauge Card -->
    <div class="glass-card">
      <div style="display: flex; justify-content: space-between; align-items: center; margin-bottom: 6px;">
        <span style="font-size: 13px; font-weight: 700; color: #FFF;">نسبة إنجاز الهيكل الخرساني</span>
        <span style="font-size: 14px; font-weight: 900; font-family: 'Outfit'; color: #00B4D8;">82%</span>
      </div>
      <div class="progress-track"><div class="progress-fill-cyan" style="width: 82%;"></div></div>
      <div style="display: flex; justify-content: space-between; font-size: 10px; color: #64748B; margin-top: 5px;">
        <span>صب أعمدة الدور الخامس</span>
        <span>الهدف المخطط: 80%</span>
      </div>
    </div>
    
    <!-- Quick Actions -->
    <div>
      <div style="font-size: 12px; font-weight: 700; color: #94A3B8; margin-bottom: 7px;">إجراءات سريعة للموقع</div>
      <div style="display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; text-align: center;">
        <div class="glass-card" style="padding: 10px 4px;">
          <div style="font-size: 20px;">📝</div>
          <div style="font-size: 10px; font-weight: 700; color: #FFF; margin-top: 4px;">تقرير يومي</div>
        </div>
        <div class="glass-card" style="padding: 10px 4px;">
          <div style="font-size: 20px;">🏗️</div>
          <div style="font-size: 10px; font-weight: 700; color: #FFF; margin-top: 4px;">فحص حديد</div>
        </div>
        <div class="glass-card" style="padding: 10px 4px;">
          <div style="font-size: 20px;">📐</div>
          <div style="font-size: 10px; font-weight: 700; color: #FFF; margin-top: 4px;">مخططات CAD</div>
        </div>
        <div class="glass-card" style="padding: 10px 4px;">
          <div style="font-size: 20px;">💬</div>
          <div style="font-size: 10px; font-weight: 700; color: #FFF; margin-top: 4px;">شات الموقع</div>
        </div>
      </div>
    </div>
    
    <!-- Live Activity -->
    <div class="glass-card" style="padding: 11px 14px;">
      <div style="display: flex; justify-content: space-between; align-items: center;">
        <div style="display: flex; align-items: center; gap: 8px;">
          <span style="font-size: 16px;">⚡</span>
          <div>
            <div style="font-size: 12px; font-weight: 700; color: #FFF;">تم اعتماد صب خرسانة الدور الخامس</div>
            <div style="font-size: 10px; color: #64748B;">بواسطة م. سارة محمود (مدير المشروع) • 10:45 ص</div>
          </div>
        </div>
        <span class="badge-tag badge-green">معتمد</span>
      </div>
    </div>
  </div>
  
  <div class="nav-bar">
    <div class="nav-item active"><span class="nav-icon">📊</span>الرئيسية</div>
    <div class="nav-item"><span class="nav-icon">🏗️</span>المشاريع</div>
    <div class="nav-item"><span class="nav-icon">📋</span>المهام</div>
    <div class="nav-item"><span class="nav-icon">💬</span>الشات</div>
    <div class="nav-item"><span class="nav-icon">📁</span>المستندات</div>
  </div>
</div>
'''
render_screen(s2, "02_dashboard_screen.png")

# ==========================================
# SCREEN 3: PROJECTS SCREEN
# ==========================================
s3 = f'''
<div class="phone-frame">
  <div class="notch"></div>
  <div class="blueprint-bg"></div>
  <div class="glow-cyan"></div>
  <div class="status-bar">
    <span>10:30</span>
    <span>MTI 5G • 100%</span>
  </div>
  
  <div class="app-header">
    <div class="header-left">
      <div class="logo-small"><img src="data:image/jpeg;base64,{logo_b64}"></div>
      <div class="header-titles">
        <span class="header-main-title">المشاريع الهندسية والمواقع</span>
        <span class="header-sub-title">12 مشروع نشط تحت التنفيذ</span>
      </div>
    </div>
    <span class="badge-tag badge-cyan">MTI Sites</span>
  </div>
  
  <div class="content-scroll">
    <!-- Filter Pills -->
    <div style="display: flex; gap: 6px; overflow-x: hidden;">
      <span class="badge-tag badge-cyan" style="background: #00B4D8; color: #000;">الكل (12)</span>
      <span class="badge-tag badge-cyan">جاري التنفيذ (8)</span>
      <span class="badge-tag badge-amber">الأساسات (2)</span>
      <span class="badge-tag badge-green">مكتمل (2)</span>
    </div>
    
    <!-- Project Card 1 -->
    <div class="glass-card" style="border-right: 4px solid #00B4D8;">
      <div style="display: flex; justify-content: space-between; align-items: flex-start;">
        <div>
          <span class="badge-tag badge-cyan" style="font-size: 9px; padding: 1px 6px;">موقع A1 • العاصمة الإدارية</span>
          <div style="font-size: 15px; font-weight: 800; color: #FFF; margin-top: 4px;">برج العاصمة الإدارية MTI Tower</div>
          <div style="font-size: 11px; color: #94A3B8;">أعمال الهيكل الخرساني والتشطيبات الكهروميكانيكية</div>
        </div>
        <div style="text-align: left;">
          <span style="font-size: 18px; font-weight: 900; font-family: 'Outfit'; color: #00B4D8;">82%</span>
        </div>
      </div>
      <div class="progress-track"><div class="progress-fill-cyan" style="width: 82%;"></div></div>
      <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 10px; font-size: 11px; color: #94A3B8;">
        <span>👷 8 مهندسين بالموقع</span>
        <span style="color: #10B981;">📅 التسليم: 15 ديسمبر 2026</span>
      </div>
    </div>
    
    <!-- Project Card 2 -->
    <div class="glass-card" style="border-right: 4px solid #10B981;">
      <div style="display: flex; justify-content: space-between; align-items: flex-start;">
        <div>
          <span class="badge-tag badge-green" style="font-size: 9px; padding: 1px 6px;">موقع C3 • أسوان</span>
          <div style="font-size: 15px; font-weight: 800; color: #FFF; margin-top: 4px;">محطة بنبان للطاقة الشمسية</div>
          <div style="font-size: 11px; color: #94A3B8;">محطة محولات الجهد العالي وربط الشبكة القومية</div>
        </div>
        <div style="text-align: left;">
          <span style="font-size: 18px; font-weight: 900; font-family: 'Outfit'; color: #10B981;">95%</span>
        </div>
      </div>
      <div class="progress-track"><div class="progress-fill-green" style="width: 95%;"></div></div>
      <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 10px; font-size: 11px; color: #94A3B8;">
        <span>👷 14 مهندس وفني</span>
        <span class="badge-tag badge-green" style="font-size: 9px;">مرحلة التسليم النهائي</span>
      </div>
    </div>
    
    <!-- Project Card 3 -->
    <div class="glass-card" style="border-right: 4px solid #F59E0B;">
      <div style="display: flex; justify-content: space-between; align-items: flex-start;">
        <div>
          <span class="badge-tag badge-amber" style="font-size: 9px; padding: 1px 6px;">موقع B2 • 6 أكتوبر</span>
          <div style="font-size: 15px; font-weight: 800; color: #FFF; margin-top: 4px;">مجمع الورش والمصانع المركزية</div>
          <div style="font-size: 11px; color: #94A3B8;">صب الخرسانات سابقة الإجهاد والجمالونات المعدنية</div>
        </div>
        <div style="text-align: left;">
          <span style="font-size: 18px; font-weight: 900; font-family: 'Outfit'; color: #F59E0B;">45%</span>
        </div>
      </div>
      <div class="progress-track"><div class="progress-fill-cyan" style="width: 45%; background: #F59E0B;"></div></div>
      <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 10px; font-size: 11px; color: #94A3B8;">
        <span>👷 6 مهندسين</span>
        <span style="color: #94A3B8;">📅 التسليم: مارس 2027</span>
      </div>
    </div>
  </div>
  
  <div class="nav-bar">
    <div class="nav-item"><span class="nav-icon">📊</span>الرئيسية</div>
    <div class="nav-item active"><span class="nav-icon">🏗️</span>المشاريع</div>
    <div class="nav-item"><span class="nav-icon">📋</span>المهام</div>
    <div class="nav-item"><span class="nav-icon">💬</span>الشات</div>
    <div class="nav-item"><span class="nav-icon">📁</span>المستندات</div>
  </div>
</div>
'''
render_screen(s3, "03_projects_screen.png")

# ==========================================
# SCREEN 4: TASKS SCREEN
# ==========================================
s4 = f'''
<div class="phone-frame">
  <div class="notch"></div>
  <div class="blueprint-bg"></div>
  <div class="glow-red"></div>
  <div class="status-bar">
    <span>10:30</span>
    <span>MTI 5G • 100%</span>
  </div>
  
  <div class="app-header">
    <div class="header-left">
      <div class="logo-small"><img src="data:image/jpeg;base64,{logo_b64}"></div>
      <div class="header-titles">
        <span class="header-main-title">المهام الميدانية ونسب الإنجاز</span>
        <span class="header-sub-title">18 مهمة نشطة • 4 عاجلة</span>
      </div>
    </div>
    <span class="badge-tag badge-red">Field Tasks</span>
  </div>
  
  <div class="content-scroll">
    <!-- Task Summary Strip -->
    <div style="display: grid; grid-template-columns: repeat(4, 1fr); gap: 6px; text-align: center;">
      <div class="glass-card" style="padding: 6px;">
        <div style="font-size: 16px; font-weight: 800; font-family: 'Outfit'; color: #FFF;">18</div>
        <div style="font-size: 9px; color: #94A3B8;">إجمالي</div>
      </div>
      <div class="glass-card" style="padding: 6px;">
        <div style="font-size: 16px; font-weight: 800; font-family: 'Outfit'; color: #EF4444;">4</div>
        <div style="font-size: 9px; color: #EF4444;">عاجل جداً</div>
      </div>
      <div class="glass-card" style="padding: 6px;">
        <div style="font-size: 16px; font-weight: 800; font-family: 'Outfit'; color: #00B4D8;">9</div>
        <div style="font-size: 9px; color: #00B4D8;">قيد التنفيذ</div>
      </div>
      <div class="glass-card" style="padding: 6px;">
        <div style="font-size: 16px; font-weight: 800; font-family: 'Outfit'; color: #10B981;">5</div>
        <div style="font-size: 9px; color: #10B981;">مكتمل</div>
      </div>
    </div>
    
    <!-- Task Card 1: Urgent -->
    <div class="glass-card" style="border-right: 4px solid #FF3B30;">
      <div style="display: flex; justify-content: space-between; align-items: center;">
        <span class="badge-tag badge-red">⚡ عاجل جداً • متبقي 3 ساعات</span>
        <span style="font-size: 13px; font-weight: 800; font-family: 'Outfit'; color: #FF3B30;">75%</span>
      </div>
      <div style="font-size: 14px; font-weight: 800; color: #FFF; margin-top: 6px;">صب خرسانة أعمدة الدور الخامس</div>
      <div style="font-size: 11px; color: #94A3B8; margin-top: 2px;">موقع برج العاصمة A1 • توريد 120م³ خرسانة جاهزة C40</div>
      <div class="progress-track"><div class="progress-fill-red" style="width: 75%;"></div></div>
      <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 9px; font-size: 11px; color: #64748B;">
        <span>المشرف: م. أحمد حسن</span>
        <span style="color: #00B4D8;">تحديث النسبة ❯</span>
      </div>
    </div>
    
    <!-- Task Card 2: High Priority -->
    <div class="glass-card" style="border-right: 4px solid #F59E0B;">
      <div style="display: flex; justify-content: space-between; align-items: center;">
        <span class="badge-tag badge-amber">⚠️ أولوية مرتفعة • استلام استشاري</span>
        <span style="font-size: 13px; font-weight: 800; font-family: 'Outfit'; color: #F59E0B;">40%</span>
      </div>
      <div style="font-size: 14px; font-weight: 800; color: #FFF; margin-top: 6px;">فحص حديد تسليح سقف الدور الأرضي</div>
      <div style="font-size: 11px; color: #94A3B8; margin-top: 2px;">مجمع المصانع 6 أكتوبر • مطابقة أقطار الحديد مع لوحات الـ Shop Drawing</div>
      <div class="progress-track"><div class="progress-fill-cyan" style="width: 40%; background: #F59E0B;"></div></div>
      <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 9px; font-size: 11px; color: #64748B;">
        <span>الاستشاري: مكتب صبور</span>
        <span style="color: #F59E0B;">رفع RFI ❯</span>
      </div>
    </div>
    
    <!-- Task Card 3: Completed -->
    <div class="glass-card" style="border-right: 4px solid #10B981;">
      <div style="display: flex; justify-content: space-between; align-items: center;">
        <span class="badge-tag badge-green">✅ مكتمل ومعتمد</span>
        <span style="font-size: 13px; font-weight: 800; font-family: 'Outfit'; color: #10B981;">100%</span>
      </div>
      <div style="font-size: 14px; font-weight: 800; color: #FFF; margin-top: 6px;">عزل الأساسات والقواعد المسلحة</div>
      <div style="font-size: 11px; color: #94A3B8; margin-top: 2px;">محطة بنبان للطاقة • دهان وجهين بيتومين مؤكسد مع لفائف الممبرين</div>
      <div class="progress-track"><div class="progress-fill-green" style="width: 100%;"></div></div>
      <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 9px; font-size: 11px; color: #10B981;">
        <span>تم اعتماد الاستشاري بنجاح</span>
        <span>عرض التقرير ❯</span>
      </div>
    </div>
  </div>
  
  <div class="nav-bar">
    <div class="nav-item"><span class="nav-icon">📊</span>الرئيسية</div>
    <div class="nav-item"><span class="nav-icon">🏗️</span>المشاريع</div>
    <div class="nav-item active"><span class="nav-icon">📋</span>المهام</div>
    <div class="nav-item"><span class="nav-icon">💬</span>الشات</div>
    <div class="nav-item"><span class="nav-icon">📁</span>المستندات</div>
  </div>
</div>
'''
render_screen(s4, "04_tasks_screen.png")

# ==========================================
# SCREEN 5: DAILY SITE REPORTS SCREEN
# ==========================================
s5 = f'''
<div class="phone-frame">
  <div class="notch"></div>
  <div class="blueprint-bg"></div>
  <div class="glow-cyan"></div>
  <div class="status-bar">
    <span>10:30</span>
    <span>MTI 5G • 100%</span>
  </div>
  
  <div class="app-header">
    <div class="header-left">
      <div class="logo-small"><img src="data:image/jpeg;base64,{logo_b64}"></div>
      <div class="header-titles">
        <span class="header-main-title">التقارير الهندسية اليومية</span>
        <span class="header-sub-title">سجل العمليات الميدانية للمواقع</span>
      </div>
    </div>
    <span class="badge-tag badge-cyan">29 أكتوبر 2026</span>
  </div>
  
  <div class="content-scroll">
    <!-- Featured Daily Report Card -->
    <div class="glass-card" style="border: 1px solid rgba(0, 180, 216, 0.4);">
      <div style="display: flex; justify-content: space-between; align-items: center;">
        <span class="badge-tag badge-cyan">تقرير يومي #1042</span>
        <span class="badge-tag badge-green">معتمد من مدير المشروع ✅</span>
      </div>
      <div style="font-size: 15px; font-weight: 800; color: #FFF; margin-top: 8px;">صب خرسانة أعمدة الدور الخامس - برج MTI</div>
      <div style="font-size: 11px; color: #94A3B8; margin-top: 2px;">الموقع: العاصمة الإدارية A1 • التاريخ: 29 أكتوبر 2026</div>
      
      <!-- Site Weather & Resources Strip -->
      <div style="display: grid; grid-template-columns: repeat(3, 1fr); gap: 6px; margin-top: 10px;">
        <div style="background: rgba(255,255,255,0.04); padding: 7px; border-radius: 10px; text-align: center;">
          <div style="font-size: 14px; font-weight: 800; font-family: 'Outfit'; color: #00B4D8;">34</div>
          <div style="font-size: 9px; color: #94A3B8;">عمالة وفنيين</div>
        </div>
        <div style="background: rgba(255,255,255,0.04); padding: 7px; border-radius: 10px; text-align: center;">
          <div style="font-size: 14px; font-weight: 800; font-family: 'Outfit'; color: #10B981;">120 م³</div>
          <div style="font-size: 9px; color: #94A3B8;">خرسانة جاهزة</div>
        </div>
        <div style="background: rgba(255,255,255,0.04); padding: 7px; border-radius: 10px; text-align: center;">
          <div style="font-size: 14px; font-weight: 800; font-family: 'Outfit'; color: #F59E0B;">4</div>
          <div style="font-size: 9px; color: #94A3B8;">معدات ثقيلة</div>
        </div>
      </div>
      
      <div style="font-size: 11px; color: #CBD5E1; background: rgba(0,0,0,0.25); padding: 8px 10px; border-radius: 10px; margin-top: 10px; line-height: 1.5;">
        تم صب 14 عمود خرساني واختبار الهبوط Slump Test بنجاح وأخذ 6 مكعبات للاختبار القياسي بعد 7 و28 يوم بمطابقة الاستشاري.
      </div>
      
      <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 10px; font-size: 11px; color: #94A3B8;">
        <span>📷 مرفق 4 صور موقع + مذكرة الاستلام</span>
        <span style="color: #00B4D8; font-weight: 700;">عرض التقرير الكامل ❯</span>
      </div>
    </div>
    
    <!-- Previous Report Card -->
    <div class="glass-card">
      <div style="display: flex; justify-content: space-between; align-items: center;">
        <span class="badge-tag badge-cyan">تقرير يومي #1041</span>
        <span class="badge-tag badge-green">معتمد ✅</span>
      </div>
      <div style="font-size: 14px; font-weight: 800; color: #FFF; margin-top: 6px;">استلام حديد تسليح القواعد - محطة بنبان</div>
      <div style="font-size: 11px; color: #94A3B8; margin-top: 2px;">الموقع: قطاع C3 • التاريخ: 28 أكتوبر 2026</div>
      <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 8px; font-size: 11px; color: #64748B;">
        <span>توريد 45 طن حديد عز مطابق للمواصفات</span>
        <span style="color: #94A3B8;">عرض المرفقات ❯</span>
      </div>
    </div>
    
    <!-- Floating Action Button -->
    <div style="background: linear-gradient(135deg, #00B4D8, #0077B6); color: #040711; font-weight: 800; padding: 13px; border-radius: 14px; text-align: center; box-shadow: 0 8px 20px rgba(0, 180, 216, 0.35); font-size: 14px;">
      ➕ إنشاء تقرير ميداني جديد
    </div>
  </div>
  
  <div class="nav-bar">
    <div class="nav-item"><span class="nav-icon">📊</span>الرئيسية</div>
    <div class="nav-item"><span class="nav-icon">🏗️</span>المشاريع</div>
    <div class="nav-item"><span class="nav-icon">📋</span>المهام</div>
    <div class="nav-item"><span class="nav-icon">💬</span>الشات</div>
    <div class="nav-item"><span class="nav-icon">📁</span>المستندات</div>
  </div>
</div>
'''
render_screen(s5, "05_daily_reports_screen.png")

# ==========================================
# SCREEN 6: CONVERSATIONS & USERS DIRECTORY
# ==========================================
s6 = f'''
<div class="phone-frame">
  <div class="notch"></div>
  <div class="blueprint-bg"></div>
  <div class="glow-cyan"></div>
  <div class="status-bar">
    <span>10:30</span>
    <span>MTI 5G • 100%</span>
  </div>
  
  <div class="app-header">
    <div class="header-left">
      <div class="logo-small"><img src="data:image/jpeg;base64,{logo_b64}"></div>
      <div class="header-titles">
        <span class="header-main-title">المحادثات والشات الميداني</span>
        <span class="header-sub-title">تواصل لحظي • SignalR Hub 🟢</span>
      </div>
    </div>
    <span class="badge-tag badge-cyan">Live Hub</span>
  </div>
  
  <div class="content-scroll">
    <!-- Active Search Bar with Search Query -->
    <div class="glass-card" style="padding: 10px 14px; display: flex; align-items: center; gap: 10px; border-color: #00B4D8; box-shadow: 0 0 15px rgba(0, 180, 216, 0.2);">
      <span style="font-size: 16px; color: #00B4D8;">🔍</span>
      <div style="flex: 1; font-size: 13px; color: #FFF; font-weight: 600;">أحمد</div>
      <span style="font-size: 14px; color: #64748B;">✖</span>
    </div>
    
    <!-- Section 1: Active Conversations -->
    <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 4px;">
      <span style="font-size: 12px; font-weight: 700; color: #94A3B8;">المحادثات السابقة (1)</span>
      <span class="badge-tag badge-cyan" style="font-size: 9px;">شات نشط</span>
    </div>
    
    <div class="glass-card" style="display: flex; align-items: center; gap: 12px;">
      <div style="width: 44px; height: 44px; border-radius: 12px; background: rgba(0, 180, 216, 0.15); display: flex; justify-content: center; align-items: center; font-size: 20px; color: #00B4D8;">
        🏗️
      </div>
      <div style="flex: 1;">
        <div style="display: flex; justify-content: space-between;">
          <span style="font-size: 14px; font-weight: 800; color: #FFF;">إدارة الموقع - برج العاصمة</span>
          <span style="font-size: 10px; color: #00B4D8; font-weight: 600;">10:45 ص</span>
        </div>
        <div style="font-size: 11px; color: #94A3B8; margin-top: 2px;">تم مراجعة المخططات الإنشائية وجاري الصب...</div>
      </div>
      <div style="width: 20px; height: 20px; border-radius: 50%; background: #00B4D8; color: #000; font-size: 11px; font-weight: 800; display: flex; justify-content: center; align-items: center;">2</div>
    </div>
    
    <!-- Section 2: Registered Database Users by Name and Mobile -->
    <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 6px;">
      <span style="font-size: 12px; font-weight: 700; color: #94A3B8;">دليل المهندسين والمستخدمين (قاعدة البيانات)</span>
      <span class="badge-tag badge-green" style="font-size: 9px;">مطابق للبحث (4)</span>
    </div>
    
    <!-- User 1 -->
    <div class="glass-card" style="display: flex; align-items: center; gap: 10px; padding: 10px 14px;">
      <div style="position: relative;">
        <div style="width: 40px; height: 40px; border-radius: 50%; background: rgba(0, 180, 216, 0.2); color: #00B4D8; font-weight: 800; display: flex; justify-content: center; align-items: center;">أ</div>
        <div style="position: absolute; bottom: 0; left: 0; width: 10px; height: 10px; border-radius: 50%; background: #10B981; border: 2px solid #0B111E;"></div>
      </div>
      <div style="flex: 1;">
        <div style="display: flex; justify-content: space-between; align-items: center;">
          <span style="font-size: 13px; font-weight: 800; color: #FFF;">م. أحمد محمود</span>
          <span class="badge-tag badge-cyan" style="font-size: 9px; padding: 1px 6px;">مهندس موقع</span>
        </div>
        <div style="font-size: 11px; color: #10B981; font-family: 'Outfit'; font-weight: 700; margin-top: 1px;">📞 01023854574</div>
      </div>
      <span style="font-size: 18px; color: #00B4D8;">💬</span>
    </div>
    
    <!-- User 2 -->
    <div class="glass-card" style="display: flex; align-items: center; gap: 10px; padding: 10px 14px;">
      <div style="position: relative;">
        <div style="width: 40px; height: 40px; border-radius: 50%; background: rgba(0, 180, 216, 0.2); color: #00B4D8; font-weight: 800; display: flex; justify-content: center; align-items: center;">أ</div>
        <div style="position: absolute; bottom: 0; left: 0; width: 10px; height: 10px; border-radius: 50%; background: #10B981; border: 2px solid #0B111E;"></div>
      </div>
      <div style="flex: 1;">
        <div style="display: flex; justify-content: space-between; align-items: center;">
          <span style="font-size: 13px; font-weight: 800; color: #FFF;">م. أحمد حسن</span>
          <span class="badge-tag badge-cyan" style="font-size: 9px; padding: 1px 6px;">مهندس تنفيذي</span>
        </div>
        <div style="font-size: 11px; color: #10B981; font-family: 'Outfit'; font-weight: 700; margin-top: 1px;">📞 +201000000001</div>
      </div>
      <span style="font-size: 18px; color: #00B4D8;">💬</span>
    </div>
    
    <!-- User 3 -->
    <div class="glass-card" style="display: flex; align-items: center; gap: 10px; padding: 10px 14px;">
      <div style="position: relative;">
        <div style="width: 40px; height: 40px; border-radius: 50%; background: rgba(16, 185, 129, 0.2); color: #10B981; font-weight: 800; display: flex; justify-content: center; align-items: center;">س</div>
      </div>
      <div style="flex: 1;">
        <div style="display: flex; justify-content: space-between; align-items: center;">
          <span style="font-size: 13px; font-weight: 800; color: #FFF;">م. سارة محمود</span>
          <span class="badge-tag badge-green" style="font-size: 9px; padding: 1px 6px;">مدير مشروع</span>
        </div>
        <div style="font-size: 11px; color: #10B981; font-family: 'Outfit'; font-weight: 700; margin-top: 1px;">📞 +201000000002</div>
      </div>
      <span style="font-size: 18px; color: #00B4D8;">💬</span>
    </div>
    
    <!-- Floating Button -->
    <div style="background: linear-gradient(135deg, #00B4D8, #0077B6); color: #040711; font-weight: 800; padding: 11px; border-radius: 14px; text-align: center; box-shadow: 0 8px 20px rgba(0, 180, 216, 0.35); font-size: 13px;">
      ➕ محادثة جديدة مع مهندس
    </div>
  </div>
  
  <div class="nav-bar">
    <div class="nav-item"><span class="nav-icon">📊</span>الرئيسية</div>
    <div class="nav-item"><span class="nav-icon">🏗️</span>المشاريع</div>
    <div class="nav-item"><span class="nav-icon">📋</span>المهام</div>
    <div class="nav-item active"><span class="nav-icon">💬</span>الشات</div>
    <div class="nav-item"><span class="nav-icon">📁</span>المستندات</div>
  </div>
</div>
'''
render_screen(s6, "06_conversations_screen.png")

# ==========================================
# SCREEN 7: CHAT ROOM SCREEN (CAD ATTACHMENT & 12H TIME)
# ==========================================
s7 = f'''
<div class="phone-frame">
  <div class="notch"></div>
  <div class="blueprint-bg"></div>
  <div class="status-bar">
    <span>10:52</span>
    <span>MTI 5G • 100%</span>
  </div>
  
  <!-- Chat Top Bar -->
  <div class="app-header" style="border-bottom: 1px solid rgba(255,255,255,0.08); padding-bottom: 10px;">
    <div class="header-left">
      <span style="font-size: 18px; color: #00B4D8;">❮</span>
      <div style="position: relative;">
        <div style="width: 38px; height: 38px; border-radius: 50%; background: rgba(0, 180, 216, 0.2); color: #00B4D8; font-weight: 800; display: flex; justify-content: center; align-items: center;">أ</div>
        <div style="position: absolute; bottom: 0; left: 0; width: 10px; height: 10px; border-radius: 50%; background: #10B981; border: 2px solid #0B111E;"></div>
      </div>
      <div class="header-titles">
        <span class="header-main-title" style="font-size: 14px;">م. أحمد محمود</span>
        <span class="header-sub-title" style="color: #10B981; font-size: 10px;">متصل الآن 🟢 • مهندس موقع</span>
      </div>
    </div>
    <div style="display: flex; gap: 8px;">
      <div class="header-icon-btn">📞</div>
      <div class="header-icon-btn">ℹ️</div>
    </div>
  </div>
  
  <div class="content-scroll" style="padding-top: 10px;">
    <!-- Day Separator Chip -->
    <div style="align-self: center; background: rgba(15, 23, 42, 0.85); border: 1px solid rgba(255, 255, 255, 0.08); padding: 3px 14px; border-radius: 12px; font-size: 11px; color: #94A3B8; font-weight: 600;">
      اليوم • 29 أكتوبر 2026
    </div>
    
    <!-- Incoming Message 1 -->
    <div style="align-self: flex-start; max-width: 82%; background: rgba(15, 23, 42, 0.9); border: 1px solid rgba(255, 255, 255, 0.08); border-radius: 16px 16px 16px 4px; padding: 10px 14px;">
      <div style="font-size: 10px; color: #00B4D8; font-weight: 700; margin-bottom: 2px;">م. أحمد محمود</div>
      <div style="font-size: 13px; color: #F1F5F9; line-height: 1.4;">السلام عليكم يا باشمهندس، تم مراجعة حديد تسليح الأعمدة بالدور الخامس ومرفق المخطط التنفيذي المحدث لاعتماده قبل الصب.</div>
      <div style="text-align: left; font-size: 10px; color: #64748B; margin-top: 4px; font-family: 'Cairo';">10:45 ص</div>
    </div>
    
    <!-- CAD Attachment Message -->
    <div style="align-self: flex-start; max-width: 85%; background: rgba(15, 23, 42, 0.9); border: 1px solid rgba(0, 180, 216, 0.35); border-radius: 16px; padding: 12px;">
      <div style="display: flex; align-items: center; gap: 10px;">
        <div style="width: 44px; height: 44px; border-radius: 10px; background: rgba(0, 180, 216, 0.15); display: flex; justify-content: center; align-items: center; font-size: 22px; color: #00B4D8;">
          📐
        </div>
        <div style="flex: 1;">
          <div style="font-size: 12px; font-weight: 800; color: #FFF;">مخطط تسليح الأعمدة V3.2</div>
          <div style="font-size: 10px; color: #94A3B8;">AutoCAD Drawing (.DWG) • 48.2 MB</div>
        </div>
      </div>
      <div style="display: flex; gap: 6px; margin-top: 10px;">
        <div style="flex: 1; padding: 6px; background: #00B4D8; color: #000; border-radius: 8px; text-align: center; font-size: 11px; font-weight: 800;">معاينة 3D Viewer</div>
        <div style="flex: 1; padding: 6px; background: rgba(255,255,255,0.06); color: #FFF; border-radius: 8px; text-align: center; font-size: 11px; font-weight: 600;">تحميل المخطط</div>
      </div>
      <div style="text-align: left; font-size: 10px; color: #64748B; margin-top: 4px; font-family: 'Cairo';">10:46 ص</div>
    </div>
    
    <!-- Outgoing Message (Cyan) -->
    <div style="align-self: flex-end; max-width: 82%; background: linear-gradient(135deg, #00B4D8 0%, #0077B6 100%); border-radius: 16px 16px 4px 16px; padding: 10px 14px; box-shadow: 0 4px 15px rgba(0, 180, 216, 0.3);">
      <div style="font-size: 13px; color: #040711; font-weight: 700; line-height: 1.4;">ممتاز، المخطط معتمد رسمياً. جاري البدء في أعمال الصب فوراً وتوثيق التقرير اليومي.</div>
      <div style="display: flex; justify-content: flex-end; align-items: center; gap: 4px; font-size: 10px; color: rgba(0,0,0,0.6); margin-top: 3px; font-family: 'Cairo';">
        <span>10:52 ص</span>
        <span>✓✓</span>
      </div>
    </div>
  </div>
  
  <!-- Message Input Bar -->
  <div style="background: rgba(10, 15, 26, 0.98); border-top: 1px solid rgba(255, 255, 255, 0.08); padding: 10px 14px; display: flex; align-items: center; gap: 8px;">
    <span style="font-size: 20px; color: #00B4D8;">📎</span>
    <span style="font-size: 20px; color: #00B4D8;">📷</span>
    <div style="flex: 1; background: rgba(15, 23, 42, 0.8); border: 1px solid rgba(255, 255, 255, 0.1); border-radius: 20px; padding: 8px 14px; font-size: 13px; color: #94A3B8;">
      اكتب رسالة هندسية أو أرفق مخطط...
    </div>
    <div style="width: 38px; height: 38px; border-radius: 50%; background: #00B4D8; color: #000; display: flex; justify-content: center; align-items: center; font-size: 18px; font-weight: 800;">
      ➤
    </div>
  </div>
</div>
'''
render_screen(s7, "07_chat_room_screen.png")

# ==========================================
# SCREEN 8: CAD DRAWINGS & 24H DOCUMENTS
# ==========================================
s8 = f'''
<div class="phone-frame">
  <div class="notch"></div>
  <div class="blueprint-bg"></div>
  <div class="glow-cyan"></div>
  <div class="status-bar">
    <span>10:30</span>
    <span>MTI 5G • 100%</span>
  </div>
  
  <div class="app-header">
    <div class="header-left">
      <div class="logo-small"><img src="data:image/jpeg;base64,{logo_b64}"></div>
      <div class="header-titles">
        <span class="header-main-title">المستندات والمخططات الهندسية</span>
        <span class="header-sub-title">سجل لوحات الـ CAD والشوب دروينج</span>
      </div>
    </div>
    <span class="badge-tag badge-cyan">CAD Vault</span>
  </div>
  
  <div class="content-scroll">
    <!-- 24-Hour Review Rule Banner -->
    <div class="glass-card" style="background: linear-gradient(135deg, rgba(16, 185, 129, 0.15) 0%, rgba(15, 23, 42, 0.85) 100%); border-color: rgba(16, 185, 129, 0.4);">
      <div style="display: flex; align-items: center; gap: 8px;">
        <span style="font-size: 20px;">⏱️</span>
        <div>
          <div style="font-size: 12px; font-weight: 800; color: #10B981;">قاعدة الـ 24 ساعة الإلزامية للمخططات</div>
          <div style="font-size: 10px; color: #CBD5E1;">تم فحص وتحديث جميع لوحات الموقع الميداني منذ 4 ساعات ✅</div>
        </div>
      </div>
    </div>
    
    <!-- Category Pills -->
    <div style="display: flex; gap: 6px; overflow-x: hidden;">
      <span class="badge-tag badge-cyan" style="background: #00B4D8; color: #000;">الكل (48)</span>
      <span class="badge-tag badge-cyan">الإنشائية (18)</span>
      <span class="badge-tag badge-cyan">المعمارية (12)</span>
      <span class="badge-tag badge-cyan">MEP (10)</span>
      <span class="badge-tag badge-cyan">العقود (8)</span>
    </div>
    
    <!-- CAD Card 1 -->
    <div class="glass-card" style="border-right: 4px solid #00B4D8;">
      <div style="display: flex; justify-content: space-between; align-items: flex-start;">
        <div>
          <span class="badge-tag badge-cyan" style="font-size: 9px; padding: 1px 6px;">إنشائي • AutoCAD .DWG</span>
          <div style="font-size: 14px; font-weight: 800; color: #FFF; margin-top: 4px;">مخطط تسليح القواعد والأساسات - برج MTI</div>
          <div style="font-size: 11px; color: #94A3B8;">الإصدار V3.2 • الحجم: 48.2 MB • معتمد للاستشاري</div>
        </div>
      </div>
      <div style="display: flex; gap: 8px; margin-top: 10px;">
        <div style="flex: 1; padding: 7px; background: rgba(0, 180, 216, 0.15); border: 1px solid rgba(0, 180, 216, 0.4); color: #00B4D8; border-radius: 8px; text-align: center; font-size: 11px; font-weight: 800;">
          👁️ فتح المخطط 3D
        </div>
        <div style="flex: 1; padding: 7px; background: rgba(255,255,255,0.06); color: #FFF; border-radius: 8px; text-align: center; font-size: 11px; font-weight: 600;">
          📥 تحميل (Offline)
        </div>
      </div>
    </div>
    
    <!-- CAD Card 2 -->
    <div class="glass-card" style="border-right: 4px solid #10B981;">
      <div style="display: flex; justify-content: space-between; align-items: flex-start;">
        <div>
          <span class="badge-tag badge-green" style="font-size: 9px; padding: 1px 6px;">معماري • PDF 3D</span>
          <div style="font-size: 14px; font-weight: 800; color: #FFF; margin-top: 4px;">الرسومات المعمارية للواجهات الزجاجية</div>
          <div style="font-size: 11px; color: #94A3B8;">مجمع المصانع 6 أكتوبر • كود الاعتماد AR-109</div>
        </div>
        <span class="badge-tag badge-green">معتمد للتنفيذ</span>
      </div>
      <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 8px; font-size: 11px; color: #94A3B8;">
        <span>الحجم: 18.5 MB</span>
        <span style="color: #00B4D8; font-weight: 700;">معاينة المستند ❯</span>
      </div>
    </div>
    
    <!-- CAD Card 3 -->
    <div class="glass-card" style="border-right: 4px solid #F59E0B;">
      <div style="display: flex; justify-content: space-between; align-items: flex-start;">
        <div>
          <span class="badge-tag badge-amber" style="font-size: 9px; padding: 1px 6px;">MEP • Revit 2026</span>
          <div style="font-size: 14px; font-weight: 800; color: #FFF; margin-top: 4px;">مخطط شبكات الصرف وتغذية المياه</div>
          <div style="font-size: 11px; color: #94A3B8;">محطة بنبان للطاقة • كود MEP-404</div>
        </div>
        <span class="badge-tag badge-amber">قيد المراجعة</span>
      </div>
    </div>
  </div>
  
  <div class="nav-bar">
    <div class="nav-item"><span class="nav-icon">📊</span>الرئيسية</div>
    <div class="nav-item"><span class="nav-icon">🏗️</span>المشاريع</div>
    <div class="nav-item"><span class="nav-icon">📋</span>المهام</div>
    <div class="nav-item"><span class="nav-icon">💬</span>الشات</div>
    <div class="nav-item active"><span class="nav-icon">📁</span>المستندات</div>
  </div>
</div>
'''
render_screen(s8, "08_documents_screen.png")

# ==========================================
# SCREEN 9: NOTIFICATIONS & SITE ALERTS
# ==========================================
s9 = f'''
<div class="phone-frame">
  <div class="notch"></div>
  <div class="blueprint-bg"></div>
  <div class="glow-red"></div>
  <div class="status-bar">
    <span>10:30</span>
    <span>MTI 5G • 100%</span>
  </div>
  
  <div class="app-header">
    <div class="header-left">
      <div class="logo-small"><img src="data:image/jpeg;base64,{logo_b64}"></div>
      <div class="header-titles">
        <span class="header-main-title">مركز الإشعارات والتنبيهات</span>
        <span class="header-sub-title">إشعارات ميدانية فورية • FCM Active</span>
      </div>
    </div>
    <div style="font-size: 11px; color: #00B4D8; font-weight: 700;">تحديد الكل كمقروء</div>
  </div>
  
  <div class="content-scroll">
    <!-- Filter Pills -->
    <div style="display: flex; gap: 6px; overflow-x: hidden;">
      <span class="badge-tag badge-cyan" style="background: #00B4D8; color: #000;">الكل (8)</span>
      <span class="badge-tag badge-red">عاجل وطارئ (2)</span>
      <span class="badge-tag badge-cyan">الشات (3)</span>
      <span class="badge-tag badge-green">التقارير (3)</span>
    </div>
    
    <!-- Urgent Alert Card -->
    <div class="glass-card" style="border: 1px solid rgba(239, 68, 68, 0.4); background: linear-gradient(135deg, rgba(239, 68, 68, 0.12) 0%, rgba(15, 23, 42, 0.8) 100%);">
      <div style="display: flex; justify-content: space-between; align-items: center;">
        <span class="badge-tag badge-red">🚨 تنبيه تأخير فحص الخرسانة</span>
        <span style="font-size: 10px; color: #EF4444; font-weight: 700;">منذ 15 دقيقة</span>
      </div>
      <div style="font-size: 14px; font-weight: 800; color: #FFF; margin-top: 6px;">تجاوز موعد فحص خرسانة الأعمدة في موقع برج العاصمة A1</div>
      <div style="font-size: 11px; color: #CBD5E1; margin-top: 2px;">يرجى تسجيل تقرير اختبار الهبوط والتأكد من مطابقة مكعبات الكسر فوراً.</div>
      <div style="display: flex; justify-content: flex-end; margin-top: 8px;">
        <span style="font-size: 11px; color: #EF4444; font-weight: 700;">الانتقال للمهمة الميدانية ❯</span>
      </div>
    </div>
    
    <!-- Chat Notification Card -->
    <div class="glass-card" style="border-right: 4px solid #00B4D8;">
      <div style="display: flex; justify-content: space-between; align-items: center;">
        <span class="badge-tag badge-cyan">💬 رسالة من م. أحمد محمود</span>
        <span style="font-size: 10px; color: #00B4D8; font-weight: 700;">10:45 ص</span>
      </div>
      <div style="font-size: 13px; font-weight: 700; color: #FFF; margin-top: 4px;">أرسل مخططاً إنشائياً محدثاً لأعمدة الدور الخامس (.DWG)</div>
      <div style="font-size: 11px; color: #94A3B8; margin-top: 2px;">محادثة: إدارة الموقع - برج العاصمة</div>
    </div>
    
    <!-- Report Approval Notification Card -->
    <div class="glass-card" style="border-right: 4px solid #10B981;">
      <div style="display: flex; justify-content: space-between; align-items: center;">
        <span class="badge-tag badge-green">✅ اعتماد تقرير موقع</span>
        <span style="font-size: 10px; color: #10B981; font-weight: 700;">أمس 08:30 م</span>
      </div>
      <div style="font-size: 13px; font-weight: 700; color: #FFF; margin-top: 4px;">تم اعتماد تقرير صب خرسانة القواعد بنجاح من مدير المشروع</div>
      <div style="font-size: 11px; color: #94A3B8; margin-top: 2px;">مشروع: محطة بنبان للطاقة الشمسية • قطاع C3</div>
    </div>
    
    <!-- FCM Test Push Action Card -->
    <div class="glass-card" style="padding: 10px 14px; text-align: center; border: 1px dashed rgba(0, 180, 216, 0.4);">
      <div style="font-size: 11px; color: #00B4D8; font-weight: 700;">اختبار الإشعارات اللحظية (FCM Push Test)</div>
      <div style="font-size: 10px; color: #64748B; margin-top: 2px;">تم ربط الجهاز بنجاح مع سيرفر Firebase Cloud Messaging</div>
    </div>
  </div>
  
  <div class="nav-bar">
    <div class="nav-item"><span class="nav-icon">📊</span>الرئيسية</div>
    <div class="nav-item"><span class="nav-icon">🏗️</span>المشاريع</div>
    <div class="nav-item"><span class="nav-icon">📋</span>المهام</div>
    <div class="nav-item"><span class="nav-icon">💬</span>الشات</div>
    <div class="nav-item active"><span class="nav-icon">📁</span>المستندات</div>
  </div>
</div>
'''
render_screen(s9, "09_notifications_screen.png")

print("ALL 9 SCREENS GENERATED SUCCESSFULLY WITH OFFICIAL MTI LOGO & AUTHENTIC DATA!")
