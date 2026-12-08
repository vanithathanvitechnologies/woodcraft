# WoodCraft / Suresh Timbers — App Workflow விவரங்கள் & Screen Recordings (தமிழில்)

Owner, Sales, Production, Customer ஆகிய நான்கு app-களின் முழு **Screen Recording வீடியோக்களும்**, ஒவ்வொரு screen-இன் **step-by-step workflow விவரங்களும்** இங்கே கொடுக்கப்பட்டுள்ளன.
App-இல் தெரியும் button / label பெயர்கள் அப்படியே **English-இல்** கொடுக்கப்பட்டுள்ளன, அதனால் app-ஐத் திறந்து எளிதாகப் பொருத்திப் பார்க்கலாம்.

## 🎥 Client Demo Player & Screen Recording வீடியோக்கள் (`docs/recordings/`)

> **Client-க்கு நேரடியாகக் காட்ட (Recommended):** [WoodCraft_Client_Demo_Tamil.html](./WoodCraft_Client_Demo_Tamil.html) கோப்பை Chrome / Edge-இல் திறக்கவும் — நான்கு app வீடியோக்களும் வலதுபுறம் **ஒவ்வொரு screen-இன் தமிழ் workflow விளக்கத்துடன்** தானாக sync ஆகி ஓடும்!

| App / Role | வீடியோ கோப்பு | தமிழ் Subtitles | உள்ளடக்கம் |
|---|---|---|---|
| 👑 **Owner App** | [01_owner_app_walkthrough.mp4](./recordings/01_owner_app_walkthrough.mp4) | [01_owner_app_walkthrough.srt](./recordings/01_owner_app_walkthrough.srt) | Dashboard KPIs, Order Detail & PDF, Orders, Live Track, Reports, Roles, Notifications |
| 💼 **Sales Team App** | [02_sales_app_walkthrough.mp4](./recordings/02_sales_app_walkthrough.mp4) | [02_sales_app_walkthrough.srt](./recordings/02_sales_app_walkthrough.srt) | Design Catalog, AI Design Combiner (4 Steps), Orders & Set Process Dates, PDF, Track, Notifications |
| 🔨 **Production Team App** | [03_production_app_walkthrough.mp4](./recordings/03_production_app_walkthrough.mp4) | [03_production_app_walkthrough.srt](./recordings/03_production_app_walkthrough.srt) | Workshop Job Queue (New / In Progress / Red Alert / Completed), Job Detail (31-Process Table, Specs, Photos), QR Lookup, Notifications |
| 🏠 **Customer App** | [04_customer_app_walkthrough.mp4](./recordings/04_customer_app_walkthrough.mp4) | [04_customer_app_walkthrough.srt](./recordings/04_customer_app_walkthrough.srt) | Customer Dashboard, Live Order Tracking (Finalized Door, 31-Process Timeline, Specs, Photos), Royal Creations & Certifications |

---

## 0. பொதுவான தகவல்கள்

| விஷயம் | விவரம் |
|---|---|
| Apps | **Admin Panel** (Web — Admin / Owner), **staff_app** (Owner, Sales, Production — ஒரே app, login role-ஐப் பொறுத்து screen மாறும்), **customer_app** (Suresh Timbers) |
| API | `https://ttbilling.in/woodcraft/api` |
| Order எண் format | `SUW-YYYY-NNNN` (உதா: `SUW-2026-0001`) — ஒவ்வொரு வருடமும் 0001-இல் இருந்து மீண்டும் தொடங்கும் |
| Priority | Normal / High / Urgent |
| Staff login | Email + Password (OTP கிடையாது) |
| Customer login | Mobile number + OTP |
| Demo staff logins | `owner@wooden.com`, `sales@wooden.com`, `production@wooden.com`, `admin@wooden.com` (password: `php_api/seed.php`-இல் பார்க்கவும்) |
| Demo customer | Mobile `76039 70435` |

### 8 Production Stages
1. Pending / New Job
2. Timber Cutting (Planning Scheduled)
3. Frame Fabrication
4. Carving / CNC Work
5. Door Assembly
6. Sanding & Polishing
7. Quality Check
8. Completed / Ready for Delivery

### 36-வரி Process Sheet (உண்மையான தினசரி tracking)
- **வரி 1–5** — தானாக நிரப்பப்படும் header-கள்: Job ID, Order Date, Customer Name, Production Manager, Delivery Date.
- **வரி 6–36** — 31 process-கள்:
  - Design Confirmation
  - Raw Material Collection / Received
  - Seasoning (3 stage)
  - Natural Seasoning (2)
  - Plaining (2)
  - Wood on Wheels (Loading + 2)
  - Carpenter (2)
  - CNC (2)
  - Hand Carving (2)
  - Grill (2)
  - Finishing (Emery, Primer, Sealer, Matte, Glossy)
  - Finishing Dry
  - Quality Checking
  - Loading
  - Lorry Transport
  - **Delivery Date in Showroom**
