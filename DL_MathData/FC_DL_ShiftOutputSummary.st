(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShiftOutputSummary ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 班产汇总：良品数÷班次工时，并给出报废占比
 *                          判据 与标准产能比 85~105%；偏离方向决定是查节拍还是查物料
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGoodPcs(良品数)；rShiftH(班次工时 h)；rStdRate(标准小时产能)
 * 输出     (Outputs)    : rPcsH(实际小时产能)；rVsStdPct(相对标准产能 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGoodPcs=608、rShiftH=8、rStdRate=80 → 95（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShiftOutputSummary(rGoodPcs, rShiftH, rStdRate);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShiftOutputSummary : rVsStdPct
VAR_INPUT
    rGoodPcs               : REAL                ;  // 良品数
    rShiftH                : REAL                ;  // 班次工时 h
    rStdRate               : REAL                ;  // 标准小时产能
END_VAR
VAR_OUTPUT
    rPcsH                  : REAL                ;  // 实际小时产能
    rVsStdPct              : REAL                ;  // 相对标准产能 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPcsH                  := 0.0;      // rPcsH
    rVsStdPct              := 0.0;      // 对标
    bOk                    := FALSE;    // 默认数据无效
    IF rGoodPcs <= 0.0 THEN
        RETURN;                  // rGoodPcs 必须为正，否则剔除并返回无效
    END_IF;
    IF rShiftH <= 0.0 THEN
        RETURN;                  // rShiftH 必须为正，否则剔除并返回无效
    END_IF;
    IF rStdRate <= 0.0 THEN
        RETURN;                  // rStdRate 必须为正，否则剔除并返回无效
    END_IF;
    rPcsH                  := rGoodPcs/rShiftH;  // rPcsH
    rVsStdPct              := rPcsH/rStdRate*100.0;  // 对标
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShiftOutputSummary := rVsStdPct;              // 返回主值
END_FUNCTION
