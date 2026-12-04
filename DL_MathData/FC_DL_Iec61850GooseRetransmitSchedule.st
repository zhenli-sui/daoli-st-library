(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec61850GooseRetransmitSchedule
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·GOOSE 重发节拍
 * 功能 (Function)       :
 *   按 61850-8-1 第 19.5 节的重发规则算下一帧间隔：状态变化后从最短重发时间
 *   T1 起按 2 倍递增（T1→T2→T3…）直到稳定周期 T0，之后按 T0 心跳。
 *   ① 递增必须**封顶到 T0**，不封顶会退避到分钟级、订阅方先超时后断链；
 *   ② 事件当帧 sqNum 归零而 stNum +1，两者同帧更新是“状态变化”的唯一证据；
 *   ③ T1 不得小于 2 ms，且 T1×2^k 的乘法在 k 大时先溢出再封顶，必须先判 k。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61850-8-1:2011
 *                         第 19.5 节（GOOSE 重发间隔与 stNum/sqNum 语义）；
 *                         IEC 61850-7-2:2010 第 18 节（GoCB 的 T0..T3 参数定义）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数运算
 * 接口约定 (Contract)   : nRepIdx 由调用方保存，本件无内部状态（可重入、可测试）
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   bEvent     : 本周期的数据集值是否发生变化（沿信号由调用方给）
//   nT0Ms      : 稳定重发周期，典型 1000..60000 ms
//   nT1Ms      : 最短重发间隔，典型 2..100 ms
//   nRepIdx    : 事件后已重发次数（0 = 事件当帧）
// 输出：
//   nIntervalMs : 距下一帧的等待时间
//   nNewRepIdx  : 下一帧使用的 nRepIdx
//   bResetIdx   : TRUE 表示本帧是事件首帧，调用方须 stNum+1 且 sqNum=0
// 计算口径 / formula:
//   interval = MIN(nT1 × 2^nRepIdx, nT0)；nRepIdx 递增到 interval = nT0 后保持
// 调用示例 / usage:
//   bOk := FC_DL_Iec61850GooseRetransmitSchedule(bEvent := bChg, nT0Ms := 1000,
//            nT1Ms := 4, nRepIdx := nIdx, nIntervalMs => nWait,
//            nNewRepIdx => nIdx2, bResetIdx => bNew);
// 扫描周期 / 每帧发完调一次，用返回的 nIntervalMs 设定下一帧的定时器预置值
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec61850GooseRetransmitSchedule : BOOL
VAR_INPUT
    bEvent  : BOOL;
    nT0Ms   : DINT;
    nT1Ms   : DINT;
    nRepIdx : INT;
END_VAR
VAR_OUTPUT
    nIntervalMs : DINT;
    nNewRepIdx  : INT;
    bResetIdx   : BOOL;
    nErr        : INT;   // 0 正常 / 1 T0 非法 / 2 T1 非法 / 3 T1>T0 / 4 重发索引越界
END_VAR
VAR
    k    : INT;
    nV   : DINT;
END_VAR

// 段 1｜预置
nIntervalMs := 0;
nNewRepIdx := 0;
bResetIdx := FALSE;
nErr := 0;

// 段 2｜入参守卫
IF (nT0Ms < 10) OR (nT0Ms > 3600000) THEN
    nErr := 1;
    FC_DL_Iec61850GooseRetransmitSchedule := FALSE;
    RETURN;
END_IF;
IF (nT1Ms < 2) OR (nT1Ms > 60000) THEN
    nErr := 2;
    FC_DL_Iec61850GooseRetransmitSchedule := FALSE;
    RETURN;
END_IF;
IF nT1Ms > nT0Ms THEN
    nErr := 3;
    FC_DL_Iec61850GooseRetransmitSchedule := FALSE;
    RETURN;
END_IF;
IF (nRepIdx < 0) OR (nRepIdx > 61) THEN
    nErr := 4;
    FC_DL_Iec61850GooseRetransmitSchedule := FALSE;
    RETURN;
END_IF;

// 段 3｜事件沿：索引归零，本帧最短间隔
IF bEvent THEN
    nIntervalMs := nT1Ms;
    nNewRepIdx := 0;
    bResetIdx := TRUE;
    FC_DL_Iec61850GooseRetransmitSchedule := TRUE;
    RETURN;
END_IF;

// 段 4｜非事件：按 2^k 退避并封顶 T0（先算上限 k，避免乘法溢出）
k := 0;
nV := nT1Ms;
WHILE (nV < nT0Ms) AND (k < 61) DO
    IF nV > (nT0Ms / 2) THEN
        nV := nT0Ms;          // 再乘一次就越过 T0，直接封顶
    ELSE
        nV := nV * 2;
        k := k + 1;
    END_IF;
END_WHILE;
IF nV > nT0Ms THEN
    nV := nT0Ms;
END_IF;

nIntervalMs := nV;
IF (nV >= nT0Ms) AND (nRepIdx > k) THEN
    // 已进入心跳区，索引保持在封顶点，避免无限膨胀
    nNewRepIdx := k;
ELSE
    nNewRepIdx := nRepIdx + 1;
    IF nNewRepIdx > 61 THEN
        nNewRepIdx := 61;
    END_IF;
END_IF;
FC_DL_Iec61850GooseRetransmitSchedule := TRUE;
END_FUNCTION