- ஒவ்வொரு process-க்கும் இரண்டு தேதிகள் உண்டு:
  - **Planning Date** — Sales நிர்ணயிக்கும் target தேதி.
  - **Actual Date** — Production "Done" செய்த தேதி.
- **Stage தானாக மாறும் விதம்:**
  - எந்தத் தேதியும் இல்லை → Stage 1.
  - Planning தேதிகள் மட்டும் set ஆகியிருந்தால் → Stage 2.
  - Done ஆகும் process-களின் எண்ணிக்கைக்கு ஏற்ப → Stage 2 முதல் 7 வரை.
  - வரி 36 Done ஆனால் → **Stage 8 = Completed**.

### 🔴 RED ALERT விதி
- ஒரு process-இன் Planning தேதி இன்று அல்லது அதற்கு முன் இருந்து, **இரவு 9:00 மணிக்குள் Done செய்யப்படவில்லை** என்றால் RED ALERT வரும்.
- Production அந்த process-ஐ **Done** செய்யும் வரை இந்த alert Owner, Sales, Production மூன்று app-களிலும் இருக்கும்.
- **Delivery alert-கள்:**
  - Delivery-க்கு 2 நாள் முன்பு → "2-Day Alert".
  - Delivery தேதி வந்தும் முடியவில்லை என்றால் → "Delivery Date Reached".

---

## 1A. 🖥️ ADMIN PANEL (Web Portal — Admin & Owner)

Admin Panel என்பது முழு WoodCraft அமைப்பின் **கட்டுப்பாட்டு மையம் (Control Center)** ஆகும். Staff App-இல் இல்லாத **Design Catalog Upload, Wooden Categories, Pricing Settings (CFT & Estimate Calculator), மற்றும் CSV Report Export** ஆகியவை அனைத்தும் இங்கேதான் செய்யப்படும்.

### Login — Step by step
1. Browser-இல் Admin Panel URL-ஐத் திறக்கவும்.
2. **"Admin / Owner Email"** (`admin@wooden.com` அல்லது `owner@wooden.com`) மற்றும் **"Password"** உள்ளிட்டு **"Login to WoodCraft Admin"** அழுத்தவும்.
   - Sales / Production கணக்குகளுக்கு இங்கே அனுமதி இல்லை ("Admin Panel access is restricted to Admin and Owner accounts.").
3. இடதுபுறம் **8 Sidebar Menu-கள்** இருக்கும்:

| # | Menu பெயர் | முக்கியப் பணி |
|---|---|---|
| 1 | 📊 **Dashboard & Reports** | KPIs, Stage/Wood Drill-down Charts, Sales Team Activity, **Export CSV Report** |
| 2 | 🪵 **Wooden Categories** | Door, Wood Frames, Hard Wood போன்ற category-களை உருவாக்கம் / திருத்தம் |
| 3 | 🖼️ **Design Catalog** | புதிய Reference Design படங்களை Upload & Trending செட் செய்தல் |
| 4 | 👥 **Customers** | அனைத்து Customer பட்டியல் & புதிய Customer சேர்த்தல் |
| 5 | 🚪 **Orders & Tracking** | Order விவரம், **Price & Estimate Calculator (CFT)**, Production Re-assignment, 31-Process Schedule |
| 6 | ⚙️ **Pricing Settings** | Wood CFT Rates, Carving/Polish/Labour Charges, Cutlist Templates & Terms |
| 7 | 🔔 **Notifications** | 9 PM RED ALERT, 2-Day Pre-Delivery Alert, Delivery Reached Alert |
| 8 | 🔐 **Staff & Role Access** | Admin / Owner / Sales / Production login-களை உருவாக்கம், Edit, Password Reset, Active/Inactive, Delete |

### Admin Panel — ஒவ்வொரு Screen-இன் Step-by-Step Workflow

1. **📊 Dashboard & Reports**
   - மேலே 4 KPI card-கள்: **Total Customers** (+ Active Staff), **Pending Orders** (+ Due within 2 days), **Delivery Reached (Incomplete)** (+ Workshop Blockers), **Completed / Ready**.
   - **Orders by Production Stage** மற்றும் **Orders by Wood Species** bar chart-கள் — எந்த bar-ஐக் கிளிக் செய்தாலும் அந்த order-களின் முழுப் பட்டியல் modal-இல் திறக்கும்.
   - **Woodwork Categories** மற்றும் **Sales Team Activity** அட்டவணைகள் — ஒவ்வொரு Salesperson-உம் எத்தனை order போட்டார், எத்தனை முடிந்தது என்று பார்க்கலாம்.
   - **"Export CSV Report"** அழுத்தினால் `woodcraft-orders-report.csv` கோப்பு உடனடியாக download ஆகும்.

