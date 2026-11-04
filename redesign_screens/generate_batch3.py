import os
import sys
sys.path.append(os.path.dirname(__file__))
from builder import render_screen

# ==========================================
# SCREEN 12: CHAT CONVERSATIONS DIRECTORY
# ==========================================
s12_body = '''
<!-- Header with New Chat -->
<div class="app-header" style="padding-bottom: 4px;">
    <div class="header-user">
        <div class="avatar-sm" style="background: linear-gradient(135deg, #1D4ED8, #3B82F6);">
            <span>💬</span>
        </div>
        <div class="header-titles">
            <h1 style="font-size: 17px;">محادثات المواقع الهندسية</h1>
            <p><span class="online-dot" style="position: static; display: inline-block; margin-left: 4px;"></span>متصل بالخادم المباشر SignalR</p>
        </div>
    </div>
    <div class="icon-btn">
        <span style="font-size: 16px;">✏️</span>
    </div>
</div>

<div class="content-scroll">
    <!-- Search Bar -->
    <div style="background: #FFFFFF; border: 1.5px solid var(--border); border-radius: 14px; padding: 9px 12px; display: flex; align-items: center; gap: 8px; box-shadow: var(--shadow-sm);">
        <span style="color: var(--text-muted); font-size: 14px;">🔎</span>
        <input type="text" placeholder="ابحث في غرف المشاريع أو المهندسين..." style="border: none; outline: none; width: 100%; font-size: 12px; font-weight: 600; color: var(--text-main); background: transparent;" readonly>
    </div>

    <!-- Category Tabs: All, Project Channels, Direct Messages -->
    <div style="display: flex; background: var(--surface-sub); border-radius: 12px; padding: 3px; gap: 4px;">
        <button style="flex: 1; background: #fff; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 800; color: var(--primary); box-shadow: var(--shadow-sm);">الكل (8)</button>
        <button style="flex: 1; background: transparent; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 700; color: var(--text-sub);">غرف المشاريع (3)</button>
        <button style="flex: 1; background: transparent; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 700; color: var(--text-sub);">المهندسين (5)</button>
    </div>

    <!-- Project Channel 1 (Active with Unread) -->
    <div class="apple-card" style="padding: 12px 14px; cursor: pointer; border-left: 4px solid var(--primary);">
        <div style="display: flex; gap: 12px; align-items: center;">
            <div style="width: 44px; height: 44px; border-radius: 14px; background: var(--primary-50); border: 1px solid rgba(29, 78, 216, 0.2); display: flex; align-items: center; justify-content: center; font-size: 18px; flex-shrink: 0;">
                🏢
            </div>
            <div style="flex: 1; min-width: 0;">
                <div style="display: flex; justify-content: space-between; align-items: center;">
                    <h3 style="font-size: 13px; font-weight: 800; color: var(--text-main); overflow: hidden; text-overflow: ellipsis; white-space: nowrap;">غرفة موقع: أبراج النيل الإدارية</h3>
                    <span style="font-size: 10px; color: var(--primary); font-weight: 700;">10:14 ص</span>
                </div>
                <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 2px;">
                    <p style="font-size: 11px; color: var(--text-sub); overflow: hidden; text-overflow: ellipsis; white-space: nowrap;">
                        <b style="color: var(--text-main);">م. أحمد:</b> تم إرفاق شيت حديد سقف الدور 14 📎
                    </p>
                    <span style="background: var(--accent-red); color: #fff; font-size: 10px; font-weight: 800; border-radius: 10px; padding: 1px 7px; min-width: 18px; text-align: center;">3</span>
                </div>
            </div>
        </div>
    </div>

    <!-- Direct Chat 1 -->
    <div class="apple-card" style="padding: 12px 14px; cursor: pointer;">
        <div style="display: flex; gap: 12px; align-items: center;">
            <div style="position: relative; width: 44px; height: 44px; flex-shrink: 0;">
                <div style="width: 100%; height: 100%; border-radius: 14px; background: linear-gradient(135deg, #059669, #10B981); color: #fff; display: flex; align-items: center; justify-content: center; font-size: 14px; font-weight: 800;">
                    أس
                </div>
                <div class="online-dot"></div>
            </div>
            <div style="flex: 1; min-width: 0;">
                <div style="display: flex; justify-content: space-between; align-items: center;">
                    <h3 style="font-size: 13px; font-weight: 800; color: var(--text-main);">استشاري المشروع - دار الهندسة</h3>
                    <span style="font-size: 10px; color: var(--text-sub); font-weight: 600;">أمس</span>
                </div>
                <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 2px;">
                    <p style="font-size: 11px; color: var(--text-sub); overflow: hidden; text-overflow: ellipsis; white-space: nowrap;">
                        ✓ تم اعتماد عينة العزل، يرجى التوريد فوراً.
                    </p>
                </div>
            </div>
        </div>
    </div>

    <!-- Direct Chat 2 -->
    <div class="apple-card" style="padding: 12px 14px; cursor: pointer;">
        <div style="display: flex; gap: 12px; align-items: center;">
            <div style="width: 44px; height: 44px; border-radius: 14px; background: linear-gradient(135deg, #6366F1, #8B5CF6); color: #fff; display: flex; align-items: center; justify-content: center; font-size: 14px; font-weight: 800; flex-shrink: 0;">
                إط
            </div>
            <div style="flex: 1; min-width: 0;">
                <div style="display: flex; justify-content: space-between; align-items: center;">
                    <h3 style="font-size: 13px; font-weight: 800; color: var(--text-main);">م. إسلام طارق - محطة أكتوبر</h3>
                    <span style="font-size: 10px; color: var(--text-sub); font-weight: 600;">الأحد</span>
                </div>
                <p style="font-size: 11px; color: var(--text-sub); overflow: hidden; text-overflow: ellipsis; white-space: nowrap; margin-top: 2px;">
                    🎤 رسالة صوتية (0:42 دقيقة)
                </p>
            </div>
        </div>
    </div>
</div>
'''

