# -*- coding: utf-8 -*-
import sys
import os

class CanvasPDF:
    def __init__(self):
        self.pages = []
        self.current_stream = []
        self.width = 595.28  # A4 width in pt
        self.height = 841.89 # A4 height in pt

    def new_page(self):
        if self.current_stream:
            self.pages.append(b''.join(self.current_stream))
        self.current_stream = []
        # Draw light background
        self.rect(0, 0, self.width, self.height, fill_rgb=(0.98, 0.98, 0.99))

    def rect(self, x, y, w, h, fill_rgb=None, stroke_rgb=None, line_width=1, rx=0):
        s = ''
        if fill_rgb:
            s += f'{fill_rgb[0]:.3f} {fill_rgb[1]:.3f} {fill_rgb[2]:.3f} rg\n'
        if stroke_rgb:
            s += f'{stroke_rgb[0]:.3f} {stroke_rgb[1]:.3f} {stroke_rgb[2]:.3f} RG\n{line_width:.2f} w\n'
        s += f'{x:.2f} {y:.2f} {w:.2f} {h:.2f} re\n'
        if fill_rgb and stroke_rgb:
            s += 'B\n'
        elif fill_rgb:
            s += 'f\n'
        elif stroke_rgb:
            s += 'S\n'
        self.current_stream.append(s.encode('latin1'))

    def line(self, x1, y1, x2, y2, stroke_rgb=(0.7, 0.7, 0.7), line_width=1):
        s = f'''{stroke_rgb[0]:.3f} {stroke_rgb[1]:.3f} {stroke_rgb[2]:.3f} RG
{line_width:.2f} w
{x1:.2f} {y1:.2f} m
{x2:.2f} {y2:.2f} l
S
'''
        self.current_stream.append(s.encode('latin1'))

    def text(self, x, y, text_str, font='F1', size=10, rgb=(0.15, 0.15, 0.2)):
        clean = (text_str.replace('\\', '\\\\')
                         .replace('(', '\\(')
                         .replace(')', '\\)')
                         .encode('latin1', 'replace')
                         .decode('latin1'))
        s = f'''q
{rgb[0]:.3f} {rgb[1]:.3f} {rgb[2]:.3f} rg
BT
/{font} {size:.2f} Tf
1 0 0 1 {x:.2f} {y:.2f} Tm
({clean}) Tj
ET
Q
'''
        self.current_stream.append(s.encode('latin1'))

    def compile(self):
        if self.current_stream:
            self.pages.append(b''.join(self.current_stream))
            self.current_stream = []

        fonts = {
            'F1': '/Helvetica',
            'F2': '/Helvetica-Bold',
            'F3': '/Helvetica-Oblique',
            'F4': '/Courier'
        }

        font_obj_ids = {}
        curr_id = 3
        for fname, bname in fonts.items():
            font_obj_ids[fname] = curr_id
            curr_id += 1

        page_count = len(self.pages)
        page_ids = []
        content_ids = []
        for i in range(page_count):
            page_ids.append(curr_id)
            curr_id += 1
            content_ids.append(curr_id)
            curr_id += 1

        total_objs = curr_id

        pdf = bytearray()
        pdf.extend(b'%PDF-1.4\n%\xe2\xe3\xcf\xd3\n')
        offsets = [0] * total_objs

        offsets[1] = len(pdf)
        pdf.extend(b'1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n')

        kids_str = ' '.join(f'{pid} 0 R' for pid in page_ids)
        offsets[2] = len(pdf)
        pdf.extend(f'2 0 obj\n<< /Type /Pages /Kids [{kids_str}] /Count {page_count} >>\nendobj\n'.encode('latin1'))

        for fname, bname in fonts.items():
            fid = font_obj_ids[fname]
            offsets[fid] = len(pdf)
            pdf.extend(f'{fid} 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont {bname} >>\nendobj\n'.encode('latin1'))

        fonts_res = ' '.join(f'/{fname} {fid} 0 R' for fname, fid in font_obj_ids.items())
        for i in range(page_count):
            pid = page_ids[i]
            cid = content_ids[i]
            stream_data = self.pages[i]

            offsets[pid] = len(pdf)
            pdf.extend(f'''{pid} 0 obj
<< /Type /Page
   /Parent 2 0 R
   /MediaBox [0 0 {self.width:.2f} {self.height:.2f}]
   /Resources << /Font << {fonts_res} >> >>
   /Contents {cid} 0 R
>>
endobj
'''.encode('latin1'))

            offsets[cid] = len(pdf)
            pdf.extend(f'''{cid} 0 obj
<< /Length {len(stream_data)} >>
stream
'''.encode('latin1'))
            pdf.extend(stream_data)
            pdf.extend(b'\nendstream\nendobj\n')

        start_xref = len(pdf)
        pdf.extend(f'xref\n0 {total_objs}\n0000000000 65535 f \n'.encode('latin1'))
        for i in range(1, total_objs):
            pdf.extend(f'{offsets[i]:010d} 00000 n \n'.encode('latin1'))

        pdf.extend(f'''trailer
<< /Size {total_objs}
   /Root 1 0 R
>>
startxref
{start_xref}
%%EOF
'''.encode('latin1'))
        return bytes(pdf)

