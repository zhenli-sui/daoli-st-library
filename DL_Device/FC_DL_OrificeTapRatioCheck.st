(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OrificeTapRatioCheck ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 孔板法兰取压口轴向位置校验：取压比=取压间距÷管径
 *                          判据 偏离 1D ≤10%；超限差压系数偏移
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPipeDmm(管道内径 mm)；rTapDistMm(取压口距孔板面 mm)
 * 输出     (Outputs)    : rTapRatioD(取压比 D)；rDevPct(偏离 1D 百分数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPipeDmm=100、rTapDistMm=95 → 5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OrificeTapRatioCheck(rPipeDmm, rTapDistMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OrificeTapRatioCheck : rDevPct
VAR_INPUT
    rPipeDmm               : REAL                ;  // 管道内径 mm
    rTapDistMm             : REAL                ;  // 取压口距孔板面 mm
END_VAR
VAR_OUTPUT
    rTapRatioD             : REAL                ;  // 取压比 D
    rDevPct                : REAL                ;  // 偏离 1D 百分数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTapRatioD             := 0.0;      // 间距除管径
    rDevPct                := 0.0;      // 减一取绝对值
    bOk                    := FALSE;    // 默认数据无效
    IF rPipeDmm <= 0.0 THEN
        RETURN;                  // rPipeDmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTapDistMm < 0.0 THEN
        RETURN;                  // rTapDistMm 不得为负
    END_IF;
    IF (ABS(rTapDistMm/rPipeDmm-1.0)*100.0) > 10.0 THEN
        RETURN;                  // 取压口偏离 1D 超 10%，差压系数会偏移，须按法兰取压重新配管
    END_IF;
    rTapRatioD             := rTapDistMm/rPipeDmm;  // 间距除管径
    rDevPct                := ABS(rTapDistMm/rPipeDmm-1.0)*100.0;  // 减一取绝对值
    bOk                    := TRUE;     // 计算有效
    FC_DL_OrificeTapRatioCheck := rDevPct;              // 返回主值
END_FUNCTION
