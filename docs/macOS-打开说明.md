# macOS 安装问题

完整的分症状排查在官网（唯一权威页，文案改了不用重新发版）：

**https://0xtack.github.io/TokenPeek/macos-open.html**

下面是最常见的三条，离线时照着做。

## 1. 提示「无法验证开发者」

macOS 15 及以后：

1. 双击 App，弹窗点「完成」
2. 系统设置 → 隐私与安全性
3. 找到「已阻止使用 TokenPeek」，点「仍要打开」，输入密码

macOS 14 及更早才能右键 App →「打开」。

终端：

```bash
xattr -dr com.apple.quarantine "/Applications/TokenPeek.app"
open "/Applications/TokenPeek.app"
```

## 2. 提示「已损坏，应移到废纸篓」

不要删，App 先放到 `/Applications`，再执行：

```bash
xattr -cr "/Applications/TokenPeek.app"
open "/Applications/TokenPeek.app"
```

## 3. 双击没反应 / 菜单栏没图标

- 活动监视器搜 `DeepSeekCost`，有进程说明只是图标被收纳工具藏了
- Hidden Bar / Bartender / BlankTop：展开折叠区，按住 ⌘ 把图标拖出来
- 终端执行 `open -a TokenPeek`

## 还是不行

提 Issue 附上：macOS 版本、芯片、报错截图、`xattr -l "/Applications/TokenPeek.app"` 的输出。