class PlanBuilder:
    def __init__(self, pdf):
        self.pdf = pdf
        self.primary = (0.43, 0.33, 0.67)      # Brand Lavender/Deep Purple
        self.secondary = (0.62, 0.54, 0.82)    # Soft Purple
        self.dark = (0.13, 0.12, 0.20)         # Charcoal Black
        self.gray = (0.45, 0.45, 0.52)         # Muted gray
        self.card_bg = (1.0, 1.0, 1.0)         # Pure White
        self.card_border = (0.88, 0.86, 0.93)  # Soft Purple Border
        self.accent = (0.28, 0.65, 0.55)       # Mint / Green accent
        self.badge_bg = (0.93, 0.90, 0.98)     # Soft pill bg

    def draw_header_footer(self, page_num, total_pages, title="Family Crew - Mobile App Project Plan"):
        # Top banner
        self.pdf.rect(0, 810, 595.28, 32, fill_rgb=self.primary)
        self.pdf.text(36, 822, title.upper(), font='F2', size=10, rgb=(1, 1, 1))
        self.pdf.text(480, 822, "CONFIDENTIAL", font='F2', size=9, rgb=(0.85, 0.80, 0.95))
        
        # Bottom footer
        self.pdf.line(36, 35, 559.28, 35, stroke_rgb=(0.85, 0.85, 0.88), line_width=0.7)
        self.pdf.text(36, 22, "Family Crew | Flutter Cross-Platform Architecture & UI Blueprint", font='F1', size=8, rgb=self.gray)
        self.pdf.text(500, 22, f"Page {page_num} of {total_pages}", font='F2', size=8, rgb=self.primary)

    def draw_card(self, x, y, w, h, title="", subtitle=""):
        self.pdf.rect(x, y, w, h, fill_rgb=self.card_bg, stroke_rgb=self.card_border, line_width=1)
        if title:
            self.pdf.rect(x, y + h - 28, w, 28, fill_rgb=self.badge_bg)
            self.pdf.text(x + 12, y + h - 19, title, font='F2', size=11, rgb=self.primary)
            if subtitle:
                self.pdf.text(x + w - 160, y + h - 19, subtitle, font='F3', size=9, rgb=self.gray)

    def build_page_1(self, total_pages):
        self.pdf.new_page()
        self.draw_header_footer(1, total_pages)
        
        # Title Card
        self.pdf.rect(36, 680, 523.28, 115, fill_rgb=(0.94, 0.92, 0.98), stroke_rgb=self.secondary, line_width=1.5)
        self.pdf.text(52, 762, "FAMILY CREW", font='F2', size=24, rgb=self.primary)
        self.pdf.text(52, 742, "Cross-Platform Flutter Mobile Application - Project Architecture & UI Plan", font='F2', size=12, rgb=self.dark)
        self.pdf.text(52, 724, "Derived from Initial Handwritten Notes and UI Flow Blueprint", font='F3', size=10, rgb=self.gray)
        
        # Metadata pills
        self.pdf.rect(52, 694, 90, 20, fill_rgb=self.primary)
        self.pdf.text(62, 700, "Flutter / Dart", font='F2', size=9, rgb=(1, 1, 1))
        
        self.pdf.rect(150, 694, 120, 20, fill_rgb=self.secondary)
        self.pdf.text(158, 700, "One-Time Onboard", font='F2', size=9, rgb=(1, 1, 1))
        
        self.pdf.rect(278, 694, 130, 20, fill_rgb=(0.28, 0.65, 0.55))
        self.pdf.text(286, 700, "Unlimited Cloud Vault", font='F2', size=9, rgb=(1, 1, 1))
        
        self.pdf.rect(416, 694, 125, 20, fill_rgb=(0.85, 0.45, 0.35))
        self.pdf.text(424, 700, "Interactive Family Tree", font='F2', size=9, rgb=(1, 1, 1))

        # Section 1: Executive Overview
        self.draw_card(36, 525, 523.28, 140, "1. Executive Summary & Core Objectives", "Target: Android & iOS")
        overview_lines = [
            "Family Crew is a private, family-centric mobile application built using Flutter. It is designed to preserve family memories,",
            "visualize generational lineage, and ensure no special milestone (birthdays, anniversaries) is ever missed. Unlike cluttered social",
            "networks, Family Crew provides a high-trust, ad-free private sanctuary specifically tailored for nuclear and extended families.",
            "",
            "Key Product Characteristics:",
            "- Ultra-Frictionless Onboarding: No complex password creation. One-time setup asking only Full Name and Date of Birth.",
            "- Dashboard-First Navigation: No bottom tab navigation bar cluttering the screen; all features are accessible via rich dashboard cards.",
            "- Unlimited Photo Vault Architecture: Smart client-side compression (WebP) combined with low-cost object storage (e.g. Cloudflare R2).",
            "- Automated Family Celebrations: Instant morning notifications and one-tap WhatsApp greetings with latest photo attachments."
        ]
        curr_y = 618
        for line in overview_lines:
            if line.startswith("- "):
                self.pdf.text(50, curr_y, line[:2], font='F2', size=9, rgb=self.primary)
                self.pdf.text(62, curr_y, line[2:], font='F1', size=9, rgb=self.dark)
            elif line.startswith("Key Product"):
                self.pdf.text(50, curr_y, line, font='F2', size=9, rgb=self.dark)
            else:
                self.pdf.text(50, curr_y, line, font='F1', size=9, rgb=self.dark)
            curr_y -= 13

        # Section 2: Handwritten Notes vs Technical Realization Table
        self.draw_card(36, 60, 523.28, 450, "2. Requirements Traceability Matrix (From Handwritten Notes)", "Direct Mapping")
        
        table_top = 465
        headers = [("Handwritten Requirement", 160), ("Feature Specification", 160), ("Technical Strategy", 175)]
        
        # Header row
        x_off = 48
        self.pdf.rect(46, table_top, 503, 22, fill_rgb=(0.92, 0.90, 0.96))
        for htitle, hwidth in headers:
            self.pdf.text(x_off, table_top + 7, htitle, font='F2', size=9, rgb=self.primary)
            x_off += hwidth

        rows = [
            ("Stores everyone photo", "Centralized Family Media Vault", "Client-side image compression (WebP) + Cloud Object Storage (R2/S3). Tagged by member and album."),
            ("Storage should be unlimited", "Virtually Costless Storage Strategy", "Original 6MB photos compressed to 180KB with near-lossless clarity; Cloudflare R2 has $0 egress fees."),
            ("Categorize by family", "Hierarchical Branch & Group Tagging", "Group members by Nuclear Family, Relatives, In-Laws, and Ancestors. Quick filter tabs (All, Family, Relatives)."),
            ("Add people's Birthday & notify", "Automated Birthday Alert System", "Member birthdates stored with age calculation. Daily 8:00 AM push notifications sent to all members."),
            ("WhatsApp greeting + latest photo", "One-Tap WhatsApp Group Dispatcher", "Deep link / intent sharing (whatsapp://) pre-populating personalized birthday wish and latest member photo."),
            ("Family tree screen to view/add", "Multi-Generational Interactive Tree", "Visual canvas with pan/zoom; displays grandparents, parents, siblings with photos, names, and relationships."),
            ("One-time sign up (Name + DOB)", "Frictionless First-Launch Auth", "Shared preferences persistence. Ask Name & DOB once; automatically enters Home Dashboard thereafter."),
            ("No navigation buttons on Home", "Clean Grid Dashboard Experience", "Eliminate bottom navigation bar; 2-column feature tiles + Quick View cards provide direct single-tap access.")
        ]
        
        row_y = table_top - 24
        for req, spec, tech in rows:
            self.pdf.rect(46, row_y - 20, 503, 40, fill_rgb=(0.99, 0.99, 1.0), stroke_rgb=(0.92, 0.92, 0.95), line_width=0.5)
            self.pdf.text(50, row_y + 4, req, font='F2', size=8.5, rgb=self.primary)
            self.pdf.text(210, row_y + 4, spec, font='F2', size=8.5, rgb=self.dark)
            
            # Wrap tech explanation across two lines
            words = tech.split(' ')
            line1, line2 = "", ""
            for w in words:
                if len(line1 + w) < 38:
                    line1 += w + " "
                else:
                    line2 += w + " "
            self.pdf.text(370, row_y + 8, line1.strip(), font='F1', size=8, rgb=self.gray)
            if line2:
                self.pdf.text(370, row_y - 3, line2.strip(), font='F1', size=8, rgb=self.gray)
                
            row_y -= 44

    def build_page_2(self, total_pages):
        self.pdf.new_page()
        self.draw_header_footer(2, total_pages)
        
        # Section Header
        self.draw_card(36, 735, 523.28, 55, "3. UI/UX Screen Architecture (Matching Provided UI Flow)", "8 Core Screens")
        self.pdf.text(50, 750, "The application interface adheres strictly to a modern pastel lavender/purple palette with rounded cards,", font='F1', size=9, rgb=self.dark)
        self.pdf.text(50, 738, "clean typography, and intuitive single-tap navigation directly from the Home Dashboard.", font='F1', size=9, rgb=self.dark)

        # Screen grid: 4 cards per page
        screens = [
            ("Screen 1: Splash & Brand Launch", "Auto-Authentication Gate", [
                "• Visuals: Central illustrated family tree icon, 'Family Crew' branding, and loading progress indicator.",
                "• Logic: Inspects local persistent storage on startup (SharedPreferences).",
                "• Routing Rule: If profile is registered -> Jump directly to Home Dashboard.",
                "• If first-time user -> Smoothly animate to One-Time Onboarding Screen."
            ]),
            ("Screen 2: One-Time Onboarding (Sign Up)", "Frictionless Single Setup", [
                "• Requirement: User creates profile only once; no email confirmation or password barrier.",
                "• Inputs: Full Name (person icon), Date of Birth with interactive date picker (calendar icon).",
                "• Action: 'Register' purple gradient CTA button.",
                "• Logic: Saves profile locally/in cloud, registers current device token, transitions to Home."
            ]),
            ("Screen 3: Home / Dashboard", "Central Command (No Bottom Bar)", [
                "• Top App Bar: Hamburger menu icon, user avatar, 'Hello, {Name} 👋' subtitle.",
                "• 2x3 Action Grid: My Family, Calendar, Special Days, Family Tree, Contacts, Photo Vault.",
                "• Quick View Carousel: '5 Family Members >', '2 Upcoming Events >'.",
                "• Design Note: Pure fullscreen dashboard without bottom navigation bar clutter."
            ]),
            ("Screen 4: My Family (List View)", "Categorized Member Directory", [
                "• Header: Back navigation arrow, 'My Family' title, '+' floating add button.",
                "• Filter Tabs: 'All', 'Family', 'Relatives', 'Others' horizontal pills.",
                "• Member Card: Circular photo avatar, Name, Relationship title (Father, Sister, etc.).",
                "• Quick Actions: Direct phone dialer icon, WhatsApp launcher, tap to view personal gallery."
            ])
        ]
        
        sy = 580
        for title, subtitle, points in screens:
            self.draw_card(36, sy, 523.28, 140, title, subtitle)
            py = sy + 90
            for pt in points:
                if pt.startswith("• "):
                    colon_idx = pt.find(":")
                    if colon_idx != -1:
                        prefix = pt[:colon_idx+1]
                        rest = pt[colon_idx+1:]
                        self.pdf.text(52, py, prefix, font='F2', size=9, rgb=self.primary)
                        self.pdf.text(52 + len(prefix)*5.2, py, rest, font='F1', size=9, rgb=self.dark)
                    else:
                        self.pdf.text(52, py, pt, font='F1', size=9, rgb=self.dark)
                else:
                    self.pdf.text(52, py, pt, font='F1', size=9, rgb=self.dark)
                py -= 18
            sy -= 155

    def build_page_3(self, total_pages):
        self.pdf.new_page()
        self.draw_header_footer(3, total_pages)
        
        # Continuation of Screens
        self.draw_card(36, 735, 523.28, 55, "3. UI/UX Screen Architecture (Continued)", "Screens 5 through 8")
        self.pdf.text(50, 750, "Detailed interaction blueprints for Calendar, Special Occasions, Family Tree, and Photo Vault.", font='F1', size=9, rgb=self.dark)
        self.pdf.text(50, 738, "All screens include standard back navigation returning immediately to the Home Dashboard.", font='F1', size=9, rgb=self.dark)

        screens_pt2 = [
            ("Screen 5: Interactive Calendar", "Monthly Overview & Milestones", [
                "• Header: Month selector (< November 2026 >) with forward/backward month navigation.",
                "• Monthly Grid: Days of week (Mon-Sun), date cells with purple indicators for today.",
                "• Event Markers: Purple dot badges on dates having birthdays or anniversaries.",
                "• Upcoming Events: Card feed below grid with milestone tags ('Amma's Birthday - Nov 12')."
            ]),
            ("Screen 6: Special Days & Celebrations", "Occasion Tracker & WhatsApp Launcher", [
                "• Categorized Cards: 'Birthdays (3 members)', 'Anniversaries (1 event)', 'Other Occasions (2)'.",
                "• Celebratory Art: Pastel gift box banner with celebration confetti illustrations.",
                "• One-Tap Greeting: Green WhatsApp button next to each birthday item.",
                "• Pre-Composed Payload: Sends greeting message + latest member photo to WhatsApp."
            ]),
            ("Screen 7: Interactive Family Tree", "Multi-Generational Hierarchy", [
                "• Visual Graph: Multi-tier organizational tree supporting zoom, pinch, and free pan.",
                "• Generational Layers: Grandparents (Top) -> Parents (Middle) -> Siblings/Children (Bottom).",
                "• Node Design: Rounded lavender card with avatar image, bold name, and relationship badge.",
                "• Interactivity: Tap node to view profile/photos; tap '+' to append child, parent, or spouse."
            ]),
            ("Screen 8: Photo Vault & Personal Gallery", "Unlimited Memory Archive", [
                "• Vault Grid: High-performance staggered photo grid categorized by family member.",
                "• Storage Status: Unlimited tier cloud sync indicator with client-side WebP compression stats.",
                "• Photo Actions: Fullscreen preview, zoom, download, share to WhatsApp, and set as latest profile photo.",
                "• Upload Modal: Camera/Gallery picker with automated multi-resolution thumbnail generation."
            ])
        ]
        
        sy = 580
        for title, subtitle, points in screens_pt2:
            self.draw_card(36, sy, 523.28, 140, title, subtitle)
            py = sy + 90
            for pt in points:
                if pt.startswith("• "):
                    colon_idx = pt.find(":")
                    if colon_idx != -1:
                        prefix = pt[:colon_idx+1]
                        rest = pt[colon_idx+1:]
                        self.pdf.text(52, py, prefix, font='F2', size=9, rgb=self.primary)
                        self.pdf.text(52 + len(prefix)*5.2, py, rest, font='F1', size=9, rgb=self.dark)
                    else:
                        self.pdf.text(52, py, pt, font='F1', size=9, rgb=self.dark)
                else:
                    self.pdf.text(52, py, pt, font='F1', size=9, rgb=self.dark)
                py -= 18
            sy -= 155

    def build_page_4(self, total_pages):
        self.pdf.new_page()
        self.draw_header_footer(4, total_pages)
        
        # Section 4: Unlimited Storage Architecture
        self.draw_card(36, 575, 523.28, 220, "4. The 'Unlimited' Storage Architecture Solution", "Zero-Egress Strategy")
        
        storage_points = [
            ("The Challenge:", "Smartphones capture 12-48 megapixel photos (4MB to 12MB each). Without compression, a family of 10"),
            ("", "uploading 1,000 photos per year consumes ~100GB, leading to prohibitive cloud hosting bills."),
            ("The Solution (3-Pillar Strategy):", ""),
            ("1. Client-Side WebP Compression:", "Using Flutter's flutter_image_compress before upload. Reduces 8MB JPEG to 200KB WebP"),
            ("", "with 96% perceptual quality retention. 10,000 photos consume only ~2 GB!"),
            ("2. Cloudflare R2 Object Storage:", "Unlike AWS S3 or Google Cloud Storage, Cloudflare R2 charges $0.00 for data egress (download)"),
            ("", "and $0.015 per GB/month. 100,000 family photos costs less than $0.50/month!"),
            ("3. Multi-Tier Resolution Pipeline:", "Stores 3 variants per photo: Thumbnail (150x150, 15KB) for Family Tree nodes,"),
            ("", "Medium (800x800, 75KB) for Gallery feeds, and Full (1600x1600, 250KB) for zoomable viewing.")
        ]
        
        sy = 750
        for title, desc in storage_points:
            if title:
                self.pdf.text(52, sy, title, font='F2', size=9, rgb=self.primary)
                if desc:
                    self.pdf.text(180, sy, desc, font='F1', size=8.5, rgb=self.dark)
            else:
                self.pdf.text(180, sy, desc, font='F1', size=8.5, rgb=self.dark)
            sy -= 16

        # Section 5: Data Models & Schema
        self.draw_card(36, 60, 523.28, 495, "5. Database Schema & Relational Blueprint", "Firestore / Supabase")
        
        schema_y = 515
        schemas = [
            ("UserModel (Current App Owner)", [
                "id: String (UUID)",
                "fullName: String ('Vrishitha')",
                "dateOfBirth: DateTime (1998-05-14)",
                "avatarUrl: String?",
                "role: String ('Sister / Daughter')",
                "familyId: String (Links to family crew)",
                "fcmToken: String (For push notifications)",
                "registeredAt: DateTime"
            ]),
            ("FamilyMemberModel", [
                "id: String (UUID)",
                "fullName: String ('Abdul Kareem')",
                "relationship: String ('Father')",
                "category: Enum [Family, Relatives, Others]",
                "dateOfBirth: DateTime (1968-11-25)",
                "phoneNumber: String?",
                "avatarUrl: String",
                "parentIds: List<String> (For family tree)",
                "spouseId: String?",
                "generationLevel: Int (-1=G-Parent, 0=Parent, 1=Self)"
            ]),
            ("EventModel (Birthdays & Anniversaries)", [
                "id: String (UUID)",
                "memberId: String",
                "eventType: Enum [Birthday, Anniversary, Other]",
                "title: String ('Amma's Birthday')",
                "eventDate: DateTime",
                "isRecurringAnnually: Boolean = True",
                "notificationSentThisYear: Boolean = False",
                "customGreetingNote: String?"
            ]),
            ("PhotoVaultModel", [
                "id: String (UUID)",
                "uploaderMemberId: String",
                "taggedMemberIds: List<String>",
                "albumCategory: String ('Family Trip 2026')",
                "thumbnailUrl: String",
                "fullSizeUrl: String",
                "isLatestProfilePhoto: Boolean = False",
                "uploadedAt: DateTime"
            ])
        ]
        
        # 2x2 grid for schema boxes
        grid_positions = [
            (50, 310, 240, 200),
            (305, 310, 240, 200),
            (50, 80, 240, 210),
            (305, 80, 240, 210)
        ]
        
        for (mtitle, fields), (gx, gy, gw, gh) in zip(schemas, grid_positions):
            self.pdf.rect(gx, gy, gw, gh, fill_rgb=(0.98, 0.97, 1.0), stroke_rgb=self.secondary, line_width=0.8)
            self.pdf.rect(gx, gy + gh - 22, gw, 22, fill_rgb=self.primary)
            self.pdf.text(gx + 8, gy + gh - 15, mtitle, font='F2', size=9, rgb=(1, 1, 1))
            
            fy = gy + gh - 38
            for f in fields:
                parts = f.split(':')
                fname = parts[0]
                ftype = ':'.join(parts[1:])
                self.pdf.text(gx + 8, fy, fname + ":", font='F2', size=8, rgb=self.primary)
                self.pdf.text(gx + 12 + len(fname)*4.8, fy, ftype, font='F4', size=7.5, rgb=self.dark)
                fy -= 19

    def build_page_5(self, total_pages):
        self.pdf.new_page()
        self.draw_header_footer(5, total_pages)
        
        # Section 6: Notification & WhatsApp Dispatch Engine
        self.draw_card(36, 520, 523.28, 275, "6. Birthday Notification & WhatsApp Automation Pipeline", "Extra Feature Blueprint")
        
        pipeline_items = [
            ("Scheduled Daily Engine (Morning Cron):", [
                "• A lightweight cloud scheduled trigger (Firebase Cloud Functions / Cloudflare Worker) runs daily at 08:00 AM local time.",
                "• Queries Firestore for all members where month(dob) == current_month and day(dob) == current_day.",
                "• Fires Firebase Cloud Messaging (FCM) high-priority push notifications to all crew devices.",
                "• Device notification displays: '🎂 Today is Amma's Birthday! Open Family Crew to send love.'"
            ]),
            ("WhatsApp Group Sharing Options:", [
                "• Approach A (Native Deep Link - Recommended for Phase 1):",
                "  Tapping the WhatsApp button uses Flutter's 'url_launcher' & 'share_plus' packages.",
                "  Pre-fills greeting text: 'Wishing you a very Happy Birthday! 🎉🎂 Much love from the Family Crew!'",
                "  Attaches the member's latest photo directly to the WhatsApp chat/family group sheet.",
                "• Approach B (Automated WhatsApp Cloud API Bot - Phase 2):",
                "  A backend bot automatically posts the message and photo into the Family WhatsApp group via official API."
            ])
        ]
        
        sy = 750
        for title, points in pipeline_items:
            self.pdf.text(52, sy, title, font='F2', size=9.5, rgb=self.primary)
            sy -= 16
            for pt in points:
                self.pdf.text(56, sy, pt, font='F1', size=8.5, rgb=self.dark)
                sy -= 14
            sy -= 8

        # Section 7: Implementation Roadmap
        self.draw_card(36, 60, 523.28, 440, "7. Step-by-Step Implementation Roadmap", "Frontend First -> Backend Second")
        
        phases = [
            ("PHASE 1: FRONTEND UI & LOGIC CONNECTION (Current Stage)", [
                "• Initialize Flutter workspace with clean feature-first architecture (presentation, domain, data).",
                "• Build Splash Screen with local auth gate checking persistent onboarding state.",
                "• Build One-Time Sign Up page (Full Name, Date of Birth picker, avatar chooser, register CTA).",
                "• Build Clean Home Dashboard with 2-column feature tiles (No bottom nav bar per instruction).",
                "• Build My Family Screen with filter tabs (All, Family, Relatives, Others) and member cards.",
                "• Build Interactive Calendar Screen with milestone indicators and upcoming events list.",
                "• Build Special Days Screen with Birthday / Anniversary breakdown and WhatsApp share action.",
                "• Build Interactive Family Tree Screen with generational nodes, pan/zoom canvas, and add member modal.",
                "• Verify responsive layout across mobile screen dimensions and tablet displays."
            ]),
            ("PHASE 2: LOCAL PERSISTENCE & MOCK STATE", [
                "• Store user profile and family tree node state locally using SharedPreferences & Hive.",
                "• Provide sample pre-populated family data (Abdul Kareem, Asma, Rashid, Amina, Ibrahim) for instant preview.",
                "• Allow adding, editing, and deleting family members in real-time."
            ]),
            ("PHASE 3: BACKEND & CLOUD STORAGE", [
                "• Connect Firebase Auth / Supabase for multi-device sync across family members.",
                "• Set up Cloudflare R2 / Firebase Storage for unlimited photo vault.",
                "• Configure Cloud Functions for automated morning birthday notifications."
            ])
        ]
        
        ry = 455
        for ptitle, ptasks in phases:
            self.pdf.rect(48, ry - 14, 499, 18, fill_rgb=self.badge_bg)
            self.pdf.text(54, ry - 9, ptitle, font='F2', size=8.5, rgb=self.primary)
            ry -= 26
            for t in ptasks:
                self.pdf.text(56, ry, t, font='F1', size=8, rgb=self.dark)
                ry -= 13
            ry -= 10

    def build_page_6(self, total_pages):
        self.pdf.new_page()
        self.draw_header_footer(6, total_pages)
        
        # Section 8: Discussion Prompts for ChatGPT
        self.draw_card(36, 60, 523.28, 735, "8. Ready-To-Use ChatGPT Prompts for Brainstorming & Feedback", "Copy & Paste into GPT")
        
        intro_text = [
            "You can copy and paste any of the structured prompts below into ChatGPT to brainstorm further features,",
            "explore technical alternatives, refine family tree edge cases, or design additional monetization/privacy models."
        ]
        iy = 750
        for l in intro_text:
            self.pdf.text(52, iy, l, font='F1', size=9, rgb=self.dark)
            iy -= 14

        prompts = [
            ("PROMPT 1: Brainstorming Family Tree Complexity & Edge Cases", [
                "\"I am building a Flutter mobile app called 'Family Crew'. It features an interactive family tree screen.",
                "How should I structure the graph layout algorithm and database relationships to handle real-world family",
                "structures, such as: 1) Divorced and remarried parents with half-siblings, 2) Adopted children, 3) Multiple",
                "generations spanning 4+ tiers (great-grandparents down to grandchildren)? Please provide recommended Flutter",
                "packages (e.g. graphview) and data structure examples in Dart.\""
            ]),
            ("PROMPT 2: Unlimited Storage & Cost Optimization Deep-Dive", [
                "\"In my Family Crew app, my requirement is 'The storage should be like unlimited' for family photos.",
                "Compare the pros, cons, and 3-year cost projections for a family of 15 members uploading ~3,000 photos/year",
                "between: A) Cloudflare R2 + WebP compression, B) Google Drive API with user's personal Google Drive OAuth,",
                "C) Supabase Storage, and D) Self-hosted MinIO / Nextcloud. Which provides the best balance of simplicity and cost?\""
            ]),
            ("PROMPT 3: Automated WhatsApp Family Group Messaging", [
                "\"We want an extra feature where on a family member's birthday, the app automatically (or with a single tap)",
                "sends a birthday wish and their latest photo to the family WhatsApp group. Explain the exact differences in",
                "implementation, cost, and user friction between: 1) WhatsApp URL intent (whatsapp://send) on the device,",
                "2) Meta WhatsApp Cloud Business API with a registered bot, and 3) Twilio WhatsApp API. Which do you recommend?\""
            ]),
            ("PROMPT 4: Gamification & Engagement Ideas for Family Members", [
                "\"What are 5 creative features I can add to Family Crew to keep older generations (grandparents) and younger",
                "generations (kids/teens) engaged with the app weekly? Examples: 'Memory Lane on this day', 'Family Trivia Quiz',",
                "or 'Voice Note Story Archive' attached to old photos. How should these be integrated into the dashboard?\""
            ])
        ]
        
        py = 700
        for ptitle, pbody in prompts:
            self.pdf.rect(48, py - 18, 499, 20, fill_rgb=(0.93, 0.90, 0.97))
            self.pdf.text(54, py - 13, ptitle, font='F2', size=9, rgb=self.primary)
            py -= 32
            for line in pbody:
                self.pdf.text(54, py, line, font='F4', size=7.8, rgb=self.dark)
                py -= 13
            py -= 14

def main():
    pdf = CanvasPDF()
    builder = PlanBuilder(pdf)
    total_pages = 6
    builder.build_page_1(total_pages)
    builder.build_page_2(total_pages)
    builder.build_page_3(total_pages)
    builder.build_page_4(total_pages)
    builder.build_page_5(total_pages)
    builder.build_page_6(total_pages)
    
    output_path = r"c:\Users\Shahi\Desktop\family crew\Family_Crew_App_Plan.pdf"
    data = pdf.compile()
    with open(output_path, "wb") as f:
        f.write(data)
    print(f"Success! Generated {output_path} ({len(data)} bytes, {total_pages} pages)")

if __name__ == "__main__":
    main()

