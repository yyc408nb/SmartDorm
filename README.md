# 栖光 · 智能宿舍场景编排

> 让宿舍自己会呼吸。  
> 《移动应用开发基础》期末大作业 · 主题三：智能场景规则编排与交互仿真系统

栖光是一款面向高校宿舍的 HarmonyOS 应用。它把温度、湿度、光照、CO₂、人体存在等环境数据，与灯光、风扇、空调、加湿器、窗帘、插座等设备连接起来，通过一套可配置的“如果……就……”规则，让宿舍在无人值守时也能做出合理反应。

项目为**个人独立完成**，作者：尹岩丛（20240313148），GitHub：[@YYC408nb](https://github.com/YYC408nb)。

---

## 一、功能亮点

| 模块 | 能力 |
| --- | --- |
| 宿舍态势 | 实时环境卡片、舒适度评分、在线设备数、今日自动化次数、今日用电、最近动态 |
| 一键场景 | 晚自习归来、观影模式、安睡模式、清晨模式，一次点击批量执行设备动作 |
| 设备控制 | 按房间筛选、开关、亮度/风速/目标温度/开合比例调节、离线设备异常提示 |
| 规则编排 | 条件源（温度/湿度/光照/CO₂/有人/时段/设备开启）、比较符、阈值、多条件 ALL/ANY、动作、冷却、优先级、启停 |
| 规则试运行 | 保存前对当前环境做一次“干跑”，只评估条件，不改动设备 |
| 环境模拟 | 拖动温度/湿度/光照/CO₂/有人开关，实时预判将命中的规则，应用后自动执行 |
| 自动化引擎 | 条件判断、冷却期、优先级抢占、设备冲突让行、离线设备跳过、执行日志 |
| 日志与统计 | 按类型筛选、近 7 天自动化柱状图、每条执行的可追溯明细、清空确认 |
| 数据持久化 | Preferences + JSON 序列化；关闭应用重开后设备、规则、场景、日志、统计全部恢复 |
| 数据管理 | 一键复制 JSON 快照、重置演示数据、离线状态模拟 |

## 二、界面

设计语言：深色底 + 荧光青柠 + 暖橙点缀；大圆角卡片、低饱和描边、数字优先的信息层级。

| 首页 | 设备 | 规则 |
| --- | --- | --- |
| ![首页](docs/images/ui_dashboard.png) | ![设备](docs/images/ui_devices.png) | ![规则](docs/images/ui_rules.png) |

| 规则编辑 | 环境模拟 | 日志 |
| --- | --- | --- |
| ![规则编辑](docs/images/ui_editor.png) | ![环境模拟](docs/images/ui_simulator.png) | ![日志](docs/images/ui_logs.png) |

> 图片为 HarmonyOS 5.0.5（API 17）模拟器实际运行截图，设备分辨率 1260×2720。

## 演示录屏

[点击观看 30 秒模拟器运行录屏](docs/demo.mp4)：首页场景执行 → 设备状态 → 规则列表 → 环境模拟 → 日志记录。

## 三、系统架构

```
┌──────────────────────────────────────────────────────────────┐
│                        ArkUI 表现层                          │
│  Index（5 Tab） · Dashboard · Devices · Rules · Logs · Profile│
│  RuleEditor · DeviceDetail · SimulatorSheet · 自定义卡片      │
└───────────────────────────┬──────────────────────────────────┘
                            │ @Prop / 回调 / router
┌───────────────────────────▼──────────────────────────────────┐
│                     AppStore 应用服务层                       │
│  状态快照 · 业务入口 · 日志写入 · 防抖持久化 · AppStorage 版本号│
└───────────────┬──────────────────────────────┬───────────────┘
                │                              │
┌───────────────▼──────────────┐  ┌────────────▼──────────────┐
│      RuleEngine 领域层        │  │  Preferences 持久化层      │
│ 条件求值 · 冷却 · 优先级抢占  │  │ @kit.ArkData · JSON 序列化 │
│ 冲突让行 · 动作执行 · 场景批处理│  │ qiguang_store / state_json │
└───────────────┬──────────────┘  └───────────────────────────┘
                │
┌───────────────▼──────────────────────────────────────────────┐
│                  纯数据模型（可被 Node 测试）                 │
│ Device · SensorState · AutomationRule · Condition · Action    │
│ Scene · LogEntry · AppState · RuleDraft · ValidationResult    │
└──────────────────────────────────────────────────────────────┘
```

- 领域层 `core/RuleEngine.ts` 不依赖 ArkUI 与 HarmonyOS API，可直接用 TypeScript 编译后在 Node 中做单元测试。
- `core/Store.ets` 是唯一持有可变 `AppState` 的单例，页面通过 `AppStore.get()` 调用业务方法。
- 页面使用 `@Prop state` 接收快照、通过 `onChanged` 回调触发 `Index.sync()`，保证状态变更后整棵视图刷新。
- 持久化采用“立即改内存 + 250ms 防抖写 Preferences”的策略，既保证交互即时，也减少频繁 I/O。

## 四、开发环境

| 项目 | 版本 |
| --- | --- |
| DevEco Studio | 5.0.13.240 |
| HarmonyOS SDK | 5.0.5（API 17） |
| 编译 SDK | 5.0.5.165 |
| 兼容 SDK | 5.0.0（API 12） |
| 语言 | ArkTS / TypeScript |
| UI | ArkUI 声明式开发 |
| 持久化 | `@kit.ArkData` Preferences |
| 测试 | TypeScript + Node.js 断言（13 个用例） |

## 五、运行方式

1. 使用 DevEco Studio 5.0.13 或更高版本打开项目根目录。
2. 等待 `Ohpm Install` 与 `Sync` 完成。
3. 选择 `entry` 模块与一台 API 12 及以上的 Phone 模拟器/真机。
4. 点击 Run。首次启动会自动写入演示数据。
5. 如需命令行构建：

```powershell
$env:NODE_HOME = "D:\devecostudio-windows-5.0.13.240\DevEco Studio\tools\node"
$env:Path = "$env:NODE_HOME;$env:Path"
$env:DEVECO_SDK_HOME = "D:\devecostudio-windows-5.0.13.240\DevEco Studio\sdk"
& "D:\devecostudio-windows-5.0.13.240\DevEco Studio\tools\hvigor\bin\hvigorw.bat" `
  assembleHap --mode module -p product=default -p module=entry@default -p buildMode=debug --no-daemon
```

产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`。

## 六、测试

```powershell
# 1. 编译纯业务逻辑
node "D:\devecostudio-windows-5.0.13.240\DevEco Studio\tools\hvigor\hvigor\node_modules\typescript\bin\tsc" -p tsconfig.test.json

# 2. 运行测试
node tests\engine.test.cjs
```

当前结果：`13 tests passed`，覆盖正常、边界、异常、冲突、持久化往返等场景。测试输出保存在 `tests/test-output.txt`。

## 七、目录

```
SmartDorm/
├── AppScope/                     # 应用级配置与图标
├── entry/
│   ├── src/main/ets/
│   │   ├── common/               # 主题、Toast
│   │   ├── components/           # 通用卡片、列表项、Pill
│   │   ├── core/                 # Defaults / RuleEngine / Store
│   │   ├── model/                # Types / Catalog
│   │   ├── pages/                # Index / RuleEditor / DeviceDetail
│   │   ├── view/                 # 五个主 Tab + 模拟器
│   │   └── entryability/         # EntryAbility
│   └── src/main/resources/       # 字符串、颜色、页面清单、图标
├── tests/                        # Node 测试与输出
├── docs/                         # 需求说明书、架构图、界面图
├── build-profile.json5
├── hvigorfile.ts
└── oh-package.json5
```

## 八、数据与恢复

- 存储键：`qiguang_store / state_json`
- 存储格式：`AppState` 的 JSON 文本，含 `schemaVersion`
- 启动流程：读 Preferences → 校验 schema/关键字段 → 成功则恢复；失败则载入演示数据并写入系统日志
- 恢复范围：环境数据、7 台设备、6 条规则、4 个场景、最近 120 条日志、用电与自动化统计、用户偏好
- 数据管理：个人中心可复制 JSON 快照；重置演示数据有二次确认

## 九、设计取舍

1. **为什么规则引擎独立于 UI**：便于用 Node 直接测试条件、冷却、冲突等核心算法，避免“界面能点但逻辑不对”。
2. **为什么用优先级 + 设备占用表**：多条规则可能同时想控制同一盏灯，简单顺序执行会产生不可解释的结果；显式冲突让行并写日志，行为可追溯。
3. **为什么用 Preferences 而不是关系型数据库**：当前数据规模小、整体读写、结构版本单一；JSON 快照也方便导出和排查。若后续设备量增大，可替换为 RDB。
4. **为什么保留“离线设备”**：真实宿舍网络并不稳定。离线跳过、手动指令拒绝、日志留痕，比全部成功更接近真实业务。

## 十、声明

本项目为《移动应用开发基础》期末大作业个人作品，主题三。代码、文档、测试与提交记录均由本人完成；演示数据为 Mock，未连接真实硬件。

