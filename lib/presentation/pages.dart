part of 'home.dart';

extension Pages on Desk {
  Future<bool> confirm(String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(t('Please confirm|تأكيد')),
          content: Text(t(message)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Cancel|إلغاء')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('Confirm|تأكيد')),
            ),
          ],
        ),
      ) ??
      false;
  Future<String?> ask(
    String question, {
    String initial = '',
    String? hint,
  }) async {
    String text = initial;
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t(question)),
        content: TextFormField(
          initialValue: initial,
          autofocus: true,
          maxLength: 64,
          decoration: InputDecoration(hintText: hint),
          onChanged: (s) => text = s,
          onFieldSubmitted: (v) => Navigator.pop(ctx, clean(v)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('Cancel|إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, clean(text)),
            child: Text(t('Save|حفظ')),
          ),
        ],
      ),
    );
  }

  Widget keyboardOptions() => col([
    if (c.available('key+'))
      txt(
        t(
          'Windows Dynamic Lighting uses white light while control is available. It may require TACTORA in front.|تستخدم إضاءة ويندوز اللون الأبيض عند إتاحة التحكم. قد يلزم إبقاء تاكتورا في المقدمة.',
        ),
        color: gray,
        size: 13,
      ),
    if (!c.available('key+')) ...[
      txt(c.keyHint, color: warn, size: 13),
      if (c.keyReason == 'lightBusy')
        TextButton.icon(
          onPressed: () async {
            final r = await c.invoke('run', {
              'action': 'lighting',
              'shell': true,
            });
            if (r?['ok'] != true) {
              c.message = t(
                'Open Windows Settings → Personalization → Dynamic Lighting.|افتح إعدادات ويندوز ← تخصيص ← الإضاءة الديناميكية.',
              );
              c.refresh();
            }
          },
          icon: const Icon(Icons.light_mode_outlined, size: 17),
          label: Text(
            t('Windows Dynamic Lighting|الإضاءة الديناميكية في ويندوز'),
          ),
        ),
    ],
  ]);

  Widget playerOptions() => col([
    txt(
      t(
        'MPC-HC (123) • Keep the player in front. Other apps use the Windows media session.|مشغّل 123 (MPC-HC) • أبقِه في المقدمة. تستخدم التطبيقات الأخرى جلسة وسائط ويندوز.',
      ),
      color: gray,
      size: 13,
    ),
    if (s.windowsPlayer || c.page == 4)
      toggle(
        'Windows Media Player only|مشغّل وسائط Windows فقط',
        s.windowsPlayer,
        c.setWindowsPlayer,
        hint:
            'When off, use the current Windows media session.|عند التعطيل، تُستخدم جلسة الوسائط الحالية في ويندوز.',
      ),
    if (!c.available('fwd') && (s.windowsPlayer || c.page != 1))
      txt(c.seekHint, color: gray, size: 13),
  ]);

  Widget gestures() {
    final z = c.zone, m = c.gesture, b = p.at(z, m);
    void reassign(Binding next) {
      p.assign(z, m, next);
      c.change();
    }

    Future<void> assign(String? a) async {
      if (a == null) return;
      final next = Binding(a, gain: b.gain, ms: b.ms);
      if (a == 'app' || targeted.contains(a)) {
        final file = await c.pick('app');
        if (file.isEmpty) return;
        if (a == 'app') {
          next.arg = file;
        } else {
          next.target = file;
        }
        if (a == 'shortcut') {
          if (!context.mounted) return;
          final key = await ask(
            'Target shortcut|اختصار التطبيق',
            hint: 'Ctrl+Shift+K',
          );
          if (key == null) return;
          next.arg = key
              .toUpperCase()
              .replaceAll(' ', '')
              .replaceAll('CTRL+', 'c')
              .replaceAll('ALT+', 'a')
              .replaceAll('SHIFT+', 's');
          if (!next.enabled) {
            c.message = t(
              'Use Ctrl, Alt or Shift plus one letter or digit.|استخدم Ctrl أو Alt أو Shift مع حرف إنجليزي أو رقم.',
            );
            c.refresh();
            return;
          }
        }
      }
      if (a == 'lock' &&
          !await confirm(
            'Allow this gesture to lock Windows?|السماح لهذه الإيماءة بقفل ويندوز؟',
          )) {
        return;
      }
      reassign(next);
    }

    return col([
      box(
        col([
          title('Starting zone|منطقة البداية'),
          gap(10),
          choices(z, zones.take(8).toList(), (i) {
            c.zone = i;
            c.gesture = i < 2
                ? 0
                : i < 4
                ? 3
                : 5;
            c.refresh();
          }),
          if (z < 4)
            slider(
              'Edge width|عرض الحافة',
              p.widths[z],
              3,
              25,
              (v) => p.widths[z] = v,
            )
          else ...[
            gap(10),
            txt(
              t(
                'An assigned corner takes priority over its two edges.|تأخذ الزاوية المعيّنة الأولوية على الحافتين.',
              ),
              color: gray,
            ),
          ],
          divider(),
          title('Motion|الحركة'),
          gap(10),
          choices(m, motions, (i) {
            c.gesture = i;
            c.refresh();
          }),
        ]),
      ),
      gap(),
      box(
        col([
          row(
            title('Action|الوظيفة'),
            Semantics(
              label: t('Enable action|تفعيل الوظيفة'),
              child: Switch(
                value: b.enabled,
                onChanged: b.action == 'off'
                    ? null
                    : (v) {
                        b.on = v;
                        reassign(b);
                      },
              ),
            ),
          ),
          DropdownButton<String>(
            isExpanded: true,
            value: b.action,
            onChanged: assign,
            items: [
              for (final a in names.keys)
                DropdownMenuItem(value: a, child: Text(t(names[a]!))),
            ],
          ),
          if (b.arg.isNotEmpty || b.target.isNotEmpty)
            txt('${b.target} ${b.arg}', color: gray),
          if (m == 4 || m == 5)
            txt(
              t(
                'Tap and double tap are mutually exclusive.|تفعيل إحدى النقرتين يعطّل الأخرى لمنع التعارض.',
              ),
              color: gray,
            ),
          if (b.action.startsWith('key'))
            keyboardOptions()
          else if (b.action == 'fwd' || b.action == 'back')
            playerOptions()
          else if (!c.available(b.action) && b.action != 'off')
            txt(
              t(
                'Not available on the current device or session.|غير متاح على الجهاز أو الجلسة الحالية.',
              ),
              color: warn,
            ),
          if (b.action.startsWith('vol')) stepControl(true),
          if (b.action.startsWith('light')) stepControl(false),
          if (b.action == 'fwd' || b.action == 'back')
            slider(
              'Seek per step|مدة التقديم والإرجاع',
              p.seek,
              1,
              60,
              (v) => p.seek = v,
              unit: 's',
            ),
          if (continuous.contains(b.action) && m < 4)
            txt(
              t(
                (axes[b.action] ?? 0).abs() <= 3
                    ? 'Reverse without lifting. Hold at the end to continue.|اعكس الاتجاه دون رفع إصبعك. ثبّته عند النهاية للاستمرار.'
                    : 'Reverse direction without lifting your finger.|اعكس اتجاه السحب دون رفع إصبعك.',
              ),
              size: 13,
              color: gray,
            ),
          gap(10),
          if (m < 4 || m >= 7)
            button('Reverse pair|عكس الاتجاهين', Icons.swap_horiz_rounded, () {
              final first = m < 4
                  ? m ~/ 2 * 2
                  : m < 9
                  ? 7
                  : 9;
              p.reverse(z, first, first + 1);
              c.change();
            }),
        ]),
      ),
    ]);
  }

  Widget live() {
    final z = c.frame['z'] ?? -1, m = c.frame['m'] ?? -1;
    return col([
      box(
        col([
          row(
            title('Input source|مصدر الإدخال'),
            choices(
              c.simulation ? 1 : 0,
              ['Device|الجهاز', 'Simulation|محاكاة'],
              (i) {
                c.simulation = i == 1;
                c.lastAction = '';
                c.result = '';
                c.frame = {};
                c.trail.clear();
                c.live();
                c.refresh();
              },
            ),
          ),
          gap(),
          txt(
            t(
              c.simulation
                  ? 'Drag on the model. No actions will run here.|اسحب على النموذج. لن تُنفذ وظائف النظام هنا.'
                  : 'Use your physical touchpad. Enabled gestures perform real actions.|استخدم لوحة اللمس الفعلية. الإيماءات المفعّلة تنفّذ أوامر حقيقية.',
            ),
            color: c.simulation ? warn : gray,
          ),
          SizedBox(height: 300, child: TouchSurface(c, test: true)),
          Wrap(
            spacing: 22,
            runSpacing: 8,
            children: [
              metric(
                Icons.crop_free,
                t('Zone|المنطقة'),
                z < 0 ? '—' : t(zones[z]),
              ),
              metric(
                Icons.gesture,
                t('Gesture|الإيماءة'),
                m < 0 ? '—' : t(motions[m]),
              ),
              if (!c.simulation) pill(c.status, c.capable ? good : warn),
            ],
          ),
          if (c.lastAction.isNotEmpty) ...[
            gap(),
            txt('${c.lastAction}  ·  ${c.result}', color: accent, strong: true),
          ],
        ]),
      ),
      if (!c.simulation) ...[
        gap(),
        box(
          col([
            row(
              title('System controls|اختبار وظائف النظام'),
              IconButton(
                tooltip: t('Refresh|تحديث'),
                onPressed: c.busy ? null : () => c.scan(),
                icon: const Icon(Icons.refresh),
              ),
            ),
            for (final pair in [
              ['vol-', 'vol+', 'audio'],
              ['light-', 'light+', 'screen'],
              ['key-', 'key+', 'keys'],
            ])
              row(
                txt(
                  '${t(generic[['screen', 'audio', 'keys'].indexOf(pair.last)])}  ·  ${percent(pair.last)}',
                ),
                Row(
                  children: [
                    for (int i = 0; i < 2; i++)
                      IconButton(
                        tooltip: t(names[pair[i]]!),
                        onPressed: c.available(pair[i])
                            ? () => c.run(Binding(pair[i]))
                            : null,
                        icon: Icon(
                          i == 0
                              ? Icons.remove_circle_outline
                              : Icons.add_circle_outline,
                        ),
                      ),
                  ],
                ),
              ),
            divider(),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in ['back', 'play', 'fwd'])
                  button(
                    names[a]!,
                    a == 'back'
                        ? Icons.fast_rewind
                        : a == 'play'
                        ? Icons.play_arrow
                        : Icons.fast_forward,
                    c.available(a) ? () => c.run(Binding(a)) : null,
                  ),
              ],
            ),
            playerOptions(),
            divider(),
            keyboardOptions(),
          ]),
        ),
      ],
    ]);
  }

  Widget profiles() => col([
    box(
      col([
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            button(
              'New profile|ملف جديد',
              Icons.add,
              s.profiles.length >= 100
                  ? null
                  : () async {
                      final name = await ask('Profile name|اسم الملف');
                      if (name == null || name.isEmpty) return;
                      s.profiles.add(
                        Profile.parse(p.json())
                          ..app = ''
                          ..name = name
                          ..preset = -1,
                      );
                      c.select(s.profiles.length - 1);
                    },
              filled: true,
            ),
            button(
              'Import|استيراد',
              Icons.file_open_outlined,
              s.profiles.length >= 100
                  ? null
                  : () async {
                      final path = await c.pick('open');
                      if (path.isEmpty) return;
                      try {
                        final v = await Store.importFile(path);
                        s.profiles.add(v);
                        c.change();
                      } catch (_) {
                        c.message = t('Invalid profile|ملف غير صالح');
                        c.refresh();
                      }
                    },
            ),
            button('Export selected|تصدير المحدد', Icons.save_alt, () async {
              final path = await c.pick('save');
              if (path.isEmpty) return;
              try {
                await Store.exportFile(p, path);
                c.message = t('Exported|تم التصدير');
              } catch (_) {
                c.message = t('Export failed|تعذّر التصدير');
              }
              c.refresh();
            }),
          ],
        ),
        gap(10),
        txt(
          t(
            'Transfers omit application paths, shortcuts and shell commands.|يستبعد النقل مسارات التطبيقات والاختصارات وأوامر النظام.',
          ),
          color: gray,
          size: 13,
        ),
        toggle(
          'Switch with foreground app|تبديل الملف وفق التطبيق النشط',
          s.automatic,
          (v) {
            s.automatic = v;
            c.schedule();
            c.change();
          },
          hint:
              'Local only. Return to the selected profile in other apps.|محلي فقط. يعود الملف المحدد عند استخدام تطبيق آخر.',
        ),
      ]),
    ),
    gap(),
    for (int i = 0; i < s.profiles.length; i++) ...[_profile(i), gap(10)],
  ]);
  Widget _profile(int i) {
    final item = s.profiles[i];
    final selected = identical(p, item);
    return box(
      row(
        InkWell(
          onTap: () => c.select(i),
          child: Row(
            children: [
              icon(
                selected ? Icons.check_circle : Icons.layers_outlined,
                selected ? accent : gray,
              ),
              gap(11),
              Expanded(
                child: col([
                  txt(item.title(s.ar), strong: true, lines: 1),
                  txt(
                    item.app.isEmpty
                        ? '${item.active.length} ${t('gestures|إيماءات')}'
                        : item.app.split(Platform.pathSeparator).last,
                    color: gray,
                    lines: 1,
                    size: 13,
                  ),
                ]),
              ),
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: t('Rename|تغيير الاسم'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final v = await ask(
                  'Profile name|اسم الملف',
                  initial: item.title(s.ar),
                );
                if (v != null && v.isNotEmpty) {
                  item.name = v;
                  c.change();
                }
              },
            ),
            IconButton(
              tooltip: t(
                item.app.isEmpty
                    ? 'Bind to app|ربط بتطبيق'
                    : 'Unlink app|إلغاء الربط',
              ),
              icon: Icon(item.app.isEmpty ? Icons.add_link : Icons.link_off),
              onPressed: () async {
                if (item.app.isNotEmpty) {
                  item.app = '';
                } else {
                  final path = await c.pick('app');
                  if (path.isEmpty) return;
                  if (s.profiles.any(
                    (x) => x.app.toLowerCase() == path.toLowerCase(),
                  )) {
                    c.message = t('App already linked|التطبيق مرتبط بالفعل');
                    c.refresh();
                    return;
                  }
                  item.app = path;
                }
                c.automaticIndex = -1;
                c.change();
              },
            ),
            IconButton(
              tooltip: t('Delete|حذف'),
              icon: const Icon(Icons.delete_outline),
              onPressed: s.profiles.length == 1
                  ? null
                  : () async {
                      if (await confirm(
                        'Delete this profile?|حذف هذا الملف؟',
                      )) {
                        final prev = s.profiles[s.selected];
                        s.profiles.remove(item);
                        c.select(
                          s.profiles
                              .indexOf(prev)
                              .clamp(0, s.profiles.length - 1),
                        );
                      }
                    },
            ),
          ],
        ),
      ),
      inset: 13,
      color: selected ? tint : surface,
    );
  }

  Widget devices() {
    String hex(String k) => ((c.pad[k] ?? 0) as int)
        .toRadixString(16)
        .padLeft(4, '0')
        .toUpperCase();
    String yes(bool v) => t(v ? 'Confirmed|مؤكد' : 'Unconfirmed|غير مؤكد');
    return col([
      box(
        col([
          row(
            title('Device diagnostics|تشخيص الجهاز'),
            button(
              'Rescan|إعادة فحص',
              Icons.refresh,
              c.busy ? null : () => c.scan(rescan: true),
            ),
          ),
          if (c.busy) const LinearProgressIndicator(),
          gap(),
          txt(c.model, strong: true, size: 19),
          gap(6),
          pill(c.compatibility, c.capable ? accent : warn),
          divider(),
          if (c.capable) ...[
            detail('Driver interface|واجهة التعريف', 'Windows HID  ·  0D / 05'),
            if ((c.pad['driver'] ?? '').isNotEmpty)
              detail(
                'Driver|التعريف',
                "${c.pad['driver']}   ${c.pad['version']}",
              ),
            detail('VID / PID', '${hex('vendor')} / ${hex('product')}'),
            detail(
              'Logical range|النطاق المنطقي',
              '${c.pad['x']} × ${c.pad['y']}',
            ),
            detail('Report size|حجم التقرير', '${c.pad['report']} B'),
          ],
          detail(
            'Raw Input registration|تسجيل الإدخال الخام',
            yes(c.pad['registered'] == true),
          ),
          detail(
            'Contact coordinates|إحداثيات اللمس',
            yes(c.pad['seen'] == true),
          ),
          detail(
            'Background input|الإدخال في الخلفية',
            yes(c.pad['bg'] == true),
          ),
          txt(
            t(
              'Move a finger on the pad while another window is active to verify background reception.|حرّك إصبعًا على اللوحة أثناء استخدام نافذة أخرى للتحقق من الاستقبال في الخلفية.',
            ),
            color: gray,
          ),
        ]),
      ),
      gap(),
      box(
        col([
          title('System capabilities|إمكانات النظام'),
          gap(),
          detail('Core Audio', percent('audio')),
          detail(s.ddc ? 'DDC/CI' : 'WMI', percent('screen')),
          detail('LampArray', percent('keys')),
          detail('Media session|جلسة الوسائط', yes(c.values['media'] != null)),
          detail('Seeking|تغيير موضع التشغيل', yes(c.available('fwd'))),
          detail('Playback speed|سرعة التشغيل', yes(c.available('faster'))),
          divider(),
          keyboardOptions(),
          divider(),
          playerOptions(),
        ]),
      ),
    ]);
  }

  Widget detail(String name, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: row(txt(t(name), color: gray), txt(v, strong: true)),
  );
  Widget stepControl(bool audio) => col([
    slider(
      audio
          ? 'Volume per step|مقدار تغيير الصوت'
          : 'Brightness per step|مقدار تغيير السطوع',
      audio ? s.volume : s.brightness,
      1,
      25,
      (v) {
        if (audio) {
          s.volume = v;
        } else {
          s.brightness = v;
        }
      },
    ),
    txt(
      t(
        audio
            ? 'Volume speed|سرعة تغيير الصوت'
            : 'Brightness speed|سرعة تغيير السطوع',
      ),
      strong: true,
    ),
    gap(8),
    Directionality(
      textDirection: TextDirection.ltr,
      child: choices(
        speeds.indexOf(audio ? s.volumeSpeed : s.brightnessSpeed),
        const ['0.5×', '0.75×', '1×', '1.5×', '2×'],
        (i) {
          if (audio) {
            s.volumeSpeed = speeds[i];
          } else {
            s.brightnessSpeed = speeds[i];
          }
          c.change();
        },
      ),
    ),
    gap(12),
  ]);
  Widget settings() => col([
    box(
      col([
        title('General|عام'),
        gap(10),
        choices(s.ar ? 0 : 1, ['العربية', 'English'], (i) {
          s.ar = i == 0;
          c.change();
        }),
        toggle(
          'Start hidden at sign-in|التشغيل المخفي عند تسجيل الدخول',
          c.pad['startup'] == true,
          c.startup,
        ),
        row(
          txt(t('Dark mode|الوضع الداكن'), strong: true),
          Builder(
            builder: (button) => Semantics(
              label: t('Dark mode|الوضع الداكن'),
              child: Switch(
                value: s.dark,
                onChanged: (v) => toggleTheme(button, v),
              ),
            ),
          ),
        ),
        toggle('Reduce motion|تقليل الحركة', !s.motion, (v) {
          s.motion = !v;
          c.change();
        }),
        toggle(
          'Performance mode|وضع الأداء',
          s.eco,
          (v) {
            s.eco = v;
            c.change();
          },
          hint:
              'Disable motion effects and reduce live refresh frequency.|إيقاف تأثيرات الحركة وخفض تردد تحديث الاختبار المباشر.',
        ),
        toggle(
          'Keyboard alternatives|اختصارات بديلة',
          s.hotkeys,
          (v) {
            s.hotkeys = v;
            c.change();
          },
          hint:
              'Ctrl + Alt + F7 / F8 • Volume − / +     F9 / F10 • Brightness − / +|Ctrl + Alt + F7 / F8 للصوت و F9 / F10 للسطوع',
        ),
        toggle(
          'Use external monitor (DDC/CI)|استخدام شاشة خارجية',
          s.ddc,
          (v) {
            s.ddc = v;
            c.change();
            c.scan();
          },
          hint:
              'First monitor reporting brightness control, instead of internal WMI.|أول شاشة تعلن دعم DDC/CI للتحكم بالسطوع بدلاً من الشاشة الداخلية.',
        ),
        divider(),
        title('Swipe controls|التحكم بالسحب'),
        txt(
          t(
            'Step sets the amount. Speed sets how quickly steps repeat. 1× keeps the original timing.|الخطوة تحدد مقدار التغيير، والسرعة تحدد تكراره أثناء السحب والثبات عند النهاية. السرعة الأصلية 1×.',
          ),
          size: 13,
          color: gray,
        ),
        stepControl(true),
        stepControl(false),
      ]),
    ),
    gap(),
    Wrap(
      spacing: 12,
      runSpacing: 10,
      children: [
        button('Restore defaults|استعادة الافتراضيات', Icons.restore, () async {
          if (await confirm(
            'Reset all profiles and preferences? Startup is preserved.|إعادة ضبط جميع الملفات والتفضيلات؟ سيبقى خيار بدء التشغيل دون تغيير.',
          )) {
            c.reset();
          }
        }),
        button(
          'Quit TACTORA|إنهاء تاكتورا',
          Icons.power_settings_new,
          () => c.invoke('exit'),
        ),
      ],
    ),
  ]);
  Widget about() => box(
    col([
      Row(
        children: [
          Image.asset('assets/tactora.png', width: 76),
          gap(),
          col([
            txt('TACTORA', size: 27, strong: true),
            txt('0.9.4+5   /   Windows x64', color: gray),
            txt('© 2026 TACTORA', color: gray, size: 12),
          ]),
        ],
      ),
      gap(),
      title('Every Edge. More Control.|كل حافة تمنحك تحكمًا أكبر.'),
      divider(),
      title('Privacy|الخصوصية'),
      gap(8),
      txt(
        t(
          'Settings and optional app links remain on this PC. Touch coordinates are processed in memory. No account, cloud service or analytics.|تبقى الإعدادات وروابط التطبيقات الاختيارية على هذا الجهاز. تُعالج إحداثيات اللمس في الذاكرة. لا يتطلب حسابًا ولا يستخدم خدمة سحابية أو تحليلات.',
        ),
        color: gray,
      ),
      divider(),
      txt(
        t(
          'Unsigned release candidate. No update channel is configured. Close hides the window. Quit from the tray or Settings.|نسخة مرشحة غير موقّعة. لا توجد قناة تحديث مهيأة. الإغلاق يخفي النافذة. للخروج النهائي استخدم أيقونة النظام أو الإعدادات.',
        ),
        color: gray,
      ),
      gap(),
      button(
        'Open source licenses|تراخيص المصادر المفتوحة',
        Icons.description_outlined,
        () => showLicensePage(
          context: context,
          applicationName: 'TACTORA',
          applicationVersion: '0.9.4',
        ),
      ),
    ]),
  );
}