# ==========================================
# SCREEN 13: CHAT ROOM & CAD SHARING
# ==========================================
s13_body = '''
<!-- Room Header with CAD Actions -->
<div style="padding: 8px 16px 10px; display: flex; align-items: center; justify-content: space-between; border-bottom: 1px solid var(--border); background: #FFFFFF;">
    <div style="display: flex; align-items: center; gap: 10px;">
        <div class="icon-btn" style="width: 34px; height: 34px;">
            <span style="font-size: 14px;">➔</span>
        </div>
        <div>
            <h1 style="font-size: 14px; font-weight: 900; color: var(--text-main);">غرفة موقع: أبراج النيل (A)</h1>
            <p style="font-size: 10px; color: var(--success); font-weight: 700;">● 6 مهندسين متصلين الآن</p>
        </div>
    </div>
    <div style="display: flex; gap: 6px;">
        <div class="icon-btn" style="width: 34px; height: 34px;">
            <span style="font-size: 14px;">📐</span>
        </div>
        <div class="icon-btn" style="width: 34px; height: 34px;">
            <span style="font-size: 14px;">📞</span>
        </div>
    </div>
</div>

<!-- Messages Feed Scroll -->
<div class="content-scroll" style="padding-top: 10px; gap: 10px;">
    <!-- Date Divider -->
    <div style="text-align: center; margin: 4px 0;">
        <span style="background: var(--surface-sub); color: var(--text-sub); font-size: 10px; font-weight: 700; padding: 3px 10px; border-radius: 10px;">اليوم • 03 نوفمبر</span>
    </div>

    <!-- Incoming Message from Consultant -->
    <div style="display: flex; gap: 8px; align-items: flex-start; max-width: 85%;">
        <div style="width: 30px; height: 30px; border-radius: 10px; background: #059669; color: #fff; display: flex; align-items: center; justify-content: center; font-size: 11px; font-weight: 800; flex-shrink: 0;">
            دار
        </div>
        <div>
            <div style="font-size: 10px; color: var(--text-sub); margin-bottom: 2px;">م. هيثم (استشاري الأعمال المدنية)</div>
            <div style="background: #FFFFFF; border: 1px solid var(--border); border-radius: 14px 14px 14px 2px; padding: 10px 12px; box-shadow: var(--shadow-sm);">
                <p style="font-size: 12px; color: var(--text-main); line-height: 1.4;">
                    يرجى مراجعة تفريد كانت العمود C-4 والتأكد من تطابقها مع ملحق المخطط الإنشائي المعدل Rev-02.
                </p>
                <span style="font-size: 9px; color: var(--text-muted); display: block; text-align: left; margin-top: 4px;">09:50 ص</span>
            </div>
        </div>
    </div>

    <!-- Outgoing Message (Me) with CAD Card Attachment -->
    <div style="display: flex; flex-direction: column; align-items: flex-end; max-width: 88%; margin-right: auto;">
        <div style="background: var(--primary); color: #FFFFFF; border-radius: 14px 14px 2px 14px; padding: 10px 12px; box-shadow: 0 4px 12px rgba(29, 78, 216, 0.2);">
            <p style="font-size: 12px; line-height: 1.4;">
                تمت المراجعة بالموقع يا بشمهندس، وهذا المخطط التنفيذي (As-Built) المعدل:
            </p>
            
            <!-- CAD Attachment Mini-Card -->
            <div style="background: rgba(255,255,255,0.15); border: 1px solid rgba(255,255,255,0.3); border-radius: 10px; padding: 8px 10px; margin-top: 8px; display: flex; align-items: center; gap: 8px;">
                <span style="font-size: 22px;">📐</span>
                <div style="flex: 1; min-width: 0;">
                    <div style="font-size: 11px; font-weight: 800; overflow: hidden; text-overflow: ellipsis; white-space: nowrap;">DWG-STR-TOWER-A-R02.dwg</div>
                    <div style="font-size: 9px; opacity: 0.85;">AutoCAD Drawing • 8.4 MB</div>
                </div>
                <span style="background: #FFFFFF; color: var(--primary); font-size: 10px; font-weight: 800; padding: 3px 6px; border-radius: 6px;">معاينة</span>
            </div>

            <span style="font-size: 9px; opacity: 0.8; display: block; text-align: left; margin-top: 4px;">10:05 ص ✓✓</span>
        </div>
    </div>

    <!-- Voice Memo Message -->
    <div style="display: flex; flex-direction: column; align-items: flex-end; max-width: 85%; margin-right: auto;">
        <div style="background: var(--primary); color: #fff; border-radius: 14px 14px 2px 14px; padding: 8px 12px; display: flex; align-items: center; gap: 10px; box-shadow: 0 4px 12px rgba(29, 78, 216, 0.2);">
            <div style="width: 28px; height: 28px; border-radius: 50%; background: #fff; color: var(--primary); display: flex; align-items: center; justify-content: center; font-size: 12px;">▶</div>
            <div style="flex: 1;">
                <div style="height: 12px; display: flex; align-items: center; gap: 2px;">
                    <span style="width: 3px; height: 10px; background: #fff; border-radius: 2px;"></span>
                    <span style="width: 3px; height: 16px; background: #fff; border-radius: 2px;"></span>
                    <span style="width: 3px; height: 8px; background: #fff; border-radius: 2px;"></span>
                    <span style="width: 3px; height: 14px; background: #fff; border-radius: 2px;"></span>
                    <span style="width: 3px; height: 6px; background: #fff; border-radius: 2px;"></span>
                </div>
            </div>
            <span style="font-size: 10px; font-weight: 700;">0:24</span>
        </div>
    </div>
</div>

<!-- Chat Input Bar -->
<div style="background: #FFFFFF; border-top: 1px solid var(--border); padding: 8px 14px; display: flex; align-items: center; gap: 8px;">
    <div class="icon-btn" style="width: 36px; height: 36px; border: none; background: var(--surface-sub);">
        <span style="font-size: 16px;">📎</span>
    </div>
    <div class="icon-btn" style="width: 36px; height: 36px; border: none; background: var(--surface-sub);">
        <span style="font-size: 16px;">📷</span>
    </div>
    <div style="flex: 1; background: var(--surface-sub); border-radius: 20px; padding: 8px 12px;">
        <input type="text" placeholder="اكتب رسالة هندسية..." style="border: none; outline: none; width: 100%; font-size: 12px; font-weight: 600; color: var(--text-main); background: transparent;" readonly>
    </div>
    <div style="width: 36px; height: 36px; border-radius: 50%; background: var(--primary); color: #fff; display: flex; align-items: center; justify-content: center; font-size: 14px; cursor: pointer; box-shadow: 0 2px 8px rgba(29, 78, 216, 0.3);">
        ➤
    </div>
</div>
'''

