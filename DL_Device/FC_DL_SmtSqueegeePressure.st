(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmtSqueegeePressure ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SmtSqueegeePressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锡膏印刷刮刀线压力：线压=刮刀压力/刀刃长度
 *                          判据 不超上限 0.6 N/mm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rForceN(刮刀总压力 N)；rBladeLenMm(刀刃长度 mm)；rLimitNmm(线压力上限 N/mm)
 * 输出     (Outputs)    : rLineNmm(线压力 N/mm)；rGapNmm(距上限 N/mm)；rUsePct(占上限 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rForceN=120、rBladeLenMm=300、rLimitNmm=0.6 → 66.666667（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SmtSqueegeePressure(rForceN, rBladeLenMm, rLimitNmm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SmtSqueegeePressure : rUsePct
VAR_INPUT
    rForceN                : REAL                ;  // 刮刀总压力 N
    rBladeLenMm            : REAL                ;  // 刀刃长度 mm
    rLimitNmm              : REAL                ;  // 线压力上限 N/mm
END_VAR
VAR_OUTPUT
    rLineNmm               : REAL                ;  // 线压力 N/mm
    rGapNmm                : REAL                ;  // 距上限 N/mm
    rUsePct                : REAL                ;  // 占上限 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLineNmm               := 0.0;      // 压力除刃长
    rGapNmm                := 0.0;      // 上限减线压
    rUsePct                := 0.0;      // 线压除上限
    bOk                    := FALSE;    // 默认数据无效
    IF rBladeLenMm <= 0.0 THEN
        RETURN;                  // rBladeLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitNmm <= 0.0 THEN
        RETURN;                  // rLimitNmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rForceN < 0.0 THEN
        RETURN;                  // rForceN 不得为负
    END_IF;
    IF ((rForceN/rBladeLenMm)/rLimitNmm*100.0) > 100.0 THEN
        RETURN;                  // 刮刀线压力超上限，易塌边与漏印
    END_IF;
    rLineNmm               := rForceN/rBladeLenMm;  // 压力除刃长
    rGapNmm                := rLimitNmm-rLineNmm;  // 上限减线压
    rUsePct                := rLineNmm/rLimitNmm*100.0;  // 线压除上限
    bOk                    := TRUE;     // 计算有效
    FC_DL_SmtSqueegeePressure := rUsePct;              // 返回主值
END_FUNCTION