2. **🪵 Wooden Categories**
   - **Create / Edit / Sort Order / Active-Inactive / Delete** செய்யலாம்.
   - இங்கே சேர்க்கும் category-கள் Sales App-இன் **Design Catalog** மற்றும் **AI Design Combiner**-இல் தானாகத் தோன்றும்.

3. **🖼️ Design Catalog (Reference Design Upload)**
   - **"Upload Design"** அழுத்தி புதிய கதவு / frame படத்தை upload செய்யவும்.
   - Title, Category, Wood Species (Burma Teak, Ghana Teak…), Carving Style, Tags, Description மற்றும் **Trending** badge தேர்வு செய்து சேமிக்கவும்.
   - இந்தப் படங்கள்தான் Sales App-இன் **Design Catalog** மற்றும் **AI Mix**-இல் reference-ஆகக் கிடைக்கும்.

4. **👥 Customers Directory**
   - Sales Team order போடும்போது சேர்ந்த எல்லா Customer-களும் (Name, Mobile OTP Badge, Delivery Address, Order Count) இங்கே பட்டியலிடப்படுவார்கள்.
   - தேவைப்பட்டால் **"+ Add Customer"** மூலம் நேரடியாகவும் சேர்க்கலாம் — அந்த mobile number உடனே Customer App OTP login-க்குத் தயாராகிவிடும்.

5. **🚪 Orders & Tracking + Price & Estimate Calculator**
   - Stage (1–8), Status (**All / Pending / Delivery Reached**), Search மூலம் எந்த order-ஐயும் கண்டுபிடிக்கலாம்.
   - ஒரு order-ஐத் திறந்தால் 3 முக்கியப் பகுதிகள் கிடைக்கும்:
     - **Price & Estimate Calculation**: Wood CFT கணக்கீடு, Plank tier rates, Carving / Polish / Pillars / Labour கட்டணங்கள், மொத்த விலை & Advance கணக்கிட்டு quotation/estimate தயாரிக்கலாம்.
     - **Order Specs & Production Assignment**: எந்த **Production Team Member** மற்றும் **Production Place**-க்கு order assign ஆக வேண்டும் என்பதை இங்கிருந்தும் மாற்றலாம்.
     - **31-Process Schedule**: Planned & Actual தேதிகளின் முழு நிலையைப் பார்க்கலாம்.

6. **⚙️ Pricing Settings**
   - 4 tab-கள்: **Wood Rates** (Regular / Plank Std / Heavy / Jumbo CFT விலை), **Charge Presets** (Carving, Polish, Pillars, Labour), **Cutlist Templates**, மற்றும் **Terms**.
   - இங்கே அமைக்கும் விலைகள்தான் Orders & Tracking-இல் உள்ள **Price & Estimate Calculator**-இல் தானாகப் பயன்படும்.

7. **🔔 Notifications**
   - Sidebar-இல் படிக்காத notification எண்ணிக்கை (45 வினாடிக்கு ஒருமுறை) auto-refresh ஆகும்.
   - Active RED ALERT (>9 PM), Unread, Delivery Reached, Due Within 2 Days என 4 KPI-களும், **"Mark All Read"** வசதியும் உண்டு.

8. **🔐 Staff & Role Access Management**
   - **"+ Create Staff Access"** மூலம் Admin, Owner, Sales Team, Production Team login உருவாக்கலாம்.
   - ஏற்கனவே உள்ள staff-க்கு **Edit / Password Reset / Active-Inactive Toggle / Delete** அனைத்தும் செய்யலாம்.

---

## 1B. Staff App — Splash & Login (Owner / Sales / Production அனைவருக்கும்)

1. App-ஐத் திறந்ததும் **Splash screen** வரும்: "WoodCraft — CUSTOMISER • BUSINESS PORTAL — Loading workspace..." (சுமார் 2.5 வினாடி).
2. ஏற்கனவே login செய்திருந்தால், உங்கள் role-க்கான Home screen-க்கு நேரடியாகச் செல்லும்.
3. இல்லையென்றால் **Login screen** வரும்:
   - மேலே **Owner / Sales Team / Production Team** என மூன்று role button-கள் இருக்கும். இவை தோற்றத்திற்கு மட்டுமே; உண்மையான role server கணக்கிலிருந்து எடுக்கப்படும்.
   - **"Email / Staff ID"**, **"Password"** இரண்டையும் உள்ளிட்டு **"Login"** அழுத்தவும்.
   - பிழை வந்தால் இந்தச் செய்திகளில் ஒன்று தெரியும்: "Invalid email or password" / "Account is deactivated. Contact Admin."
4. Login ஆனதும் role-க்கு ஏற்ப screen திறக்கும்:
   - Owner / Admin → **Owner Home**
   - Sales → **Sales Home**
   - Production → **Workshop Job Queue**
