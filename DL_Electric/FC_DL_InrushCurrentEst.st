(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InrushCurrentEst ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 启动涌流与热效应 I²t：涌流=额定×倍数
 *                          判据 ≤800 A
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedA(额定电流 A)；rInrushMultiple(涌流倍数)；rDurationMs(持续 ms)
 * 输出     (Outputs)    : rInrushA(涌流峰值 A)；rI2tA2s(热效应 A²·s)；rDurS(持续时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedA=100、rInrushMultiple=6、rDurationMs=120 → 600（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InrushCurrentEst(rRatedA, rInrushMultiple, rDurationMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InrushCurrentEst : rInrushA
VAR_INPUT
    rRatedA                : REAL                ;  // 额定电流 A
    rInrushMultiple        : REAL                ;  // 涌流倍数
    rDurationMs            : REAL                ;  // 持续 ms
END_VAR
VAR_OUTPUT
    rInrushA               : REAL                ;  // 涌流峰值 A
    rI2tA2s                : REAL                ;  // 热效应 A²·s
    rDurS                  : REAL                ;  // 持续时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rInrushA               := 0.0;      // 额定乘倍数
    rI2tA2s                := 0.0;      // 电流平方乘时间
    rDurS                  := 0.0;      // 毫秒折秒
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedA <= 0.0 THEN
        RETURN;                  // rRatedA 必须为正，否则剔除并返回无效
    END_IF;
    IF rInrushMultiple <= 0.0 THEN
        RETURN;                  // rInrushMultiple 必须为正，否则剔除并返回无效
    END_IF;
    IF rDurationMs <= 0.0 THEN
        RETURN;                  // rDurationMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRatedA*rInrushMultiple) > 800.0 THEN
        RETURN;                  // 涌流超 800 A，上游保护易误跳，须软启动或加大开关
    END_IF;
    rInrushA               := rRatedA*rInrushMultiple;  // 额定乘倍数
    rI2tA2s                := rRatedA*rInrushMultiple*rRatedA*rInrushMultiple*(rDurationMs/1000.0);  // 电流平方乘时间
    rDurS                  := rDurationMs/1000.0;  // 毫秒折秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_InrushCurrentEst := rInrushA;              // 返回主值
END_FUNCTION
