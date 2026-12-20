# Hardware compatibility • 0.9.2

## نتيجة الجهاز الحالي

التوافق **جزئي**. اكتُشفت لوحة ASUS Precision Touchpad وتعريفها وأمكن التحكم بالصوت والسطوع. ما زال تنفيذ حركة الإصبع الحقيقية من الحافة إلى أمر النظام بحاجة إلى إثبات بعد تصحيح القارئ. أتاح ويندوز واجهة إضاءة المفاتيح في المقدمة بعد تفعيل الإضاءة الديناميكية مؤقتًا. لم يتأكد تغيّر الضوء بالعين. نجح اختبار التقديم والإرجاع مع مشغل 123 ومع مشغّل ويندوز. يختلف الدعم حسب التعريف والجهاز وإصدار Windows.

## Evidence from the test host

| Observation | Result |
|---|---|
| Laptop | ASUS TUF Gaming A15 FA507NVR, Windows 11 25H2 x64, build 26200.9711 |
| Device | ASUS Precision Touchpad, AsusPTPDrv 16.0.0.44, signed according to Win32_PnPSignedDriver |
| Descriptor | HID digitizer 0D/05, VID 2808, PID 0202, 14-byte report, link 1, X 0–4026, Y 0–2348 |
| Background | Registration succeeded. The original diagnostic counted 1,391 raw messages. The Python reader used an incorrect link offset and recovered no valid coordinates in that run |
| Corrected decoder | In-memory HID reports made against the actual descriptor passed right-edge up, lift and confidence rejection. Subsequent physical capture windows contained zero packets. A real swipe is unconfirmed |
| Core Audio | Current multimedia endpoint, 64% to 66% and back to 64% |
| Internal display | WMI, 101 reported levels, 19% to 21% and back to 19% |
| External display | Optional first capable DDC/CI monitor. Hardware untested |
| Keyboard | One keyboard LampArray. Unavailable by default. Foreground access observed with Dynamic Lighting enabled. Physical effect unconfirmed. OEM Fn levels unavailable |
| Media | Windows Media Player 11.2607.16.0 and MPC-HC 2.7.3 x64 both jumped forward and backward on a 45-second WAV. Other sessions depend on their exposed controls. |

## Lighting and seeking

The official [ASUS keyboard guidance](https://www.asus.com/in/blog/how-to-turn-keyboard-backlight-on-or-off/) describes Fn+F2/F3 on compatible models. ASUS Aura SDK intensity changes produced software readback without a visible keyboard response on this machine. That path is excluded from the app. The [Windows Dynamic Lighting API](https://learn.microsoft.com/en-us/windows/apps/develop/devices-sensors/lighting-dynamic-lamparray) is subject to foreground priority. TACTORA does not switch this OS setting. The observed LampArray values represent requested logical intensity and cannot certify actual LED output.

The foreground MPC-HC adapter uses the [player’s published command identifiers](https://github.com/clsid2/mpc-hc/blob/develop/src/mpc-hc/resource.h). It reads configured jump sizes and only handles exact combinations of up to seven jumps. Fast seek, keyframes, custom settings and protected streams can affect results. A delivered command does not prove a seeking result for every file. The Live Test buttons use Windows sessions when TACTORA itself is in front.

## Capability levels

**Unsupported** means that registration or a usable HID descriptor is missing. **Partial** covers an unconfirmed input stream or missing controls. **Full device capabilities** requires observed background contact plus available volume, screen brightness, keyboard brightness and a seekable media session. The indicator describes current prerequisites. It cannot certify every interaction or driver. Rescan resets contact evidence. The volume adapter reacquires the default multimedia endpoint on each action. Changing the default output is unavailable.

[Touchpad-capable window registration](https://learn.microsoft.com/en-us/windows/win32/input-precisiontouchpad/registertouchpadcapable) covers window-directed two-finger gestures. Global single-finger physical edge recognition needs a different data source. The app uses [Raw Input](https://learn.microsoft.com/en-us/windows/win32/api/winuser/ns-winuser-rawinputdevice) and the [Precision Touchpad collection](https://learn.microsoft.com/en-us/windows-hardware/design/component-guidelines/touchpad-windows-precision-touchpad-collection) where exposed. A [zero handle](https://learn.microsoft.com/en-us/windows/win32/api/winuser/ns-winuser-rawinputheader) is possible. Mouse-only drivers lack physical starting zones. No cursor-position fallback is used.

Native controls use [IAudioEndpointVolume](https://learn.microsoft.com/en-us/windows/win32/api/endpointvolume/nn-endpointvolume-iaudioendpointvolume), [WmiSetBrightness](https://learn.microsoft.com/en-us/windows/win32/wmicoreprov/wmisetbrightness-method-in-class-wmimonitorbrightnessmethods), [monitor brightness](https://learn.microsoft.com/en-us/windows/win32/api/highlevelmonitorconfigurationapi/nf-highlevelmonitorconfigurationapi-setmonitorbrightness), [LampArray](https://learn.microsoft.com/en-us/uwp/api/windows.devices.lights.lamparray) and [GSMTC](https://learn.microsoft.com/en-us/uwp/api/windows.media.control.globalsystemmediatransportcontrolssession). LampArray reports logical brightness. No OEM-specific discrete levels were verified.

## Remaining matrix

Lenovo, HP, Dell, Acer, MSI, Surface, Samsung, other ASUS models and external touchpads have no test record here. Synaptics, ELAN and ALPS require a compatible exposed collection. The reader selects one usable pad. Cursor motion and native gestures stay enabled and can coincide with custom controls.

The target is serviced Windows 11 x64. Windows 10 22H2 build 19045 is an untested compatibility target. Ordinary Windows 10 22H2 servicing ended on 14 October 2025. Consult [Microsoft's Windows lifecycle](https://learn.microsoft.com/windows/release-health/supported-versions-windows-client) for servicing and ESU eligibility. No native ARM64 package is included.

For each device record driver and descriptor limits. Start in each edge and swipe both ways, then test diagonals, palm contact, multiple fingers and center starts. Compare physical actions with the Live test zone, movement and outcome. Repeat outside the app, after sleep, on battery and after changing output. Confirm normal clicks, cursor movement, pinch and scroll. Use optional hotkeys where contact coordinates cannot be obtained.
