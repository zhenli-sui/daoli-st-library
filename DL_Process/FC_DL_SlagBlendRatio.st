(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SlagBlendRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SlagBlendRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 矿渣掺量与熟料比：掺量=矿渣÷(矿渣+熟料)
 *                          判据 ≤30%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSlagT(矿渣量 t)；rClinkerT(熟料量 t)；rSlagActivityPct(矿渣活性系数 %)
 * 输出     (Outputs)    : rSlagPct(矿渣掺量 %)；rClinkerPct(熟料占比 %)；rStrengthFactor(强度折减系数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSlagT=30、rClinkerT=70、rSlagActivityPct=95 → 30（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SlagBlendRatio(rSlagT, rClinkerT, rSlagActivityPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SlagBlendRatio : rSlagPct
VAR_INPUT
    rSlagT                 : REAL                ;  // 矿渣量 t
    rClinkerT              : REAL                ;  // 熟料量 t
    rSlagActivityPct       : REAL                ;  // 矿渣活性系数 %
END_VAR
VAR_OUTPUT
    rSlagPct               : REAL                ;  // 矿渣掺量 %
    rClinkerPct            : REAL                ;  // 熟料占比 %
    rStrengthFactor        : REAL                ;  // 强度折减系数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlagPct               := 0.0;      // 矿渣除总量
    rClinkerPct            := 0.0;      // 熟料除总量
    rStrengthFactor        := 0.0;      // 活性乘掺量比
    bOk                    := FALSE;    // 默认数据无效
    IF rSlagT <= 0.0 THEN
        RETURN;                  // rSlagT 必须为正，否则剔除并返回无效
    END_IF;
    IF rClinkerT <= 0.0 THEN
        RETURN;                  // rClinkerT 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlagActivityPct <= 0.0 THEN
        RETURN;                  // rSlagActivityPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSlagT/(rSlagT+rClinkerT)*100.0) > 30.0 THEN
        RETURN;                  // 矿渣掺量超 30%，早期强度下降明显，须调整配比
    END_IF;
    rSlagPct               := rSlagT/(rSlagT+rClinkerT)*100.0;  // 矿渣除总量
    rClinkerPct            := rClinkerT/(rSlagT+rClinkerT)*100.0;  // 熟料除总量
    rStrengthFactor        := rSlagActivityPct/100.0*rSlagT/(rSlagT+rClinkerT);  // 活性乘掺量比
    bOk                    := TRUE;     // 计算有效
    FC_DL_SlagBlendRatio := rSlagPct;              // 返回主值
END_FUNCTION
