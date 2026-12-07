(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmAckLatencyPercentile
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·响应绩效
 * 功能 (Function)       :
 *   操作员确认时延的 P50/P90 分位（直方图法，不排序）：把每条报警的确认时延
 *   落入 0.5/1/2/5/10/30/60/120 分钟八个桶，用累计计数找分位所在桶，返回桶上界。
 *   为什么用直方图而不是精确分位：单班样本 64 条以内，精确分位差不到 1 个桶，
 *   但排序要额外 64 个 REAL 的局部数组与 O(n²) 比较，扫描周期里不划算；
 *   更重要的是直方图天然给出“超目标条数”，这是绩效考核真正要的数。
 *   输出同时给 nOverTgt：时延超过目标的条数（ISA-18.2 要求 ≤5% 超 10 min）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 9/10/11 章、EEMUA 191 第 4/6 节、IEC 62682（报警系统管理）、GB/T 21109（过程工业安全仪表系统）、NAMUR NA 102（报警管理）与 IEC 61508-1 表 A.1（诊断覆盖率）；ISA-18.2 第 10.4 节（操作员响应）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只统计不干预；nCnt 越界或出现负时延返回 FALSE，全部输出清零
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCnt          : INT                      ｜ 样本条数（1..64）
// [IN  ] aAckMin       : ARRAY[0..63] OF REAL     ｜ 每条报警的确认时延 分钟
// [IN  ] fTarget       : REAL                     ｜ 确认时延目标 分钟（典型 10.0）
// [OUT ] fP50          : REAL                     ｜ 中位时延（桶上界近似）分钟
// [OUT ] fP90          : REAL                     ｜ 90 分位时延（桶上界近似）分钟
// [OUT ] nOverTgt      : INT                      ｜ 超过目标的条数
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: 桶上界 [0.5,1,2,5,10,30,60,120]；Pk = 首个满足 cum ≥ k×n 的桶上界
// 调用示例 / usage:
//   bOk := FC_DL_AlarmAckLatencyPercentile(nCnt := nRows, aAckMin := aAck,
//            fTarget := 10.0, fP50 => f50, fP90 => f90, nOverTgt => nOver, bOk => bV);
//   // 40 条里 22 条 ≤2 min、35 条 ≤10 min → P50 = 2.0、P90 = 10.0、超目标 5 条（12.5%）
//   // 12.5% > 5% → 按 ISA-18.2 判为响应绩效不达标，需查报警量与操作员负荷
// 扫描周期 / scan:  每班结束或每小时滚动调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmAckLatencyPercentile : BOOL
VAR_INPUT
    nCnt           : INT;
    aAckMin        : ARRAY[0..63] OF REAL;
    fTarget        : REAL;
END_VAR
VAR_OUTPUT
    fP50           : REAL;
    fP90           : REAL;
    nOverTgt       : INT;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    nB             : ARRAY[0..7] OF INT;
    nCum           : INT;
    fV             : REAL;
    fUp            : REAL;
    bHit50         : BOOL;
    bHit90         : BOOL;
END_VAR
bOk := FALSE; fP50 := 0.0; fP90 := 0.0; nOverTgt := 0;
IF (nCnt < 1) OR (nCnt > 64) OR (fTarget <= 0.0) THEN
    FC_DL_AlarmAckLatencyPercentile := FALSE;
    RETURN;
END_IF;

// 段 1｜分桶，同时统计超目标条数
FOR i := 0 TO 7 DO
    nB[i] := 0;
END_FOR;
FOR i := 0 TO nCnt - 1 DO
    fV := aAckMin[i];
    IF fV < 0.0 THEN
        FC_DL_AlarmAckLatencyPercentile := FALSE;
        RETURN;
    END_IF;
    IF fV > fTarget THEN
        nOverTgt := nOverTgt + 1;
    END_IF;
    IF fV <= 0.5 THEN
        nB[0] := nB[0] + 1;
    ELSIF fV <= 1.0 THEN
        nB[1] := nB[1] + 1;
    ELSIF fV <= 2.0 THEN
        nB[2] := nB[2] + 1;
    ELSIF fV <= 5.0 THEN
        nB[3] := nB[3] + 1;
    ELSIF fV <= 10.0 THEN
        nB[4] := nB[4] + 1;
    ELSIF fV <= 30.0 THEN
        nB[5] := nB[5] + 1;
    ELSIF fV <= 60.0 THEN
        nB[6] := nB[6] + 1;
    ELSE
        nB[7] := nB[7] + 1;
    END_IF;
END_FOR;

// 段 2｜累计找分位：cum×10 ≥ k×n 即落入（避免 REAL 除法与比较误差）
nCum := 0; bHit50 := FALSE; bHit90 := FALSE;
FOR i := 0 TO 7 DO
    nCum := nCum + nB[i];
    CASE i OF
        0: fUp := 0.5;
        1: fUp := 1.0;
        2: fUp := 2.0;
        3: fUp := 5.0;
        4: fUp := 10.0;
        5: fUp := 30.0;
        6: fUp := 60.0;
    ELSE
        fUp := 120.0;
    END_CASE;
    IF (NOT bHit50) AND (nCum * 2 >= nCnt) THEN
        fP50 := fUp;
        bHit50 := TRUE;
    END_IF;
    IF (NOT bHit90) AND (nCum * 10 >= nCnt * 9) THEN
        fP90 := fUp;
        bHit90 := TRUE;
    END_IF;
END_FOR;

bOk := TRUE;
FC_DL_AlarmAckLatencyPercentile := bOk;
END_FUNCTION