# ==========================================
# SCREEN 14: CAD DRAWINGS & DOCUMENTS
# ==========================================
s14_body = '''
<!-- Header with Upload CAD -->
<div class="app-header" style="padding-bottom: 4px;">
    <div class="header-user">
        <div class="avatar-sm" style="background: linear-gradient(135deg, #0284C7, #0EA5E9);">
            <span>📐</span>
        </div>
        <div class="header-titles">
            <h1 style="font-size: 17px;">المخططات الهندسية والـ CAD</h1>
            <p>مستودع المخططات التنفيذية المعتمدة (Shop Drawings)</p>
        </div>
    </div>
    <button style="background: var(--primary); color: #fff; border: none; border-radius: 12px; padding: 7px 12px; font-size: 12px; font-weight: 800; display: flex; align-items: center; gap: 4px; box-shadow: 0 3px 10px rgba(29, 78, 216, 0.25);">
        <span>⬆️</span> رفع مخطط
    </button>
</div>

<div class="content-scroll">
    <!-- Search Bar -->
    <div style="background: #FFFFFF; border: 1.5px solid var(--border); border-radius: 14px; padding: 9px 12px; display: flex; align-items: center; gap: 8px; box-shadow: var(--shadow-sm);">
        <span style="color: var(--text-muted); font-size: 14px;">🔎</span>
        <input type="text" placeholder="بحث برقم اللوحة، الدور، أو التخصص..." style="border: none; outline: none; width: 100%; font-size: 12px; font-weight: 600; color: var(--text-main); background: transparent;" readonly>
    </div>

    <!-- Category Chips -->
    <div style="display: flex; gap: 8px; overflow-x: auto; padding-bottom: 2px;">
        <span style="background: var(--primary); color: #fff; padding: 5px 12px; border-radius: 20px; font-size: 11px; font-weight: 800; white-space: nowrap;">الكل (32)</span>
        <span style="background: #FFFFFF; color: var(--text-sub); border: 1px solid var(--border); padding: 5px 12px; border-radius: 20px; font-size: 11px; font-weight: 700; white-space: nowrap;">الإنشائي (STR)</span>
        <span style="background: #FFFFFF; color: var(--text-sub); border: 1px solid var(--border); padding: 5px 12px; border-radius: 20px; font-size: 11px; font-weight: 700; white-space: nowrap;">المعماري (ARC)</span>
        <span style="background: #FFFFFF; color: var(--text-sub); border: 1px solid var(--border); padding: 5px 12px; border-radius: 20px; font-size: 11px; font-weight: 700; white-space: nowrap;">كهروميكانيك (MEP)</span>
    </div>

    <!-- Drawing Card 1 (DWG Structural) -->
    <div class="apple-card" style="padding: 12px 14px; cursor: pointer;">
        <div class="card-title-row">
            <span class="badge badge-green">✓ معتمد للتنفيذ (Approved)</span>
            <span class="badge badge-blue">Rev C</span>
        </div>
        <div style="display: flex; gap: 12px; align-items: center; margin-top: 2px;">
            <div style="width: 44px; height: 44px; border-radius: 12px; background: #EFF6FF; border: 1px solid #BFDBFE; display: flex; align-items: center; justify-content: center; font-size: 20px; flex-shrink: 0;">
                📐
            </div>
            <div style="flex: 1; min-width: 0;">
                <h3 style="font-size: 13px; font-weight: 800; color: var(--text-main); overflow: hidden; text-overflow: ellipsis; white-space: nowrap;">لوحة تسليح سقف الدور المتكرر (10-15)</h3>
                <div style="font-size: 10px; color: var(--text-sub); margin-top: 2px;">STR-TOWER-A-SLAB-12.dwg • 14.2 MB</div>
            </div>
        </div>
        <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px solid var(--border); padding-top: 8px; margin-top: 4px; font-size: 10px; color: var(--text-sub);">
            <span>تاريخ الاعتماد: 28 أكتوبر 2026</span>
            <div style="display: flex; gap: 6px;">
                <button style="background: var(--surface-sub); border: 1px solid var(--border); border-radius: 6px; padding: 4px 8px; font-weight: 700; color: var(--text-main);">👁️ معاينة</button>
                <button style="background: var(--primary); color: #fff; border: none; border-radius: 6px; padding: 4px 8px; font-weight: 800;">⬇️ تحميل</button>
            </div>
        </div>
    </div>

    <!-- Drawing Card 2 (PDF Architectural) -->
    <div class="apple-card" style="padding: 12px 14px; cursor: pointer;">
        <div class="card-title-row">
            <span class="badge badge-green">✓ معتمد للتنفيذ</span>
            <span class="badge badge-gray">Rev B</span>
        </div>
        <div style="display: flex; gap: 12px; align-items: center; margin-top: 2px;">
            <div style="width: 44px; height: 44px; border-radius: 12px; background: #FEF2F2; border: 1px solid #FECACA; display: flex; align-items: center; justify-content: center; font-size: 20px; flex-shrink: 0;">
                📄
            </div>
            <div style="flex: 1; min-width: 0;">
                <h3 style="font-size: 13px; font-weight: 800; color: var(--text-main); overflow: hidden; text-overflow: ellipsis; white-space: nowrap;">مخطط الواجهات الزجاجية والكلادينج</h3>
                <div style="font-size: 10px; color: var(--text-sub); margin-top: 2px;">ARC-FACADE-DETAILS-SEC-01.pdf • 6.8 MB</div>
            </div>
        </div>
        <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px solid var(--border); padding-top: 8px; margin-top: 4px; font-size: 10px; color: var(--text-sub);">
            <span>تاريخ الاعتماد: 20 أكتوبر 2026</span>
            <div style="display: flex; gap: 6px;">
                <button style="background: var(--surface-sub); border: 1px solid var(--border); border-radius: 6px; padding: 4px 8px; font-weight: 700; color: var(--text-main);">👁️ معاينة</button>
                <button style="background: var(--primary); color: #fff; border: none; border-radius: 6px; padding: 4px 8px; font-weight: 800;">⬇️ تحميل</button>
            </div>
        </div>
    </div>
</div>
'''

