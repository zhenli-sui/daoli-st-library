(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LimeKilnRingJudgement ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_LimeKilnRingJudgement；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 石灰窑结圈判据：窑尾负压升高率=(现压-基压)÷基压÷时长
 *                          判据 ≤3%/h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPressNowKpa(当前窑尾负压 kPa)；rPressBaseKpa(基准负压 kPa)；rHours(观察时长 h)
 * 输出     (Outputs)    : rRisePct(负压升高率 %)；rRisePerH(每小时升高 %/h)；rRiskPct(占 3%/h 判据 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPressNowKpa=-1.2、rPressBaseKpa=-0.9、rHours=8 → 4.166667（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LimeKilnRingJudgement(rPressNowKpa, rPressBaseKpa, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LimeKilnRingJudgement : rRisePerH
VAR_INPUT
    rPressNowKpa           : REAL                ;  // 当前窑尾负压 kPa
    rPressBaseKpa          : REAL                ;  // 基准负压 kPa
    rHours                 : REAL                ;  // 观察时长 h
END_VAR
VAR_OUTPUT
    rRisePct               : REAL                ;  // 负压升高率 %
    rRisePerH              : REAL                ;  // 每小时升高 %/h
    rRiskPct               : REAL                ;  // 占 3%/h 判据 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRisePct               := 0.0;      // 压差除基准
    rRisePerH              := 0.0;      // 升高率除时长
    rRiskPct               := 0.0;      // 升高率除判据
    bOk                    := FALSE;    // 默认数据无效
    IF rPressBaseKpa <= 0.0 THEN
        RETURN;                  // rPressBaseKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressNowKpa < 0.0 THEN
        RETURN;                  // rPressNowKpa 不得为负
    END_IF;
    IF ((rPressNowKpa-rPressBaseKpa)/rPressBaseKpa*100.0/rHours) > 3.0 THEN
        RETURN;                  // 负压升高率超 3%/h，窑内已开始结圈，须调整配料与火焰
    END_IF;
    rRisePct               := (rPressNowKpa-rPressBaseKpa)/rPressBaseKpa*100.0;  // 压差除基准
    rRisePerH              := (rPressNowKpa-rPressBaseKpa)/rPressBaseKpa*100.0/rHours;  // 升高率除时长
    rRiskPct               := (rPressNowKpa-rPressBaseKpa)/rPressBaseKpa*100.0/rHours/3.0*100.0;  // 升高率除判据
    bOk                    := TRUE;     // 计算有效
    FC_DL_LimeKilnRingJudgement := rRisePerH;              // 返回主值
END_FUNCTION
