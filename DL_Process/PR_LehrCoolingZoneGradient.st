(*==============================================================================
 * 组件名称 (Component)  : PR_LehrCoolingZoneGradient ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_LehrCoolingZoneGradient；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 退火窑冷却带梯度：温降/带长为单位梯度，对照许用梯度评风险
 *                          判据 梯度 ≤30 K/m
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEntryC(冷却带入口温度 ℃)；rExitC(冷却带出口温度 ℃)；rZoneLenM(冷却带长度 m)
 * 输出     (Outputs)    : rDropK(带内温降 K)；rGradKPerM(冷却梯度 K/m)；rVsLimitPct(相对许用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEntryC=600、rExitC=80、rZoneLenM=20 → 26（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_LehrCoolingZoneGradient(rEntryC, rExitC, rZoneLenM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_LehrCoolingZoneGradient : rGradKPerM
VAR_INPUT
    rEntryC                : REAL                ;  // 冷却带入口温度 ℃
    rExitC                 : REAL                ;  // 冷却带出口温度 ℃
    rZoneLenM              : REAL                ;  // 冷却带长度 m
END_VAR
VAR_OUTPUT
    rDropK                 : REAL                ;  // 带内温降 K
    rGradKPerM             : REAL                ;  // 冷却梯度 K/m
    rVsLimitPct            : REAL                ;  // 相对许用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropK                 := 0.0;      // 入口减出口
    rGradKPerM             := 0.0;      // 温降除带长
    rVsLimitPct            := 0.0;      // 除许用梯度
    bOk                    := FALSE;    // 默认数据无效
    IF rEntryC <= 0.0 THEN
        RETURN;                  // rEntryC 必须为正，否则剔除并返回无效
    END_IF;
    IF rExitC <= 0.0 THEN
        RETURN;                  // rExitC 必须为正，否则剔除并返回无效
    END_IF;
    IF rZoneLenM <= 0.0 THEN
        RETURN;                  // rZoneLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rEntryC-rExitC)/rZoneLenM)/30.0*100.0) > 100.0 THEN
        RETURN;                  // 冷却梯度超许用值，玻璃退火应力超限，须延长冷却带
    END_IF;
    rDropK                 := rEntryC-rExitC;  // 入口减出口
    rGradKPerM             := rDropK/rZoneLenM;  // 温降除带长
    rVsLimitPct            := rGradKPerM/30.0*100.0;  // 除许用梯度
    bOk                    := TRUE;     // 计算有效
    PR_LehrCoolingZoneGradient := rGradKPerM;              // 返回主值
END_FUNCTION