# ==========================================
# SCREEN 15: TECHNICAL OFFICE & BOQ
# ==========================================
s15_body = '''
<!-- Header with Technical Office Stats -->
<div class="app-header" style="padding-bottom: 4px;">
    <div class="header-user">
        <div class="avatar-sm" style="background: linear-gradient(135deg, #4F46E5, #6366F1);">
            <span>📊</span>
        </div>
        <div class="header-titles">
            <h1 style="font-size: 17px;">المكتب الفني وجدول الكميات (BOQ)</h1>
            <p>مطابقة المنفذ بالموقع مع مقايسة العقد والمستخلصات</p>
        </div>
    </div>
    <div class="icon-btn">
        <span style="font-size: 16px;">📑</span>
    </div>
</div>

<div class="content-scroll">
    <!-- Financial Overview Summary Card -->
    <div class="apple-card" style="background: linear-gradient(135deg, #0F172A 0%, #1E293B 100%); color: #fff; border: none; box-shadow: var(--shadow-lg);">
        <div style="display: flex; justify-content: space-between; align-items: center;">
            <span style="font-size: 11px; opacity: 0.8;">إجمالي قيمة العقد (Contract Value)</span>
            <span class="badge" style="background: rgba(16, 185, 129, 0.2); color: #34D399;">مستخلص جاري #04</span>
        </div>
        <div style="font-size: 22px; font-weight: 900; margin-top: 4px;">24,850,000 ج.م</div>
        
        <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 8px; background: rgba(255,255,255,0.06); border-radius: 10px; padding: 8px 10px; margin-top: 8px;">
            <div>
                <span style="font-size: 10px; opacity: 0.7;">المنفذ المعتمد استشارياً</span>
                <div style="font-size: 13px; font-weight: 800; color: #60A5FA;">16,420,000 ج.م (66%)</div>
            </div>
            <div>
                <span style="font-size: 10px; opacity: 0.7;">المصروف الفعلي للمقاولين</span>
                <div style="font-size: 13px; font-weight: 800; color: #34D399;">14,100,000 ج.م</div>
            </div>
        </div>
    </div>

    <!-- BOQ Items List Header -->
    <div class="card-title-row">
        <span class="card-title">بنود المقايسة الرئيسية (BOQ Items)</span>
        <span style="font-size: 11px; font-weight: 800; color: var(--primary); cursor: pointer;">تصدير Excel 📊</span>
    </div>

    <!-- Item 1: Concrete Works -->
    <div class="apple-card" style="padding: 12px 14px;">
        <div class="card-title-row">
            <div>
                <span style="font-size: 10px; font-weight: 800; color: var(--primary);">بند 1.4 • أعمال الخرسانة المسلحة للأسقف</span>
            </div>
            <span class="badge badge-green">مطابق للجدول</span>
        </div>
        <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 4px; font-size: 11px;">
            <span style="color: var(--text-sub);">كمية العقد: <b>1,800 م³</b></span>
            <span style="color: var(--text-main);">المنفذ بالموقع: <b>1,240 م³ (68%)</b></span>
        </div>
        <div style="height: 6px; background: #E2E8F0; border-radius: 10px; overflow: hidden; margin-top: 6px;">
            <div style="width: 68%; height: 100%; background: var(--primary); border-radius: 10px;"></div>
        </div>
    </div>

    <!-- Item 2: Rebar Steel -->
    <div class="apple-card" style="padding: 12px 14px;">
        <div class="card-title-row">
            <div>
                <span style="font-size: 10px; font-weight: 800; color: var(--warning);">بند 1.6 • حديد تسليح عالي المقاومة B500D</span>
            </div>
            <span class="badge badge-amber">اقترب من حد العقد</span>
        </div>
        <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 4px; font-size: 11px;">
            <span style="color: var(--text-sub);">كمية العقد: <b>240 طن</b></span>
            <span style="color: var(--accent-red); font-weight: 800;">المنفذ: <b>228 طن (95%)</b></span>
        </div>
        <div style="height: 6px; background: #E2E8F0; border-radius: 10px; overflow: hidden; margin-top: 6px;">
            <div style="width: 95%; height: 100%; background: var(--warning); border-radius: 10px;"></div>
        </div>
    </div>
</div>
'''

