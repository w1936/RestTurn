# RestTurn · 乐谱翻页规划器

[![RestTurn checks](https://github.com/w1936/RestTurn/actions/workflows/check.yml/badge.svg)](https://github.com/w1936/RestTurn/actions/workflows/check.yml)

RestTurn takes an ordered list of staff systems, their heights and the hands-free time at each boundary. The MoonBit library optimizes page breaks, audits a printed part and estimates the tempo ceiling imposed by physical page turns. The browser demo is in Chinese and runs offline.

一份十行的分谱，每页最多排四行。按第 4、8 行翻页，分别只有 0.1 秒和 0.6 秒空当。如果翻页需要 1.5 秒，两次都来不及。把分界移到第 3、6 行，休止时间变为 2.2 秒和 1.7 秒，同样三页就能翻完。这个算例可以在仓库中复现。

![RestTurn 分页建议与排练对照](preview.png)

## 运行

使用 MoonBit 工具链与 Node.js 24。在项目根目录执行下列命令，无需安装 npm 包。开发时测试的版本为 moon 0.1.20261207 和 moonc v1.0.0-rc2+ca74ebe6d。

~~~sh
moon check --deny-warn
moon build --deny-warn
moon test
node build-demo.mjs
node verify.mjs
~~~

用现代浏览器打开生成的 **RestTurn.html**。文件内嵌编译出的 JavaScript 模块，双击即可离线使用。也可以在 [Actions](https://github.com/w1936/RestTurn/actions/workflows/check.yml) 中打开最近一次成功运行，下载保留期内的 RestTurn-offline 构建产物。

- 首次打开时，核对推荐末行 3、6、10 和两次翻页的余量。将翻页时间改为 1.8 秒，再观察缺口。
- 选择“双页 · 第一页在左”时，从左页移到右页无需翻纸。最后一页始终无需翻纸。
- 文本框每行填写高度和可用秒数，可追加标记。比如 `2 0.8 +` 代表占两格，结束后空出 0.8 秒，并与下一行同页。将加号换成感叹号可强制在这里分页。
- 在“原谱每页末行”中输入原谱的行号，最后一项须是总行数。该项可留空。输入都在浏览器中计算，刷新会还原示例。

## 命令行和数据约定

先执行 `node build-demo.mjs`，再用下面两条命令比较同一份谱。命令行也支持从标准输入读 UTF-8 JSON，解析或约束出错时向标准错误输出原因并以状态码 2 退出。

~~~sh
node cli.mjs example.json
node cli.mjs printed.json
~~~

| 输入字段 | 取值 | 含义 |
| --- | --- | --- |
| capacity | 1–64 | 每页可用的整数高度单位 |
| turn_ms | 1–60000 | 完成一次翻页需要的毫秒数 |
| mode | single / left / right | 单页模式或双页时首页所在侧 |
| systems | 1–2048 项 | 按阅读顺序排列的谱行，演奏过程中每个谱行不可拆开 |
| height | 1 至 capacity | 当前谱行占用的高度 |
| rest_ms | 0–60000 | 当前谱行末尾能腾出手的毫秒数 |
| rule | -1 / 0 / 1 | 禁止在此分页、允许分页、强制分页 |
| ends | 可选，递增整数数组 | 给出时逐页核查指定分页，省略时自动规划。每个数表示该页的最后一行，从 1 开始 |
| reference_bpm | 可选，1–1000 | 测量各休止时长时的速度，提供后返回节拍上限 |

输出中的 pages 逐页记录起止行 first 和 last、已用高度 used、是否需要翻纸 turn 以及缺口 short_ms。cost 汇总抢翻次数 rushed、总时间缺口、页数和各页空余高度的平方和。printed.json 的末行是 4、8、10，缺口共 2300 毫秒。example.json 会重新排版，输出末行 3、6、10，缺口为 0。

## MoonBit 接口

在使用方的 moon.pkg 中导入 `"w1936/restturn"`。可直接使用 Score、System 和下列函数，公开类型见 [pkg.generated.mbti](pkg.generated.mbti)。

| 函数 | 返回内容 |
| --- | --- |
| plan(score) | 最优合法分页或具体错误 |
| audit(score, ends) | 检查现有分页是否覆盖全部谱行、满足容量和标记限制，并计算代价 |
| tempo_limit(score, ends, reference_bpm) | 找到实际翻纸时最短的休止，返回对应全部行号和整数速度上限 |
| solve(text) | 从 JSON 字符串调用计划或核查功能，追加可选的速度分析，返回 JSON 字符串 |

~~~moonbit
let piece : @restturn.Score = {
  capacity: 2,
  turn_ms: 1500,
  mode: "single",
  systems: [
    { height: 1, rest_ms: 2000, rule: 0 },
    { height: 1, rest_ms: 200, rule: 0 },
    { height: 1, rest_ms: 0, rule: 0 },
  ],
}
let suggested = @restturn.plan(piece)
let printed = @restturn.audit(piece, [2, 3])
~~~

## 算法和验证

把已经排完的行数和已用页数的奇偶性作为状态。从每个状态向后尝试能放进一页的连续谱行。遇到强制分页点立即停止扩展，禁止分页点只允许继续扩展。同一状态的后续翻纸规则相同，可以只保留代价最小的前缀并记录前驱。代价按下列顺序逐项比较。

1. 减少休止时间不足的实际翻纸次数。
2. 减少这些位置缺少的总毫秒数。
3. 减少页数。
4. 减少空余高度平方和，让页面更均衡。

完全相同时保留先找到的路径。每行至少占一格，时间复杂度 O(n × capacity)，额外空间 O(n)。类型与输入上限保证代价累计在 Int32 范围内。

14 个 MoonBit 测试覆盖约束、错误、速度、回放和最大输入。verify.mjs 另用固定种子生成 2160 组长度 1 至 9 的输入，逐个枚举所有可能的分页组合，独立比较最小代价和回溯路径，并检查命令行接口。持续集成会在 Wasm、Wasm GC 和 JavaScript 三个目标上运行单元测试。

## 适用边界与来源

输入是已经分好行的顺序分谱。用户需要自行估计能腾出手的时间。工具不识别 PDF、音频或 MusicXML，不处理反复跳转，也不绘制音符。插图中的横线仅代表谱行。速度估算假设休止时长随 BPM 成反比，翻页时间不变，计算方式为最短翻页休止毫秒数乘参考 BPM，再除以翻页耗时并向下取整。没有翻纸时无上限，得到 0 时说明没有可行的正整数 BPM。实际排练还应考虑指法和身体动作。

项目按上述约束独立实现。示例数据为合成数据。仓库初版的方案设计、代码、测试、界面和文档由 OpenAI Codex 根据用户授权生成并执行验证。编译与基础类型使用 [MoonBit 工具链](https://www.moonbitlang.com/) 及其标准库，持续集成使用官方项目模板推荐的 setup-moonbit 动作。项目源代码采用 [MIT 许可证](LICENSE)。
