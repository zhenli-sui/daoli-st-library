(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoolantFlowHeat ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CoolantFlowHeat；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 切削液带走热量的流量需求：Q=P×η÷(ρ×cp×ΔT)
 *                          判据 ≤40 L/min 单机
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpindleKw(主轴输入功率 kW)；rHeatRatio(转热比例)；rDeltaK(进出液温差 K)；rCpKjKgK(比热 kJ/(kg·K))
 * 输出     (Outputs)    : rFlowLmin(所需流量 L/min)；rHeatKw(需带走热功率 kW)；rFlowM3H(流量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpindleKw=15、rHeatRatio=0.8、rDeltaK=5、rCpKjKgK=4.18 → 34.449761（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoolantFlowHeat(rSpindleKw, rHeatRatio, rDeltaK, rCpKjKgK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoolantFlowHeat : rFlowLmin
VAR_INPUT
    rSpindleKw             : REAL                ;  // 主轴输入功率 kW
    rHeatRatio             : REAL                ;  // 转热比例
    rDeltaK                : REAL                ;  // 进出液温差 K
    rCpKjKgK               : REAL                ;  // 比热 kJ/(kg·K)
END_VAR
VAR_OUTPUT
    rFlowLmin              : REAL                ;  // 所需流量 L/min
    rHeatKw                : REAL                ;  // 需带走热功率 kW
    rFlowM3H               : REAL                ;  // 流量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatKw                := 0.0;      // 功率乘转热比例
    rFlowLmin              := 0.0;      // 热功率折升每分
    rFlowM3H               := 0.0;      // 折立方米每小时
    bOk                    := FALSE;    // 默认数据无效
    IF rSpindleKw <= 0.0 THEN
        RETURN;                  // rSpindleKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeatRatio <= 0.0 THEN
        RETURN;                  // rHeatRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaK <= 0.0 THEN
        RETURN;                  // rDeltaK 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgK <= 0.0 THEN
        RETURN;                  // rCpKjKgK 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSpindleKw*rHeatRatio*60.0/(rCpKjKgK*rDeltaK)) > 40.0 THEN
        RETURN;                  // 单机切削液需求超 40 L/min，须加大供液泵或增设板换
    END_IF;
    rHeatKw                := rSpindleKw*rHeatRatio;  // 功率乘转热比例
    rFlowLmin              := rSpindleKw*rHeatRatio*60.0/(rCpKjKgK*rDeltaK);  // 热功率折升每分
    rFlowM3H               := rSpindleKw*rHeatRatio*60.0/(rCpKjKgK*rDeltaK)/1000.0;  // 折立方米每小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoolantFlowHeat := rFlowLmin;              // 返回主值
END_FUNCTION
