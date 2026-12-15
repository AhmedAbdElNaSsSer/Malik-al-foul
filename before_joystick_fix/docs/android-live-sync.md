# Android One-Click Deploy & Live Sync Guide · دليل التشغيل والتحديث الفوري على أندرويد

---

## English

### Requirements
1. **Godot 4.x Android Export Templates**: In Godot Editor go to **Editor -> Manage Export Templates -> Download and Install** for your exact Godot 4 version.
2. **JDK 17** (e.g., Eclipse Temurin OpenJDK 17). Set its folder in **Editor -> Editor Settings -> Export -> Android -> Java SDK Path**.
3. **Android SDK** (with `platform-tools` / `adb` and `build-tools`). Set its folder in **Editor -> Editor Settings -> Export -> Android -> Android SDK Path**.
4. **USB Debugging** on your Android phone:
   - Open **Settings -> About phone -> Software information** and tap **Build number** 7 times to unlock Developer Options.
   - Open **Settings -> Developer options** and enable **USB debugging**.
   - Connect the phone to your PC via USB and tap **Allow** on the USB debugging prompt.

### Step 1: Deploy Once to Your Phone
1. Open `D:\game\project.godot` in Godot 4.
2. Verify the pre-configured **Android** preset (`com.malikelfoul.game`, `arm64-v8a`) is runnable in **Project -> Export** (no need to export manually).
3. In the top-right toolbar of the Godot Editor, click the **Remote Deploy** (Android / remote icon) and pick your connected phone.
4. Godot builds the debug APK once, installs it on the phone over USB, and launches **ملك الفول** automatically.

### Step 2: Enable Live Sync (No Rebuild Needed)
1. In the Godot Editor top menu, open **Debug** and turn **ON**:
   - **Synchronize Scene Changes**
   - **Synchronize Script Changes**
2. Make sure these options in the same **Debug** menu are **OFF** (unchecked) for clean visuals and full 120 fps:
   - **Visible Collision Shapes** -> OFF
   - **Visible Navigation** -> OFF
3. Keep the game open on your phone. Whenever you edit a `.tscn` scene or `.gd` script and press **Ctrl+S**, Godot pushes the change live to the running phone immediately.

> Note: Only re-deploy (click the Remote Deploy button again) if you close the app on the phone, edit `project.godot`, or add new files/assets.

---

## مصري (Egyptian Arabic)

### المطلوب قبل ما تبدأ
1. **قوالب تصدير أندرويد (Godot Android Export Templates)**: من جوه Godot افتح **Editor -> Manage Export Templates** واعمل **Download and Install** لنفس إصدار Godot 4 اللي شغّال عليه.
2. **JDK 17** (زي OpenJDK 17 / Temurin 17): حط مساره في **Editor -> Editor Settings -> Export -> Android -> Java SDK Path**.
3. **Android SDK** (يكون فيه `platform-tools` و `adb`): حط مساره في **Editor -> Editor Settings -> Export -> Android -> Android SDK Path**.
4. **تفعيل USB Debugging على الموبايل**:
   - ادخل **الإعدادات -> حول الهاتف -> معلومات البرنامج** واضغط 7 مرات على **رقم الإصدار (Build number)** علشان تفتح خيارات المطوّر.
   - افتح **خيارات المطوّر (Developer options)** وفعّل **تصحيح أخطاء USB (USB debugging)**.
   - وصّل الموبايل بالكمبيوتر بكابل USB واضغط **سماح (Allow)** لما تظهر رسالة التصريح على الموبايل.

### الخطوة 1: تشغيل اللعبة مرة واحدة على الموبايل
1. افتح المشروع `D:\game\project.godot` في Godot 4.
2. إعدادات التصدير جاهزة في `export_presets.cfg` باسم الباكدج `com.malikelfoul.game` ومعمارية `arm64-v8a` (مش محتاج تعمل Export يدوي).
3. من الشريط فوق على اليمين في Godot، اضغط على أيقونة **Remote Deploy** (أيقونة أندرويد) واختار موبايلك.
4. Godot هيبني نسخة الديباج مرة واحدة، يثبتها على الموبايل، ويشغّل لعبة **ملك الفول** تلقائي.

### الخطوة 2: تفعيل التحديث الفوري (Live Sync)
1. من القائمة فوق افتح **Debug** وشغّل الخيارين دول (**ON**):
   - **Synchronize Scene Changes**
   - **Synchronize Script Changes**
2. وتأكد إن الخيارين دول في نفس قائمة **Debug** مقفولين (**OFF**) علشان الأداء يفضل ثابت على 120 فريم والشاشة تفضل نظيفة:
   - **Visible Collision Shapes** -> مقفول (OFF)
   - **Visible Navigation** -> مقفول (OFF)
3. سيب اللعبة شغالة على الموبايل: أي تعديل تعمله في مشهد `.tscn` أو سكربت `.gd` وتحفظه (**Ctrl+S**) هيسمّع لحظياً على الموبايل من غير ما تعيد البناء.

> ملاحظة: هتحتاج تضغط Remote Deploy تاني بس لو قفلت اللعبة على الموبايل، أو عدّلت `project.godot`، أو ضفت ملفات/أصول جديدة تماماً.
