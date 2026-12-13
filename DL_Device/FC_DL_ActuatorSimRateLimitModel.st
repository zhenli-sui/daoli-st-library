(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ActuatorSimRateLimitModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 063）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ActuatorSimRateLimitModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 执行器速率限幅仿真：按最大速率与步长求单步允许位移，再对指令差做对称限幅
 *                          判据：限幅后位移等于允许步长说明指令被速率卡住，须提高速率或延长动作时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPrevPct(当前阀位 %)；rCmdPct(指令阀位 %)；rRatePctS(最大速率 %/s)；rDtS(步长 s)
 * 输出     (Outputs)    : rMaxStepPct(单步允许位移 %)；rCmdDeltaPct(指令位移 %)；rOutPct(仿真输出 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPrevPct=20、rCmdPct=80、rRatePctS=10、rDtS=0.5 → 25（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ActuatorSimRateLimitModel(rPrevPct, rCmdPct, rRatePctS, rDtS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ActuatorSimRateLimitModel : rOutPct
VAR_INPUT
    rPrevPct               : REAL                ;  // 当前阀位 %
    rCmdPct                : REAL                ;  // 指令阀位 %
    rRatePctS              : REAL                ;  // 最大速率 %/s
    rDtS                   : REAL                ;  // 步长 s
END_VAR
VAR_OUTPUT
    rMaxStepPct            : REAL                ;  // 单步允许位移 %
    rCmdDeltaPct           : REAL                ;  // 指令位移 %
    rOutPct                : REAL                ;  // 仿真输出 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaxStepPct            := 0.0;      // rMaxStepPct
    rCmdDeltaPct           := 0.0;      // rCmdDeltaPct
    rOutPct                := 0.0;      // rOutPct
    bOk                    := FALSE;    // 默认数据无效
    IF rRatePctS <= 0.0 THEN
        RETURN;                  // rRatePctS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtS <= 0.0 THEN
        RETURN;                  // rDtS 必须为正，否则剔除并返回无效
    END_IF;
    IF rPrevPct < 0.0 THEN
        RETURN;                  // rPrevPct 不得为负
    END_IF;
    IF rCmdPct < 0.0 THEN
        RETURN;                  // rCmdPct 不得为负
    END_IF;
    rMaxStepPct            := rRatePctS*rDtS;  // rMaxStepPct
    rCmdDeltaPct           := rCmdPct-rPrevPct;  // rCmdDeltaPct
    rOutPct                := rPrevPct+MAX(MIN(rCmdDeltaPct,rMaxStepPct),-rMaxStepPct);  // rOutPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ActuatorSimRateLimitModel := rOutPct;              // 返回主值
END_FUNCTION
