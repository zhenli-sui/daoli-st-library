(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimLineBottleneckIndex
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真（瓶颈识别）
 * 功能 (Function)       : 虚拟产线三工位瓶颈指数与瓶颈位识别。指数 = 利用率/100 +
 *                         排队/(排队+5)，后者把「利用率不高但一直堵」的工位也拉进候选；
 *                         只按利用率选瓶颈会漏掉缓存受限型瓶颈。用固定数组做两遍扫描
 *                         求最大与次大，返回瓶颈工位号与领先幅度，幅度过小判并列。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据约束理论利用率-排队联合判据与
 *                         VDI 3633 仿真模型验证口径；指数构造为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；固定上界数组。
 * 接口约定 (Contract)   : 利用率为百分数 0~100，排队为件数（整数）；指数无因次。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rUtil1Pct : REAL ｜ 工位1利用率 %
// [IN   ] rUtil2Pct : REAL ｜ 工位2利用率 %
// [IN   ] rUtil3Pct : REAL ｜ 工位3利用率 %
// [IN   ] nQueue1   : INT  ｜ 工位1前排队件数
// [IN   ] nQueue2   : INT  ｜ 工位2前排队件数
// [IN   ] nQueue3   : INT  ｜ 工位3前排队件数
// [OUT  ] rIdx1     : REAL ｜ 工位1指数 [-]
// [OUT  ] rIdx2     : REAL ｜ 工位2指数 [-]
// [OUT  ] rIdx3     : REAL ｜ 工位3指数 [-]
// [OUT  ] nBottle   : INT  ｜ 瓶颈工位号 1/2/3（0=无有效数据）
// [OUT  ] rMargin   : REAL ｜ 与次大指数之差 [-]
// [OUT  ] bTie      : BOOL ｜ 并列（差值 <0.02）
// [OUT  ] bBad      : BOOL ｜ 入参非法
// [RET  ] 最大指数 : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula: idx=util/100 + q/(q+5)；瓶颈=argmax；margin=max−2nd(剔除自身)
// 调用示例 / usage:
//   rI := FC_DL_SimLineBottleneckIndex(rUtil1Pct := 78.0, rUtil2Pct := 92.5,
//           rUtil3Pct := 71.0, nQueue1 := 2, nQueue2 := 7, nQueue3 := 1,
//           rIdx1 => rA, rIdx2 => rB, rIdx3 => rC, nBottle => nBt, rMargin => rM,
//           bTie => bT, bBad => bB);
// 扫描周期 / 1 s 周期（统计窗口须与 OEE 同窗）
// 运行环境 / env:   IEC 61131-3 标准 ST；三工位固定结构，多于三位须扩展形参
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimLineBottleneckIndex : REAL
VAR_INPUT
    rUtil1Pct : REAL;   // 工位1利用率 [%] / Station 1 utilization [%]
    rUtil2Pct : REAL;   // 工位2利用率 [%] / Station 2 utilization [%]
    rUtil3Pct : REAL;   // 工位3利用率 [%] / Station 3 utilization [%]
    nQueue1   : INT;    // 工位1排队 [-] / Queue at station 1 [-]
    nQueue2   : INT;    // 工位2排队 [-] / Queue at station 2 [-]
    nQueue3   : INT;    // 工位3排队 [-] / Queue at station 3 [-]
END_VAR
VAR_OUTPUT
    rIdx1     : REAL;   // 指数1 [-] / Index 1 [-]
    rIdx2     : REAL;   // 指数2 [-] / Index 2 [-]
    rIdx3     : REAL;   // 指数3 [-] / Index 3 [-]
    nBottle   : INT;    // 瓶颈位 [-] / Bottleneck station [-]
    rMargin   : REAL;   // 领先幅度 [-] / Margin over runner-up [-]
    bTie      : BOOL;   // 并列 / Tie
    bBad      : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    aIdx      : ARRAY[1..3] OF REAL;   // 指数数组 [-] / Index array
    aUtil     : ARRAY[1..3] OF REAL;   // 利用率数组 [%] / Utilization array
    aQ        : ARRAY[1..3] OF INT;    // 排队数组 [-] / Queue array
    k         : INT;                   // 游标 / Cursor
    rMax      : REAL;                  // 最大值 / Max
    rSecond   : REAL;                  // 次大值 / Second max
    nMaxIdx   : INT;                   // 最大位置 / Argmax position
    rSat      : REAL;                  // 排队饱和度 [-]/ Queue saturation
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;
    DL_QHALF : REAL := 5.0;   // 排队半饱和点 [件] / Queue half-saturation [pcs]
END_VAR

// 段 1｜预置
FC_DL_SimLineBottleneckIndex := -1.0;
rIdx1 := 0.0;
rIdx2 := 0.0;
rIdx3 := 0.0;
nBottle := 0;
rMargin := 0.0;
bTie := FALSE;
bBad := FALSE;
rMax := -1.0;
rSecond := -1.0;
nMaxIdx := 0;

// 段 2｜非有限拦截
IF NOT (rUtil1Pct > -DL_BIG AND rUtil1Pct < DL_BIG)
   OR NOT (rUtil2Pct > -DL_BIG AND rUtil2Pct < DL_BIG)
   OR NOT (rUtil3Pct > -DL_BIG AND rUtil3Pct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：利用率为百分比，排队非负
IF rUtil1Pct < 0.0 OR rUtil2Pct < 0.0 OR rUtil3Pct < 0.0
   OR rUtil1Pct > 100.0 OR rUtil2Pct > 100.0 OR rUtil3Pct > 100.0 THEN
    bBad := TRUE;   // 超 100%：统计窗口与计划时间口径错
    RETURN;
END_IF;
IF nQueue1 < 0 OR nQueue2 < 0 OR nQueue3 < 0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜装填与指数
aUtil[1] := rUtil1Pct;
aUtil[2] := rUtil2Pct;
aUtil[3] := rUtil3Pct;
aQ[1] := nQueue1;
aQ[2] := nQueue2;
aQ[3] := nQueue3;
FOR k := 1 TO 3 DO
    rSat := INT_TO_REAL(aQ[k]) / (INT_TO_REAL(aQ[k]) + DL_QHALF);
    aIdx[k] := (aUtil[k] / 100.0) + rSat;
END_FOR;
rIdx1 := aIdx[1];
rIdx2 := aIdx[2];
rIdx3 := aIdx[3];

// 段 5｜求最大位置
nMaxIdx := 1;
rMax := aIdx[1];
FOR k := 2 TO 3 DO
    IF aIdx[k] > rMax THEN
        rMax := aIdx[k];
        nMaxIdx := k;
    END_IF;
END_FOR;

// 段 6｜求次大（剔除最大位本身，避免并列时把自己当次大）
rSecond := 0.0;
FOR k := 1 TO 3 DO
    IF k <> nMaxIdx AND aIdx[k] > rSecond THEN
        rSecond := aIdx[k];
    END_IF;
END_FOR;

// 段 7｜结论
nBottle := nMaxIdx;
rMargin := rMax - rSecond;
IF rMargin < 0.02 THEN
    bTie := TRUE;   // 指数几乎并列：单一瓶颈结论不可靠
END_IF;

FC_DL_SimLineBottleneckIndex := rMax;
END_FUNCTION
