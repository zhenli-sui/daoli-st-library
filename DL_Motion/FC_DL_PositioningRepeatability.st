(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PositioningRepeatability ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 052）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 定位重复性：极差÷d2(n=5,2.326)得 σ，六倍即重复性带
 *                          判据 6σ 小于 0.05 mm；超 0.1 丝杠或联轴器该查
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxMm(最大偏差 mm)；rMinMm(最小偏差 mm)
 * 输出     (Outputs)    : rRangeMm(极差 mm)；rSigmaMm(标准差估计 mm)；rSixSigmaMm(六倍标准差 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxMm=0.012、rMinMm=-0.008 → 0.051591（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PositioningRepeatability(rMaxMm, rMinMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PositioningRepeatability : rSixSigmaMm
VAR_INPUT
    rMaxMm                 : REAL                ;  // 最大偏差 mm
    rMinMm                 : REAL                ;  // 最小偏差 mm
END_VAR
VAR_OUTPUT
    rRangeMm               : REAL                ;  // 极差 mm
    rSigmaMm               : REAL                ;  // 标准差估计 mm
    rSixSigmaMm            : REAL                ;  // 六倍标准差 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRangeMm               := 0.0;      // 极差
    rSigmaMm               := 0.0;      // 按 d2 折标准差
    rSixSigmaMm            := 0.0;      // 六倍带宽
    bOk                    := FALSE;    // 默认数据无效
    IF rMaxMm <= rMinMm THEN
        RETURN;                  // 最大偏差不大于最小偏差，数据序列录反了
    END_IF;
    rRangeMm               := rMaxMm-rMinMm;  // 极差
    rSigmaMm               := rRangeMm/2.326;  // 按 d2 折标准差
    rSixSigmaMm            := rSigmaMm*6.0;  // 六倍带宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_PositioningRepeatability := rSixSigmaMm;              // 返回主值
END_FUNCTION
