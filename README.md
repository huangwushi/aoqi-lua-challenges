# aoqi-lua-challenges

奥奇传说精灵挑战 Lua 热更包分发仓库。

本仓库仅托管经 **ECDSA P-256 (`secp256r1`) + SHA-256** 签名的发布清单与挑战包归档，供客户端按需增量拉取与验签加载：

```text
index.json            # 签名后的挑战清单（schemaVersion = 1）
packs/<key>-v<ver>.zip # 单个挑战包（manifest.json、script.lua、可选 protocol_overlay.json）
```

> 说明：Lua 挑战源码保留在客户端开发工程的 `lua_challenges/packs/` 目录，发布时通过签名脚本推送本仓库。