5. எல்லா Home screen-களிலும் மேலே இரண்டு icon-கள் இருக்கும்:
   - 🔔 **Notification bell** — படிக்காதவற்றின் எண்ணிக்கை badge-ஆகத் தெரியும்; ஒவ்வொரு 30 வினாடிக்கும் refresh ஆகும்.
   - **Logout** icon.

---

## 2. 👑 OWNER App

Owner-க்குக் கீழே **5 tab-கள்** உண்டு:

| Tab | Screen தலைப்பு | பயன் |
|---|---|---|
| Dashboard | Welcome, Owner | KPI-கள், alert-கள், pending orders |
| Orders | Orders | எல்லா order-களையும் search / filter செய்ய |
| Track | Production Tracking | Live production நிலை |
| Reports | Reports & History | Stage / Wood வாரியான report |
| Roles | Role Management | Staff login உருவாக்கம் / நிறுத்தம் |

**மேலே தெரியும் Banner-கள்:**
- 🔴 **"RED ALERT: N process(es) across M order(s) missed 9:00 PM deadline!"** → **View ->** அழுத்தினால் Red Alert order-கள் திறக்கும்.
- 🟠 **"N new delivery alert(s)…"** → **View ->** அழுத்தினால் Notifications திறக்கும்.

### 2.1 Dashboard — Step by step
1. **Alert card**: "N Incomplete Order(s) Reached Delivery Date" அல்லது "N Order(s) Due Within 2 Days" → **View** அழுத்தவும்.
2. **4 KPI card-கள்** உண்டு. ஒவ்வொன்றையும் தொட்டால் அந்த filter-உடன் Orders tab திறக்கும்:
   - **Pending Orders**
   - **Delivery Reached**
   - **Completed**
   - **Total Orders**
3. **"Delivery Date Reached (Not Completed)"** பட்டியல் — தாமதமான order-கள் இங்கே வரும்.
4. **"Pending Orders"** பட்டியல் — ஒவ்வொரு card-இலும் இவை தெரியும்:
   - Job ID, RED ALERT எண்ணிக்கை, "Overdue Xd"
   - "Steps x/31 • stage"
   - Order Date, Delivery, Last Progress
5. ஏதாவது order card-ஐத் தொட்டால் **Order detail sheet** திறக்கும்:
   - AI design படம், customer விவரம், specs
   - 🔴 RED ALERT பெட்டி — எந்த process-கள் 9 PM-ஐத் தவறவிட்டன என்பது
   - "WORKSHOP BLOCKER" (பிரச்சனை இருந்தால் மட்டும்)
   - **Production Assignment & Place** — எந்த member-க்கு assign ஆனது, எந்த இடம்
   - **PDF Print**: **Customer Copy** / **Workshop Sheet**
   - **"View Full Process Dates & Alerts"** — 31 process-களையும் பார்க்கலாம் (திருத்த முடியாது, read-only)

### 2.2 Orders tab
1. **Search** பெட்டியில் Job ID, customer பெயர், mobile, place எதை வைத்தும் தேடலாம்.
2. **Filter chip-கள்**: All Orders / Red Alert / Pending / Delivery Reached / Completed.
3. Card-இல் இவை தெரியும்:
   - "Due Today / Overdue Xd / Due in Xd"
   - "Prod: <member>"
   - "Dates Set: n/31"
4. Card-ஐத் தொட்டால் இவை கிடைக்கும்:
   - **"View Process Dates & Alerts"** (Owner-க்கு read-only)
   - **Customer Copy / Workshop Sheet** PDF
   - Order இன்னும் அனுப்பப்படாவிட்டால் **"Send to Production Team"**

### 2.3 Track tab (Production Tracking)
1. **Filter-கள்**: Red Alert / Pending / Delivery Reached / Blockers.
2. ஒவ்வொரு job-க்கும் "Process x/31 • stage" மற்றும் % progress bar தெரியும்.
3. **"Notify Customer"** அழுத்தினால் WhatsApp திறக்கும். அதில் "Hello <name>, update on your Wooden Door order (SUW-…): Current Stage is …, Expected Delivery: …" என்ற செய்தி தயாராக இருக்கும்.
4. Card-ஐத் தொட்டால் இவை தெரியும்:
   - Latest Production Status
   - **Timestamped Updates** (stage history)
   - **Workshop Progress Photos**

### 2.4 Reports tab
1. **KPI-கள்**: Total / Pending / Delivery Reached / Completed.
2. **"Orders by Production Stage"** — ஒவ்வொரு stage-இலும் எத்தனை order. தொட்டால் அந்த order-களின் பட்டியல், பிறகு PDF எடுக்கலாம்.
3. **"Orders by Wood Species"** — எந்த மரத்தில் எத்தனை order (pending / completed).

> குறிப்பு: CSV export staff app-இல் இல்லை. அது React **Admin Panel**-இல் மட்டுமே உள்ளது.

