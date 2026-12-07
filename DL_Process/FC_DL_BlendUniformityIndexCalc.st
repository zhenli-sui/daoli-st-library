(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlendUniformityIndexCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药总混均匀度
 * 功能 (Function)       :
 *   总混均匀度判定：10 点取样的含量均值、相对标准偏差 RSD、最大偏离点，
 *   双判据（RSD 上限 + 单点落在均值 90%~110%）同时满足才放行。
 *   ① 样本标准差必须除 (n−1) 而不是 n；10 点时二者差 5%，正好卡在 5% 限上，
 *      用 n 会把本该不合格的批判成合格；
 *   ② RSD 的分母是**均值**，含量单位为“标示量 %”时若某点缺失（0 值占位）
 *      会被当成真值拉低均值，必须先剔除缺失点再算有效点数；
 *   ③ 单点判据的基准是**本批均值**不是 100% 标示量，二者在低含量处方上差别很大。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 USP <905> 含量均匀度
 *                         第 3 节（AV 值与 RSD 判据）、FDA《ANDAs: Blend and
 *                         Content Uniformity》指南第 III 节（10 点、RSD≤5.0%、
 *                         单点 90.0%~110.0%）；GB/T 4883 离群值判定
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 缺失点以 -1.0 占位，不计入分母；有效点 <3 直接判无效
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aAssay[1..12] : 各取样点含量（标示量 %），缺失点填 -1.0
//   nPoints       : 声明取样点数 3..12（FDA 要求 10）
//   rRsdLimit     : RSD 上限 %，固体制剂总混常用 5.0
//   rBandPct      : 单点相对均值的允许偏离 ±%，常用 10.0
// 输出：
//   nValid    : 有效点数
//   rMean     : 有效点均值
//   rRsd      : 相对标准偏差 %
//   rMaxDevPct: 最偏离点相对均值的偏离 %
//   nWorstIdx : 最偏离点序号（0 表示无）
//   bPass     : 双判据是否同时满足
// 计算口径 / formula:
//   sd = sqrt(Σ(x−mean)²/(n−1))；RSD = sd/mean×100
//   偏离 = |x−mean|/mean×100；判据 RSD≤limit 且 偏离≤band 且 nValid≥nPoints
// 调用示例 / usage:
//   bOk := FC_DL_BlendUniformityIndexCalc(aAssay := aA, nPoints := 10,
//            rRsdLimit := 5.0, rBandPct := 10.0, rMean => rM, rRsd => rR,
//            rMaxDevPct => rD, nWorstIdx => nW, bPass => bP);
// 扫描周期 / 每个混合批结束时算一次（离线数据也可回灌计算）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BlendUniformityIndexCalc : BOOL
VAR_INPUT
    aAssay    : ARRAY[1..12] OF REAL;
    nPoints   : INT;
    rRsdLimit : REAL;
    rBandPct  : REAL;
END_VAR
VAR_OUTPUT
    nValid     : INT;
    rMean      : REAL;
    rRsd       : REAL;
    rMaxDevPct : REAL;
    nWorstIdx  : INT;
    bPass      : BOOL;
    nErr       : INT;   // 0 正常 / 1 点数越界 / 2 有效点不足 / 3 限值非法
END_VAR
VAR
    i      : INT;
    rSum   : REAL;
    rSq    : REAL;
    rD     : REAL;
    rSd    : REAL;
    rTmp   : REAL;
END_VAR

// 段 1｜预置
nValid := 0;
rMean := 0.0;
rRsd := 0.0;
rMaxDevPct := 0.0;
nWorstIdx := 0;
bPass := FALSE;
nErr := 0;

// 段 2｜守卫
IF (nPoints < 3) OR (nPoints > 12) THEN
    nErr := 1;
    FC_DL_BlendUniformityIndexCalc := FALSE;
    RETURN;
END_IF;
IF (rRsdLimit <= 0.0) OR (rRsdLimit > 50.0) OR (rBandPct <= 0.0) OR (rBandPct > 50.0) THEN
    nErr := 3;
    FC_DL_BlendUniformityIndexCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜有效点与均值（-1.0 为缺失占位）
FOR i := 1 TO nPoints DO
    IF aAssay[i] >= 0.0 THEN
        nValid := nValid + 1;
        rSum := rSum + aAssay[i];
    END_IF;
END_FOR;
IF nValid < 3 THEN
    nErr := 2;
    FC_DL_BlendUniformityIndexCalc := FALSE;
    RETURN;
END_IF;
rMean := rSum / nValid;

// 段 4｜样本标准差（n−1）与 RSD
FOR i := 1 TO nPoints DO
    IF aAssay[i] >= 0.0 THEN
        rD := aAssay[i] - rMean;
        rSq := rSq + rD * rD;
    END_IF;
END_FOR;
rSd := SQRT(rSq / (nValid - 1));
IF rMean > 0.0 THEN
    rRsd := rSd / rMean * 100.0;
ELSE
    rRsd := 0.0;
    nErr := 3;
    FC_DL_BlendUniformityIndexCalc := FALSE;
    RETURN;
END_IF;

// 段 5｜最大偏离点
FOR i := 1 TO nPoints DO
    IF aAssay[i] >= 0.0 THEN
        rTmp := aAssay[i] - rMean;
        IF rTmp < 0.0 THEN
            rTmp := -rTmp;
        END_IF;
        rTmp := rTmp / rMean * 100.0;
        IF rTmp > rMaxDevPct THEN
            rMaxDevPct := rTmp;
            nWorstIdx := i;
        END_IF;
    END_IF;
END_FOR;

// 段 6｜双判据
IF (rRsd <= rRsdLimit) AND (rMaxDevPct <= rBandPct) AND (nValid >= nPoints) THEN
    bPass := TRUE;
END_IF;
FC_DL_BlendUniformityIndexCalc := TRUE;
END_FUNCTION