# ==========================================
# SCREEN 16: MATERIALS & INVENTORY
# ==========================================
s16_body = '''
<!-- Header with New Material Request -->
<div class="app-header" style="padding-bottom: 4px;">
    <div class="header-user">
        <div class="avatar-sm" style="background: linear-gradient(135deg, #059669, #34D399);">
            <span>📦</span>
        </div>
        <div class="header-titles">
            <h1 style="font-size: 17px;">المخازن وتوريدات المواد (MR)</h1>
            <p>أرصدة التشوين في الموقع وطلبات الصرف المعتمدة</p>
        </div>
    </div>
    <button style="background: var(--primary); color: #fff; border: none; border-radius: 12px; padding: 7px 12px; font-size: 12px; font-weight: 800; display: flex; align-items: center; gap: 4px; box-shadow: 0 3px 10px rgba(29, 78, 216, 0.25);">
        <span>➕</span> طلب توريد
    </button>
</div>

<div class="content-scroll">
    <!-- Low Stock Alert Banner -->
    <div style="background: var(--accent-red-50); border: 1.5px solid rgba(220, 38, 38, 0.3); border-radius: 14px; padding: 10px 12px; display: flex; align-items: center; gap: 10px;">
        <span style="font-size: 20px;">⚠️</span>
        <div style="flex: 1;">
            <div style="font-size: 12px; font-weight: 800; color: var(--accent-red);">تنبيه نقص مخزون في موقع البرج A</div>
            <div style="font-size: 10px; color: var(--text-sub); margin-top: 1px;">رصيد حديد 16مم المتبقي: 4 طن فقط (يكفي ليوم واحد)</div>
        </div>
        <button style="background: var(--accent-red); color: #fff; border: none; border-radius: 8px; padding: 4px 8px; font-size: 10px; font-weight: 800; white-space: nowrap;">طلب عاجل</button>
    </div>

    <!-- Materials Tabs -->
    <div style="display: flex; background: var(--surface-sub); border-radius: 12px; padding: 3px; gap: 4px;">
        <button style="flex: 1; background: #fff; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 800; color: var(--primary); box-shadow: var(--shadow-sm);">تشوين الموقع (18)</button>
        <button style="flex: 1; background: transparent; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 700; color: var(--text-sub);">طلبات التوريد (4)</button>
        <button style="flex: 1; background: transparent; border: none; padding: 7px; border-radius: 10px; font-size: 11px; font-weight: 700; color: var(--text-sub);">أذون الصرف</button>
    </div>

    <!-- Material Item 1 (Cement) -->
    <div class="apple-card" style="padding: 12px 14px;">
        <div class="card-title-row">
            <span style="font-size: 13px; font-weight: 800; color: var(--text-main);">أسمنت بورتلاندي عادي رتبة 42.5N</span>
            <span class="badge badge-green">متوفر بالمخزن</span>
        </div>
        <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 4px; font-size: 11px;">
            <span style="color: var(--text-sub);">المورد: أسمنت السويس</span>
            <span style="color: var(--text-main); font-weight: 800;">الرصيد: 320 شيكارة (16 طن)</span>
        </div>
        <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px solid var(--border); padding-top: 8px; margin-top: 6px; font-size: 10px;">
            <span style="color: var(--text-sub);">آخر توريدة: أمس 02:00 م</span>
            <span style="color: var(--primary); font-weight: 800; cursor: pointer;">إذن صرف لمقاول المحارة ❯</span>
        </div>
    </div>

    <!-- Material Item 2 (Electrical Conduits) -->
    <div class="apple-card" style="padding: 12px 14px;">
        <div class="card-title-row">
            <span style="font-size: 13px; font-weight: 800; color: var(--text-main);">خراطيم كهرباء علاء الدين 20 مم</span>
            <span class="badge badge-blue">توريد حديث</span>
        </div>
        <div style="display: flex; justify-content: space-between; align-items: center; margin-top: 4px; font-size: 11px;">
            <span style="color: var(--text-sub);">المورد: السويدي إليكتريك</span>
            <span style="color: var(--text-main); font-weight: 800;">الرصيد: 45 لفة (2,250 متر)</span>
        </div>
        <div style="display: flex; justify-content: space-between; align-items: center; border-top: 1px solid var(--border); padding-top: 8px; margin-top: 6px; font-size: 10px;">
            <span style="color: var(--text-sub);">موقع: البرج B - MEP</span>
            <span style="color: var(--primary); font-weight: 800; cursor: pointer;">إذن صرف ❯</span>
        </div>
    </div>
</div>
'''

print("Rendering Batch 3 (Screens 12 - 16)...")
render_screen("12_chat_conversations_directory", "دليل محادثات المواقع وغرف المشاريع", s12_body, active_tab='home')
render_screen("13_chat_room_and_cad_sharing", "غرفة المحادثة وتبادل ملفات الـ CAD", s13_body, show_bottom_nav=False)
render_screen("14_cad_drawings_and_documents", "المخططات الهندسية ومستندات CAD", s14_body, active_tab='home')
render_screen("15_technical_office_and_boq", "المكتب الفني وجداول الكميات BOQ", s15_body, active_tab='home')
render_screen("16_materials_and_inventory", "إدارة المخازن والمواد وتوريدات الموقع", s16_body, active_tab='home')
print("Batch 3 completed successfully!")

