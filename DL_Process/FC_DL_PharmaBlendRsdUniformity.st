(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaBlendRsdUniformity
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药固体制剂与无菌工艺
 * 功能 (Function)       :
 *   混合均匀度判定：对分层取样点的含量测定值算均值、样本标准差与相对标准偏差
 *   （RSD），并统计落在合格区间外的点数。
 *   两个统计口径必须写死：① 标准差用 n-1 分母（样本标准差），用 n 分母会把 RSD
 *   系统性低估，10 个点时低估约 5%，恰好把边缘批"救"成合格；② RSD 以均值为分母，
 *   均值接近 0 时无意义，此时只报绝对离散度并判无效，不给出一个巨大的百分比。
 *   含量均匀度与混合均匀度的接受标准不同，本件只做计算与门限比较，判定阈值由调用方
 *   按品种给定，不在代码里写死 5%。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 《中国药典》2020 版四部 通则 0941（含量均匀度）、通则 9014（混合
 *                         均匀度取样）、ICH Q6A 决策树 4（均匀度）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 取样点 1..10；nN<2 或均值<=0 判无效；上下限用绝对含量值（不是百分比）
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   aAssay    各取样点含量测定值 [% 或 mg/g]，按 nN 取前 nN 个
//   nN        有效取样点数 [2..10]
//   rRsdLimit RSD 上限 [%]，常用 5.0（品种另有规定时按品种）
//   rLo/rHi   单点合格区间下限/上限（与 aAssay 同单位）
// 计算口径 / formula:
//   mean = Σx/n；sd = √(Σ(x-mean)²/(n-1))；RSD = sd/mean×100
//   bPass = (RSD <= rRsdLimit) AND (无单点越界)
// 调用示例 / usage:
//   bOk := FC_DL_PharmaBlendRsdUniformity(aAssay := aPts, nN := 10,
//           rRsdLimit := 5.0, rLo := 95.0, rHi := 105.0,
//           rMean => rM, rSd => rS, rRsd => rR, bPass => bP, nOutlier => nO);
// 扫描周期 / 每个混合批结算一次（批末事件）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaBlendRsdUniformity : BOOL
VAR_INPUT
    aAssay  : ARRAY[1..10] OF REAL;
    nN      : INT;
    rRsdLimit: REAL;
    rLo     : REAL;
    rHi     : REAL;
END_VAR
VAR_OUTPUT
    rMean    : REAL;
    rSd      : REAL;
    rRsd     : REAL;
    rMin     : REAL;
    rMax     : REAL;
    nOutlier : INT;
    nWorstIdx: INT;
    bPass    : BOOL;
    bValid   : BOOL;
END_VAR
VAR
    nI     : INT;
    rSum   : REAL;
    rVar   : REAL;
    rD     : REAL;
    rWorst : REAL;
END_VAR

rMean := 0.0;
rSd := 0.0;
rRsd := 0.0;
rMin := 0.0;
rMax := 0.0;
nOutlier := 0;
nWorstIdx := 0;
bPass := FALSE;
bValid := FALSE;

IF (nN >= 2) AND (nN <= 10) THEN
    // 段 1｜均值
    rSum := 0.0;
    FOR nI := 1 TO nN DO
        rSum := rSum + aAssay[nI];
    END_FOR;
    rMean := rSum / INT_TO_REAL(nN);

    // 段 2｜样本标准差（n-1 分母）与极值
    rMin := aAssay[1];
    rMax := aAssay[1];
    rVar := 0.0;
    rWorst := 0.0;
    FOR nI := 1 TO nN DO
        rD := aAssay[nI] - rMean;
        rVar := rVar + rD * rD;
        IF aAssay[nI] < rMin THEN
            rMin := aAssay[nI];
        END_IF;
        IF aAssay[nI] > rMax THEN
            rMax := aAssay[nI];
        END_IF;
        IF ABS(rD) > rWorst THEN
            rWorst := ABS(rD);
            nWorstIdx := nI;
        END_IF;
    END_FOR;
    rSd := SQRT(rVar / INT_TO_REAL(nN - 1));

    // 段 3｜RSD：均值为 0 时无定义，直接判无效而不是给一个巨大百分比
    IF rMean > 1.0E-6 THEN
        rRsd := rSd / rMean * 100.0;
        bValid := TRUE;
    ELSE
        rRsd := 0.0;
        bValid := FALSE;
    END_IF;

    // 段 4｜单点越界统计
    nOutlier := 0;
    FOR nI := 1 TO nN DO
        IF (aAssay[nI] < rLo) OR (aAssay[nI] > rHi) THEN
            nOutlier := nOutlier + 1;
        END_IF;
    END_FOR;

    bPass := bValid AND (rRsd <= rRsdLimit) AND (nOutlier = 0);
END_IF;

FC_DL_PharmaBlendRsdUniformity := bPass;
END_FUNCTION
