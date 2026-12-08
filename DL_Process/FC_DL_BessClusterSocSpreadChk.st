(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessClusterSocSpreadChk
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   储能簇间 SOC 离散度计算与均衡触发判定。
 *   离散度用极差与标准差两个口径：极差看最坏两簇，标准差看整体分布。
 *   极差超过 10% 会显著降低可用容量（木桶效应），超过 15% 应停机均衡。
 *   输出两个指标与建议动作，避免只看平均值掩盖个别落后簇。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据电化学储能簇间 SOC 一致性管理惯例（极差/标准差双口径）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : SOC 0..100 %；簇数 2..32；阈值 1..30 %
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rSoc1              : REAL   ｜ 簇 1 SOC %
// [IN  ] rSoc2              : REAL   ｜ 簇 2 SOC %
// [IN  ] rSoc3              : REAL   ｜ 簇 3 SOC %
// [IN  ] rSoc4              : REAL   ｜ 簇 4 SOC %
// [IN  ] nClusterCount      : INT    ｜ 参与统计的簇数 2..4
// [IN  ] rLimitPct          : REAL   ｜ 极差阈值 %
// [OUT ] rRange             : REAL   ｜ 极差 %
// [OUT ] rVar               : REAL   ｜ 方差 %²（未开方，用于与阈值比）
// [OUT ] nAction            : INT    ｜ 0 正常/1 均衡/2 停机均衡
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: range = max-min；std = sqrt(Σ(v-mean)^2/n)
// 调用示例 / usage:
//   bOk := FC_DL_BessClusterSocSpreadChk(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BessClusterSocSpreadChk : BOOL
VAR_INPUT
    rSoc1          : REAL   ;  // 簇 1 SOC %
    rSoc2          : REAL   ;  // 簇 2 SOC %
    rSoc3          : REAL   ;  // 簇 3 SOC %
    rSoc4          : REAL   ;  // 簇 4 SOC %
    nClusterCount  : INT    ;  // 参与统计的簇数 2..4
    rLimitPct      : REAL   ;  // 极差阈值 %

END_VAR
VAR_OUTPUT
    rRange         : REAL   ;  // 极差 %
    rVar           : REAL   ;  // 方差 %²（未开方，用于与阈值比）
    nAction        : INT    ;  // 0 正常/1 均衡/2 停机均衡
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rSum           : REAL   ;  // 累加
    rMean          : REAL   ;  // 均值
    rMin           : REAL   ;  // 最小
    rMax           : REAL   ;  // 最大
    rSq            : REAL   ;  // 平方和
    i              : INT    ;  // 循环
    rV             : REAL   ;  // 当前值
END_VAR
VAR CONSTANT
    DL_ACT1              : REAL   := 10.0       ;  // 均衡阈值 %
    DL_ACT2              : REAL   := 15.0       ;  // 停机均衡阈值 %

END_VAR
    bOk := FALSE;
    rRange := 0.0;
    rVar := 0.0;
    nAction := 0;

    IF (nClusterCount < 2) OR (nClusterCount > 4) THEN
        RETURN;
    END_IF;
    IF (rLimitPct < 1.0) OR (rLimitPct > 30.0) THEN
        RETURN;
    END_IF;

    // 单遍求均值、极值；第二遍求方差
    rSum := 0.0;
    rMin := 100.0;
    rMax := 0.0;
    FOR i := 1 TO nClusterCount DO
        CASE i OF
            1: rV := rSoc1;
            2: rV := rSoc2;
            3: rV := rSoc3;
            4: rV := rSoc4;
        ELSE
            rV := 0.0;
        END_CASE;
        IF (rV < 0.0) OR (rV > 100.0) THEN
            RETURN;
        END_IF;
        rSum := rSum + rV;
        IF rV < rMin THEN
            rMin := rV;
        END_IF;
        IF rV > rMax THEN
            rMax := rV;
        END_IF;
    END_FOR;

    rMean := rSum / INT_TO_REAL(nClusterCount);
    rRange := rMax - rMin;

    // 方差：再扫一遍累加平方差
    rSq := 0.0;
    FOR i := 1 TO nClusterCount DO
        CASE i OF
            1: rV := rSoc1;
            2: rV := rSoc2;
            3: rV := rSoc3;
            4: rV := rSoc4;
        ELSE
            rV := 0.0;
        END_CASE;
        rSq := rSq + (rV - rMean) * (rV - rMean);
    END_FOR;
    rVar := rSq / INT_TO_REAL(nClusterCount);   // 方差，未开方

    // 动作分级：极差超 15% 停机均衡，超 10% 在线均衡
    IF rRange >= DL_ACT2 THEN
        nAction := 2;
    ELSIF rRange >= DL_ACT1 THEN
        nAction := 1;
    ELSE
        nAction := 0;
    END_IF;

    bOk := TRUE;
    FC_DL_BessClusterSocSpreadChk := bOk;
END_FUNCTION
