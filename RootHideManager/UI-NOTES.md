# RootHide Manager 液态玻璃 UI 规范（doimty 版）

ObjC + UIKit，部署目标 iOS 15.0（设备 iOS 15.1.1 arm64e）。不用 SwiftUI，不用 iOS 16+ API（如需要须 `@available` 判断并有 iOS 15 回退）。
**不用等宽字体**（路径、标识符、数字都用系统字体）。所有颜色有浅色/深色两套，跟随系统。

## 规范来源
2027-01 起按 ios-glass-ui（SubStore / AudioBoost 同款）重做，数值以其 tokens.md 为准；本 App 是 ObjC + UIKit，所以把规范移植成 `RHTheme`（颜色、背景、卡片、cell、底栏）+ `RHGlassKit`（四档玻璃、菜单、弹窗、Toast）。

## 颜色（左浅右深）
- accent 用系统默认 systemBlue（可点文字、图标、开关、勾选框、选中项）；accentFill：systemBlue 14% / 24%（底栏选中胶囊）；实心按钮上白字。Oren 2027-01-01：ios-glass-ui 的主题蓝只是参考，配色用系统默认、按 App 风格来。
- 文字用系统 label / secondaryLabel / tertiaryLabel；分隔线系统 separator；inputFill 黑 5% / 22%。
- 危险 rgb(255,107,99)；warning #8F5600 / #F2C066；ok #1E8E5A / #5EE0A8。
- 背景用 ios-glass-ui 的「石墨」中性三色，配合深灰底的 RootHide 图标。

## 背景 RHBackdropView
三色轴向渐变 (0.13,0)→(0.85,1)，locations 0/0.54/1；径向光晕外扩宽 22% 高 16%，(0.48,0.43)→(1,0.96)，中间色 ×0.72→0。浅 #F0F2F7 #B9C6D2 #CFC8DA，深 #131619 #383F4B #424050（石墨）。6 秒往返漂移（base → (0.88,0.38)/(0.18,0.94)，glow → (0.64,0.68)/(1.08,1.11)）；减弱动态效果、App 进后台、不在窗口时停。三个 tab 的 tableView.backgroundView 用它。

## 玻璃四档（RHGlassView）
- card：白 0.05 / 0.28，不模糊，白渐变 0.06→0.02 / 0.32→0.12，0.6pt 白渐变描边 0.30→0.06 / 0.85→0.30，无阴影。RHCardView、分组 cell 都走这档。
- floating：ultraThinMaterial + 白渐变 0.10→0.03 / 0.45→0.18 + 描边，阴影黑 0.22 / 0.10 r14 y8。底栏、提示框、底部确认框、Toast。
- elevated：ultraThinMaterial + 白渐变 0.06→0.02 / 0.32→0.12，阴影黑 0.40 / 0.18 r24 y12。玻璃菜单。
- light：白 0.10 / 0.55，0.6pt 白 0.22 / 0.80 描边。
- 降低透明度 / 增强对比度：全部改 secondarySystemGroupedBackground 实底 + label 0.30 描边。
- iOS 26 起 floating / elevated 运行时取 UIGlassEffect（NSClassFromString，旧 SDK 照编）；card / light 不套系统玻璃。

## 间距与对齐（2027-01-01 重新测量，数值集中在 RHTheme）
- 页面左右 18：表格 directionalLayoutMargins、导航栏大标题和搜索栏、hero 卡、底部「清理所选」按钮都对齐 18（`+applyPageLayoutToTableView:controller:`）。
- 文字对齐线 62（`rowTextInset`）：所有行标题/副标题左缘距卡片左缘 62，分隔线也从 62 开始、右缩进 16。
  - 黑名单 App 图标 40×40 r10，左 12 + 间距 10；设置/var 清理瓦片 30×30 r≈8，左 16 + 间距 16；越狱痕迹卡瓦片同 30 + 16。
