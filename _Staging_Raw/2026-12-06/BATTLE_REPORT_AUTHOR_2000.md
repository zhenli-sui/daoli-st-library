独立语义净增 +31（文件 +31，副本/改名 -0）
T2+ 占比 100%（本班新增件 31/31 T2）
桶增量 B1+0 B2+0 B3+0 B4+10 B5+1 B6+0 B7+10 B8+10
死链 0 ｜ 重复组 378（未变）｜ 三方对账 OK

# 道莅工业 ST 库 · 战报 R144 · AUTHOR 班
时间：2026-12-06 20:30 ~ 21:2x ｜ 轮次 AUTHOR-R144 ｜ 目标 +30，实际 +31

## 一、班型判定（按标准第 2/6 节）
- 当日 IMPORT 班 0 次、repo_queue 未收割 145 ≥20 → 字面命中 IMPORT；
  但连续 13 班导入净增 0（命中率 11%），按 IMPORT 班第 6 条「连续 2 班净增 <10 转 AUTHOR」→ **本班跑 AUTHOR**。
- T0 占比 1,146/4,185 = 27.4%，未过 40% 门槛 → 不插 MAINTAIN。
- 计数口径未动：unit_audit 关键词零位移，净增全部来自新增件。

## 二、本班产出（3 包，31 件，件件不同工程语义）
### 包 1｜B4 Modbus 诊断与设备识别语义层（11 件，DL_MathData）
1. DevIdObjectParse 0x2B/0x0E 对象分片：长度自洽 + ID 严格递增 + 标准三件套位图
2. DevIdConformityLevel 一致性等级 0x01/02/03 与 bit7 单对象访问、0x84 类非法组合
3. MaskWriteApply 0x16：XOR 求反掩码定宽 16 位；被静默丢弃位与翻转位计数
4. ReadWriteMultipleSplit 0x17：ByteCount 与 WriteQty 两套冗余长度分别判定
5. CommEventCounterDecode 0x0B：忙判定 + 16 位回绕增量（不取绝对值）
6. CommEventLogParse 0x0C：收/发/异常/只听分类，0x02 与 0x06 单列
7. ExceptionActionMap 异常码→动作：可重试性、退避基数、网关类切链路
8. ResponseLatencyStats 时延：均值/最大/超时千分比/9 桶 P95（排序不可行时的工程解）
9. SlaveIdCollisionDetect 站号冲突：响应指纹切换与种数（超时率判不出的那类故障）
10. RegisterMapOverlapCheck 点表：两两重叠 + 覆盖空洞 + 跨度自洽
11. DiagSubfuncClassify 0x08 子功能：强制只听/重启/清计数属写操作，须拦截

### 包 2｜B7 污水处理工艺层（10 件，DL_Process）
反硝化碳源三段折算｜缺氧区 HRT 双向换算（有效池容+内回流）｜硝化碱度 7.14/3.57 净算｜
SVI 膨胀分级+F/M 成因倾向｜回流比 R=MLSS/(RSS−MLSS) 反算｜沼气柜气量平衡与放空/负压｜
消化池泡沫风险四项加权与主因｜脱水固体平衡与"含水率达标但回收率低"假达标｜
出水三指标裕度与外推越线时间｜UV 剂量 UVT 平方修正与所需灯功率比例

### 包 3｜B8 传感器/执行器非理想性仿真（10 件，DL_Device）
ADC 量化+确定性噪声｜采样抖动+零阶保持｜卡值注入与限速恢复｜执行器回差（先扣间隙再限速）｜
气动行程随气源压力反比｜两线制导线压降与恒流源塌陷｜限位开关弹跳｜编码器丢脉冲（单向累积）｜
热电偶冷端补偿错（平行偏移 vs 分度号斜率）｜引压管纯滞后+一阶惯性

## 三、质量闸（逐件，不批量）
- `plc --check` 逐件 31/31 PASS；逆序独立复核 8/8 PASS（SimImpulseLineLag、UvDose、Dewater、
  LimitSwitchBounce、DiagSubfunc、RegisterMap、ReturnSludge、PneumaticStroke）
- 负向 3/3 分型正确：E048 未解析引用 / E006+E007 缺分号 / E031 类型不兼容 → 闸门非"全 PASS 假象"
- 编目与示例 31/31 生成，示例联合编译 31/31 PASS（组件+案例同编译单元）
- 撞库 0：norm_key 与现有 4,784 件比对无命中（reg 脚本 skipped=0）
- 档位 31/31 T2（溯源+参数说明+示例+扫描周期+环境兼容五要素齐）

## 四、自审改 2 处真缺陷
1. DevIdObjectParse 未把 nLen 钳到缓冲容量：调用方传帧长 200 时 aPdu[nPos] 越界，
   IEC 不做下标检查 → 直接踩内存。已加 64 钳位。
2. SlaveIdCollisionDetect 指纹对负输入取模：IEC 向零截断给出负指纹，
   会让"同站号同请求"被误判成冲突。已先把 func/bytes/first 钳到非负再取模。

## 五、口径与对账
- registry 4,815 ｜ counts 合计 4,815 ｜ 唯一路径 4,812（3 条历史重复路径）｜ 死链 0
- 盘上 .st 5,739，其中未登记 927 件 = R143 已判死残件池（brOscatLib/UniTest/log4TC），不再回盘
- 归桶：B4+10、B5+1、B7+10、B8+10。DiagSubfuncClassify 因件名含 Diag 被 B5 关键词吸走，
  语义上是 Modbus 协议件；不计入 B4，宁可少报不错报。

## 六、判断与建议
- 距 5,000 还差 784。本班 31 件是常态产能上限（3 包并行、逐件闸门），不是可复制的红利。
- 按 31/班算 ≈ 25 班；按每天 6 班算 4 个工作日。10,000 仍差 5,784，约 187 班量级。
- 真正的提速点不在"多写"，而在：① B7 缺口 1,996 是最大池子，按行业族批量做（水/食品/包装各 3 包）；
  ② B5 缺 680、B8 缺 387，都适合"一族多件"；③ B1/B2/B3/B6 已过 1000 分线，不必再投产能。
- T0 1,146 仍在（27.4%）。建议 R145 插一班 MAINTAIN 专清 T0 元数据（脚本已现成），不产新件但抬交付质量。
