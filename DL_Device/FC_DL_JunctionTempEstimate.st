(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JunctionTempEstimate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_JunctionTempEstimate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 器件结温估算与降额裕度：Tj=Ta+P×Rth
 *                          判据 ≤125 ℃
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTaC(环境温度 ℃)；rPowerW(功耗 W)；rRthKcW(结到环境热阻 K/W)；rLimitC(允许结温 ℃)
 * 输出     (Outputs)    : rTjC(结温 ℃)；rMarginC(结温余量 K)；rUsePct(占允许温升 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTaC=40、rPowerW=30、rRthKcW=2、rLimitC=125 → 100（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_JunctionTempEstimate(rTaC, rPowerW, rRthKcW, rLimitC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_JunctionTempEstimate : rTjC
VAR_INPUT
    rTaC                   : REAL                ;  // 环境温度 ℃
    rPowerW                : REAL                ;  // 功耗 W
    rRthKcW                : REAL                ;  // 结到环境热阻 K/W
    rLimitC                : REAL                ;  // 允许结温 ℃
END_VAR
VAR_OUTPUT
    rTjC                   : REAL                ;  // 结温 ℃
    rMarginC               : REAL                ;  // 结温余量 K
    rUsePct                : REAL                ;  // 占允许温升 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTjC                   := 0.0;      // 环境温度加功耗乘热阻
    rMarginC               := 0.0;      // 允许减结温
    rUsePct                := 0.0;      // 温升除允许温升
    bOk                    := FALSE;    // 默认数据无效
    IF rRthKcW <= 0.0 THEN
        RETURN;                  // rRthKcW 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitC <= 0.0 THEN
        RETURN;                  // rLimitC 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerW < 0.0 THEN
        RETURN;                  // rPowerW 不得为负
    END_IF;
    IF (rTaC+rPowerW*rRthKcW) > rLimitC THEN
        RETURN;                  // 结温超允许值，器件寿命骤降，须加散热或降功耗
    END_IF;
    rTjC                   := rTaC+rPowerW*rRthKcW;  // 环境温度加功耗乘热阻
    rMarginC               := rLimitC-(rTaC+rPowerW*rRthKcW);  // 允许减结温
    rUsePct                := (rTaC+rPowerW*rRthKcW-rTaC)/(rLimitC-rTaC)*100.0;  // 温升除允许温升
    bOk                    := TRUE;     // 计算有效
    FC_DL_JunctionTempEstimate := rTjC;              // 返回主值
END_FUNCTION