### 2.5 Roles tab (Staff மேலாண்மை)
1. எல்லா Sales / Production staff-ம் பட்டியலிடப்படுவார்கள் (Owner தவிர).
2. **Switch** மூலம் ஒருவரை Active / Inactive ஆக்கலாம். Inactive ஆனவர் login செய்ய முடியாது.
3. **புதிய staff சேர்க்க:**
   1. **"Add Staff"** அழுத்தவும் → "Create Staff Login Access" dialog திறக்கும்.
   2. Full Name, Email, Phone, Password உள்ளிடவும்.
   3. Role தேர்வு செய்யவும்: Owner / Sales Team / Production Team.
   4. **Create** அழுத்தவும்.

---

## 3. 💼 SALES TEAM App

Sales-க்குக் கீழே **4 tab-கள்** உண்டு:

| Tab | Screen தலைப்பு | பயன் |
|---|---|---|
| Catalog | Design Catalog | Design-களைப் பார்க்க |
| AI Mix | AI Design Combiner | Design கலந்து புதிய order உருவாக்க |
| Orders | Orders & PDF Print | Order மேலாண்மை, process தேதி, PDF |
| Track | Live Production Track | Live நிலை + Customer-க்கு WhatsApp |

### 3.1 Catalog
1. **"Search style, wood, tags..."** பெட்டியில் தேடலாம்.
2. Category chip-கள்: All / Door / Wood Frames / Hard Wood.
3. Design grid-இல் **TRENDING** badge, பெயர், carving style, மரம், விலை தெரியும்.
4. Sales இங்கே பார்க்க மட்டுமே முடியும். புதிய design upload செய்வது Admin Panel வழியாக மட்டுமே.

### 3.2 AI Mix — புதிய Order உருவாக்குதல் (முக்கிய workflow)

**Step 1 — Design தேர்வு ("1. Combine Designs (n/5 selected)")**
1. Category தேர்வு செய்யவும்.
2. **1 முதல் 5 design-கள்** வரை தொடவும். 6-வதைத் தொட்டால் "Maximum 5 reference designs can be combined." என்று வரும்.
3. ஒவ்வொரு design-க்கும் ஒரு element ஒதுக்கவும்:
   - **Frame Style**
   - **Center Carving**
   - **Border / Polish Finish**
   - **Top Arch & Crown**
   - **Panel Layout**

**Step 2 — Specifications ("2. Full Woodwork Specifications")**
1. Woodwork Type: Door / Wood Frames / Hard Wood.
2. Width, Height (inches).
3. Frame Section: 4x3 … 6x4.
4. Door Thickness: 1.25" … 2".
5. Leaf Type: Single / Double.
6. Wood Species: Burma Teak, Ghana Teak, Nilambur Teak, Rosewood, Mahogany, Sal, Vengai.
7. Polish Shade: Natural Teak Matte, Honey Gold Gloss, Dark Walnut Satin…
8. Carving Pattern, Hardware & Cutouts, Qty, Workshop Notes.
9. **"Generate Unified Design"** அழுத்தவும். AI ஒரே design-ஆக இணைக்கும். மீண்டும் உருவாக்க **"Regenerate Preview"** அழுத்தலாம்.

**Step 3 — Final Output ("3. Final Combined Output")**
1. இறுதி design படம் வரும். **"Full Size"** அழுத்தி HD-இல் பார்க்கலாம்.
2. **"Section Details — Style Source Guide"** — எந்தப் பகுதி எந்த design-இலிருந்து வந்தது என்பதை நிறக் குறியீட்டுடன் காட்டும். **"Full Guide"** அழுத்தி முழுமையாகப் பார்க்கலாம்.

**Step 4 — Customer & Production ("4. Customer Details & Send to Production")**
1. **Customer Name \*** மற்றும் **Customer Mobile Number (10 digits) \*** உள்ளிடவும். இதே mobile number-ஐ வைத்துத்தான் customer, Customer App-இல் OTP login செய்வார்.
2. Delivery Address உள்ளிடவும்.
3. **"Send to Production Team Member"** — ஒரு production member-ஐக் கட்டாயம் தேர்வு செய்ய வேண்டும்.
4. Production Place (விருப்பம் — உதா: Workshop Bay 2).
5. Delivery தேதி மற்றும் Priority (Normal / High / Urgent) தேர்வு செய்யவும்.
6. **"Submit Order"** அழுத்தவும்.

**Step 5 — உறுதிப்படுத்தல்**
1. **"Confirm Order Submission"** dialog வரும். அதில் Customer, Category, Send To, Place, Delivery Date சரிபார்க்கவும்.
2. **Done** அழுத்தவும்.
3. Server தானாகச் செய்பவை:
   - புதிய `SUW-YYYY-NNNN` எண் உருவாக்கும்.
   - Customer-ஐ mobile வைத்துப் பதிவு செய்யும் (அல்லது ஏற்கனவே இருந்தால் update செய்யும்).
   - Order-ஐ Stage 1-இல் வைக்கும்.
   - Production member-க்கு **"Assigned Job"** notification அனுப்பும்.

