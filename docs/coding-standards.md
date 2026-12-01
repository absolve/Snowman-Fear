# Snowman-Fear 编码规范

> 适用范围：`game/` 下的 Godot 4.7.2 项目、GDScript 与场景文件。
> 本文参考 `F:\boxHead-remake\code_design.md` 的规范组织方式，并按本项目规模与 Godot 常用风格调整。

## 1. 总体约定

- 本文是本项目新增代码的默认规范；本次修改只涉及本项目，不要求反向修改既有代码。
- 玩法设定以 [游戏基本原型设计](./game-prototype.md) 为准；阶段边界以 [开发计划](./development-plan.md) 为准。
- 使用项目指定的 Godot 4.7.2。升级引擎版本时先检查项目设置、场景和脚本兼容性。
- 新增代码优先采用清楚、直接的实现；避免为尚不存在的功能预建框架或目录。
- 不为了风格统一而大范围改写已经稳定的代码；修改时保持本次触及范围内的一致性。

## 2. 文件与格式

- GDScript 文件使用 `.gd`，场景使用 `.tscn`，可复用数据资源使用 `.tres`。
- 文件名使用小写 `snake_case`，例如 `welcome_screen.gd`、`wave_manager.tscn`。
- 使用 UTF-8 无 BOM、LF 换行，文件结尾保留一个换行符。
- GDScript 使用 Tab 缩进；单行尽量不超过 100 个字符。
- 每行只写一条语句；长条件拆分成可读的多行结构。
- 字符串默认使用双引号；运算符两侧及逗号后留一个空格。
- 函数之间留空行；函数内部按逻辑分段，避免连续堆叠过多空行。
- 注释说明设计原因或容易误解的规则，不复述代码本身；普通注释使用 `# `，文档注释使用 `## `。
- 不在 `.tscn` / `.tres` 中添加手写注释；场景结构和属性由场景本身表达。

## 3. 命名规范

| 对象 | 命名方式 | 示例 |
| --- | --- | --- |
| 脚本、场景和资源文件 | `snake_case` | `welcome_screen.gd` |
| 变量、函数、参数 | `snake_case` | `current_wave`、`start_game()` |
| 私有函数 | `_snake_case` | `_on_start_pressed()` |
| Godot 生命周期函数 | 保留引擎名称 | `_ready()`、`_process()` |
| 常量 | `CONSTANT_CASE` | `MAX_ENEMIES` |
| `class_name` 类名 | `PascalCase` | `class_name WaveManager` |
| 场景节点名 | `PascalCase` | `StartButton`、`Player` |
| 信号 | `snake_case`，用过去式表达已发生事件 | `enemy_killed`、`player_died` |
| Autoload 单例 | `PascalCase` | `GameState` |

本项目使用 Godot 常用的 `snake_case`，不沿用参考项目针对其既有代码设定的 camelCase 规则。

## 4. 类型与命名安全

- 成员变量、`@export` 属性、函数参数和返回值写明类型；`@onready` 节点引用也应标注具体节点类型。
- 局部变量可在类型显而易见时使用 `:=` 推断；公开接口避免无类型声明。
- 数组使用可表达元素类型的声明；不确定值可为空时明确采用可空类型并检查后再访问。
- 自定义名称不得遮蔽 Godot 内置属性、方法或全局函数，例如 `name`、`position`、`size`、`get`、`set`、`load`。
- 函数参数不要与成员变量同名；优先改用更准确的参数名。
- `as` 转型、节点查找或异步等待后，如果结果可能无效，先检查再继续操作。
- 避免宽泛的 `Variant`、不安全强转和吞掉错误的默认回退；错误应在适当位置明确处理。

```gdscript
extends Node

var health: int = 0

func set_health(value: int) -> void:
	health = value
```

## 5. 脚本组织

脚本按以下顺序组织，保持同类成员相邻：

1. `class_name`（如确实需要全局类名）
2. `extends`
3. 类文档注释
4. 信号、枚举、常量
5. `@export` 属性
6. 成员变量
7. `@onready` 节点引用
8. Godot 生命周期函数，例如 `_ready()`
9. 公开方法
10. 私有辅助方法和信号回调

