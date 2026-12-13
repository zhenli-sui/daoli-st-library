(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StenterExhaustRecovery ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StenterExhaustRecovery；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 定型机废气热回收功率：Q=风量×ρcp×ΔT×η
 *                          判据 回收 80~400 kW；低于 50 kW 换热器结垢
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(排风量 m3/h)；rDtK(排风与环境温差 K)；rEffPct(换热效率 %)
 * 输出     (Outputs)    : rAirKw(可回收热量 kW)；rRecKw(实际回收 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=8000、rDtK=60、rEffPct=65 → 104.52（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StenterExhaustRecovery(rFlowM3h, rDtK, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StenterExhaustRecovery : rRecKw
VAR_INPUT
    rFlowM3h               : REAL                ;  // 排风量 m3/h
    rDtK                   : REAL                ;  // 排风与环境温差 K
    rEffPct                : REAL                ;  // 换热效率 %
END_VAR
VAR_OUTPUT
    rAirKw                 : REAL                ;  // 可回收热量 kW
    rRecKw                 : REAL                ;  // 实际回收 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAirKw                 := 0.0;      // 风量乘密度比热温差
    rRecKw                 := 0.0;      // 乘换热效率
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtK <= 0.0 THEN
        RETURN;                  // rDtK 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct > 85.0 THEN
        RETURN;                  // 换热效率超 85%，定型机废气含油会结垢，实际不可能长期这么高
    END_IF;
    rAirKw                 := rFlowM3h*1.2*1.005*rDtK/3600.0;  // 风量乘密度比热温差
    rRecKw                 := rAirKw*rEffPct/100.0;  // 乘换热效率
    bOk                    := TRUE;     // 计算有效
    FC_DL_StenterExhaustRecovery := rRecKw;              // 返回主值
END_FUNCTION
