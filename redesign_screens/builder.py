import os
import sys
import subprocess
import base64

# Ensure UTF-8 output on Windows
if sys.platform == 'win32':
    try:
        sys.stdout.reconfigure(encoding='utf-8')
    except Exception:
        pass

CHROME_PATH = r'C:\Program Files\Google\Chrome\Application\chrome.exe'
BASE_DIR = os.path.abspath('redesign_screens')
HTML_DIR = os.path.join(BASE_DIR, 'html_screens')
IMG_DIR = os.path.join(BASE_DIR, 'rendered_screens')

os.makedirs(HTML_DIR, exist_ok=True)
os.makedirs(IMG_DIR, exist_ok=True)

# Load MTI logo as base64
logo_b64 = ""
logo_file = r'E:\mtiengineeringSolution\assets\images\mti_logo_slogan.jpg'
if not os.path.exists(logo_file):
    logo_file = r'E:\mtiengineeringSolution\design_mockups\mti_logo.jpg'
if os.path.exists(logo_file):
    with open(logo_file, 'rb') as f:
        logo_b64 = base64.b64encode(f.read()).decode()

COMMON_CSS = f'''
    :root {{
        --bg-canvas: #EEF2F6;
        --phone-bg: #F8FAFC;
        --surface: #FFFFFF;
        --surface-sub: #F1F5F9;
        --primary: #1D4ED8;
        --primary-hover: #1E40AF;
        --primary-50: #EFF6FF;
        --accent-red: #DC2626;
        --accent-red-50: #FEF2F2;
        --sky: #0284C7;
        --sky-50: #F0F9FF;
        --success: #059669;
        --success-50: #ECFDF5;
        --warning: #D97706;
        --warning-50: #FFFBEB;
        --text-main: #0F172A;
        --text-sub: #64748B;
        --text-muted: #94A3B8;
        --border: #E2E8F0;
        --border-light: #F1F5F9;
        --shadow-sm: 0 1px 3px rgba(15, 23, 42, 0.04);
        --shadow-md: 0 4px 14px rgba(15, 23, 42, 0.05);
        --shadow-lg: 0 10px 25px rgba(15, 23, 42, 0.08);
    }}

    * {{
        margin: 0;
        padding: 0;
        box-sizing: border-box;
        font-family: 'Cairo', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
        -webkit-font-smoothing: antialiased;
    }}

    body {{
        width: 520px;
        height: 980px;
        background-color: var(--bg-canvas);
        display: flex;
        align-items: center;
        justify-content: center;
        overflow: hidden;
    }}

    .iphone-frame {{
        width: 410px;
        height: 890px;
        background-color: var(--phone-bg);
        border-radius: 46px;
        border: 4px solid #CBD5E1;
        box-shadow: 0 25px 60px rgba(15, 23, 42, 0.15), 0 4px 16px rgba(0,0,0,0.06);
        display: flex;
        flex-direction: column;
        position: relative;
        overflow: hidden;
    }}

    .dynamic-island {{
        width: 110px;
        height: 28px;
        background: #000000;
        border-radius: 20px;
        margin: 10px auto 2px;
        z-index: 100;
    }}

    .rtl-app {{
        direction: rtl;
        text-align: right;
        flex: 1;
        display: flex;
        flex-direction: column;
        overflow: hidden;
    }}

    .status-bar {{
        display: flex;
        justify-content: space-between;
        align-items: center;
        padding: 4px 24px 6px;
        font-size: 13px;
        font-weight: 800;
        color: var(--text-main);
    }}

    .status-icons {{
        display: flex;
        gap: 6px;
        align-items: center;
        font-size: 12px;
    }}

    .app-header {{
        display: flex;
        justify-content: space-between;
        align-items: center;
        padding: 8px 18px 12px;
    }}

    .header-user {{
        display: flex;
        align-items: center;
        gap: 12px;
    }}

    .avatar-sm {{
        width: 44px;
        height: 44px;
        border-radius: 14px;
        background: linear-gradient(135deg, #1D4ED8 0%, #2563EB 100%);
        color: #FFFFFF;
        display: flex;
        align-items: center;
        justify-content: center;
        font-size: 17px;
        font-weight: 800;
        box-shadow: 0 4px 12px rgba(29, 78, 216, 0.25);
        flex-shrink: 0;
        position: relative;
    }}

    .online-dot {{
        position: absolute;
        bottom: -2px;
        right: -2px;
        width: 12px;
        height: 12px;
        background: #10B981;
        border-radius: 50%;
        border: 2px solid #FFFFFF;
    }}

    .header-titles h1 {{
        font-size: 16px;
        font-weight: 800;
        color: var(--text-main);
        line-height: 1.2;
    }}

    .header-titles p {{
        font-size: 11px;
        color: var(--text-sub);
        font-weight: 600;
        display: flex;
        align-items: center;
        gap: 4px;
        margin-top: 2px;
    }}

    .icon-btn {{
        width: 38px;
        height: 38px;
        border-radius: 12px;
        background: var(--surface);
        border: 1px solid var(--border);
        display: flex;
        align-items: center;
        justify-content: center;
        color: var(--text-main);
        box-shadow: var(--shadow-sm);
        cursor: pointer;
        position: relative;
    }}

    .red-dot {{
        position: absolute;
        top: 8px;
        right: 8px;
        width: 7px;
        height: 7px;
        background: var(--accent-red);
        border-radius: 50%;
        border: 1.5px solid #FFFFFF;
    }}

    .content-scroll {{
        flex: 1;
        padding: 0 18px 8px;
        display: flex;
        flex-direction: column;
        gap: 12px;
        overflow: hidden;
    }}

    /* Modern Apple Cards */
    .apple-card {{
        background: var(--surface);
        border: 1px solid var(--border);
        border-radius: 18px;
        padding: 14px 16px;
        box-shadow: var(--shadow-sm);
        display: flex;
        flex-direction: column;
        gap: 10px;
    }}

    .card-title-row {{
        display: flex;
        justify-content: space-between;
        align-items: center;
    }}

    .card-title {{
        font-size: 14px;
        font-weight: 800;
        color: var(--text-main);
    }}

    .badge {{
        font-size: 11px;
        font-weight: 700;
        padding: 3px 8px;
        border-radius: 8px;
        display: inline-flex;
        align-items: center;
        gap: 4px;
    }}

    .badge-blue {{ background: var(--primary-50); color: var(--primary); }}
    .badge-green {{ background: var(--success-50); color: var(--success); }}
    .badge-red {{ background: var(--accent-red-50); color: var(--accent-red); }}
    .badge-amber {{ background: var(--warning-50); color: var(--warning); }}
    .badge-gray {{ background: var(--surface-sub); color: var(--text-sub); }}

    /* Apple Tab Bar */
    .apple-nav {{
        background: rgba(255, 255, 255, 0.98);
        backdrop-filter: blur(20px);
        border-top: 1px solid var(--border);
        padding: 8px 14px 10px;
        display: flex;
        justify-content: space-between;
        align-items: center;
        margin-top: auto;
    }}

    .nav-btn {{
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 3px;
        color: #94A3B8;
        cursor: pointer;
        width: 62px;
    }}

    .nav-btn.active {{
        color: var(--primary);
    }}

    .nav-btn.active .nav-icon-wrap {{
        transform: translateY(-2px);
    }}

    .nav-label {{
        font-size: 11px;
        font-weight: 700;
    }}

    .home-indicator {{
        width: 134px;
        height: 5px;
        background: #0F172A;
        border-radius: 100px;
        margin: 4px auto 6px;
    }}
'''

