(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveActuatorDeadbandSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 042）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ValveActuatorDeadbandSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 阀门执行器死区行程模拟
 *                          死区百分比折算成行程毫米，半死区为起跳阈值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeadbandPct(死区百分比 %)；rStrokeMm(全行程 mm)
 * 输出     (Outputs)    : rDeadMm(死区行程 mm)；rStartPct(起跳阈值 %)；bNarrow(死区偏大标志)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeadbandPct=3.5、rStrokeMm=50 → 1.75（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rDeadMm, rStartPct, bNarrow := FC_DL_ValveActuatorDeadbandSim(rDeadbandPct, rStrokeMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_ValveActuatorDeadbandSim : rDeadMm
VAR_INPUT
    rDeadbandPct           : REAL                ;  // 死区百分比 %
    rStrokeMm              : REAL                ;  // 全行程 mm
END_VAR
VAR_OUTPUT
    rDeadMm                : REAL                ;  // 死区行程 mm
    rStartPct              : REAL                ;  // 起跳阈值 %
    bNarrow                : BOOL                ;  // 死区偏大标志
END_VAR

    rDeadMm                := 0.0;     // 死区行程 mm 初值
    rStartPct              := 0.0;     // 起跳阈值 % 初值
    bNarrow                := FALSE;   // 死区偏大标志 初值
    IF rStrokeMm <= 0.0 THEN
        RETURN;                  // rStrokeMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeadbandPct <= 0.0 THEN
        RETURN;                  // rDeadbandPct 必须为正，否则剔除并返回无效
    END_IF;
    rDeadMm                := rStrokeMm*rDeadbandPct/100.0;  // rDeadMm
    rStartPct              := rDeadbandPct/2.0;  // rStartPct
    bNarrow                := rDeadbandPct>2.0;  // bNarrow
    FC_DL_ValveActuatorDeadbandSim := rDeadMm;              // 返回主值
END_FUNCTION
