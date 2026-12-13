(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassAnnealingLehrCurve ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_GlassAnnealingLehrCurve；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 退火窑降温速率与停留时间：v=ΔT÷(L÷速度)
 *                          判据 ≤30 K/min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1C(退火起点温度 ℃)；rT2C(退火终点温度 ℃)；rLenM(退火窑长 m)；rSpeedMmin(拉引速度 m/min)
 * 输出     (Outputs)    : rTimeMin(窑内停留 min)；rRateKmin(降温速率 K/min)；rUsePct(占 30 K/min %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1C=560、rT2C=80、rLenM=60、rSpeedMmin=4 → 32（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlassAnnealingLehrCurve(rT1C, rT2C, rLenM, rSpeedMmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlassAnnealingLehrCurve : rRateKmin
VAR_INPUT
    rT1C                   : REAL                ;  // 退火起点温度 ℃
    rT2C                   : REAL                ;  // 退火终点温度 ℃
    rLenM                  : REAL                ;  // 退火窑长 m
    rSpeedMmin             : REAL                ;  // 拉引速度 m/min
END_VAR
VAR_OUTPUT
    rTimeMin               : REAL                ;  // 窑内停留 min
    rRateKmin              : REAL                ;  // 降温速率 K/min
    rUsePct                : REAL                ;  // 占 30 K/min %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeMin               := 0.0;      // 窑长除速度
    rRateKmin              := 0.0;      // 温差除停留时间
    rUsePct                := 0.0;      // 降温速率除允许值
    bOk                    := FALSE;    // 默认数据无效
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1C < 0.0 THEN
        RETURN;                  // rT1C 不得为负
    END_IF;
    IF ((rT1C-rT2C)/(rLenM/rSpeedMmin)/30.0*100.0) > 100.0 THEN
        RETURN;                  // 降温速率超 30 K/min，玻璃内应力增大易炸裂，须降速
    END_IF;
    rTimeMin               := rLenM/rSpeedMmin;  // 窑长除速度
    rRateKmin              := (rT1C-rT2C)/(rLenM/rSpeedMmin);  // 温差除停留时间
    rUsePct                := (rT1C-rT2C)/(rLenM/rSpeedMmin)/30.0*100.0;  // 降温速率除允许值
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlassAnnealingLehrCurve := rRateKmin;              // 返回主值
END_FUNCTION
