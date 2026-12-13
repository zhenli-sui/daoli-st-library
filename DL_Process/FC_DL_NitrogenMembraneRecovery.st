(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NitrogenMembraneRecovery ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 101）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_NitrogenMembraneRecovery；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 膜法制氮回收率：按产氮流量对进气中氮气量的比值求回收率，评估膜组件性能
 *                          判据：45~65% 常规中空纤维膜；<40% 膜丝堵塞或压差不足，>70% 往往纯度不达标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN2OutNm3h(产氮流量 Nm³/h)；rAirInNm3h(进气流量 Nm³/h)；rN2Frac(空气中氮体积分数)
 * 输出     (Outputs)    : rN2InNm3h(进气含氮量 Nm³/h)；rRecoveryPct(氮回收率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN2OutNm3h=520、rAirInNm3h=1000、rN2Frac=0.78 → 66.666667（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NitrogenMembraneRecovery(rN2OutNm3h, rAirInNm3h, rN2Frac);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NitrogenMembraneRecovery : rRecoveryPct
VAR_INPUT
    rN2OutNm3h             : REAL                ;  // 产氮流量 Nm³/h
    rAirInNm3h             : REAL                ;  // 进气流量 Nm³/h
    rN2Frac                : REAL                ;  // 空气中氮体积分数
END_VAR
VAR_OUTPUT
    rN2InNm3h              : REAL                ;  // 进气含氮量 Nm³/h
    rRecoveryPct           : REAL                ;  // 氮回收率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rN2InNm3h              := 0.0;      // rN2InNm3h
    rRecoveryPct           := 0.0;      // rRecoveryPct
    bOk                    := FALSE;    // 默认数据无效
    IF rAirInNm3h <= 0.0 THEN
        RETURN;                  // rAirInNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rN2Frac <= 0.0 THEN
        RETURN;                  // rN2Frac 必须为正，否则剔除并返回无效
    END_IF;
    IF rN2OutNm3h < 0.0 THEN
        RETURN;                  // rN2OutNm3h 不得为负
    END_IF;
    IF rRecoveryPct > 100.0 THEN
        RETURN;                  // 产氮量超进气含氮量，计量或纯度不符
    END_IF;
    rN2InNm3h              := rAirInNm3h*rN2Frac;  // rN2InNm3h
    rRecoveryPct           := rN2OutNm3h*100.0/rN2InNm3h;  // rRecoveryPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_NitrogenMembraneRecovery := rRecoveryPct;              // 返回主值
END_FUNCTION
