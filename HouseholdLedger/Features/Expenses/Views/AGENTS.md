# Expenses/Views 目录

- 如果修改此目录里面的代码文件，那么请同步更新此 MD 文档。

<!-- USER-SUBDIRECTORY-RULES:START -->
<!-- 用户自定义的子目录规则写在这里；如果这里除了本注释外没有任何内容，则忽略本区块。 -->
<!-- USER-SUBDIRECTORY-RULES:END -->

## 代码简介

此目录存放基于当前账本的支出录入和支出列表页面视图。

## 目录结构

```text
Views/ # 支出功能页面目录。
├── AGENTS.md # Views 目录说明文档，记录目录规则、代码简介和结构。
├── AddExpenseView.swift # 支出录入页面，在单人账本中隐藏 AA 开关，并基于当前账本成员处理金额、日期、类别、支付者和备注输入。
└── ExpenseListView.swift # 支出列表页面，按当前账本和筛选条件展示记录并支持删除。
```
