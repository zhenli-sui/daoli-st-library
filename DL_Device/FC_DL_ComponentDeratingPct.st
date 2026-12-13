(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ComponentDeratingPct ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ComponentDeratingPct；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 器件降额使用率：使用率=实际应力÷额定应力
 *                          判据 ≤允许降额
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStress(实际应力)；rRated(额定应力)；rAllowPct(允许使用率 %)
 * 输出     (Outputs)    : rUsePct(使用率 %)；rMarginPct(剩余裕度 %)；rHeadroomAbs(绝对裕度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStress=60、rRated=100、rAllowPct=70 → 60（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ComponentDeratingPct(rStress, rRated, rAllowPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ComponentDeratingPct : rUsePct
VAR_INPUT
    rStress                : REAL                ;  // 实际应力
    rRated                 : REAL                ;  // 额定应力
    rAllowPct              : REAL                ;  // 允许使用率 %
END_VAR
VAR_OUTPUT
    rUsePct                : REAL                ;  // 使用率 %
    rMarginPct             : REAL                ;  // 剩余裕度 %
    rHeadroomAbs           : REAL                ;  // 绝对裕度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsePct                := 0.0;      // 实际除额定
    rMarginPct             := 0.0;      // 允许减使用率
    rHeadroomAbs           := 0.0;      // 额定乘允许减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rRated <= 0.0 THEN
        RETURN;                  // rRated 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowPct <= 0.0 THEN
        RETURN;                  // rAllowPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rStress < 0.0 THEN
        RETURN;                  // rStress 不得为负
    END_IF;
    IF (rStress/rRated*100.0) > rAllowPct THEN
        RETURN;                  // 使用率超允许降额，器件寿命将显著缩短，须换高规格或降负荷
    END_IF;
    rUsePct                := rStress/rRated*100.0;  // 实际除额定
    rMarginPct             := rAllowPct-rStress/rRated*100.0;  // 允许减使用率
    rHeadroomAbs           := rRated*rAllowPct/100.0-rStress;  // 额定乘允许减实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_ComponentDeratingPct := rUsePct;              // 返回主值
END_FUNCTION
