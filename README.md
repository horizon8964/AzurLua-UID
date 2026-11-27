# AzurLua-UID

**UID 与玩家名称** · uid.display **0.2.1**

Author: **horizon8964** · [MIT](LICENSE) · Windows x64

This repository contains only this optional mod. The loader and EXE manager are maintained separately in **AzurLua**.

## 安装 / Install

1. 先安装独立仓库 AzurLua 的 EXE 加载器（推荐 0.2.13，运行时脚本需 0.2.12+）。
2. 从本仓库 Releases 下载 `uid.display-0.2.1.zip`。
3. 在管理器点击 **导入 Lua 模组**，选择 ZIP 后勾选启用；导入默认关闭。
4. 正常启动游戏进入大世界，在管理器打开此模组配置。

## 使用

支持保留、隐藏、自定义显示 UID，以及自定义本地玩家名称。覆盖大世界、个人信息和拍照预览／保存；绘制前处理避免首次闪现。自定义 UID 保留前导零，不改变真实账号标识。停用恢复原显示。

## Tests and packaging

Build the separate AzurLua source, then run:

```powershell
powershell -ExecutionPolicy Bypass -File .\test.ps1 -LoaderRoot ..\AzurLua
python tools/package.py --output release
```

The test fixture/runtime are supplied by the loader tree; module source is only under `mod/`. Packaging creates one ZIP that the manager can import and refuses to overwrite an existing archive.

## Compatibility

Currently tested on the Chinese client. Other clients and game versions require runtime/API validation. No game models, textures, executables, personal configuration or runtime logs are included.
