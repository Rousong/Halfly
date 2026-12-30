# 合记 Halfly

修改代码时同步维护本文件。先明确假设和可验证的目标，有歧义时先澄清。保持实现简单，避免无关重构。修复问题先写复现测试，再验证结果。

## 项目说明

全新 SwiftUI iPhone 应用，最低 iOS 17。每个家庭或旅行账本独立记录人民币支出，支持部分人员参与、均分和指定金额。转账只作记录。数据写入应用沙盒 Application Support 下的 books.json，不接入后端。

## 目录

- Halfly.xcodeproj 使用文件系统同步分组，自动包含 Halfly 下的源文件和资源。
- Halfly/App 管理应用入口和账本集合，保存成功后再发布界面状态。
- Halfly/Core 包含金额解析、分摊、账本、结算和 JSON 读写。
- Halfly/Features/Books 负责首页、建账、成员管理和支出列表。
- Halfly/Features/Expenses 负责记账、修改和删除支出。
- Halfly/Features/Settlement 负责转账建议、成员明细、分享和撤销。
- Halfly/Shared 提供颜色、按钮、头像和插画封面组件。
- Halfly/Resources/Assets.xcassets 包含图标、品牌标志和两套封面。
- Tests/main.swift 通过独立 Swift 程序验证核心逻辑。运行方式见 README.md。
- 运行合记.command 用于在本机构建、安装和打开模拟器应用。

金额以整数分保存。成员在数组中的位置就是账本内的身份标识，已保存的成员只能改名或在末尾追加。转账影响余额，不计入支出总额。调整这些规则前先考虑历史账本的兼容性。
