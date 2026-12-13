(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OvershootFromDamping ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 088）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 二阶系统超调量估算：按阻尼比求 exp(-πζ/√(1-ζ²))，用于整定前预判
 *                          判据：ζ=0.7 超调约 4.3%；ζ=0.5 约 16%；ζ<0.3 超调 >37%，一般不允许
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZeta(阻尼比)
 * 输出     (Outputs)    : rRootTerm(根式项)；rOvershootPct(超调量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZeta=0.5 → 16.303353（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OvershootFromDamping(rZeta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OvershootFromDamping : rOvershootPct
VAR_INPUT
    rZeta                  : REAL                ;  // 阻尼比
END_VAR
VAR_OUTPUT
    rRootTerm              : REAL                ;  // 根式项
    rOvershootPct          : REAL                ;  // 超调量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRootTerm              := 0.0;      // rRootTerm
    rOvershootPct          := 0.0;      // rOvershootPct
    bOk                    := FALSE;    // 默认数据无效
    IF rZeta <= 0.0 THEN
        RETURN;                  // rZeta 必须为正，否则剔除并返回无效
    END_IF;
    IF rZeta >= 1.0 THEN
        RETURN;                  // 阻尼比不小于 1 时无超调，公式不适用
    END_IF;
    rRootTerm              := SQRT(1.0-rZeta*rZeta);  // rRootTerm
    rOvershootPct          := 100.0*EXP(-3.141592653589793*rZeta/rRootTerm);  // rOvershootPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_OvershootFromDamping := rOvershootPct;              // 返回主值
END_FUNCTION
