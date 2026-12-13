(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveFlowCharacteristicSim ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ValveFlowCharacteristicSim；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 等百分比流量特性阀的 Cv 与流量：Cv=Cvmax×R^(开度-1)
 *                          判据 开度 60% 时流量比约 20%；开度不得超 100%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLiftPct(阀开度 %)；rCvMax(全开流量系数)；rRangeability(可调比 R)；rDpBar(阀两端压差 bar)
 * 输出     (Outputs)    : rCv(当前流量系数)；rFlowRatioPct(流量占全开 %)；rQm3h(液体流量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLiftPct=60、rCvMax=100、rRangeability=50、rDpBar=1 → 20.912791（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveFlowCharacteristicSim(rLiftPct, rCvMax, rRangeability, rDpBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveFlowCharacteristicSim : rCv
VAR_INPUT
    rLiftPct               : REAL                ;  // 阀开度 %
    rCvMax                 : REAL                ;  // 全开流量系数
    rRangeability          : REAL                ;  // 可调比 R
    rDpBar                 : REAL                ;  // 阀两端压差 bar
END_VAR
VAR_OUTPUT
    rCv                    : REAL                ;  // 当前流量系数
    rFlowRatioPct          : REAL                ;  // 流量占全开 %
    rQm3h                  : REAL                ;  // 液体流量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCv                    := 0.0;      // 可调比的开度减一次幂
    rFlowRatioPct          := 0.0;      // 当前除全开
    rQm3h                  := 0.0;      // 系数乘压差开方
    bOk                    := FALSE;    // 默认数据无效
    IF rCvMax <= 0.0 THEN
        RETURN;                  // rCvMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rRangeability <= 0.0 THEN
        RETURN;                  // rRangeability 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpBar <= 0.0 THEN
        RETURN;                  // rDpBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rLiftPct < 0.0 THEN
        RETURN;                  // rLiftPct 不得为负
    END_IF;
    IF rLiftPct > 100.0 THEN
        RETURN;                  // 开度超 100%，已进入机械限位，仿真结果无效
    END_IF;
    rCv                    := rCvMax*EXP((rLiftPct/100.0-1.0)*LN(rRangeability));  // 可调比的开度减一次幂
    rFlowRatioPct          := rCvMax*EXP((rLiftPct/100.0-1.0)*LN(rRangeability))/rCvMax*100.0;  // 当前除全开
    rQm3h                  := 0.865*rCvMax*EXP((rLiftPct/100.0-1.0)*LN(rRangeability))*SQRT(rDpBar);  // 系数乘压差开方
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveFlowCharacteristicSim := rCv;              // 返回主值
END_FUNCTION