def wrap_screen_html(title_ar, body_content, active_tab='home', show_bottom_nav=True):
    tabs_html = ""
    if show_bottom_nav:
        tabs = [
            ('home', '📊', 'الرئيسية'),
            ('projects', '🏗️', 'المشاريع'),
            ('tasks', '📋', 'المهام'),
            ('reports', '📝', 'التقارير'),
            ('profile', '👤', 'حسابي'),
        ]
        items_html = ""
        for tab_id, icon, label in tabs:
            is_act = "active" if active_tab == tab_id else ""
            items_html += f'''
            <div class="nav-btn {is_act}">
                <div class="nav-icon-wrap" style="font-size: 20px;">{icon}</div>
                <div class="nav-label">{label}</div>
            </div>
            '''
        tabs_html = f'''
        <div class="apple-nav">
            {items_html}
        </div>
        <div class="home-indicator"></div>
        '''
    else:
        tabs_html = '''
        <div style="height: 10px;"></div>
        <div class="home-indicator"></div>
        '''

    full_page = f'''<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
    <meta charset="UTF-8">
    <title>{title_ar}</title>
    <link href="https://fonts.googleapis.com/css2?family=Cairo:wght@400;500;600;700;800;900&display=swap" rel="stylesheet">
    <style>
{COMMON_CSS}
    </style>
</head>
<body>
    <div class="iphone-frame">
        <div class="dynamic-island"></div>
        <div class="rtl-app">
            <div class="status-bar">
                <span>9:41</span>
                <div class="status-icons">
                    <span>5G</span>
                    <span>📶</span>
                    <span>🔋 100%</span>
                </div>
            </div>
            {body_content}
            {tabs_html}
        </div>
    </div>
</body>
</html>
'''
    return full_page

def render_screen(screen_id, title_ar, body_content, active_tab='home', show_bottom_nav=True):
    html_content = wrap_screen_html(title_ar, body_content, active_tab=active_tab, show_bottom_nav=show_bottom_nav)
    
    html_file = os.path.join(HTML_DIR, f"{screen_id}.html")
    with open(html_file, 'w', encoding='utf-8') as f:
        f.write(html_content)
        
    png_file = os.path.join(IMG_DIR, f"{screen_id}.png")
    jpg_file = os.path.join(IMG_DIR, f"{screen_id}.jpg")
    
    cmd = [
        CHROME_PATH,
        '--headless=new',
        '--disable-gpu',
        f'--screenshot={png_file}',
        '--window-size=520,980',
        '--force-device-scale-factor=2',
        '--hide-scrollbars',
        'file:///' + os.path.abspath(html_file).replace('\\', '/')
    ]
    subprocess.run(cmd, check=True)
    
    # Also save a standard size jpg for quick web gallery loading
    cmd_jpg = [
        CHROME_PATH,
        '--headless=new',
        '--disable-gpu',
        f'--screenshot={jpg_file}',
        '--window-size=520,980',
        '--hide-scrollbars',
        'file:///' + os.path.abspath(html_file).replace('\\', '/')
    ]
    subprocess.run(cmd_jpg, check=True)
    
    print(f"[OK] Rendered: {screen_id} ({os.path.getsize(png_file)} bytes)")