**Step 6 — வெற்றி**
1. "Order SUW-… Saved!" என்ற செய்தி வரும்.
2. அடுத்து செய்யக்கூடியவை:
   - **"Set Process Dates & Notifications"** → அடுத்த பகுதி (3.4) பார்க்கவும்
   - **Customer Copy** / **Workshop Sheet** PDF print
   - **Later**

### 3.3 Orders tab (Sales)
- Owner-இன் Orders tab போலவே இருக்கும். கூடுதலாக Sales-க்கு இவை உண்டு:
  - **"Set Process Dates"** — process தேதிகளைத் திருத்தலாம்.
  - **"Create Alert" / "Notify (n)"** — Notification உருவாக்கலாம்.
  - PDF print மற்றும் "Send to Production Team".

### 3.4 Process Dates & Notifications screen (Sales மட்டுமே திருத்த முடியும்)

**Tab 1 — "Process Dates (n/31)"**
1. மேலே stats தெரியும்: Dated n/31, Notify ON, Done n/31, Red Alert.
2. Filter: All / Dated / Red Alert / Pending / Done.
3. ஒவ்வொரு process வரிக்கும்:
   1. **"Set Process Date"** அழுத்தி target தேதியைத் தேர்வு செய்யவும்.
   2. **Notify ON/OFF**, பிறகு யாருக்கு என்று தேர்வு செய்யவும்: ☑ Production Team, ☑ Owner App.
   3. தேவைப்பட்டால் **"Add Note"** மூலம் நினைவூட்டல் குறிப்பு சேர்க்கவும்.
4. **"Bulk Notification Toggle"** — எல்லா வரிகளுக்கும் ஒரே நேரத்தில் Notify ON அல்லது OFF செய்யலாம்.
5. கீழே **"Save Process Dates & Notifications (n set)"** அழுத்தவும். அந்தந்தத் தேதிகளில் Production-க்கும் Owner-க்கும் தானாக notification போகும்.

**Tab 2 — "Notifications"**
1. **"Create Scheduled Notification"** பகுதிக்குச் செல்லவும்.
2. Process-ஐ link செய்யவும் (விருப்பம்).
3. தேதி, Title, Message உள்ளிடவும்.
4. யாருக்கு அனுப்ப வேண்டும் (Production / Owner) என்று தேர்வு செய்யவும்.
5. **"Create Notification"** அழுத்தவும்.
6. உருவாக்கிய notification-கள் பட்டியலில் Sent / Scheduled நிலையுடன் தெரியும். **Delete** செய்யவும் முடியும்.

### 3.5 Track tab (Sales)
- Owner-இன் Track tab போலவே இருக்கும்.
- Customer-க்கு **"Notify Customer"** மூலம் WhatsApp update அனுப்பலாம்.

---

## 4. 🔨 PRODUCTION TEAM App ("Workshop Job Queue")

- Production-க்குக் கீழே tab-கள் இல்லை. மேலே **4 queue filter-கள்** உள்ளன:
  - **New** (Stage 1)
  - **In Progress** (Stage 2–7)
  - **Red Alert (n)**
  - **Completed** (Stage 8)
- 🔒 **Production team-க்கு customer பெயர், phone, விலை எதுவும் தெரியாது.** "Door Specs Only" எனப்படும் தொழில்நுட்ப விவரம் மட்டுமே தெரியும்.

### 4.1 Job Queue — Step by step
1. Login செய்ததும் **New** queue-இல் புதிதாக assign ஆன job-கள் தெரியும்.
2. Job card-இல் இவை தெரியும்:
   - Job ID, category, size, Qty
   - Order Date, Delivery Date
   - "Due in Xd / Overdue Xd"
   - "Steps x/31"
   - RED ALERT இருந்தால் அதுவும்
3. **QR / Job ID Lookup** icon அழுத்தி, `SUW-2026-0001` போல Job ID டைப் செய்து **Open Job** அழுத்தினால் அந்த job நேரடியாகத் திறக்கும்.
4. 🔴 Banner: "RED ALERT: N overdue process(es)… Mark Done to clear." → **Open ->**

### 4.2 Job Detail screen
1. மேலே இவை தெரியும்:
   - "Job SUW-…"
   - Target Delivery
   - **"Reprint Technical Job Sheet"** — Workshop PDF மீண்டும் print செய்ய
