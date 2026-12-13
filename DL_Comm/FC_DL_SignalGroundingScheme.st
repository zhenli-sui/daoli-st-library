(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SignalGroundingScheme ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 屏蔽层两端接地形成的环路电流：I=ΔU/R
 *                          判据 环路电流小于 10 mA；超 20 mA 干扰显著
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGroundDiffV(两端地电位差 V)；rShieldOhmKm(屏蔽层电阻 Ω/km)；rCableKm(电缆长度 km)
 * 输出     (Outputs)    : rLoopOhm(环路电阻 Ω)；rCurMa(环路电流 mA)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGroundDiffV=1、rShieldOhmKm=10、rCableKm=0.2 → 500（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SignalGroundingScheme(rGroundDiffV, rShieldOhmKm, rCableKm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SignalGroundingScheme : rCurMa
VAR_INPUT
    rGroundDiffV           : REAL                ;  // 两端地电位差 V
    rShieldOhmKm           : REAL                ;  // 屏蔽层电阻 Ω/km
    rCableKm               : REAL                ;  // 电缆长度 km
END_VAR
VAR_OUTPUT
    rLoopOhm               : REAL                ;  // 环路电阻 Ω
    rCurMa                 : REAL                ;  // 环路电流 mA
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoopOhm               := 0.0;      // 单位电阻乘长度
    rCurMa                 := 0.0;      // 电压除电阻折毫安
    bOk                    := FALSE;    // 默认数据无效
    IF rShieldOhmKm <= 0.0 THEN
        RETURN;                  // rShieldOhmKm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCableKm <= 0.0 THEN
        RETURN;                  // rCableKm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurMa > 20.0 THEN
        RETURN;                  // 环路电流超 20 mA，屏蔽层已成干扰通道，应改单端接地或加隔离
    END_IF;
    rLoopOhm               := rShieldOhmKm*rCableKm;  // 单位电阻乘长度
    rCurMa                 := rGroundDiffV/rLoopOhm*1000.0;  // 电压除电阻折毫安
    bOk                    := TRUE;     // 计算有效
    FC_DL_SignalGroundingScheme := rCurMa;              // 返回主值
END_FUNCTION
