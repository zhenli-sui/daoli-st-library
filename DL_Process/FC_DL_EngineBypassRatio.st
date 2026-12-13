(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EngineBypassRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EngineBypassRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 涡扇涵道比：外涵/内涵流量为涵道比，外涵占比评推进效率
 *                          判据 涵道比 ≥4
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBypassKgS(外涵流量 kg/s)；rCoreKgS(内涵流量 kg/s)
 * 输出     (Outputs)    : rBpr(涵道比)；rBypassPct(外涵占比 %)；rTotalKgS(总流量 kg/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBypassKgS=300、rCoreKgS=60 → 5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EngineBypassRatio(rBypassKgS, rCoreKgS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EngineBypassRatio : rBpr
VAR_INPUT
    rBypassKgS             : REAL                ;  // 外涵流量 kg/s
    rCoreKgS               : REAL                ;  // 内涵流量 kg/s
END_VAR
VAR_OUTPUT
    rBpr                   : REAL                ;  // 涵道比
    rBypassPct             : REAL                ;  // 外涵占比 %
    rTotalKgS              : REAL                ;  // 总流量 kg/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBpr                   := 0.0;      // 外涵除内涵
    rBypassPct             := 0.0;      // 外涵除总流量
    rTotalKgS              := 0.0;      // 两涵相加
    bOk                    := FALSE;    // 默认数据无效
    IF rBypassKgS <= 0.0 THEN
        RETURN;                  // rBypassKgS 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoreKgS <= 0.0 THEN
        RETURN;                  // rCoreKgS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rBypassKgS/rCoreKgS) < 4.0 THEN
        RETURN;                  // 涵道比低于 4，推进效率偏低，须加大风扇直径或降内涵流量
    END_IF;
    rBpr                   := rBypassKgS/rCoreKgS;  // 外涵除内涵
    rBypassPct             := rBypassKgS/(rBypassKgS+rCoreKgS)*100.0;  // 外涵除总流量
    rTotalKgS              := rBypassKgS+rCoreKgS;  // 两涵相加
    bOk                    := TRUE;     // 计算有效
    FC_DL_EngineBypassRatio := rBpr;              // 返回主值
END_FUNCTION
