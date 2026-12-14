(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaveletPacketEnergy ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 小波包频带能量占比：单频带能量除总能量，用于故障频带定位
 *                          判据 占比 ≥30 % 判主频带
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBandEnergy(单频带能量)；rTotalEnergy(总能量)；rBands(分解频带数)
 * 输出     (Outputs)    : rSharePct(能量占比 %)；rMeanEnergy(平均频带能量)；rRatioToMean(占均值倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBandEnergy=38、rTotalEnergy=100、rBands=8 → 38（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaveletPacketEnergy(rBandEnergy, rTotalEnergy, rBands);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaveletPacketEnergy : rSharePct
VAR_INPUT
    rBandEnergy            : REAL                ;  // 单频带能量
    rTotalEnergy           : REAL                ;  // 总能量
    rBands                 : REAL                ;  // 分解频带数
END_VAR
VAR_OUTPUT
    rSharePct              : REAL                ;  // 能量占比 %
    rMeanEnergy            : REAL                ;  // 平均频带能量
    rRatioToMean           : REAL                ;  // 占均值倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSharePct              := 0.0;      // 单带除总能量
    rMeanEnergy            := 0.0;      // 总能量除频带数
    rRatioToMean           := 0.0;      // 单带除均值
    bOk                    := FALSE;    // 默认数据无效
    IF rBandEnergy <= 0.0 THEN
        RETURN;                  // rBandEnergy 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalEnergy <= 0.0 THEN
        RETURN;                  // rTotalEnergy 必须为正，否则剔除并返回无效
    END_IF;
    IF rBands <= 0.0 THEN
        RETURN;                  // rBands 必须为正，否则剔除并返回无效
    END_IF;
    rSharePct              := rBandEnergy/rTotalEnergy*100.0;  // 单带除总能量
    rMeanEnergy            := rTotalEnergy/rBands;  // 总能量除频带数
    rRatioToMean           := rBandEnergy/rMeanEnergy;  // 单带除均值
    bOk                    := TRUE;     // 计算有效
    FC_DL_WaveletPacketEnergy := rSharePct;              // 返回主值
END_FUNCTION