2. 🔴 **RED ALERT பெட்டி** — தவறிய process-கள் பட்டியலிடப்படும். ஒவ்வொன்றுக்கும் அருகில் உள்ள **Done** அழுத்தினால் alert நீங்கும்.
3. **"Due Today — Complete before 9:00 PM"** — இன்றைய வேலைகள். இவற்றுக்கும் **Done** button உண்டு.
4. **"Process List & Set Dates"** அட்டவணை (S.No / Process / Set Date / Status / Done):
   - **Set** அழுத்தினால் planning தேதி கொடுக்கலாம்: Today / Pick Calendar / Mark "-" (Skip) / Clear Date.
   - **Done** அழுத்தினால் உண்மையில் முடிந்த தேதியைப் பதிவு செய்யலாம். தவறாகப் பதிந்திருந்தால் **"Mark Pending (Undo Done)"** மூலம் திரும்பப் பெறலாம்.
   - Save செய்ததும் "Row n saved • Status: <stage>" என்று வரும். **Stage தானாக முன்னேறும்.**
5. **Workshop-இல் பிரச்சனை வந்தால் (Blocker):**
   1. **"Flag Issue"** அழுத்தவும்.
   2. பிரச்சனையை எழுதவும் (உதா: timber shortage).
   3. **Notify Owner** அழுத்தவும். Owner, Sales இருவருக்கும் "Blocker" எனத் தெரியும்.
   4. பிரச்சனை தீர்ந்ததும் **"Resolve"** → **Resolve Blocker** அழுத்தவும்.
6. **"Final AI Output Design"** — design படத்தைத் தொட்டால் zoom ஆகும்.
7. **"Measurements & Door Specs"** பகுதியில் இவை தெரியும்:
   - Woodwork Type, Dimensions, Frame Section, Thickness, Leaf Type
   - Wood Species, Polish Shade, Qty, Carving Pattern, Hardware
   - Production Place, Workshop Notes
8. **"Workshop Progress Photos":**
   1. **Capture** (camera) அல்லது **Gallery** அழுத்தவும்.
   2. Caption எழுதவும்.
   3. **Upload** அழுத்தவும்.
   4. இந்தப் படம் Owner, Sales, **Customer** மூவருக்கும் தெரியும்.
9. கடைசி process **"Delivery Date in Showroom"** Done ஆனதும் job **Completed** queue-க்குச் சென்றுவிடும்.

---

## 5. 🔔 Notifications screen (அனைத்து Staff-க்கும்)

- 🔔 icon அழுத்தினால் **"Alerts & Notifications"** screen திறக்கும். இதில் 4 பகுதிகள் உள்ளன:
  1. **ACTIVE RED ALERTS** — 9 PM தவறிய process-கள்.
  2. **Processes Due Today Before 9:00 PM** — இன்றைக்குள் முடிக்க வேண்டியவை.
  3. **Incomplete Orders Due Within 2 Days** — விரைவில் delivery ஆக வேண்டிய order-கள்.
  4. **Notifications** — பொதுவான அனைத்து notification-களும்.
- Notification வகைகள்:
  - RED ALERT (9 PM Missed)
  - Scheduled Process
  - Scheduled Reminder
  - Delivery Date Reached
  - 2-Day Alert
  - Assigned Job
- **"Mark All"** — எல்லாவற்றையும் படித்ததாகக் குறிக்கும்.
- ஒரு notification-ஐத் தொட்டால் எங்கே செல்லும்:
  - Production → அந்த Job detail.
  - Owner / Sales → Orders tab, பொருத்தமான filter-உடன்.

---

## 6. 🏠 CUSTOMER App ("Suresh Timbers")

### 6.1 Login — Step by step
1. **Splash screen**: "Suresh Timbers — SINCE 1983 • 25 YRS WRITTEN WARRANTY".
2. **"Enter Mobile Number"** பகுதியில் +91 mobile number உள்ளிட்டு **"Get OTP"** அழுத்தவும்.
   - Sales team order போடும்போது பதிவு செய்த mobile number-ஆக மட்டுமே இது இருக்க வேண்டும்.
   - இல்லையென்றால் "Mobile number not found…" என்று வரும்.
3. **"Verify OTP"** — "Welcome, <name>" என்று தெரியும். 6 இலக்க OTP-ஐ உள்ளிட்டு **Verify** அழுத்தவும்.
   - தற்போது Auto-verify ON-இல் உள்ளது. அதனால் "Auto-verifying OTP..." என்று காட்டி, சுமார் 1 வினாடியில் தானாக login ஆகிவிடும்.
   - OTP 5 நிமிடம் மட்டுமே செல்லும். ஒருமுறை login செய்தால் 30 நாள் login-இல் இருக்கும்.

### 6.2 Dashboard
1. மேலே "Welcome, <name>" மற்றும் delivery address தெரியும்.
2. **3 stat card-கள்** உள்ளன. இவை filter-ஆகவும் செயல்படும்:
   - **Orders** — எல்லா order-களும்
   - **In Craft** — தயாரிப்பில் உள்ளவை
   - **Ready** — Delivery-க்குத் தயாரானவை
