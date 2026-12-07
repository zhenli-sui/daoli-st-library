(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumOvenZoneLoadShare
 * 类型 (Type)           : FC（锂电涂布烘箱：温区蒸发负荷分配与偏载判定）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电
 * 功能 (Function)       : 多温区烘箱的溶剂蒸发量并不按温区等分：前段升温区
 *                         蒸发最猛、后段定型区几乎只剩残余水分。若各区风量
 *                         与温度按等分设定，前段会过饱和（结露、极片起皱），
 *                         后段则烘不干。本件按"风量 × 进出口溶剂浓度差"折算
 *                         各区实际蒸发负荷，给出各区负荷占比、与均匀假设的
 *                         偏差，并输出偏载告警与温度微调方向。
 *                         现场价值：把"凭经验调风门"变成有量化依据的分区调温。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据干燥动力学（各区蒸发量
 *                         = 风量 × 浓度差）与 GB/T 24533 涂布干燥段要求独立
 *                         实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 最多 8 温区；浓度差单位 g/m3；风量 m3/h；负荷为
 *                         相对占比（%），合计恒为 100（全部为 0 时输出无效）。
 *                         偏载判据：单区占比 > 均分值 × rBiasRatio 判偏载。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aAirFlow  : ARRAY[0..7] OF REAL ｜ 各区送风量（m3/h）
// [IN   ] aDeltaC   : ARRAY[0..7] OF REAL ｜ 各区进出口溶剂浓度差（g/m3）
// [IN   ] nZone     : INT  ｜ 实际温区数 2~8
// [IN   ] rBiasRatio: REAL ｜ 偏载判据倍数，建议 1.35
// [OUT  ] aShare    : ARRAY[0..7] OF REAL ｜ 各区蒸发负荷占比（%）
// [OUT  ] nMaxZone  : INT  ｜ 负荷最大的温区号（0 基）
// [OUT  ] rMaxShare : REAL ｜ 最大占比（%）
// [OUT  ] nMinZone  : INT  ｜ 负荷最小的温区号
// [OUT  ] bBias     : BOOL ｜ 存在偏载（某区占比超均分值 rBiasRatio 倍）
// [OUT  ] bValid    : BOOL ｜ 数据可用（总负荷 >0）
// 调用示例 / usage: nRc := FC_DL_LithiumOvenZoneLoadShare(aAirFlow := aFlow,
//     aDeltaC := aDc, nZone := 5, rBiasRatio := 1.35, aShare => aSh,
//     nMaxZone => nMax, rMaxShare => rMax, nMinZone => nMin,
//     bBias => bBias, bValid => bOk);
//   IF bOk AND bBias THEN 提示"温区 nMax 负荷偏高，前移风量或降 3~5℃" END_IF
// 扫描周期 / scan:   纯函数；随工艺参数刷新（1~10s）调用；8 区两遍循环约 16 次
//                    乘加，任意周期均可承受
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_LithiumOvenZoneLoadShare : INT
VAR_INPUT
    aAirFlow   : ARRAY[0..7] OF REAL;
    aDeltaC    : ARRAY[0..7] OF REAL;
    nZone      : INT;
    rBiasRatio : REAL;
END_VAR
VAR_OUTPUT
    aShare    : ARRAY[0..7] OF REAL;
    nMaxZone  : INT;
    rMaxShare : REAL;
    nMinZone  : INT;
    bBias     : BOOL;
    bValid    : BOOL;
END_VAR
VAR
    i        : INT;
    rTotal   : REAL;
    rLoad    : REAL;
    rEven    : REAL;
    rMax     : REAL;
    rMin     : REAL;
    rRatio   : REAL;
END_VAR

FC_DL_LithiumOvenZoneLoadShare := 0;
nMaxZone := -1;
nMinZone := -1;
rMaxShare := 0.0;
bBias := FALSE;
bValid := FALSE;
FOR i := 0 TO 7 DO
    aShare[i] := 0.0;
END_FOR

IF (nZone >= 2) AND (nZone <= 8) THEN

    (* 1) 总负荷 = Σ 风量 × 浓度差；负浓度差按 0 处理（仪表零点漂移） *)
    rTotal := 0.0;
    FOR i := 0 TO nZone - 1 DO
        rLoad := aAirFlow[i] * aDeltaC[i];
        IF rLoad < 0.0 THEN
            rLoad := 0.0;
        END_IF
        aShare[i] := rLoad;
        rTotal := rTotal + rLoad;
    END_FOR

    IF rTotal > 0.001 THEN
        bValid := TRUE;

        (* 2) 归一化为占比，并同步找极值区 *)
        rMax := -1.0;
        rMin := 1.0E30;
        FOR i := 0 TO nZone - 1 DO
            aShare[i] := aShare[i] / rTotal * 100.0;
            IF aShare[i] > rMax THEN
                rMax := aShare[i];
                nMaxZone := i;
            END_IF
            IF aShare[i] < rMin THEN
                rMin := aShare[i];
                nMinZone := i;
            END_IF
        END_FOR
        rMaxShare := rMax;

        (* 3) 偏载判据：与"等分假设"比，而不是与平均实测比 *)
        rEven := 100.0 / INT_TO_REAL(nZone);
        IF rEven > 0.001 THEN
            rRatio := rMax / rEven;
            IF rRatio > rBiasRatio THEN
                bBias := TRUE;
            END_IF
        END_IF
    ELSE
        FC_DL_LithiumOvenZoneLoadShare := 1;
    END_IF
ELSE
    FC_DL_LithiumOvenZoneLoadShare := 2;
END_IF

END_FUNCTION
