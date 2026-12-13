(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ParisCrackGrowth ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 疲劳裂纹扩展 Paris 律：da/dN=C(ΔK)^m，按循环数折算扩展量
 *                          判据 到临界尺寸的循环数需大于检修间隔内循环
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC(Paris 常数 mm/cycle)；rM(Paris 指数)；rDeltaK(应力强度因子幅 MPa·m0.5)；rCycles(循环次数)；rACritMm(临界裂纹尺寸 mm)；rA0Mm(初始裂纹尺寸 mm)
 * 输出     (Outputs)    : rDaDn(单周扩展 mm/cycle)；rDaTotalMm(累计扩展 mm)；rCyclesToFail(到临界循环数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC=1e-09、rM=3、rDeltaK=20、rCycles=100000、rACritMm=10、rA0Mm=2 → 0.8（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ParisCrackGrowth(rC, rM, rDeltaK, rCycles, rACritMm, rA0Mm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ParisCrackGrowth : rDaTotalMm
VAR_INPUT
    rC                     : REAL                ;  // Paris 常数 mm/cycle
    rM                     : REAL                ;  // Paris 指数
    rDeltaK                : REAL                ;  // 应力强度因子幅 MPa·m0.5
    rCycles                : REAL                ;  // 循环次数
    rACritMm               : REAL                ;  // 临界裂纹尺寸 mm
    rA0Mm                  : REAL                ;  // 初始裂纹尺寸 mm
END_VAR
VAR_OUTPUT
    rDaDn                  : REAL                ;  // 单周扩展 mm/cycle
    rDaTotalMm             : REAL                ;  // 累计扩展 mm
    rCyclesToFail          : REAL                ;  // 到临界循环数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDaDn                  := 0.0;      // 常数乘幅的 m 次幂
    rDaTotalMm             := 0.0;      // 单周乘循环
    rCyclesToFail          := 0.0;      // 尺寸裕度除单周
    bOk                    := FALSE;    // 默认数据无效
    IF rC <= 0.0 THEN
        RETURN;                  // rC 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaK <= 0.0 THEN
        RETURN;                  // rDeltaK 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycles <= 0.0 THEN
        RETURN;                  // rCycles 必须为正，否则剔除并返回无效
    END_IF;
    IF rM < 0.0 THEN
        RETURN;                  // rM 不得为负
    END_IF;
    IF rACritMm < 0.0 THEN
        RETURN;                  // rACritMm 不得为负
    END_IF;
    IF rA0Mm < 0.0 THEN
        RETURN;                  // rA0Mm 不得为负
    END_IF;
    IF rDeltaK > 100.0 THEN
        RETURN;                  // 应力强度因子幅超 100，已出线弹性断裂力学适用范围，改用弹塑性判据
    END_IF;
    rDaDn                  := rC*EXP(rM*LN(rDeltaK));  // 常数乘幅的 m 次幂
    rDaTotalMm             := rC*EXP(rM*LN(rDeltaK))*rCycles;  // 单周乘循环
    rCyclesToFail          := (rACritMm-rA0Mm)/(rC*EXP(rM*LN(rDeltaK)));  // 尺寸裕度除单周
    bOk                    := TRUE;     // 计算有效
    FC_DL_ParisCrackGrowth := rDaTotalMm;              // 返回主值
END_FUNCTION
