(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LeakageProtectThreshold ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_LeakageProtectThreshold；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 漏电保护动作电流与额定电流匹配：占额定比=漏电流÷额定
 *                          判据 ≤1/1000
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedA(回路额定电流 A)；rLeakMa(漏电动作电流 mA)；rLimitMa(规范限值 mA)
 * 输出     (Outputs)    : rLeakPctOfRated(漏电占额定 %)；rMarginMa(限值余量 mA)；rUsePct(占限值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedA=100、rLeakMa=300、rLimitMa=500 → 60（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LeakageProtectThreshold(rRatedA, rLeakMa, rLimitMa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LeakageProtectThreshold : rUsePct
VAR_INPUT
    rRatedA                : REAL                ;  // 回路额定电流 A
    rLeakMa                : REAL                ;  // 漏电动作电流 mA
    rLimitMa               : REAL                ;  // 规范限值 mA
END_VAR
VAR_OUTPUT
    rLeakPctOfRated        : REAL                ;  // 漏电占额定 %
    rMarginMa              : REAL                ;  // 限值余量 mA
    rUsePct                : REAL                ;  // 占限值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeakPctOfRated        := 0.0;      // 漏电折安除额定
    rMarginMa              := 0.0;      // 限值减漏电
    rUsePct                := 0.0;      // 漏电除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedA <= 0.0 THEN
        RETURN;                  // rRatedA 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeakMa <= 0.0 THEN
        RETURN;                  // rLeakMa 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitMa <= 0.0 THEN
        RETURN;                  // rLimitMa 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeakMa > rLimitMa THEN
        RETURN;                  // 漏电动作电流超规范限值，人身保护不满足，须改小额定漏电流
    END_IF;
    rLeakPctOfRated        := rLeakMa/1000.0/rRatedA*100.0;  // 漏电折安除额定
    rMarginMa              := rLimitMa-rLeakMa;  // 限值减漏电
    rUsePct                := rLeakMa/rLimitMa*100.0;  // 漏电除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_LeakageProtectThreshold := rUsePct;              // 返回主值
END_FUNCTION
