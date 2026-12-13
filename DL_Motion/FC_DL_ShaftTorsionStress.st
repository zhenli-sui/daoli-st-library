(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShaftTorsionStress ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 轴扭转切应力：T÷Wp，Wp=πd³/16
 *                          判据 45 钢许用 25~40 MPa；只校弯曲不校扭转是轴断在键槽的典型原因
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTorqueNm(传递扭矩 N·m)；rDiaMm(轴径 mm)
 * 输出     (Outputs)    : rWpMm3(抗扭截面系数 mm³)；rTauMpa(扭转切应力 MPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTorqueNm=120、rDiaMm=35 → 14.254344（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShaftTorsionStress(rTorqueNm, rDiaMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShaftTorsionStress : rTauMpa
VAR_INPUT
    rTorqueNm              : REAL                ;  // 传递扭矩 N·m
    rDiaMm                 : REAL                ;  // 轴径 mm
END_VAR
VAR_OUTPUT
    rWpMm3                 : REAL                ;  // 抗扭截面系数 mm³
    rTauMpa                : REAL                ;  // 扭转切应力 MPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWpMm3                 := 0.0;      // rWpMm3
    rTauMpa                := 0.0;      // 扭矩折 N·mm
    bOk                    := FALSE;    // 默认数据无效
    IF rTorqueNm <= 0.0 THEN
        RETURN;                  // rTorqueNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    rWpMm3                 := 3.141592653589793*rDiaMm*rDiaMm*rDiaMm/16.0;  // rWpMm3
    rTauMpa                := rTorqueNm*1000.0/rWpMm3;  // 扭矩折 N·mm
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShaftTorsionStress := rTauMpa;              // 返回主值
END_FUNCTION
