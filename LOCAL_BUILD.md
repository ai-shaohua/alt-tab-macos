这个仓库没有生成 DMG 的脚本。官方发布产物是公证过的 `AltTab.app` 打成 zip，见 `scripts/package_and_notarize_release.sh`，CI 把它作为 GitHub Release 附件上传。

## 本地能直接跑的

一键编译并装进「应用程序」（补 `config/local.xcconfig` 里的版本号、Debug 构建、退出正在运行的 AltTab、删掉旧包再整包拷入，然后打开）：

```bash
ai/install.sh
```

`config/local.xcconfig` 是 gitignore 的。没有 `CURRENT_PROJECT_VERSION` 时，`CFBundleVersion` 不会写进包里，启动时会在 `App.swift` 强制解包处直接退出。往已经存在的 `/Applications/AltTab.app` 里 `cp -R` 也会在框架文件上报 `Operation not permitted`，所以脚本是先 `rm -rf` 再 `ditto`。

第一次打开要在系统设置里授予辅助功能和屏幕录制权限。

## 签名失败：找不到 `Local Self-Signed`

- 构建报 `Local Self-Signed: no identity found` 时，先跑 `security find-identity -p codesigning`。如果显示 `CSSMERR_TP_CERT_EXPIRED`，旧证书已过期；如果显示 `CSSMERR_TP_NOT_TRUSTED`，新证书已导入，但还没设为信任。签名失败也可能出现在 `Copy Sparkle Helpers` 阶段：即使设了 `CODE_SIGNING_ALLOWED=NO`，这个脚本仍会调用 `codesign`。
- `ai/install.sh` 找不到有效的 `Local Self-Signed` 时会尝试生成并导入新证书。**证书有效时不要重新生成**。确需更换时，先备份 `/Applications/AltTab.app`，并确认已有的 Pro 激活如何迁移或恢复；即使证书名称和 bundle ID 不变，也不能假定旧的钥匙串访问权限会沿用。
- macOS 可能要求确认两次：先批准信任新证书用于代码签名；构建时如果 `codesign` 申请访问登录钥匙串里的私钥，确认是这次构建触发后选 **Always Allow（始终允许）**。如果构建停在 `CodeSign`，先看看有没有这个弹窗。
- 运行 `security find-identity -v -p codesigning`，确认新证书出现在有效列表里，再运行 `ai/install.sh`。

## 换证书后：权限已打开，但 AltTab 卡在授权页

系统设置中打开的开关可能仍对应旧签名。系统日志里的 `Failed to match existing code requirement` 可以确认是旧授权不匹配，而不是 AltTab 没刷新界面。

1. 先退出 AltTab。只重置卡住的那一项，不要重置其他应用或已经重新授予的权限：

   ```bash
   # 卡在辅助功能
   tccutil reset Accessibility com.lwouis.alt-tab-macos
   # 卡在屏幕录制
   tccutil reset ScreenCapture com.lwouis.alt-tab-macos
   ```

2. 重新打开 `/Applications/AltTab.app`，点 **Grant permission**，在 **系统设置 → 隐私与安全性** 里重新打开对应权限。屏幕录制项也可能叫「屏幕与系统音频录制」。
3. 如果 macOS 提示「退出并重新打开」，按提示操作；没有提示但授权页仍不前进，也可以退出并重新打开一次。

## 本地试用 Pro 外观样式

在 git 忽略的 `config/local.xcconfig` 中加入：

```xcconfig
LOCAL_SWIFT_COMPILATION_CONDITIONS = LOCAL_FREE_APPEARANCE_STYLES
```

重新构建并安装 Debug 版后，正常打开 AltTab，在 **Appearance → Styles** 选择 **App Icons** 或 **Titles**。不需要启动参数，不模拟 Pro 状态；其他 Pro 功能和 Release 构建不受这个选项影响。移除此设置并重新构建即可恢复样式限制。

## 为什么不要走 Release 脚本

`scripts/build_app.sh` 用的是 Release scheme，签名身份写死在 `config/release.xcconfig` 里：

```
CODE_SIGN_IDENTITY = Developer ID Application: Louis Pontoise (QXD7GW8FHY)
```

你机器上没有这张证书，Release 构建会在签名阶段失败。后面的公证步骤还需要作者的 Apple ID、Team ID 和公证密码，本地跑不了。

## 自己包一个 DMG

仓库里没有这一步，但 Debug 的 `.app` 可以用系统自带的 `hdiutil` 包成 DMG，方便自己拷贝：

```bash
hdiutil create -volname AltTab -srcfolder DerivedData/Build/Products/Debug/AltTab.app -ov -format UDZO AltTab.dmg
```

这是自签名的本地包，打开时系统会提示来源不明，只适合你自己用。
