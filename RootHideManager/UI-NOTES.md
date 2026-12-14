# RootHide Manager 液态玻璃 UI 规范（doimty 版）

ObjC + UIKit，部署目标 iOS 15.0（设备 iOS 15.1.1 arm64e）。不用 SwiftUI，不用 iOS 16+ API（如需要须 `@available` 判断并有 iOS 15 回退）。
**不用等宽字体**（路径、标识符、数字都用系统字体）。所有颜色有浅色/深色两套，跟随系统。

## 颜色（RHTheme）
十六进制，左浅右深：
- base 页面底：#F3F4F8 / #0E1116
- card 卡片：#FFFFFF / rgba(32,38,50,0.58)
- text：#141A26 / #EEF1F6；secondary：#566072 / #9AA3B2；tertiary：#646D80 / #7A8394
- accent（文字/图标）：#3F4BC4 / #A3ADFF；accentFill（按钮/开关，白字）：#4450D6 / #4F5BF0
- warning：#8F5600 / #F2C066；warningWash：rgba(196,130,20,0.10) / rgba(242,192,102,0.10)
- danger：#B3261E / #FF7D6E；ok：#1E8E5A / #5EE0A8
- separator：#E3E6EE / white 7%；field（搜索框/未选开关）：rgba(30,40,80,0.06) / white 6%
- 卡片描边：顶部 → 底部渐变发丝线，浅 rgba(40,50,90,0.12→0.06)，深 white 11% → 4%
- 彩虹（取自应用图标）：#5BE37D #F5E35B #F0524F #E24FE8 #5165F0

## 背景
RHBackdropView：base 底色 + 三团模糊光晕（左上绿 #5BE37D 深 13%/浅 16%，右中蓝 #5165F0 12%/10%，右下品红 #E24FE8 12%/10%），用径向渐变 CAGradientLayer(type radial) 画，静态不动。三个 tab 页的 tableView.backgroundView 用它。

## 组件
- RHCardView：圆角 24（circular corner），card 填充 + 渐变发丝描边层；无阴影（浅色可 0 1 2 rgba(20,30,60,0.04)）。
- 表格分组行：insetGrouped，用 card 背景，组首尾圆角 24，中间行无圆角，分隔线 separator，左缩进对齐文字。
- 行图标瓦片：30pt 圆角 9，颜色 16% 底 + 同色 SF Symbol（semibold，约 14pt）。App 图标 38pt 圆角 9。
- 主按钮：高 50，胶囊，accentFill，白字 17 semibold。
- 进度环 RHRingView：彩虹 conic 渐变环（线宽 6），中间数字 20 bold + 11 号单位。
- 节标题：13 semibold secondary，左缩进 6。
- 底部 tab bar：浮动玻璃感（UITabBarAppearance 用 card 色 + blur 背景，选中 accent，未选 tertiary）。iOS 15 做不了真浮动胶囊就用全宽毛玻璃，别为此写自定义 tab bar。
- 导航栏：大标题 34 bold，滚动前透明，滚动后默认毛玻璃。
- 字体：正文 17，副标题 13–15，最小 11；用 UIFontMetrics 支持动态字体。触控目标 ≥44pt。

## 风险警告：不再用弹窗（Dome 2026-12-14「改成别的方式 不要用弹窗」）
- AppDelegate 里所有 `showDetectionWarning:`（旧无根 preboot、未知 bindfs 挂载、SSH 22/2222、Dropbear、Frida、VPN/代理）改为向 `RHDetectionCenter`（单例）添加一条 `{title, detail}`，发通知 `RHDetectionDidChangeNotification`。检测逻辑和 `RootUserRemountPreboot()` 等副作用全部保留。
- 黑名单页 tableHeaderView 显示「越狱痕迹提示卡」：warningWash 叠在 card 上，左侧 30pt 警告瓦片「!」，标题「检测到 N 项越狱痕迹」，副标题「部分 App 可能检测到越狱 · 点按查看」；点按展开列出每条（黄点 + 标题 + 13 号 detail），底部「本次不再提示」；右上 ✕ 关闭（本次启动内隐藏）。没有条目时不显示。
- 设置页新增开关「越狱痕迹检测」（key `detectionCardEnabled`，默认开，存 RootHideConfig.plist），关掉时不显示提示卡（检测照跑）。
- 黑名单 spinlock 警告（iOS15 A12+）不再弹窗：改为黑名单列表底部 footer 说明文字（13 号 secondary，前面 warning 色「!」），只在原来会弹的条件成立时显示。
- 非风险的弹窗（未知 preboot 错误、清理结果、环境提示、Clear App Data 确认）本轮不动。

## 新增字符串
en.lproj、zh_CN.lproj、zh_TW.lproj 的 Localizable.strings 都要加；其他语言可缺省回落英文。
