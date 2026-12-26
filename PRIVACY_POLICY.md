# TACTORA privacy policy

TACTORA 0.9.3 runs locally without a sign-in, analytics service, crash upload, advertising, or network update request. Raw Input is registered for digitizer touchpads. The app uses normalized contact coordinates, timing and contact identifiers in memory to recognize gestures. It does not record text input, save contact paths or track screen pointer movements. Live test shows a short transient trail.

Profiles, appearance, selected local application paths and optional shortcut assignments are held in JSON in the current user's LocalAppData TACTORA folder, or in preferences beside the portable executable. A backup of the prior settings can remain there. These files are not encrypted. Protect the account and portable drive. When enabled, foreground matching reads the foreground process image path locally. A targeted shortcut also verifies the destination process. The app does not retain a history of applications.

If enabled, sign-in launch writes one TACTORA Run entry for the current user. The installer removes its own entry during uninstall. Interactive removal offers to delete settings and backup. For portable removal disable startup, quit from the tray and delete the extracted folder. Exported files are managed by the user. Profile transfer excludes local paths, keyboard shortcuts and shell commands. The export still contains the profile name.

Windows, the selected programs, device providers and media players apply their own privacy practices. Windows screenshot tools are invoked only by an assigned action.

## الخصوصية

يعمل تاكتورا محليًا دون حساب أو تحليلات أو رفع تقارير. تُعالج مواضع اللمس في الذاكرة ولا تُسجّل حركة المؤشر أو نصوص لوحة المفاتيح. تحتوي ملفات الإعدادات المحلية غير المشفّرة على التفضيلات ومسارات التطبيقات والاختصارات التي يختارها المستخدم. يُقرأ مسار التطبيق النشط عند تفعيل الربط أو التحقق من وجهة الاختصار. لا يُحفظ سجل للتطبيقات. يمكن حذف الإعدادات والنسخة الاحتياطية عند الإزالة التفاعلية. تظل الملفات المصدّرة تحت سيطرة المستخدم.

For foreground MPC-HC seeking, TACTORA checks the window class and executable name and reads only the three local jump-distance preferences. Windows Media Player targeting compares a session identifier in memory. Playback titles are excluded from normal operation. The separate test executables check their silent fixture only.

عند التقديم في MPC-HC يتحقق تاكتورا من نوع النافذة واسم الملف التنفيذي ومسافات القفز الثلاث محليًا. لا يخزّن سجل المشاهدة.
