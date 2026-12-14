# roothide

doimty 维护的 RootHide 越狱工具合集（私有）。两个独立工程放在一个仓库里，各自出 deb。

| 目录 | 内容 | 上游 | 许可 |
|---|---|---|---|
| `Sileo/` | Sileo-roothide 包管理器，修复刷新源时进度条走满后长时间卡顿、CPU 拉满 | [roothide/Sileo-roothide](https://github.com/roothide/Sileo-roothide) main `36f1e2f` | BSD-4-Clause，见 `Sileo/LICENSE` |
| `RootHideManager/` | RootHide Manager，改为 MntKit 同款液态玻璃界面，去掉风险弹窗 | [roothide/RootHideManagerApp](https://github.com/roothide/RootHideManagerApp)（经 [doimty/RootHideManagerApp](https://github.com/doimty/RootHideManagerApp) main `50047a9`） | MIT，见 `RootHideManager/LICENSE` |

两部分都用 subtree 方式导入，保留上游完整提交历史。

## Sileo 刷新卡顿

开启 Dopamine dyld 补丁（spinlock fix）后，每起一个新进程都要多花几毫秒重映射共享缓存。Sileo 刷新时对每个源串行起大量 root 子进程（`apt-key verify` 一串 shell、每个文件 chmod/mv/chown/chmod、逐个 `rm -rf`），于是卡住。修复思路：

1. 移动文件：一次 `install -m 0644 -o 0 -g 0` 代替 mv + chown + chmod，失败回退原流程。
2. 签名校验：直接调 `gpgv`，keyring 与 apt-key 相同；遇到 `.asc` 或找不到 gpgv 时回退 apt-key。
3. 清理多余文件：合并成分批的一次 `rm -f`。

## RootHide Manager

- 去掉越狱检测类风险弹窗（检测动作本身保留）。
- 界面参考 doimty/MntKit 的液态玻璃风格，配色取自应用图标；部署目标 iOS 15。

## 构建

Codemagic（`codemagic.yaml`，待加），两个 workflow 分别产出 `iphoneos-arm64e` deb。

## 致谢

Sileo Team、roothide 及上游所有贡献者。
