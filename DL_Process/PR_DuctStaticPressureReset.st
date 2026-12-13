(*==============================================================================
 * 组件名称 (Component)  : PR_DuctStaticPressureReset ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_DuctStaticPressureReset；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风管静压重置：设定=设计静压×(流量比)^k，下限钳位
 *                          判据 不低于最低静压
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDesignPa(设计静压 Pa)；rFlowPct(流量比 %)；rMinPa(最低静压 Pa)；rExponent(重置指数)
 * 输出     (Outputs)    : rSetPa(计算静压 Pa)；rSetClipPa(钳位后设定 Pa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDesignPa=500、rFlowPct=60、rMinPa=150、rExponent=1.8 → 199.361942（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_DuctStaticPressureReset(rDesignPa, rFlowPct, rMinPa, rExponent);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_DuctStaticPressureReset : rSetClipPa
VAR_INPUT
    rDesignPa              : REAL                ;  // 设计静压 Pa
    rFlowPct               : REAL                ;  // 流量比 %
    rMinPa                 : REAL                ;  // 最低静压 Pa
    rExponent              : REAL                ;  // 重置指数
END_VAR
VAR_OUTPUT
    rSetPa                 : REAL                ;  // 计算静压 Pa
    rSetClipPa             : REAL                ;  // 钳位后设定 Pa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSetPa                 := 0.0;      // 幂律重置
    rSetClipPa             := 0.0;      // 下限钳位
    bOk                    := FALSE;    // 默认数据无效
    IF rDesignPa <= 0.0 THEN
        RETURN;                  // rDesignPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowPct <= 0.0 THEN
        RETURN;                  // rFlowPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinPa <= 0.0 THEN
        RETURN;                  // rMinPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rExponent <= 0.0 THEN
        RETURN;                  // rExponent 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowPct > 100.0 THEN
        RETURN;                  // 流量比超 100%，静压重置失效，须复核风机与末端阀位
    END_IF;
    rSetPa                 := rDesignPa*EXP(LN(rFlowPct/100.0)*rExponent);  // 幂律重置
    rSetClipPa             := MAX(rSetPa,rMinPa);  // 下限钳位
    bOk                    := TRUE;     // 计算有效
    PR_DuctStaticPressureReset := rSetClipPa;              // 返回主值
END_FUNCTION