仅在单个函数中使用的值保留为局部变量。节点树固定时优先在 `.tscn` 中配置；运行时才确定数量的敌人、雪球或掉落物，才由脚本实例化场景。

## 6. 目录与职责

```text
Snowman-Fear/
├── docs/                       # 设计、开发计划和编码规范
└── game/                       # Godot 工程根目录
    ├── project.godot
    ├── scene/
    │   ├── main.tscn
    │   ├── character/
    │   │   ├── character.tscn
    │   │   └── player.tscn
    │   ├── fsm/
    │   │   ├── state.tscn
    │   │   └── state_machine.tscn
    │   ├── level/
    │   │   └── arena.tscn
    │   └── ui/
    │       └── welcome.tscn
    └── script/
        ├── character/
        │   ├── character.gd
        │   └── player.gd
        │   └── player_states/
        │       ├── idle_state.gd
        │       └── move_state.gd
        ├── fsm/
        │   ├── state.gd
        │   └── state_machine.gd
        ├── level/
        │   └── arena.gd
        └── ui/
            └── welcome.gd
```

- `.tscn` 文件负责节点树、布局和可在 Inspector 配置的属性；`.gd` 文件负责行为和状态逻辑。
- `scene/` 与 `script/` 按功能类别建立对应子目录，例如 `ui/`、`player/`、`enemy/`。
- 只有某个类别开始有实际文件时，才新增对应目录；暂不创建空的 `assets/`、`resources/`、`autoload/` 或其他占位目录。
- `BaseCharacter` 场景/脚本只放玩家与敌人共有的身体、碰撞和移动能力；玩家输入与敌人 AI 分别留在继承场景和专属脚本中。
- 项目导入后由 Godot 生成的 `game/.godot/` 是缓存，不手动维护，也不提交版本控制。
- `Autoload` 仅用于确实需要跨场景共享的状态或服务；普通场景状态优先由场景树持有。
- 多场景共用的武器、道具等静态定义集中放在 `script/autoload/`，由对应 Autoload 暴露；玩家持有状态仍由玩家实例管理。

## 7. 场景通信与资源使用

- 玩家键盘输入通过 `InputMap` 动作读取，不在角色脚本里硬编码物理按键；动作名使用 `snake_case`。当前只配置单人动作，不预设其他玩家的按键。
- 场景之间优先使用信号表达已发生的事件，减少无必要的硬编码节点路径和直接相互依赖。
- 节点引用在 `_ready()` 可用的 `@onready` 成员中缓存；不要在每帧循环里重复查找固定节点。
- 固定资源使用 `preload()` 或 Inspector 资源属性；只有路径在运行时才确定时才使用 `load()`。
- 可复用的场景、数据或行为出现实际重复需求后再抽取，不提前建立复杂继承层次。
- 所有外部图片、字体或音效必须确认授权范围；记录素材来源和许可要求。
- 玩家可见文案先保持一致；需要支持多语言时再集中接入 `tr()` 和翻译资源，不预建未使用的本地化目录。

## 8. 运行与检查清单

每次修改后根据改动范围完成检查：

- 项目可由 Godot 4.7.2 打开，主场景路径及资源引用有效。
- GDScript 没有解析错误、类型错误或新的遮蔽警告。
- 场景节点路径、信号连接和节点类型与脚本声明一致。
- 修改新增流程时验证成功路径、无效输入和重复触发情况。
- 检查 `git diff --check`，确认没有尾随空格或意外的无关改动。
- 新增目录确实包含本阶段需要的文件，没有只为未来预留的空目录。

## 参考与适用范围

规范结构参考 `F:\boxHead-remake\code_design.md` 中的格式、类型安全、目录分层、信号驱动、Godot 最佳实践和提交前检查清单。Boxhead 专用的 camelCase、物理层编号、伤害接口、状态机实现及游戏数值不作为本项目约定。