- 行：单行最小 52，带副标题最小 60，文字上下 ≥10，标题 17 常规，副标题 13 secondary（单行、中间截断）；右侧附件区 44 高、距右 16，开关宽 51。
- 分组标题：footnote 13 semibold secondary，左右 22（卡片 18 + 4），上 16（块间距）、距卡片 7；右侧附件（全选/取消全选）footnote 主题色，点按区 ≥44。
- hero 卡：距标题 12、内边距 16，图标/进度环 60，图标 r18，与文字间距 14，标题 22 bold；下面直接接分组标题的 16。
- 分组 footer 高度压到 0，块间距只由分组标题的 16 决定。

## 组件
- 分组 cell（RHGroupedCell）：卡片圆角 26 continuous，组首尾圆角、中间直角，每个 cell 自画描边段拼成整组的 0.6pt 描边；按压态预混色（浅 白0.763@0.338 / 深 白@0.183 ≈ card 上叠 primary 0.08/0.14）。
- 行图标：App 图标 r10 continuous；设置瓦片 30pt r≈8（size×0.27），颜色 16% 底 + 同色 SF Symbol。
- 底栏（RHFloatingTabBarController）：只图标的 floating 胶囊，内边距 5、项宽 64、项高 46、项距 4，离安全区底 4；选中项 accentFill 胶囊（可拖动镜片，保留 MntKit 式拖动/回弹）+ accent 图标。
- 导航栏：保留大标题 34 bold；顶部透明，内容滚到下面后 ultraThinMaterial 毛玻璃，无分隔线。黑名单用系统搜索栏。
- 菜单（RHGlassMenu）：宽 262、elevated、r30、上下 8；项高 ≥46、图标列 22 + 间距 14；按下 primary 0.08/0.14 r18 高亮；遮罩黑 0.12；离屏 12、离按钮 8；spring 从 0.6 缩放，锚点在按钮那一角；松手先执行动作 0.12s 后关。
- 居中提示框（RHGlassDialog alert）：最大宽 300、r32、floating，内边距 20/24/16；两个按钮横排（间距 10），其他竖排；按钮胶囊高 48，底 primary 0.07/0.12；遮罩黑 0.28；spring 从 1.12 缩小。
- 底部确认框（RHGlassDialog confirm）：最大宽 500、r34、内边距 16、左右外 10、离底 8；按钮胶囊高 50 间距 8，危险红字、取消普通字；点遮罩等于取消；从下方 420 滑入。
- 进度框（RHGlassDialog progress）：代替「扫描中 / 清理中」系统 alert，标题可改。
- Toast（RHGlassToast）：floating 胶囊，上下 7 左右 12，屏高 32% 处，2 秒后淡出。
- 不用系统 UIAlertController / UIMenu / contextMenu。var 清理长按行 → 玻璃菜单（在 Filza 中打开 / 复制路径 / 选中）；黑名单长按 App（0.45s，原来 1s）→ 玻璃菜单（复制 Bundle ID / 清除应用数据），清除再走底部确认框；复制后 Toast「已复制」。黑名单 cell 由系统 Subtitle cell 换成 RHListCell，位置可控。
- 进度环 RHRingView：彩虹 conic 渐变环保留（取自图标）。
- 字体：正文 17，副标题 13–15，最小 11；UIFontMetrics 动态字体；不用等宽字体。触控 ≥44pt。

