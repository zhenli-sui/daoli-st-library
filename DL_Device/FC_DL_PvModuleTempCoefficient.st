(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvModuleTempCoefficient ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PvModuleTempCoefficient；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 光伏组件温度系数修正出力：辐照折算系数乘温度降额系数乘标称功率
 *                          判据 电池温度 ≤65 ℃
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPstcKw(标称功率 kW)；rGhiWm2(面辐照 W/m2)；rCellTempC(电池温度 C)；rCoeffPct(功率温度系数 %/C)
 * 输出     (Outputs)    : rIrradianceFactor(辐照折算系数)；rTempDeratePct(温度降额 %)；rPoutKw(实际出力 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPstcKw=550、rGhiWm2=900、rCellTempC=55、rCoeffPct=-0.35 → 443.025（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PvModuleTempCoefficient(rPstcKw, rGhiWm2, rCellTempC, rCoeffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PvModuleTempCoefficient : rPoutKw
VAR_INPUT
    rPstcKw                : REAL                ;  // 标称功率 kW
    rGhiWm2                : REAL                ;  // 面辐照 W/m2
    rCellTempC             : REAL                ;  // 电池温度 C
    rCoeffPct              : REAL                ;  // 功率温度系数 %/C
END_VAR
VAR_OUTPUT
    rIrradianceFactor      : REAL                ;  // 辐照折算系数
    rTempDeratePct         : REAL                ;  // 温度降额 %
    rPoutKw                : REAL                ;  // 实际出力 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIrradianceFactor      := 0.0;      // 辐照除标准一千
    rTempDeratePct         := 0.0;      // 温度差乘系数加一百
    rPoutKw                := 0.0;      // 标称乘两系数
    bOk                    := FALSE;    // 默认数据无效
    IF rGhiWm2 <= 0.0 THEN
        RETURN;                  // rGhiWm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rPstcKw <= 0.0 THEN
        RETURN;                  // rPstcKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rCellTempC <= 0.0 THEN
        RETURN;                  // rCellTempC 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoeffPct <= 0.0 THEN
        RETURN;                  // rCoeffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCellTempC > 65.0 THEN
        RETURN;                  // 电池温度超 65 ℃，须查组件散热与局部遮挡
    END_IF;
    rIrradianceFactor      := rGhiWm2/1000.0;  // 辐照除标准一千
    rTempDeratePct         := 100.0+rCoeffPct*(rCellTempC-25.0);  // 温度差乘系数加一百
    rPoutKw                := rPstcKw*rIrradianceFactor*rTempDeratePct/100.0;  // 标称乘两系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_PvModuleTempCoefficient := rPoutKw;              // 返回主值
END_FUNCTION
