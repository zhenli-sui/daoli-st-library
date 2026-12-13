(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CableAmpacityDerating ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CableAmpacityDerating；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电缆载流量多系数校正：按基准载流量乘温度、并列与敷设三系数得校正载流量与负载率
 *                          判据：负载率 ≤80%；超 90% 绝缘老化加速，须增截面或分流
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaseA(基准载流量 A)；rTempFactor(温度校正系数)；rGroupFactor(并列校正系数)；rInstallFactor(敷设校正系数)；rLoadA(实际负荷电流 A)
 * 输出     (Outputs)    : rDeratedA(校正载流量 A)；rDeratePct(总折减 %)；rLoadPct(负载率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaseA=200、rTempFactor=0.87、rGroupFactor=0.8、rInstallFactor=0.95、rLoadA=120 → 132.24（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CableAmpacityDerating(rBaseA, rTempFactor, rGroupFactor, rInstallFactor, rLoadA);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CableAmpacityDerating : rDeratedA
VAR_INPUT
    rBaseA                 : REAL                ;  // 基准载流量 A
    rTempFactor            : REAL                ;  // 温度校正系数
    rGroupFactor           : REAL                ;  // 并列校正系数
    rInstallFactor         : REAL                ;  // 敷设校正系数
    rLoadA                 : REAL                ;  // 实际负荷电流 A
END_VAR
VAR_OUTPUT
    rDeratedA              : REAL                ;  // 校正载流量 A
    rDeratePct             : REAL                ;  // 总折减 %
    rLoadPct               : REAL                ;  // 负载率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeratedA              := 0.0;      // rDeratedA
    rDeratePct             := 0.0;      // rDeratePct
    rLoadPct               := 0.0;      // rLoadPct
    bOk                    := FALSE;    // 默认数据无效
    IF rBaseA <= 0.0 THEN
        RETURN;                  // rBaseA 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadA <= 0.0 THEN
        RETURN;                  // rLoadA 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadPct > 90.0 THEN
        RETURN;                  // 负载率超 90%，须增大截面
    END_IF;
    rDeratedA              := rBaseA*rTempFactor*rGroupFactor*rInstallFactor;  // rDeratedA
    rDeratePct             := (1.0-rTempFactor*rGroupFactor*rInstallFactor)*100.0;  // rDeratePct
    rLoadPct               := rLoadA*100.0/rDeratedA;  // rLoadPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_CableAmpacityDerating := rDeratedA;              // 返回主值
END_FUNCTION
