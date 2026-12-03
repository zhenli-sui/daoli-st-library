(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessClusterSocAggregate
 * 类型 (Type)           : FC（储能：多簇 SOC 容量加权聚合与离散度评估）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·储能
 * 功能 (Function)       : 一个储能单元（PCS 侧）下挂多个电池簇，每簇各自上报 SOC。
 *                         直接"算术平均"是错的：一个 100Ah 簇与一个 280Ah 簇各报
 *                         50%，平均 50% 没错，但若大簇报 20%、小簇报 80%，算术平均
 *                         60% 会显著高估可用电量——调度按 60% 放电就会拉垮大簇。
 *                         本件按额定容量加权，同时剔除离线簇（离线簇的 SOC 是陈旧
 *                         冻结值，参与平均会制造"电量幻觉"），并输出最大最小差与
 *                         离散度：离散度大说明簇间一致性差，需要均衡或检修。
 *                         现场价值：SOC 上报可信，避免"按错的 SOC 调度"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 36276（电力储能用锂离子
 *                         电池）簇级 SOC 定义与容量加权聚合惯例、IEC 62933-2 储能
 *                         系统单元特性独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : SOC 单位 %（0~100），容量单位 Ah（仅供加权，量纲一致即可）。
 *                         nStatus：1 在线、0 离线/通信中断、2 检修。只有 nStatus=1
 *                         的簇参与聚合。在线簇少于 nMinOnline 时 bEnough=FALSE，
 *                         此时 rSocWeighted 仍给值但不得用于调度。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aSoc      : ARRAY[0..15] OF REAL ｜ 各簇 SOC（%）
// [IN   ] aCapAh    : ARRAY[0..15] OF REAL ｜ 各簇额定容量（Ah）
// [IN   ] aStatus   : ARRAY[0..15] OF INT   ｜ 1 在线 0 离线 2 检修
// [IN   ] nCount    : INT  ｜ 簇数量 1~16
// [IN   ] nMinOnline: INT  ｜ 允许调度的最少在线簇数，建议 2
// [OUT  ] rSocWeighted : REAL ｜ 容量加权 SOC（%）
// [OUT  ] rSocMin      : REAL ｜ 在线簇最低 SOC（%）
// [OUT  ] rSocMax      : REAL ｜ 在线簇最高 SOC（%）
// [OUT  ] rSpread      : REAL ｜ 极差（百分点）
// [OUT  ] rCapOnlineAh : REAL ｜ 在线簇容量合计（Ah）
// [OUT  ] nOnline      : INT  ｜ 在线簇数
// [OUT  ] bEnough      : BOOL ｜ 在线簇数达到调度门槛
// [OUT  ] bValid       : BOOL ｜ 聚合完成（存在至少一个有效在线簇）
// 调用示例 / usage: nRc := FC_DL_BessClusterSocAggregate(aSoc := aClSoc,
//     aCapAh := aClCap, aStatus := aClStat, nCount := 6, nMinOnline := 2,
//     rSocWeighted => rSoc, rSocMin => rSmin, rSocMax => rSmax,
//     rSpread => rSpr, rCapOnlineAh => rCap, nOnline => nOn, bEnough => bEn,
//     bValid => bOk);
//   IF bOk AND bEn AND (rSpr > 5.0) THEN 报"簇间 SOC 离散过大，安排均衡" END_IF
//   IF NOT bEn THEN 调度降额为 0 END_IF
// 扫描周期 / scan:   纯函数；随 BMS 汇总周期调用（100~1000ms），16 次循环
// 运行环境 / env:   IEC 61131-3 标准 ST；实数四则与数组下标即可，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_BessClusterSocAggregate : INT
VAR_INPUT
    aSoc       : ARRAY[0..15] OF REAL;
    aCapAh     : ARRAY[0..15] OF REAL;
    aStatus    : ARRAY[0..15] OF INT;
    nCount     : INT;
    nMinOnline : INT;
END_VAR
VAR_OUTPUT
    rSocWeighted : REAL;
    rSocMin      : REAL;
    rSocMax      : REAL;
    rSpread      : REAL;
    rCapOnlineAh : REAL;
    nOnline      : INT;
    bEnough      : BOOL;
    bValid       : BOOL;
END_VAR
VAR
    i       : INT;
    rWSum   : REAL;
    rCapSum : REAL;
    rCap    : REAL;
    rSoc    : REAL;
    bFirst  : BOOL;
END_VAR

FC_DL_BessClusterSocAggregate := 0;
rSocWeighted := 0.0;
rSocMin := 0.0;
rSocMax := 0.0;
rSpread := 0.0;
rCapOnlineAh := 0.0;
nOnline := 0;
bEnough := FALSE;
bValid := FALSE;

IF (nCount < 1) OR (nCount > 16) THEN
    FC_DL_BessClusterSocAggregate := 1;
    RETURN;
END_IF

rWSum := 0.0;
rCapSum := 0.0;
bFirst := TRUE;

FOR i := 0 TO nCount - 1 DO
    (* 1) 只统计在线簇：离线簇的 SOC 是陈旧冻结值，参与聚合会制造电量幻觉 *)
    IF aStatus[i] = 1 THEN
        rSoc := aSoc[i];
        rCap := aCapAh[i];
        (* 2) 越界 SOC 与非法容量按"不可信"剔除，不钳位后混入平均 *)
        IF (rCap > 0.0) AND (rSoc >= -5.0) AND (rSoc <= 105.0) THEN
            rWSum := rWSum + rSoc * rCap;
            rCapSum := rCapSum + rCap;
            nOnline := nOnline + 1;
            IF bFirst THEN
                rSocMin := rSoc;
                rSocMax := rSoc;
                bFirst := FALSE;
            ELSE
                IF rSoc < rSocMin THEN
                    rSocMin := rSoc;
                END_IF
                IF rSoc > rSocMax THEN
                    rSocMax := rSoc;
                END_IF
            END_IF
        END_IF
    END_IF
END_FOR

IF nOnline < 1 THEN
    FC_DL_BessClusterSocAggregate := 2;
    RETURN;
END_IF

(* 3) 容量加权，而不是算术平均 *)
IF rCapSum > 0.0 THEN
    rSocWeighted := rWSum / rCapSum;
    rCapOnlineAh := rCapSum;
END_IF
rSpread := rSocMax - rSocMin;

IF nMinOnline < 1 THEN
    bEnough := (nOnline >= 1);
ELSE
    bEnough := (nOnline >= nMinOnline);
END_IF

bValid := TRUE;

END_FUNCTION