3. **"Live Order Tracking (n)"** பட்டியலில் ஒவ்வொரு order-க்கும் இவை தெரியும்:
   - படம், Job ID, Order Date, Delivery
   - "Process x/31", % progress
   - "Tap for Live Timeline" அல்லது "Ready for Delivery"
4. கீழே **"Signature Royal Creations"** showcase மற்றும் **Certifications** (ISO 9001, FSC, PEFC…) இருக்கும்.

### 6.3 Order Tracking screen (order-ஐத் தொட்டால்)
1. **"Your Finalized Door"** — இறுதி design படம்.
2. **"Latest Process Status"** — "x / 31 Processes Done" மற்றும் %.
3. **Timeline** — ஒவ்வொரு process-க்கும் Planned / Actual / Updated தேதிகள்.
4. **"Door & Woodwork Specs"** — Category, அளவு, மரம், Polish, Frame, Thickness, Leaf, Qty, Carving, Hardware.
5. **"Workshop Progress Photos"** — workshop-இல் எடுக்கப்பட்ட படங்கள்.
6. Customer இங்கே பார்க்க மட்டுமே முடியும். எதையும் மாற்ற முடியாது.

---

## 7. 🔄 முழு Order Lifecycle (Admin Panel + 4 Apps அனைத்தும் சேர்ந்து)

```mermaid
flowchart TD
  ADM["Admin Panel: Categories + Design Upload + Pricing Settings + Staff Access"] --> B["Sales App: Catalog-இல் design பார்வை"]
  B --> C["Sales App: AI Mix - 1 to 5 designs + specs → Generate"]
  C --> D["Sales App: Customer பெயர் + Mobile + Production member → Submit → Done"]
  D --> E["Order SUW-YYYY-NNNN உருவாக்கம் - Stage 1"]
  E --> F["Production App-க்கு Assigned Job notification"]
  E --> G["Customer mobile OTP login-க்கு பதிவு"]
  E --> PR["Admin Panel: Orders & Tracking → CFT Price & Estimate Calculation"]
  D --> H["Sales App: Set Process Dates (31 process) → Save - Stage 2"]
  H --> I["Production App: Job Queue → Job Detail → ஒவ்வொரு process Done + Photos"]
  I --> J{"9 PM-க்குள் Done?"}
  J -- "இல்லை" --> K["RED ALERT - Admin Panel, Owner, Sales, Production"]
  K --> I
  J -- "ஆம்" --> L["Stage தானாக 2 → 7"]
  L --> M["Delivery Date in Showroom Done → Stage 8 Completed"]
  G --> N["Customer App: Dashboard → Order Tracking - Timeline, Photos"]
  I --> N
  L --> O["Owner App & Admin Panel: Dashboard, Track, Reports, CSV Export"]
  L --> P["Sales / Owner: Notify Customer - WhatsApp"]
```

### சுருக்கமான வரிசை (5-Part Complete Workflow)
1. **Admin Panel (Setup)** — Admin/Owner login செய்து Staff கணக்குகள், Wooden Categories, Design Catalog படங்கள் மற்றும் Pricing Settings (Wood CFT Rates, Charges, Cutlist Templates) அமைப்பார்கள்.
2. **Sales App** — Catalog & AI Mix-இல் 1–5 design-களை இணைத்து, customer விவரம் + mobile சேர்த்து, production member-க்கு order (`SUW-YYYY-NNNN`) அனுப்புவார். PDF print செய்வார்.
3. **Sales App (Schedule)** — 31 process-களுக்கும் target தேதி மற்றும் notification set செய்வார்.
4. **Admin Panel (Pricing & Assignment)** — Order-க்கு CFT Price & Estimate Calculation தயாரிக்கலாம்; தேவைப்பட்டால் Production member/place மாற்றலாம்.
5. **Production App** — Door Specs Only பார்வையில் Job-ஐத் திறந்து ஒவ்வொரு process-ஐயும் இரவு 9 மணிக்குள் **Done** செய்வார். Photo upload செய்வார், பிரச்சனை வந்தால் Blocker flag செய்வார்.
6. **System Alerts** — தவறிய process-களுக்கு RED ALERT, delivery-க்கு 2 நாள் முன் alert, delivery தேதி வந்ததும் alert — இவை Admin Panel, Owner, Sales, Production அனைத்திலும் வரும். Stage தானாக update ஆகும்.
7. **Customer App** — Mobile Auto-OTP மூலம் login செய்து Finalized Door, 31-process live timeline, workshop photos, specs பார்ப்பார்.
8. **Owner App & Admin Panel (Monitoring)** — Dashboard KPIs, Live Track, Stage/Wood Reports, Sales Team Activity, மற்றும் **CSV Report Export** மூலம் முழு வணிகத்தையும் கண்காணிப்பார்கள்.
