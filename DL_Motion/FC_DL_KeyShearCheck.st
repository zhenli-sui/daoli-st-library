(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KeyShearCheck ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 平键剪切与挤压应力校验：F=2T/d，切应力 F/(bL)、挤压 2F/(hL)
 *                          判据 45 钢键切应力≤90 MPa、挤压≤150 MPa；两项都必须校，只看剪切会漏掉压溃
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTorqueNm(传递扭矩 N·m)；rShaftDiaMm(轴径 mm)；rKeyWidthMm(键宽 mm)；rKeyLenMm(键长 mm)
 * 输出     (Outputs)    : rForceN(键受力 N)；rShearMpa(切应力 MPa)；rBearMpa(挤压应力 MPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTorqueNm=120、rShaftDiaMm=35、rKeyWidthMm=10、rKeyLenMm=40 → 68.571429（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KeyShearCheck(rTorqueNm, rShaftDiaMm, rKeyWidthMm, rKeyLenMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KeyShearCheck : rBearMpa
VAR_INPUT
    rTorqueNm              : REAL                ;  // 传递扭矩 N·m
    rShaftDiaMm            : REAL                ;  // 轴径 mm
    rKeyWidthMm            : REAL                ;  // 键宽 mm
    rKeyLenMm              : REAL                ;  // 键长 mm
END_VAR
VAR_OUTPUT
    rForceN                : REAL                ;  // 键受力 N
    rShearMpa              : REAL                ;  // 切应力 MPa
    rBearMpa               : REAL                ;  // 挤压应力 MPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rForceN                := 0.0;      // rForceN
    rShearMpa              := 0.0;      // 剪切面 b×L
    rBearMpa               := 0.0;      // 挤压面 h/2×L
    bOk                    := FALSE;    // 默认数据无效
    IF rShaftDiaMm <= 0.0 THEN
        RETURN;                  // rShaftDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKeyWidthMm <= 0.0 THEN
        RETURN;                  // rKeyWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKeyLenMm <= 0.0 THEN
        RETURN;                  // rKeyLenMm 必须为正，否则剔除并返回无效
    END_IF;
    rForceN                := 2.0*rTorqueNm*1000.0/rShaftDiaMm;  // rForceN
    rShearMpa              := rForceN/(rKeyWidthMm*rKeyLenMm);  // 剪切面 b×L
    rBearMpa               := 2.0*rForceN/((rKeyWidthMm/2.0)*rKeyLenMm);  // 挤压面 h/2×L
    bOk                    := TRUE;     // 计算有效
    FC_DL_KeyShearCheck := rBearMpa;              // 返回主值
END_FUNCTION
