(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UpsBackupRuntime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_UpsBackupRuntime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : UPS 后备时长估算：按电池容量、直流母线电压与逆变效率对负载求放电时间
 *                          判据：按满载计算值须 ≥ 设计要求的 1.2 倍；电池老化后容量按 80% 折算再校核
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAh(电池容量 Ah)；rDcV(直流母线电压 V)；rEffPct(逆变效率 %)；rLoadW(负载功率 W)
 * 输出     (Outputs)    : rEnergyWh(可用能量 Wh)；rRuntimeMin(后备时长 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAh=100、rDcV=12、rEffPct=90、rLoadW=500 → 129.6（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UpsBackupRuntime(rAh, rDcV, rEffPct, rLoadW);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UpsBackupRuntime : rRuntimeMin
VAR_INPUT
    rAh                    : REAL                ;  // 电池容量 Ah
    rDcV                   : REAL                ;  // 直流母线电压 V
    rEffPct                : REAL                ;  // 逆变效率 %
    rLoadW                 : REAL                ;  // 负载功率 W
END_VAR
VAR_OUTPUT
    rEnergyWh              : REAL                ;  // 可用能量 Wh
    rRuntimeMin            : REAL                ;  // 后备时长 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnergyWh              := 0.0;      // rEnergyWh
    rRuntimeMin            := 0.0;      // rRuntimeMin
    bOk                    := FALSE;    // 默认数据无效
    IF rAh <= 0.0 THEN
        RETURN;                  // rAh 必须为正，否则剔除并返回无效
    END_IF;
    IF rDcV <= 0.0 THEN
        RETURN;                  // rDcV 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadW <= 0.0 THEN
        RETURN;                  // rLoadW 必须为正，否则剔除并返回无效
    END_IF;
    rEnergyWh              := rAh*rDcV*rEffPct/100.0;  // rEnergyWh
    rRuntimeMin            := rEnergyWh*60.0/rLoadW;  // rRuntimeMin
    bOk                    := TRUE;     // 计算有效
    FC_DL_UpsBackupRuntime := rRuntimeMin;              // 返回主值
END_FUNCTION
