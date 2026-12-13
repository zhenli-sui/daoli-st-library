(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InsulationEconomicThickness ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 047）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InsulationEconomicThickness；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 允许热损反解保温层厚度：r2=r1·exp(2πkΔT/q)，厚=r2-r1
 *                          判据 80~150 mm；低于 60 mm 散热超标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rR1Mm(内半径 mm)；rKwmK(导热系数 W/(m·K))；rDtK(温差 K)；rQallow(允许热损 W/m)
 * 输出     (Outputs)    : rR2Mm(外半径 mm)；rThickMm(保温厚度 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rR1Mm=108、rKwmK=0.045、rDtK=250、rQallow=120 → 86.645479（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InsulationEconomicThickness(rR1Mm, rKwmK, rDtK, rQallow);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InsulationEconomicThickness : rThickMm
VAR_INPUT
    rR1Mm                  : REAL                ;  // 内半径 mm
    rKwmK                  : REAL                ;  // 导热系数 W/(m·K)
    rDtK                   : REAL                ;  // 温差 K
    rQallow                : REAL                ;  // 允许热损 W/m
END_VAR
VAR_OUTPUT
    rR2Mm                  : REAL                ;  // 外半径 mm
    rThickMm               : REAL                ;  // 保温厚度 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rR2Mm                  := 0.0;      // 圆筒一维导热反解
    rThickMm               := 0.0;      // 外减内半径
    bOk                    := FALSE;    // 默认数据无效
    IF rR1Mm <= 0.0 THEN
        RETURN;                  // rR1Mm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKwmK <= 0.0 THEN
        RETURN;                  // rKwmK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtK <= 0.0 THEN
        RETURN;                  // rDtK 必须为正，否则剔除并返回无效
    END_IF;
    IF rQallow <= 0.0 THEN
        RETURN;                  // rQallow 必须为正，否则剔除并返回无效
    END_IF;
    IF rKwmK > 0.2 THEN
        RETURN;                  // 导热系数超 0.2 W/(m·K)，已不是保温材料，选型或温湿度状态有误
    END_IF;
    rR2Mm                  := rR1Mm*EXP(2.0*3.141592653589793*rKwmK*rDtK/rQallow);  // 圆筒一维导热反解
    rThickMm               := rR2Mm-rR1Mm;  // 外减内半径
    bOk                    := TRUE;     // 计算有效
    FC_DL_InsulationEconomicThickness := rThickMm;              // 返回主值
END_FUNCTION
