<div align="center">
  <img src="assets/tactora.png" width="88" alt="TACTORA">
  <h1>TACTORA · Edge Control</h1>
  <p><strong>Every Edge. More Control.</strong><br>كل حافة تمنحك تحكمًا أكبر.</p>
  <p>Windows x64 · Flutter Desktop · C++17 · العربية / English</p>
  <p><a href="https://github.com/almlykysyf0-dot/TACTORA/releases/tag/v0.9.3-rc.4">Download 0.9.3 RC 4</a> · <a href="README_AR.md">دليل الاستخدام بالعربية</a> · <a href="README_EN.md">English guide</a></p>
</div>

TACTORA maps touchpad edges to Windows controls. Adjust volume and display brightness, seek through media and configure per-app profiles. The native reader uses HID contact reports when exposed by the driver. The center remains available to Windows.

> **Unsigned release candidate.** Quit TACTORA from the tray before installing over an earlier release. Volume, display brightness, MPC-HC and Windows Media Player were exercised on Windows 11. Physical qualification of the new gestures is pending. See [hardware compatibility](HARDWARE_COMPATIBILITY.md) and [test results](TEST_RESULTS.md) before installing.

## تاكتورا لنظام ويندوز

تتيح لك تاكتورا تخصيص حواف لوحة اللمس وزواياها للتحكم بالصوت والسطوع والوسائط. تتوفر واجهة عربية وسبعة ملفات شخصية أولية واختصارات بديلة.

**النسخة غير موقّعة والتوافق جزئي.** افتح صفحة الأجهزة ثم الاختبار المباشر للتحقق من استقبال حركة إصبعك على جهازك. للتحديث، اختر «خروج» من أيقونة تاكتورا بجوار الساعة ثم شغّل المثبّت في مجلد النسخة الحالية. يعتمد التحكم بإضاءة المفاتيح على إتاحة Windows LampArray.

## جديد التحديث

يعرض ويندوز 11 مؤشر سطوع الشاشة المدمجة عند الرفع والخفض على الأنظمة المتوافقة. لا ينشئ تاكتورا نافذة إضافية.

## مزايا الإصدار السابق

- عند تبديل المظهر، تتّسع دائرة من زر الشمس أو القمر لتكشف الألوان الجديدة. يحترم الانتقال خيار تقليل الحركة.
- اختر سرعة الصوت وسرعة السطوع كلًا على حدة من نصف السرعة إلى ضعفها. القيمة 1× تحافظ على التوقيت السابق.
- الخط الجديد IBM Plex Sans Arabic مضمّن للعمل دون إنترنت.
- اسحب لأعلى ثم لأسفل دون رفع إصبعك. ثبّته عند نهاية الحافة لمواصلة تغيير الصوت أو السطوع مع استمرار تقارير اللمس.
- حدّد لكل خطوة من ١ إلى ٢٥ نقطة مئوية. يعرض ويندوز مؤشرات النظام عند توفرها.
- أبقِ مشغّل 123 (MPC-HC) في المقدمة وقدّم أو أرجع بالسحب على الحافة السفلية. يستمر دعم جلسات المتصفّح عبر ويندوز.

## Get started

1. Open the [release downloads](https://github.com/almlykysyf0-dot/TACTORA/releases/tag/v0.9.3-rc.4). Choose the Windows installer or extract the entire portable archive. Compare the SHA-256 digest with the release manifest.
2. Open **Devices** and rescan. Use **Live test → Device** to check physical input. The separate simulation view never runs system actions.
3. Select an edge to edit its actions. Close to the system tray, or choose **Quit** to exit.

| Starting edge | Default controls |
|---|---|
| Right | Volume up and down |
| Left | Display brightness up and down |
| Top | Keyboard brightness when a supported LampArray is available |
| Bottom | Seek through foreground MPC-HC or a supported Windows media session |

## Development

Start with the [build instructions](README_EN.md#build-from-source). The repository includes the Flutter application, the native Windows runner, the standalone recognition engine, QA programs and the Inno Setup project.

[Architecture](ARCHITECTURE.md) · [Tests](TEST_RESULTS.md) · [Performance](PERFORMANCE_REPORT.md) · [Security](SECURITY.md) · [Privacy](PRIVACY_POLICY.md) · [Dependencies](DEPENDENCIES.md) · [Changes](CHANGELOG.md)

The project retains its [existing license](LICENSE). Public visibility does not grant a general redistribution license.
