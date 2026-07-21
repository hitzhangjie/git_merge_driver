# Git Custom Merge Driver Demo

演示如何通过自定义 Git 合并驱动（Custom Merge Driver）来强制检测"任何并行修改"为冲突，弥补 Git 默认启发式冲突检测的不足。

## 背景

默认情况下，Git 三路归并只会在两边的修改**重叠**（修改了相同或相邻行）时才报告冲突。如果两个分支在同一个文件的不同位置独立插入代码，Git 会干净地自动合并，不产生冲突。

这在以下场景可能很危险：

- 两个分支分别在不同行增加了转账/发奖逻辑
- 自动合并后，两段逻辑都生效了，可能重复扣款或发奖

自定义合并驱动可以在这里设置更严格的策略：**只要两边都修改了同一个文件，就标记为冲突，强制人工审查**。

## 仓库结构

```
.
├── f                   # 被合并的示例文件
├── .gitattributes      # 指定使用 overlap 合并驱动
├── merge-driver.sh     # 自定义合并驱动脚本
└── README.md
```

## 分支说明

| 分支 | 说明 |
|------|------|
| `master` | 基准版本，包含 `f` 的初始内容和合并驱动配置 |
| `branch-a` | 在 `f` 的第 3 行后插入两行 |
| `branch-b` | 在 `f` 的第 8 行后插入两行 |

两个分支的修改位置不重叠，Git 默认会干净合并。

## 快速演示

### 1. 克隆仓库并进入

```bash
git clone https://github.com/hitzhangjie/git_merge_driver.git
cd git_merge_driver
```

### 2. 注册自定义合并驱动

```bash
chmod +x merge-driver.sh
git config merge.overlap.name "Overlap-detecting merge driver"
git config merge.overlap.driver "./merge-driver.sh %O %A %B"
```

### 3. 对比：默认行为 vs 自定义驱动

**默认行为（无冲突）**：

```bash
# 临时禁用自定义驱动来观察默认行为
git checkout branch-b
git -c merge.overlap.driver="git merge-file --diff3 %A %O %B" merge branch-a
# 输出：Auto-merging f, Merge made by the 'ort' strategy.
# 两个修改被悄悄合并，没有冲突！
git merge --abort
```

**自定义驱动（检测冲突）**：

```bash
git checkout branch-b
git merge branch-a
# 输出：
# Auto-merging f
# CONFLICT (content): Merge conflict in f
# Automatic merge failed; fix conflicts and then commit the result.
```

## 工作原理

`merge-driver.sh` 被 Git 调用时接收三个参数：

| 参数 | 含义 |
|------|------|
| `%O` | 共同祖先版本 |
| `%A` | 当前分支版本 |
| `%B` | 待合并分支版本 |

脚本逻辑：

1. 用 `cmp -s` 分别比较祖先与两个分支的文件是否相同
2. 如果**两边都有修改**（都不同于祖先），则即使 `git merge-file` 能干净合并，也**强制返回退出码 1**，通知 Git 存在冲突
3. 如果只有一边有修改，正常执行 `git merge-file` 并返回其退出码

## 实际应用建议

- 不建议全局启用（所有文件 `*`），会对日常合并造成太大干扰
- 推荐对关键路径文件启用，例如：`src/billing/*.go merge=overlap`
- 可结合 CI 检查，确保敏感文件合并必须经过 review
