(function () {
  var dict = {
    zh_TW: {
      // 01-hero
      s01_title: "為直覺、美感與日常體驗而生",
      s01_lead: "<b>VelOS</b> 以「現代、美觀、易用」為最高原則——不被傳統教條束縛，也不讓繁瑣限制阻礙日常體驗。從絲滑磨砂玻璃桌面、橫向無限滾動視窗，到圖形化軟體商店與跨裝置互聯，安裝當下即時取得最新系統，裝好就能直接享受。",
      s01_p1: "絲滑動畫與磨砂玻璃美學",
      s01_p2: "無限橫向滾動工作區",
      s01_p3: "視覺化應用商店",
      s01_p4: "跨裝置協作 & 觸控板精調",
      s01_note: "自動偵測 Intel / AMD / NVIDIA 硬體 • 單一使用者體驗極致優化",

      // 02-desktop-anim
      s02_title: "完整桌面體驗，從開機到切換都如絲般順滑",
      s02_pill: "動態桌布取色 • 物理動畫曲線",

      // 03-scrolling
      s03_title: "無限橫向滾動，告別視窗重疊與空間壓迫",
      s03_lead: "傳統堆疊視窗總是互相遮擋，而一般平鋪模式只要多開幾個視窗就會被壓縮到幾乎無法操作。VelOS 採用寬廣的橫向滾動設計，每個視窗都保持舒適比例，一滑即達。",
      s03_old: "<b>傳統模式</b><br/>互相遮擋或被擠得過小",
      s03_new: "<b>VelOS 滾動</b><br/>寬廣展開、順手直覺切換",

      // 04-shortcuts
      s04_title: "豐富預設按鍵綁定，常用功能一鍵直達",
      s04_lead: "不必自己從頭寫設定檔，我們已經為您規劃好順手實用的快速鍵組合。不論工作還是日常瀏覽，雙手不離鍵盤就能流暢掌控全局。",
      s04_k1: "瀏覽器<span>一鍵開啟網頁視窗</span>",
      s04_k2: "終端機<span>即時喚出命令面板</span>",
      s04_k3: "檔案管理器<span>快速瀏覽本機檔案</span>",
      s04_k4: "AI 助手<span>隨時喚起智慧輔助</span>",

      // 05-glass
      s05_title: "精心調校的磨砂玻璃質感層次",
      s05_lead: "針對透明度、背景模糊半徑與邊框高光逐一微調，讓頂部狀態列、啟動器與系統面板呈現通透高級的質感，同時確保文字永遠清晰易讀。",

      // 06-boot
      s06_title: "全面重構的自啟動與登入載入體驗",
      s06_lead: "登入後直到桌面元件與桌布完全載入前的短暫空檔，由專屬 Splash 畫面優雅過渡，徹底告別黑畫面與畫面殘缺閃爍；搭配更穩固的自啟動架構，一切開機步驟都在背景井然有序地完成。",
      s06_f1: "<b>無縫登入過渡（Splash）</b>：遮蔽桌面與桌布載入前的黑畫面與閃爍",
      s06_f2: "<b>系統級執行權限支援</b>：背景服務與系統工具穩定可靠地啟動",
      s06_f3: "<b>完整圖形化配置</b>：滑鼠勾選即可直覺管理所有開機自啟動項目",

      // 07-pamac
      s07_title: "如行動裝置般直覺的視覺化應用安裝",
      s07_lead: "誰說在 Linux 上安裝軟體一定要打開終端機敲指令？VelOS 預裝圖形化的 <b>Pamac</b> 應用商店，從搜尋、查看簡介到一鍵安裝與更新，全部視覺化完成。",
      s07_p1: "官方軟體庫",
      s07_p2: "AUR 社群應用",
      s07_p3: "Flatpak 沙盒應用",
      s07_card_t: "搭配 Gear Lever 管理 AppImage",
      s07_card_d: "下載回來的免安裝程式自動建立桌面捷徑，還能一鍵檢查並更新版本。",

      // 08-twindesk
      s08_title: "內建 TwinDesk，多裝置無縫互聯",
      s08_lead: "原生內建最新版 <b>TwinDesk</b>，輕鬆串聯桌機、筆電與手機設備。把多台裝置融合成一個工作台，日常跨裝置協作從容無縫。",
      s08_p1: "滑鼠鍵盤共享",
      s08_p2: "剪貼簿同步",
      s08_p3: "跨機檔案傳輸",
      s08_p4: "螢幕延伸",
      s08_card_t: "隨系統套件自動保持最新",
      s08_card_d: "透過 Pamac 應用商店或系統更新即可直接升級 TwinDesk，無需手動下載覆蓋。",

      // 09-scrcpy
      s09_title: "超低延遲手機畫面鏡像，大螢幕直接操控",
      s09_lead: "內建高效率的 <b>Scrcpy</b> 引擎，並搭配原創開發的圖形化 <b>Scrcpy Launcher</b>，把複雜的命令列參數化繁為簡，插上手機或無線連線就能流暢操控。",
      s09_s1: "<b>極低延遲</b><span>高幀率即時同步</span>",
      s09_s2: "<b>圖形啟動器</b><span>滑鼠點選即連線</span>",
      s09_s3: "<b>雙向操作</b><span>電腦鍵鼠直接打字</span>",

      // 10-fcitx5
      s10_title: "獨家訂製 Material You 膠囊輸入法",
      s10_lead: "將 Fcitx5 候選字視窗重新打磨為圓潤輕盈的膠囊造型，與系統 Material You 風格一脈相承，每一次打字都是視覺享受。",
      s10_c1_t: "注音與繁簡即裝即用",
      s10_c1_d: "內建 Rime 注音與常用中文方案，無需額外調整環境變數。",
      s10_c2_t: "預設蘋果風格字體排版",
      s10_c2_d: "預設採用蘋果系統字體搭配完整預裝字庫，候選字與介面文字皆清晰圓潤。",

      // 11-more
      s11_title: "更多隱藏在細節裡的用心打磨",
      s11_lead: "從觸控板微調到模組化結構，處處兼顧日常手感與進階彈性。",
      s11_c1_t: "Apple Magic Trackpad 手感精調",
      s11_c1_d: "專為巧控板調校滑動曲線與雙段壓感回饋，在 Linux 上幾乎 100% 還原 macOS 的跟手與清脆按壓體驗。",
      s11_c2_t: "更自由的獨立螢幕圓角控件",
      s11_c2_d: "預設使用 Dux Shell 內建螢幕圓角，另附帶具經典圓角與科技感切角選擇及自訂配色的獨立版控件，可隨時切換開啟。",
      s11_c3_t: "完全模組化 Niri 配置框架",
      s11_c3_d: "將快速鍵、視窗規則、啟動項與外觀拆分為獨立模組，清晰易讀，方便日後按需擴充客製。",
      s11_c4_t: "更多客製系統模組與進度日誌",
      s11_c4_d: "包含電源調優、專屬開機動畫與新帳號配置繼承支援；安裝中隨時點擊右上角「顯示詳細日誌」查看進度。"
    },

    zh_CN: {
      s01_title: "为直觉、美感与日常体验而生",
      s01_lead: "<b>VelOS</b> 以「现代、美观、易用」为最高原则——不被传统教条束缚，也不让繁琐限制阻碍日常体验。从丝滑磨砂玻璃桌面、横向无限滚动窗口，到图形化软件商店与跨设备互联，安装当下实时获取最新系统，装好就能直接享受。",
      s01_p1: "丝滑动画与磨砂玻璃美学",
      s01_p2: "无限横向滚动工作区",
      s01_p3: "点鼠标装软件",
      s01_p4: "跨设备协作 & 触控板精调",
      s01_note: "自动检测 Intel / AMD / NVIDIA 硬件 • 单一用户体验极致优化",

      s02_title: "完整桌面体验，从开机到切换都如丝般顺滑",
      s02_pill: "动态壁纸取色 • 物理动画曲线",

      s03_title: "无限横向滚动，窗口不再挤成一团",
      s03_lead: "传统堆叠窗口总是互相遮挡，而一般平铺模式只要多开几个窗口就会被压缩到几乎无法操作。VelOS 采用宽广的横向滚动设计，每个窗口都保持舒适比例，一滑即达。",
      s03_old: "<b>传统模式</b><br/>互相遮挡或被挤得过小",
      s03_new: "<b>VelOS 滚动</b><br/>宽广展开、顺手直觉切换",

      s04_title: "丰富默认按键绑定，常用功能一键直达",
      s04_lead: "不必自己从头写配置文件，我们已经为您规划好顺手实用的快捷键组合。不论工作还是日常浏览，双手不离键盘就能流畅掌控全局。",
      s04_k1: "浏览器<span>一键开启网页窗口</span>",
      s04_k2: "终端机<span>即时唤出命令面板</span>",
      s04_k3: "文件管理器<span>快速浏览本地文件</span>",
      s04_k4: "AI 助手<span>随时唤起智能辅助</span>",

      s05_title: "精心调校的磨砂玻璃视觉层次",
      s05_lead: "针对透明度、背景模糊半径与边框高光逐一微调，让顶部状态栏、启动器与系统面板呈现通透高级的质感，同时确保文字永远清晰易读。",

      s06_title: "全面重构的自启动与登录加载体验",
      s06_lead: "登录后直到桌面组件与壁纸完全加载前的短暂空窗，由专属 Splash 画面优雅过渡，彻底告别黑屏与画面残缺闪烁；搭配更稳固的自启动架构，一切开机步骤都在后台井然有序地完成。",
      s06_f1: "<b>无缝登录过渡（Splash）</b>：遮蔽桌面与壁纸加载前的黑屏与闪烁",
      s06_f2: "<b>系统级执行权限支持</b>：后台服务与系统工具稳定可靠地启动",
      s06_f3: "<b>完整图形化配置</b>：鼠标勾选即可直觉管理所有开机自启动项目",

      s07_title: "像手机一样，点鼠标就能装应用",
      s07_lead: "谁说在 Linux 上安装软件一定要打开终端敲命令？VelOS 预装图形化的 <b>Pamac</b> 应用商店，从搜索、查看简介到一键安装与更新，全部可视化完成。",
      s07_p1: "官方软件库",
      s07_p2: "AUR 社区应用",
      s07_p3: "Flatpak 沙盒应用",
      s07_card_t: "搭配 Gear Lever 管理 AppImage",
      s07_card_d: "下载回来的免安装程序自动创建桌面快捷方式，还能一键检查并更新版本。",

      s08_title: "内置 TwinDesk，多设备无缝互联",
      s08_lead: "开箱即附带最新版 <b>TwinDesk</b>，轻松串联台式机、笔记本与手机设备。把多台设备融合成一个工作台，日常切换不再手忙脚乱。",
      s08_p1: "鼠标键盘共享",
      s08_p2: "剪贴板同步",
      s08_p3: "跨机文件传输",
      s08_p4: "屏幕延伸",
      s08_card_t: "随系统软件包自动保持最新",
      s08_card_d: "通过 Pamac 应用商店或系统更新即可直接升级 TwinDesk，无需手动下载覆盖。",

      s09_title: "超低延迟手机投屏，大屏幕直接操控",
      s09_lead: "内置高效率的 <b>Scrcpy</b> 引擎，并搭配原创开发的图形化 <b>Scrcpy Launcher</b>，把复杂的命令行参数化繁为简，插上手机或无线连接就能流畅操控。",
      s09_s1: "<b>极低延迟</b><span>高帧率实时同步</span>",
      s09_s2: "<b>图形启动器</b><span>鼠标点选即连接</span>",
      s09_s3: "<b>双向操作</b><span>电脑键鼠直接打字</span>",

      s10_title: "独家定制 Material You 胶囊输入法",
      s10_lead: "将 Fcitx5 候选词窗口重新打磨为圆润轻盈的胶囊造型，与系统 Material You 风格一脉相承，每一次打字都是视觉享受。",
      s10_c1_t: "拼音与繁简即装即用",
      s10_c1_d: "内置 Rime 与常用中文输入方案，无需额外调整环境变量。",
      s10_c2_t: "默认苹果风格字体排版",
      s10_c2_d: "默认采用苹果系统字体搭配完整预装字库，候选词与界面文字皆清晰圆润。",

      s11_title: "更多隐藏在细节里的用心打磨",
      s11_lead: "从触控板微调到模块化结构，处处兼顾日常手感与进阶弹性。",
      s11_c1_t: "Apple Magic Trackpad 手感精调",
      s11_c1_d: "专为妙控板调校滑动曲线与双段压感反馈，在 Linux 上几乎 100% 还原 macOS 的跟手与清脆按压体验。",
      s11_c2_t: "更自由的独立屏幕圆角控件",
      s11_c2_d: "默认使用 Dux Shell 内置屏幕圆角，另附带具经典圆角与科技感切角选择及自定义配色的独立版控件，可随时切换开启。",
      s11_c3_t: "完全模块化 Niri 配置框架",
      s11_c3_d: "将快捷键、窗口规则、启动项与外观拆分为独立模块，清晰易读，方便日后按需扩展定制。",
      s11_c4_t: "更多定制系统模块与进度日志",
      s11_c4_d: "包含电源调优、专属开机动画与新账号配置继承支持；安装中随时点击右上角「显示详细日志」查看进度。"
    },

    en_US: {
      s01_title: "Crafted for Intuition, Beauty & Daily Flow",
      s01_lead: "<b>VelOS</b> puts modern aesthetics and effortless usability first—free from rigid dogma and needless friction. Enjoy silky frosted-glass visuals, infinite scrolling workspaces, a visual app store, and seamless cross-device tools right out of the box.",
      s01_p1: "Fluid Motion & Frosted Glass",
      s01_p2: "Infinite Scrolling Workspace",
      s01_p3: "Point-and-Click App Store",
      s01_p4: "Cross-Device & Trackpad Tuning",
      s01_note: "Auto-detects Intel / AMD / NVIDIA • Optimized for Single-User Desktops",

      s02_title: "A Complete Desktop Experience with Effortless Motion",
      s02_pill: "Dynamic Wallpaper Colors • Physics Curves",

      s03_title: "Infinite Horizontal Scrolling — No Cramped Windows",
      s03_lead: "Traditional stacked windows bury each other, while classic tiling squeezes windows until they're barely usable. VelOS uses a spacious horizontal scrolling workspace so every window stays comfortable and one swipe away.",
      s03_old: "<b>Traditional Modes</b><br/>Overlapping or squeezed too small",
      s03_new: "<b>VelOS Scrolling</b><br/>Full-width clarity, effortless switching",

      s04_title: "Thoughtful Default Keybindings, One Key Away",
      s04_lead: "No need to write configs from scratch—practical shortcuts are mapped out of the box so you can launch your browser, terminal, file manager, or AI assistant in a split second.",
      s04_k1: "Browser<span>Instant web access</span>",
      s04_k2: "Terminal<span>Quick command launch</span>",
      s04_k3: "File Manager<span>Browse local files fast</span>",
      s04_k4: "AI Assistant<span>Smart help on demand</span>",

      s05_title: "Refined Frosted-Glass Depth & Clarity",
      s05_lead: "Transparency, backdrop blur radius, and subtle highlights are carefully tuned across the bar, launcher, and control panels—delivering a crisp, airy look without sacrificing legibility.",

      s06_title: "Refactored Startup & Seamless Post-Login Splash",
      s06_lead: "Right after login, a dedicated Splash smoothly bridges the brief moment until all desktop widgets and wallpapers finish loading—eliminating black screens and flicker, backed by a clean GUI startup manager.",
      s06_f1: "<b>Seamless Splash Transition</b>: Masks post-login black frames and widget pop-in",
      s06_f2: "<b>System-Level Exec Support</b>: Reliable background services and system tools",
      s06_f3: "<b>Full GUI Configuration</b>: Toggle and manage startup items with clicks",

      s07_title: "Install Apps Like a Phone—No Terminal Required",
      s07_lead: "Who says Linux requires typing commands to install software? VelOS pre-installs the visual <b>Pamac</b> store so you can browse, install, and update apps with simple clicks.",
      s07_p1: "Official Repos",
      s07_p2: "AUR Community",
      s07_p3: "Flatpak Sandbox",
      s07_card_t: "Gear Lever for AppImages",
      s07_card_d: "Portable AppImage files integrate cleanly into your app launcher with easy update checks.",

      s08_title: "Built-in TwinDesk for Seamless Multi-Device Flow",
      s08_lead: "Pre-installed with <b>TwinDesk</b> to bridge your desktop, laptop, and phone into one unified workspace—no more juggling peripherals across machines.",
      s08_p1: "Shared Mouse & Keyboard",
      s08_p2: "Clipboard Sync",
      s08_p3: "File Transfer",
      s08_p4: "Screen Sharing",
      s08_card_t: "Updates Automatically with System",
      s08_card_d: "Keep TwinDesk up to date directly through Pamac or regular system updates.",

      s09_title: "Ultra-Low-Latency Phone Mirroring & Control",
      s09_lead: "Powered by <b>Scrcpy</b> paired with a custom graphical <b>Scrcpy Launcher</b>—plug in or connect wirelessly and control your Android phone smoothly from your desktop.",
      s09_s1: "<b>Ultra-Low Latency</b><span>High-FPS live sync</span>",
      s09_s2: "<b>Visual Launcher</b><span>One-click connect</span>",
      s09_s3: "<b>Two-Way Input</b><span>Type with PC keyboard</span>",

      s10_title: "Custom Material You Capsule Theme for Fcitx5",
      s10_lead: "A bespoke rounded capsule candidate bar for Fcitx5 that blends seamlessly with your Material You desktop palette—making every keystroke a visual treat.",
      s10_c1_t: "CJK Input Out of the Box",
      s10_c1_d: "Pre-configured Rime and Chinese input methods with zero manual env setup.",
      s10_c2_t: "Apple-Style Default Typography",
      s10_c2_d: "Uses Apple system fonts by default alongside a rich pre-installed font library.",

      s11_title: "Thoughtful Craft in Every Detail",
      s11_lead: "From trackpad feel to modular architecture, designed for both daily comfort and flexibility.",
      s11_c1_t: "Apple Magic Trackpad Tuning",
      s11_c1_d: "Custom scroll curves and dual-stage force-click feedback, restoring nearly 100% of macOS trackpad feel on Linux.",
      s11_c2_t: "Optional Chamfered Screen Corners",
      s11_c2_d: "Uses Dux Shell's built-in rounded corners by default, plus a standalone widget offering classic rounded or sci-fi chamfered corners with custom colors.",
      s11_c3_t: "Fully Modular Niri Config",
      s11_c3_d: "Keybinds, window rules, startup tasks, and styling are cleanly split into modules for effortless customization.",
      s11_c4_t: "Custom System Modules & Live Logs",
      s11_c4_d: "Includes power tuning, custom boot splash, and new-user inheritance; click \"Show Details\" anytime to view install logs."
    },

    ja_JP: {
      s01_title: "直感・美しさ・日常の快適さのために",
      s01_lead: "<b>VelOS</b> は「モダン・美しい・使いやすい」を最優先に設計。窮屈な固定観念にとらわれず、すりガラスのデスクトップ、無限横スクロール、アプリストア、デバイス間連携を最初から快適に楽しめます。",
      s01_p1: "滑らかな動きとすりガラス美学",
      s01_p2: "無限横スクロール作業空間",
      s01_p3: "クリックでアプリ導入",
      s01_p4: "デバイス連携 & トラックパッド最適化",
      s01_note: "Intel / AMD / NVIDIA 自動検出 • シングルユーザー体験を極限まで最適化",

      s02_title: "起動から操作まで、すべてが滑らかなデスクトップ体験",
      s02_pill: "壁紙連動カラー • 物理アニメーション",

      s03_title: "無限横スクロールで、ウィンドウが窮屈にならない",
      s03_lead: "従来の重ね合わせではウィンドウが隠れ、一般的なタイリングでは数が増えると極端に狭くなります。VelOS の横スクロール配置なら常に快適な幅を保てます。",
      s03_old: "<b>従来の方式</b><br/>重なり合うか狭く押し潰される",
      s03_new: "<b>VelOS スクロール</b><br/>広い視界のまま直感的に切替",

      s04_title: "実用的なショートカットキーを標準搭載",
      s04_lead: "設定ファイルを一から書く必要はありません。ブラウザ、端末、ファイル管理、AI アシスタントまでワンキーで即座に呼び出せます。",
      s04_k1: "ブラウザ<span>ワンキーで即起動</span>",
      s04_k2: "ターミナル<span>コマンドを素早く呼び出し</span>",
      s04_k3: "ファイル管理<span>ローカルファイルを閲覧</span>",
      s04_k4: "AI アシスタント<span>いつでもスマート支援</span>",

      s05_title: "緻密に調整されたすりガラスの質感",
      s05_lead: "透明度・ぼかし半径・ハイライトを細部まで調整し、バーやランチャーに透明感のある高級感と高い視認性を両立しました。",

      s06_title: "再構築された起動構成とシームレスなスプラッシュ",
      s06_lead: "ログイン後、デスクトップや壁紙の読み込みが完了するまでのわずかな黒画面やちらつきを専用スプラッシュで覆い、美しい GUI で自動起動を管理できます。",
      s06_f1: "<b>シームレスなスプラッシュ</b>：ログイン直後の黒画面やちらつきを解消",
      s06_f2: "<b>システム権限実行サポート</b>：バックグラウンドやシステムツールを安定動作",
      s06_f3: "<b>完全 GUI 設定</b>：マウス操作だけで自動起動項目を管理",

      s07_title: "スマホのようにクリックでアプリをインストール",
      s07_lead: "Linux でアプリを入れるのにコマンドは不要です。グラフィカルな <b>Pamac</b> ストアを標準搭載し、検索から更新まで直感的に行えます。",
      s07_p1: "公式リポジトリ",
      s07_p2: "AUR コミュニティ",
      s07_p3: "Flatpak アプリ",
      s07_card_t: "Gear Lever で AppImage 管理",
      s07_card_d: "AppImage もワンクリックでメニュー統合やアップデート確認が可能です。",

      s08_title: "TwinDesk 標準搭載でデバイス間をシームレス接続",
      s08_lead: "最新版 <b>TwinDesk</b> をあらかじめ導入。PC・ノート・スマホ間でマウスやキーボード、クリップボード、ファイルをシームレスに共有できます。",
      s08_p1: "マウス・キーボード共有",
      s08_p2: "クリップボード同期",
      s08_p3: "ファイル転送",
      s08_p4: "画面共有",
      s08_card_t: "システム更新で常に最新",
      s08_card_d: "Pamac ストアや通常のシステム更新でそのまま最新化できます。",

      s09_title: "超低遅延のスマホ画面ミラーリング＆操作",
      s09_lead: "高速な <b>Scrcpy</b> と専用 GUI <b>Scrcpy Launcher</b> を標準搭載。有線・無線で Android 端末を大画面から快適に操作できます。",
      s09_s1: "<b>超低遅延</b><span>高フレームレート同期</span>",
      s09_s2: "<b>GUI ランチャー</b><span>クリックで簡単接続</span>",
      s09_s3: "<b>双方向入力</b><span>PC の文字入力に対応</span>",

      s10_title: "独自 Material You カプセル型入力テーマ",
      s10_lead: "Fcitx5 の変換候補ウィンドウを丸みのあるカプセルデザインに刷新し、デスクトップ全体と調和する美しい入力体験を提供します。",
      s10_c1_t: "日本語・中国語入力に対応",
      s10_c1_d: "環境変数の手動設定なしですぐに入力を始められます。",
      s10_c2_t: "Apple スタイルの標準フォント",
      s10_c2_d: "Apple 系フォントを既定採用し、文字が滑らかで読みやすく表示されます。",

      s11_title: "細部までこだわったシステムチューニング",
      s11_lead: "トラックパッドの感触からモジュール構成まで、使いやすさと拡張性を両立しました。",
      s11_c1_t: "Apple Magic Trackpad 精密調整",
      s11_c1_d: "スクロール曲線と二段階感圧フィードバックを調整し、macOS の操作感をほぼ 100% 再現。",
      s11_c2_t: "独立した角丸・面取り画面コントロール",
      s11_c2_d: "標準では Dux Shell 内蔵の角丸を使用し、SF 風の面取りや配色変更が可能な独立版も切り替えられます。",
      s11_c3_t: "完全モジュール化 Niri 設定",
      s11_c3_d: "キーバインドやウィンドウ規則が整理されており、将来のカスタマイズも容易です。",
      s11_c4_t: "カスタムモジュールと詳細ログ",
      s11_c4_d: "電源最適化や起動画面を搭載。インストール中は右上の「詳細ログを表示」で確認できます。"
    },

    ko_KR: {
      s01_title: "직관, 아름다움, 일상의 즐거움을 위한 설계",
      s01_lead: "<b>VelOS</b> 는 '현대적·아름다움·쉬움'을 최우선으로 합니다. 낡은 관습이나 불필요한 제약 없이, 반투명 글래스 데스크톱, 무한 가로 스크롤, 앱 스토어, 기기 간 연동을 바로 누릴 수 있습니다.",
      s01_p1: "부드러운 모션과 글래스 미학",
      s01_p2: "무한 가로 스크롤 작업 공간",
      s01_p3: "클릭으로 앱 설치",
      s01_p4: "기기 연동 & 트랙패드 정밀 튜닝",
      s01_note: "Intel / AMD / NVIDIA 자동 감지 • 단일 사용자 환경에 극대화된 최적화",

      s02_title: "부팅부터 창 전환까지 매끄러운 데스크톱 경험",
      s02_pill: "배경화면 연동 컬러 • 물리 애니메이션",

      s03_title: "무한 가로 스크롤, 좁아지는 창은 이제 그만",
      s03_lead: "기존 겹치기 방식은 창을 가리고, 일반 타일링은 창이 많아지면 너무 작아집니다. VelOS 의 가로 스크롤 작업 공간은 모든 창을 여유로운 크기로 유지합니다.",
      s03_old: "<b>기존 방식</b><br/>창이 겹치거나 너무 작아짐",
      s03_new: "<b>VelOS 스크롤</b><br/>넓은 화면 그대로 매끄러운 전환",

      s04_title: "풍부한 기본 단축키, 자주 쓰는 기능을 한 번에",
      s04_lead: "직접 설정 파일을 작성할 필요 없이 브라우저, 터미널, 파일 관리자, AI 도우미까지 직관적인 단축키로 즉시 실행할 수 있습니다.",
      s04_k1: "브라우저<span>단축키로 즉시 실행</span>",
      s04_k2: "터미널<span>명령창 바로 열기</span>",
      s04_k3: "파일 관리자<span>로컬 파일 빠르게 탐색</span>",
      s04_k4: "AI 어시스턴트<span>언제든 스마트 지원</span>",

      s05_title: "섬세하게 다듬어진 반투명 글래스 질감",
      s05_lead: "투명도, 배경 흐림 반경, 테두리 하이라이트를 세밀하게 조율해 상단 바와 런처가 고급스럽고 선명하게 표현됩니다.",

      s06_title: "완전히 재구성된 시작 관리 및 스플래시 전환",
      s06_lead: "로그인 직후 데스크톱과 배경화면이 완전히 로드될 때까지의 검은 화면과 깜빡임을 전용 Splash 로 가려주며, GUI 로 시작 프로그램을 손쉽게 관리합니다.",
      s06_f1: "<b>매끄러운 Splash 전환</b>: 로그인 직후 검은 화면과 깜빡임 차단",
      s06_f2: "<b>시스템 권한 실행 지원</b>: 백그라운드 서비스와 도구 안정 구동",
      s06_f3: "<b>완전한 GUI 설정</b>: 클릭만으로 시작 항목 관리",

      s07_title: "스마트폰처럼 클릭 한 번으로 앱 설치",
      s07_lead: "리눅스라고 꼭 명령어를 쳐야 할까요? 그래픽 기반 <b>Pamac</b> 스토어가 기본 탑재되어 검색부터 설치·업데이트까지 마우스로 끝납니다.",
      s07_p1: "공식 저장소",
      s07_p2: "AUR 커뮤니티",
      s07_p3: "Flatpak 앱",
      s07_card_t: "Gear Lever 로 AppImage 관리",
      s07_card_d: "다운로드한 AppImage 도 메뉴에 깔끔하게 등록하고 업데이트를 확인할 수 있습니다.",

      s08_title: "TwinDesk 기본 내장으로 기기 간 끊김 없는 연결",
      s08_lead: "최신 <b>TwinDesk</b> 가 기본 포함되어 데스크톱·노트북·모바일 간 마우스, 키보드, 클립보드, 파일을 자유롭게 공유할 수 있습니다.",
      s08_p1: "마우스/키보드 공유",
      s08_p2: "클립보드 동기화",
      s08_p3: "파일 전송",
      s08_p4: "화면 공유",
      s08_card_t: "시스템 업데이트로 자동 최신 유지",
      s08_card_d: "Pamac 스토어나 시스템 업데이트를 통해 손쉽게 최신 버전을 유지합니다.",

      s09_title: "초저지연 스마트폰 화면 미러링 및 제어",
      s09_lead: "고성능 <b>Scrcpy</b> 엔진과 전용 <b>Scrcpy Launcher</b> GUI 를 탑재해 유무선으로 스마트폰을 큰 화면에서 부드럽게 조작할 수 있습니다.",
      s09_s1: "<b>초저지연</b><span>고프레임 실시간 동기화</span>",
      s09_s2: "<b>그래픽 런처</b><span>클릭으로 간편 연결</span>",
      s09_s3: "<b>양방향 입력</b><span>PC 키보드로 바로 입력</span>",

      s10_title: "독점 Material You 캡슐형 입력기 테마",
      s10_lead: "Fcitx5 후보 단어 창을 둥글고 세련된 캡슐 디자인으로 다듬어 데스크톱의 Material You 색상과 완벽하게 어우러집니다.",
      s10_c1_t: "다양한 입력기 즉시 사용",
      s10_c1_d: "복잡한 환경 변수 설정 없이 바로 다국어 입력을 사용할 수 있습니다.",
      s10_c2_t: "Apple 스타일 기본 폰트",
      s10_c2_d: "Apple 시스템 폰트를 기본 적용해 선명하고 부드러운 가독성을 제공합니다.",

      s11_title: "보이지 않는 디테일까지 정성스럽게",
      s11_lead: "트랙패드 감도부터 모듈형 설정 구조까지 일상의 편안함과 확장성을 모두 담았습니다.",
      s11_c1_t: "Apple Magic Trackpad 정밀 튜닝",
      s11_c1_d: "스크롤 곡선과 2단계 포스 터치 피드백을 조율해 macOS 의 감각을 거의 100% 재현합니다.",
      s11_c2_t: "자유로운 화면 모서리 라운드 위젯",
      s11_c2_d: "기본 Dux Shell 내장 라운드 외에 SF 스타일 모깎기와 색상 커스텀이 가능한 독립 위젯도 선택할 수 있습니다.",
      s11_c3_t: "완전 모듈형 Niri 설정 프레임워크",
      s11_c3_d: "단축키, 창 규칙, 시작 항목이 모듈로 분리되어 유지보수와 커스텀이 쉽습니다.",
      s11_c4_t: "맞춤 시스템 모듈 및 실시간 로그",
      s11_c4_d: "전원 튜닝과 전용 부팅 화면을 제공하며, 오른쪽 위 버튼으로 설치 로그를 바로 볼 수 있습니다."
    },

    de_DE: {
      s01_title: "Gemacht für Intuition, Ästhetik & Alltag",
      s01_lead: "<b>VelOS</b> stellt modernes Design und mühelose Bedienbarkeit an erste Stelle – frei von starren Dogmen. Genießen Sie samtige Milchglas-Oberflächen, horizontales Endlos-Scrolling, einen grafischen App Store und nahtlose Gerätevernetzung.",
      s01_p1: "Flüssige Animationen & Milchglas",
      s01_p2: "Endloses horizontales Scrolling",
      s01_p3: "Apps per Mausklick",
      s01_p4: "Geräte-Sync & Trackpad-Tuning",
      s01_note: "Automatische Intel / AMD / NVIDIA-Erkennung • Optimiert für Einzelbenutzer",

      s02_title: "Komplettes Desktop-Erlebnis mit butterweichen Übergängen",
      s02_pill: "Dynamische Wallpaper-Farben • Physik-Kurven",

      s03_title: "Endloses horizontales Scrolling statt gequetschter Fenster",
      s03_lead: "Klassische Fenster überlagern sich, und normales Tiling quetscht Fenster bei vielen Apps winzig klein. VelOS scrollt horizontal – jedes Fenster behält seine komfortable Breite.",
      s03_old: "<b>Klassisch</b><br/>Überlappend oder zu schmal",
      s03_new: "<b>VelOS Scrolling</b><br/>Volle Übersicht mit einem Wisch",

      s04_title: "Durchdachte Shortcuts für alles Wichtige",
      s04_lead: "Kein manuelles Konfigurieren nötig: Browser, Terminal, Dateimanager und KI-Assistent sind direkt per Tastenkürzel erreichbar.",
      s04_k1: "Browser<span>Sofortiger Webzugriff</span>",
      s04_k2: "Terminal<span>Schnelle Befehlszeile</span>",
      s04_k3: "Dateimanager<span>Dateien blitzschnell öffnen</span>",
      s04_k4: "KI-Assistent<span>Smarte Hilfe jederzeit</span>",

      s05_title: "Fein abgestimmte Milchglas-Optik",
      s05_lead: "Transparenz, Weichzeichner und Lichtkanten sind über Leiste, Launcher und Panels hinweg harmonisch abgestimmt – edel und jederzeit gut lesbar.",

      s06_title: "Überarbeiteter Start & nahtloser Login-Splash",
      s06_lead: "Direkt nach der Anmeldung überbrückt ein Splash-Screen den kurzen Moment bis alle Widgets und das Hintergrundbild geladen sind – ganz ohne Flackern.",
      s06_f1: "<b>Nahtloser Splash</b>: Verdeckt kurze Lade-Artefakte nach dem Login",
      s06_f2: "<b>Systemweite Ausführung</b>: Zuverlässige Dienste und Systemtools",
      s06_f3: "<b>Komplette GUI-Verwaltung</b>: Autostarts bequem per Klick steuern",

      s07_title: "Apps installieren wie am Smartphone",
      s07_lead: "Wer sagt, dass man unter Linux Befehle tippen muss? Mit dem vorinstallierten <b>Pamac</b> App Store suchen, installieren und aktualisieren Sie Programme per Mausklick.",
      s07_p1: "Offizielle Repos",
      s07_p2: "AUR-Community",
      s07_p3: "Flatpak-Apps",
      s07_card_t: "Gear Lever für AppImages",
      s07_card_d: "Portable AppImage-Dateien werden sauber ins Menü integriert.",

      s08_title: "TwinDesk integriert für nahtlose Geräte-Verbindung",
      s08_lead: "<b>TwinDesk</b> verbindet Desktop, Laptop und Mobilgeräte – teilen Sie Maus, Tastatur, Zwischenablage und Dateien mühelos.",
      s08_p1: "Maus & Tastatur teilen",
      s08_p2: "Zwischenablage-Sync",
      s08_p3: "Dateitransfer",
      s08_p4: "Bildschirmteilung",
      s08_card_t: "Updates direkt über das System",
      s08_card_d: "Aktualisieren Sie TwinDesk bequem über Pamac oder Systemupdates.",

      s09_title: "Smartphone-Spiegelung mit minimaler Latenz",
      s09_lead: "<b>Scrcpy</b> mit dem eigenen grafischen <b>Scrcpy Launcher</b> macht drahtlose oder kabelgebundene Android-Steuerung am großen Bildschirm kinderleicht.",
      s09_s1: "<b>Minimale Latenz</b><span>Hohe Bildrate</span>",
      s09_s2: "<b>GUI-Launcher</b><span>Verbinden per Klick</span>",
      s09_s3: "<b>Direkte Eingabe</b><span>Tippen per PC-Tastatur</span>",

      s10_title: "Exklusives Material You Kapsel-Theme für Fcitx5",
      s10_lead: "Ein abgerundetes Kapsel-Design für Fcitx5, das sich nahtlos in die Material-You-Farben Ihres Desktops einfügt.",
      s10_c1_t: "Sofort einsatzbereit",
      s10_c1_d: "Vorkonfigurierte Eingabemethoden ohne manuelle Umgebungsvariablen.",
      s10_c2_t: "Apple-Stil als Standardschrift",
      s10_c2_d: "Nutzt standardmäßig Apple-Systemschriften für klare, ruhige Typografie.",

      s11_title: "Liebe zum Detail bis ins Systemfundament",
      s11_lead: "Vom Trackpad-Gefühl bis zur modularen Struktur – komfortabel und flexibel.",
      s11_c1_t: "Apple Magic Trackpad Tuning",
      s11_c1_d: "Abgestimmte Scroll-Kurven und zweistufiges Force-Click-Feedback für nahezu 100 % macOS-Gefühl.",
      s11_c2_t: "Optionale abgerundete/abgeschrägte Ecken",
      s11_c2_d: "Standardmäßig über Dux Shell, plus eigenständiges Widget mit Sci-Fi-Abschrägung und Farbwahl.",
      s11_c3_t: "Voll modularer Niri-Aufbau",
      s11_c3_d: "Tastenkürzel, Fensterregeln und Optik sauber in Module aufgeteilt.",
      s11_c4_t: "Systemmodule & Live-Protokoll",
      s11_c4_d: "Inklusive Energie-Optimierung und Boot-Splash; Details jederzeit oben rechts einsehbar."
    },

    fr_FR: {
      s01_title: "Pensé pour l'intuition, l'esthétique et le confort",
      s01_lead: "<b>VelOS</b> privilégie la beauté moderne et la simplicité au quotidien, sans dogmes rigides. Profitez d'un bureau en verre dépoli fluide, d'un défilement horizontal infini, d'une logithèque visuelle et d'outils multi-appareils.",
      s01_p1: "Animations fluides & verre dépoli",
      s01_p2: "Défilement horizontal infini",
      s01_p3: "Apps en un clic",
      s01_p4: "Multi-appareils & Trackpad affiné",
      s01_note: "Détection Intel / AMD / NVIDIA • Optimisé pour un usage mono-utilisateur",

      s02_title: "Un bureau complet aux animations d'une grande fluidité",
      s02_pill: "Couleurs adaptatives • Courbes physiques",

      s03_title: "Défilement horizontal infini, fini les fenêtres écrasées",
      s03_lead: "Les fenêtres empilées se masquent et le pavage classique les rétrécit trop vite. VelOS défile horizontalement pour garder chaque fenêtre large et confortable.",
      s03_old: "<b>Classique</b><br/>Superposées ou trop étroites",
      s03_new: "<b>Défilement VelOS</b><br/>Clarté et fluidité immédiates",

      s04_title: "Raccourcis clavier prêts à l'emploi",
      s04_lead: "Inutile d'écrire des fichiers de configuration : navigateur, terminal, gestionnaire de fichiers et assistant IA s'ouvrent d'une simple touche.",
      s04_k1: "Navigateur<span>Accès web instantané</span>",
      s04_k2: "Terminal<span>Invite de commande rapide</span>",
      s04_k3: "Fichiers<span>Parcourir vos dossiers</span>",
      s04_k4: "Assistant IA<span>Aide intelligente à la demande</span>",

      s05_title: "Effets de verre dépoli finement calibrés",
      s05_lead: "Transparence, flou d'arrière-plan et bordures lumineuses sont dosés avec soin pour allier élégance et lisibilité parfaite.",

      s06_title: "Démarrage refondu & écran Splash sans scintillement",
      s06_lead: "Après connexion, un Splash masque le bref instant de chargement du bureau et du fond d'écran, accompagné d'un gestionnaire graphique complet.",
      s06_f1: "<b>Transition Splash fluide</b> : élimine les écrans noirs après connexion",
      s06_f2: "<b>Droits système</b> : exécution fiable des services en arrière-plan",
      s06_f3: "<b>Configuration 100 % graphique</b> : gérez le démarrage à la souris",

      s07_title: "Installez vos logiciels comme sur smartphone",
      s07_lead: "Pas besoin de terminal ! Avec la boutique <b>Pamac</b> préinstallée, recherchez, installez et mettez à jour vos applications visuellement.",
      s07_p1: "Dépôts officiels",
      s07_p2: "Communauté AUR",
      s07_p3: "Applications Flatpak",
      s07_card_t: "Gear Lever pour AppImage",
      s07_card_d: "Intègre vos AppImages au menu avec suivi des mises à jour.",

      s08_title: "TwinDesk intégré pour relier tous vos appareils",
      s08_lead: "<b>TwinDesk</b> est prêt à l'emploi pour partager souris, clavier, presse-papiers et fichiers entre PC, Mac et mobile.",
      s08_p1: "Clavier & souris partagés",
      s08_p2: "Presse-papiers synchronisé",
      s08_p3: "Transfert de fichiers",
      s08_p4: "Partage d'écran",
      s08_card_t: "Mises à jour via le système",
      s08_card_d: "Gardez TwinDesk à jour directement depuis Pamac.",

      s09_title: "Contrôle mobile à très faible latence",
      s09_lead: "<b>Scrcpy</b> associé à notre lanceur graphique <b>Scrcpy Launcher</b> permet de piloter votre téléphone Android sur grand écran en un clic.",
      s09_s1: "<b>Latence minimale</b><span>Fluidité haute fréquence</span>",
      s09_s2: "<b>Lanceur graphique</b><span>Connexion en un clic</span>",
      s09_s3: "<b>Saisie directe</b><span>Tapez au clavier du PC</span>",

      s10_title: "Thème capsule Material You exclusif pour Fcitx5",
      s10_lead: "Une barre de saisie arrondie en capsule harmonisée avec votre palette Material You.",
      s10_c1_t: "Prêt dès l'installation",
      s10_c1_d: "Méthodes de saisie préconfigurées sans réglage manuel.",
      s10_c2_t: "Typographie style Apple par défaut",
      s10_c2_d: "Polices système Apple par défaut pour une lecture douce et nette.",

      s11_title: "Un soin particulier dans chaque détail",
      s11_lead: "Du toucher du trackpad à l'architecture modulaire, tout est pensé pour le confort.",
      s11_c1_t: "Apple Magic Trackpad affiné",
      s11_c1_d: "Courbes et retour à double palier calibrés pour retrouver près de 100 % du ressenti macOS.",
      s11_c2_t: "Coins d'écran personnalisables",
      s11_c2_d: "Coins arrondis Dux Shell par défaut, plus un widget autonome à biseaux sci-fi et couleurs au choix.",
      s11_c3_t: "Framework Niri modulaire",
      s11_c3_d: "Raccourcis, règles de fenêtres et style séparés en modules clairs.",
      s11_c4_t: "Modules système & journaux en direct",
      s11_c4_d: "Optimisation énergétique et Splash inclus ; cliquez sur « Afficher les détails » à tout moment."
    },

    es_ES: {
      s01_title: "Diseñado para la intuición, la estética y el día a día",
      s01_lead: "<b>VelOS</b> prioriza la estética moderna y la facilidad de uso, sin dogmas rígidos. Disfruta de cristal esmerilado fluido, desplazamiento horizontal infinito, tienda visual de apps y conexión entre dispositivos.",
      s01_p1: "Animaciones fluidas y cristal esmerilado",
      s01_p2: "Espacio de desplazamiento infinito",
      s01_p3: "Instala apps con un clic",
      s01_p4: "Multidispositivo y Trackpad afinado",
      s01_note: "Detección Intel / AMD / NVIDIA • Optimizado para un único usuario",

      s02_title: "Experiencia de escritorio completa y movimiento sedoso",
      s02_pill: "Colores dinámicos • Curvas físicas",

      s03_title: "Desplazamiento horizontal infinito, sin ventanas apretadas",
      s03_lead: "Las ventanas apiladas se tapan y el mosaico clásico las encoge demasiado. VelOS usa desplazamiento horizontal amplio para mantener cada ventana cómoda.",
      s03_old: "<b>Modo clásico</b><br/>Superpuestas o demasiado estrechas",
      s03_new: "<b>Scroll VelOS</b><br/>Amplitud total y cambio fluido",

      s04_title: "Atajos predeterminados listos para todo",
      s04_lead: "Sin editar archivos desde cero: abre el navegador, terminal, gestor de archivos o asistente de IA con un solo atajo.",
      s04_k1: "Navegador<span>Acceso web inmediato</span>",
      s04_k2: "Terminal<span>Consola rápida</span>",
      s04_k3: "Archivos<span>Explora tus carpetas</span>",
      s04_k4: "Asistente IA<span>Ayuda inteligente al instante</span>",

      s05_title: "Efecto de cristal esmerilado cuidadosamente ajustado",
      s05_lead: "Transparencia, desenfoque y bordes luminosos calibrados para lucir elegantes manteniendo siempre la máxima legibilidad.",

      s06_title: "Inicio renovado y pantalla Splash sin parpadeos",
      s06_lead: "Tras iniciar sesión, un Splash oculta el breve instante hasta que cargan escritorio y fondo, junto a un gestor gráfico completo de arranque.",
      s06_f1: "<b>Transición Splash fluida</b>: evita pantallas negras y parpadeos iniciales",
      s06_f2: "<b>Ejecución a nivel de sistema</b>: servicios estables en segundo plano",
      s06_f3: "<b>Configuración 100 % gráfica</b>: gestiona el inicio automático con clics",

      s07_title: "Instala aplicaciones como en tu móvil",
      s07_lead: "No hace falta usar comandos. Con la tienda visual <b>Pamac</b> preinstalada puedes buscar, instalar y actualizar software con el ratón.",
      s07_p1: "Repos oficiales",
      s07_p2: "Comunidad AUR",
      s07_p3: "Apps Flatpak",
      s07_card_t: "Gear Lever para AppImages",
      s07_card_d: "Integra tus archivos AppImage en el menú y busca actualizaciones.",

      s08_title: "TwinDesk integrado para conectar tus dispositivos",
      s08_lead: "Incluye <b>TwinDesk</b> listo para compartir ratón, teclado, portapapeles y archivos entre ordenadores y móviles.",
      s08_p1: "Ratón y teclado compartidos",
      s08_p2: "Portapapeles sincronizado",
      s08_p3: "Envío de archivos",
      s08_p4: "Pantalla compartida",
      s08_card_t: "Actualizado junto al sistema",
      s08_card_d: "Mantén TwinDesk al día directamente desde Pamac.",

      s09_title: "Control móvil de latencia ultrabaja",
      s09_lead: "<b>Scrcpy</b> junto con nuestro lanzador gráfico <b>Scrcpy Launcher</b> te permite controlar tu móvil Android en pantalla grande con un clic.",
      s09_s1: "<b>Latencia mínima</b><span>Fluidez en alta tasa</span>",
      s09_s2: "<b>Lanzador visual</b><span>Conecta con un clic</span>",
      s09_s3: "<b>Control bidireccional</b><span>Escribe desde tu PC</span>",

      s10_title: "Tema cápsula Material You exclusivo para Fcitx5",
      s10_lead: "Una barra de candidatos tipo cápsula redondeada que combina con toda la paleta Material You del escritorio.",
      s10_c1_t: "Listo desde el primer día",
      s10_c1_d: "Métodos de entrada preconfigurados sin ajustes manuales.",
      s10_c2_t: "Tipografía estilo Apple por defecto",
      s10_c2_d: "Usa fuentes estilo Apple de forma predeterminada para mayor nitidez.",

      s11_title: "Cuidado en cada detalle",
      s11_lead: "Desde la respuesta del trackpad hasta la arquitectura modular, pensado para disfrutar cada día.",
      s11_c1_t: "Apple Magic Trackpad afinado",
      s11_c1_d: "Curvas de desplazamiento y clic de dos etapas calibrados para igualar casi al 100 % el tacto de macOS.",
      s11_c2_t: "Esquinas de pantalla personalizables",
      s11_c2_d: "Bordes redondeados de Dux Shell por defecto, más un widget independiente con biseles sci-fi y colores a medida.",
      s11_c3_t: "Configuración modular de Niri",
      s11_c3_d: "Atajos, reglas de ventana y apariencia divididos en módulos claros.",
      s11_c4_t: "Módulos del sistema y registro en vivo",
      s11_c4_d: "Incluye gestión de energía y boot splash; pulsa «Mostrar detalles» cuando quieras."
    },

    ru_RU: {
      s01_title: "Создано для интуитивности, красоты и комфорта",
      s01_lead: "<b>VelOS</b> ставит во главу угла современный дизайн и лёгкость использования, без лишних догм. Плавный интерфейс с матовым стеклом, бесконечная горизонтальная прокрутка, магазин приложений и связь между устройствами.",
      s01_p1: "Плавная анимация и матовое стекло",
      s01_p2: "Бесконечная горизонтальная прокрутка",
      s01_p3: "Установка программ в один клик",
      s01_p4: "Связь устройств и настройка трекпада",
      s01_note: "Автоопределение Intel / AMD / NVIDIA • Оптимизация для одного пользователя",

      s02_title: "Целостный рабочий стол с шелковистой анимацией",
      s02_pill: "Цвета из обоев • Физические кривые",

      s03_title: "Бесконечная горизонтальная прокрутка без тесноты",
      s03_lead: "Обычные окна перекрывают друг друга, а классический тайлинг сжимает их слишком сильно. В VelOS окна свободно прокручиваются по горизонтали, сохраняя удобный размер.",
      s03_old: "<b>Обычные режимы</b><br/>Перекрытие или теснота",
      s03_new: "<b>Прокрутка VelOS</b><br/>Простор и плавное переключение",

      s04_title: "Богатый набор горячих клавиш из коробки",
      s04_lead: "Не нужно настраивать всё с нуля: браузер, терминал, файловый менеджер и ИИ-помощник открываются одним нажатием.",
      s04_k1: "Браузер<span>Мгновенный запуск</span>",
      s04_k2: "Терминал<span>Быстрый вызов консоли</span>",
      s04_k3: "Файлы<span>Удобный обзор дисков</span>",
      s04_k4: "ИИ-помощник<span>Подсказки в любой момент</span>",

      s05_title: "Тщательно настроенный эффект матового стекла",
      s05_lead: "Прозрачность, радиус размытия и контуры подобраны так, чтобы панели выглядели стильно, а текст всегда оставался чётким.",

      s06_title: "Переработанный автозапуск и плавный экран Splash",
      s06_lead: "Сразу после входа Splash-экран скрывает короткую загрузку виджетов и обоев, избавляя от чёрных экранов, а автозапуск полностью управляется через графический интерфейс.",
      s06_f1: "<b>Плавный Splash-переход</b>: никаких чёрных экранов после входа",
      s06_f2: "<b>Системные права запуска</b>: стабильная работа фоновых служб",
      s06_f3: "<b>Полный GUI</b>: управляйте автозапуском с помощью мыши",

      s07_title: "Устанавливайте программы как на смартфоне",
      s07_lead: "Терминал больше не обязателен! Предустановленный магазин <b>Pamac</b> позволяет искать, устанавливать и обновлять приложения в пару кликов.",
      s07_p1: "Официальные репо",
      s07_p2: "Сообщество AUR",
      s07_p3: "Приложения Flatpak",
      s07_card_t: "Gear Lever для AppImage",
      s07_card_d: "Добавляет AppImage-программы в меню и проверяет обновления.",

      s08_title: "Встроенный TwinDesk для единой работы устройств",
      s08_lead: "<b>TwinDesk</b> уже установлен для общего использования мыши, клавиатуры, буфера обмена и файлов между компьютерами и телефонами.",
      s08_p1: "Общие мышь и клавиатура",
      s08_p2: "Синхронизация буфера",
      s08_p3: "Передача файлов",
      s08_p4: "Общий экран",
      s08_card_t: "Обновления вместе с системой",
      s08_card_d: "Обновляйте TwinDesk напрямую через Pamac или систему.",

      s09_title: "Управление смартфоном с ультранизкой задержкой",
      s09_lead: "Движок <b>Scrcpy</b> и наш графический лаунчер <b>Scrcpy Launcher</b> позволяют удобно управлять Android-смартфоном с большого экрана.",
      s09_s1: "<b>Минимум задержки</b><span>Высокий FPS</span>",
      s09_s2: "<b>Графический лаунчер</b><span>Подключение в клик</span>",
      s09_s3: "<b>Ввод с ПК</b><span>Печать с клавиатуры</span>",

      s10_title: "Фирменная тема-капсула Material You для Fcitx5",
      s10_lead: "Округлая панель ввода в стиле Material You гармонично сочетается с оформлением всего рабочего стола.",
      s10_c1_t: "Готово сразу после установки",
      s10_c1_d: "Методы ввода настроены заранее без ручной правки переменных.",
      s10_c2_t: "Шрифты в стиле Apple по умолчанию",
      s10_c2_d: "Системные шрифты Apple по умолчанию для мягкого и чёткого текста.",

      s11_title: "Внимание к каждой детали",
      s11_lead: "От отклика трекпада до модульной структуры — удобно и гибко каждый день.",
      s11_c1_t: "Точная настройка Apple Magic Trackpad",
      s11_c1_d: "Кривые прокрутки и двухуровневое нажатие настроены почти со 100% точностью как в macOS.",
      s11_c2_t: "Настраиваемые углы экрана",
      s11_c2_d: "По умолчанию скругления Dux Shell, а также отдельный виджет со скруглением или sci-fi скосами.",
      s11_c3_t: "Модульная конфигурация Niri",
      s11_c3_d: "Клавиши, правила окон и оформление разделены на понятные модули.",
      s11_c4_t: "Системные модули и журнал установки",
      s11_c4_d: "Тюнинг питания и экран загрузки; нажмите «Показать журнал» в любой момент."
    }
  };

  var params = new URLSearchParams(window.location.search);
  var lang = params.get("lang") || "zh_TW";
  var t = dict[lang] || dict.zh_TW;

  var htmlLangMap = {
    zh_TW: "zh-Hant",
    zh_CN: "zh-CN",
    en_US: "en",
    ja_JP: "ja",
    ko_KR: "ko",
    de_DE: "de",
    fr_FR: "fr",
    es_ES: "es",
    ru_RU: "ru"
  };
  document.documentElement.lang = htmlLangMap[lang] || "zh-Hant";

  document.querySelectorAll("[data-i18n]").forEach(function (el) {
    var k = el.getAttribute("data-i18n");
    if (t[k] !== undefined) el.textContent = t[k];
  });
  document.querySelectorAll("[data-i18n-html]").forEach(function (el) {
    var k = el.getAttribute("data-i18n-html");
    if (t[k] !== undefined) el.innerHTML = t[k];
  });
})();
