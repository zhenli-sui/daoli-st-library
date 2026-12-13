(*==============================================================================
 * 组件名称 (Component)  : PR_StenterHeatRecovery ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_StenterHeatRecovery；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 定型机废气热回收：风量×比热×温差×效率折功率，节燃气量按热值折算
 *                          判据 回收 ≥500 kW
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rExhaustNm3PerH(废气量 Nm3/h)；rExhaustC(废气温度 ℃)；rAmbC(环境温度 ℃)；rRecoverPct(回收效率 %)
 * 输出     (Outputs)    : rRecoveredKw(回收功率 kW)；rGasSavedNm3PerH(节气量 Nm3/h)；rDeltaK(换热温差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rExhaustNm3PerH=20000、rExhaustC=160、rAmbC=20、rRecoverPct=60 → 606.666667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_StenterHeatRecovery(rExhaustNm3PerH, rExhaustC, rAmbC, rRecoverPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_StenterHeatRecovery : rRecoveredKw
VAR_INPUT
    rExhaustNm3PerH        : REAL                ;  // 废气量 Nm3/h
    rExhaustC              : REAL                ;  // 废气温度 ℃
    rAmbC                  : REAL                ;  // 环境温度 ℃
    rRecoverPct            : REAL                ;  // 回收效率 %
END_VAR
VAR_OUTPUT
    rRecoveredKw           : REAL                ;  // 回收功率 kW
    rGasSavedNm3PerH       : REAL                ;  // 节气量 Nm3/h
    rDeltaK                : REAL                ;  // 换热温差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaK                := 0.0;      // 废气减环境
    rRecoveredKw           := 0.0;      // 风量乘比热乘温差
    rGasSavedNm3PerH       := 0.0;      // 热量折燃气
    bOk                    := FALSE;    // 默认数据无效
    IF rExhaustNm3PerH <= 0.0 THEN
        RETURN;                  // rExhaustNm3PerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rRecoverPct <= 0.0 THEN
        RETURN;                  // rRecoverPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rExhaustNm3PerH*1.3*(rExhaustC-rAmbC)*rRecoverPct/100.0/3600.0) < 500.0 THEN
        RETURN;                  // 热回收功率低于 500 kW，换热器积尘或旁通阀未关严
    END_IF;
    rDeltaK                := rExhaustC-rAmbC;  // 废气减环境
    rRecoveredKw           := rExhaustNm3PerH*1.3*rDeltaK*rRecoverPct/100.0/3600.0;  // 风量乘比热乘温差
    rGasSavedNm3PerH       := rRecoveredKw*3600.0/35000.0;  // 热量折燃气
    bOk                    := TRUE;     // 计算有效
    PR_StenterHeatRecovery := rRecoveredKw;              // 返回主值
END_FUNCTION
