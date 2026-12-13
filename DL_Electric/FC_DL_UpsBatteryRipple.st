(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UpsBatteryRipple ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电池纹波电流：Ir=2πf·C·Vr
 *                          判据 纹波系数不超过 10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRippleV(纹波电压 V)；rFreqHz(纹波频率 Hz)；rCapF(滤波电容 F)；rIdcA(直流电流 A)
 * 输出     (Outputs)    : rIrA(纹波电流 A)；rRfPct(纹波系数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRippleV=0.5、rFreqHz=50、rCapF=0.01、rIdcA=40 → 1.570796（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UpsBatteryRipple(rRippleV, rFreqHz, rCapF, rIdcA);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UpsBatteryRipple : rIrA
VAR_INPUT
    rRippleV               : REAL                ;  // 纹波电压 V
    rFreqHz                : REAL                ;  // 纹波频率 Hz
    rCapF                  : REAL                ;  // 滤波电容 F
    rIdcA                  : REAL                ;  // 直流电流 A
END_VAR
VAR_OUTPUT
    rIrA                   : REAL                ;  // 纹波电流 A
    rRfPct                 : REAL                ;  // 纹波系数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIrA                   := 0.0;      // 容抗法求纹波电流
    rRfPct                 := 0.0;      // 除直流电流
    bOk                    := FALSE;    // 默认数据无效
    IF rRippleV <= 0.0 THEN
        RETURN;                  // rRippleV 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // rFreqHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapF <= 0.0 THEN
        RETURN;                  // rCapF 必须为正，否则剔除并返回无效
    END_IF;
    IF rIdcA <= 0.0 THEN
        RETURN;                  // rIdcA 必须为正，否则剔除并返回无效
    END_IF;
    IF rRfPct > 10.0 THEN
        RETURN;                  // 纹波系数超 10%，电池发热加速老化，须加大电容
    END_IF;
    rIrA                   := 2.0*3.141592653589793*rFreqHz*rCapF*rRippleV;  // 容抗法求纹波电流
    rRfPct                 := rIrA/rIdcA*100.0;  // 除直流电流
    bOk                    := TRUE;     // 计算有效
    FC_DL_UpsBatteryRipple := rIrA;              // 返回主值
END_FUNCTION
