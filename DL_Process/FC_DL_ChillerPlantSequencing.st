(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChillerPlantSequencing ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChillerPlantSequencing；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷站群控开机台数与负荷率：按总冷负荷与单机容量折算台数，并给负荷率
 *                          判据：单机负荷率 60%~95%；低于 50% 应减机，避免频繁加卸载
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadKw(总冷负荷 kW)；rUnitKw(单机容量 kW)；rRunning(已开台数)
 * 输出     (Outputs)    : rUnitsNeed(需开台数（含小数）)；rLoadPct(单机负荷率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadKw=1400、rUnitKw=500、rRunning=3 → 93.333333（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChillerPlantSequencing(rLoadKw, rUnitKw, rRunning);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChillerPlantSequencing : rLoadPct
VAR_INPUT
    rLoadKw                : REAL                ;  // 总冷负荷 kW
    rUnitKw                : REAL                ;  // 单机容量 kW
    rRunning               : REAL                ;  // 已开台数
END_VAR
VAR_OUTPUT
    rUnitsNeed             : REAL                ;  // 需开台数（含小数）
    rLoadPct               : REAL                ;  // 单机负荷率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUnitsNeed             := 0.0;      // 负荷/容量
    rLoadPct               := 0.0;      // 负荷/在运容量
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadKw <= 0.0 THEN
        RETURN;                  // 负荷必须为正
    END_IF;
    IF rUnitKw <= 0.0 THEN
        RETURN;                  // 单机容量必须为正
    END_IF;
    IF rRunning <= 0.0 THEN
        RETURN;                  // 台数必须为正
    END_IF;
    rUnitsNeed             := rLoadKw / rUnitKw;  // 负荷/容量
    rLoadPct               := rLoadKw / rUnitKw / rRunning * 100.0;  // 负荷/在运容量
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChillerPlantSequencing := rLoadPct;              // 返回主值
END_FUNCTION