## 风险警告：不再用弹窗（Dome 2026-12-14「改成别的方式 不要用弹窗」）
- AppDelegate 里所有 `showDetectionWarning:`（旧无根 preboot、未知 bindfs 挂载、SSH 22/2222、Dropbear、Frida、VPN/代理）改为向 `RHDetectionCenter`（单例）添加一条 `{title, detail}`，发通知 `RHDetectionDidChangeNotification`。检测逻辑和 `RootUserRemountPreboot()` 等副作用全部保留。
- 黑名单页 tableHeaderView 显示「越狱痕迹提示卡」：warningWash 叠在 card 上，左侧 30pt 警告瓦片「!」，标题「检测到 N 项越狱痕迹」，副标题「部分 App 可能检测到越狱 · 点按查看」；点按展开列出每条（黄点 + 标题 + 13 号 detail），底部「本次不再提示」；右上 ✕ 关闭（本次启动内隐藏）。没有条目时不显示。
- 设置页新增开关「越狱痕迹检测」（key `detectionCardEnabled`，默认开，存 RootHideConfig.plist），关掉时不显示提示卡（检测照跑）。
- 黑名单 spinlock 警告（iOS15 A12+）不再弹窗：改为黑名单列表底部 footer 说明文字（13 号 secondary，前面 warning 色「!」），只在原来会弹的条件成立时显示。
- 非风险的提示（未知 preboot 错误、环境提示）走玻璃提示框；清理完成改 Toast；Clear App Data 确认走底部确认框。

## 新增字符串
en.lproj、zh_CN.lproj、zh_TW.lproj 的 Localizable.strings 都要加；其他语言可缺省回落英文。

## 搜索栏、副标题与文字对比度（2027-01-01）
- 黑名单继续使用系统 UISearchController，以 RHTheme 的 `+styleSearchBar:` 统一搜索样式；页面与搜索控制器布局完成后不改系统输入框的尺寸和位置（系统高 36），只把圆角设为高度一半成胶囊；左右由导航栏 layoutMargins 18 对齐。不调整 searchBackgroundPositionAdjustment。
- 搜索框用透明图片去掉系统灰底，输入框背景清空，底部添加 RHGlassView 的 light 档：浅色白 0.55 / 深色白 0.10，0.6pt 描边浅色白 0.80 / 深色白 0.22。复用 RHGlassView 的 traitCollectionDidChange 更新图层颜色，以及降低透明度 / 增强对比度的实底回退。放大镜、占位字用 secondaryTextColor，输入字用 textColor，光标和取消按钮用 accentColor。
- 黑名单与 var 清理在 tableHeaderView 最顶部增加一行副标题，放在越狱痕迹卡 / hero 卡之上，整行左缘 18，卡片与副标题间距 12；13pt 常规、secondaryTextColor，前置 11pt SF Symbol（黑名单 shield.lefthalf.filled、var 清理 clock）。黑名单的副标题在系统搜索栏下方（iOS 26 之前大标题下不能插自定义行），距搜索栏 6；var 清理没有搜索栏，直接在大标题下。副标题随列表滚出，不修改大标题和大标题间距，不占用系统搜索栏；设置页不加。
- 黑名单副标题为「N 个应用 · M 个已加入」，总数来自未筛选的应用列表，加入数与列表开关状态一致；加载完成、开关切换、返回页面时更新，搜索不改变总数。没有越狱痕迹卡时仍显示副标题。
- var 清理在初次扫描、下拉 / 前台刷新、清理后重扫完成时记录本次会话的扫描时间，完成和页面出现时刷新：不足 1 分钟「上次扫描：刚刚」，不足 1 小时「上次扫描：N 分钟前」，其余用本地时区 HH:mm；首次扫描完成前显示「上次扫描：尚未扫描」。
- 越狱痕迹提示卡恢复普通 card 档玻璃，取消旧规范中的整卡 warningWash；左侧 30×30 瓦片改系统橙，标题用 textColor。warningWashColor 已无调用并删除。
- secondaryTextColor 改动态色：浅色 rgba(60,60,67,0.78)，深色 rgba(235,235,245,0.62)；tertiaryTextColor 浅色透明度按相同比例由 0.30 加深到 0.39，深色保持 0.30。页面副标题、Bundle ID、路径及普通分组标题统一走主题次级色，错误分组仍用危险色；菜单副标题与提示框说明同步使用主题次级色。
- 新副标题文案同步 en / zh_CN / zh_TW，繁体使用繁体字；简繁中文标题统一为「var 清理」，规则标题及 Filza 说明补齐中英空格。
