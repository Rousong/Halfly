# Core/Models 目录

- 如果修改此目录里面的代码文件，那么请同步更新此 MD 文档。

<!-- USER-SUBDIRECTORY-RULES:START -->
<!-- 用户自定义的子目录规则写在这里；如果这里除了本注释外没有任何内容，则忽略本区块。 -->
<!-- USER-SUBDIRECTORY-RULES:END -->

## 代码简介

此目录存放 SwiftData 账本领域模型，包括账本、成员及形象配置、账本性质、筛选条件、支出、结清记录和双人 AA 汇总。

## 目录结构

```text
Models/ # 账本领域模型目录。
├── AGENTS.md # Models 目录说明文档，记录目录规则、代码简介和结构。
├── LedgerMember.swift # 成员标识、姓名、八项卡通形象配置及随机生成逻辑。
└── Models.swift # 支持读取旧成员姓名的 SwiftData 账本、支出、结清、筛选条件和双人 AA 汇总模型定义。
```
