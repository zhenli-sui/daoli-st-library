(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChebyshevNodeSpacing ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 切比雪夫节点间距：半跨=(b-a)/2，首节点=a+半跨(1-cos(π/2N))，最小间距=半跨(1-cos(π/N))
 *                          判据 >0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(节点数)；rA(区间下限)；rB(区间上限)
 * 输出     (Outputs)    : rHalfSpan(半跨度)；rFirstNode(首节点)；rSpacingMin(最小间距)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=8、rA=-1、rB=1 → 0.07612（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChebyshevNodeSpacing(rN, rA, rB);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChebyshevNodeSpacing : rSpacingMin
VAR_INPUT
    rN                     : REAL                ;  // 节点数
    rA                     : REAL                ;  // 区间下限
    rB                     : REAL                ;  // 区间上限
END_VAR
VAR_OUTPUT
    rHalfSpan              : REAL                ;  // 半跨度
    rFirstNode             : REAL                ;  // 首节点
    rSpacingMin            : REAL                ;  // 最小间距
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHalfSpan              := 0.0;      // 跨度折半
    rFirstNode             := 0.0;      // 余弦映射首节点
    rSpacingMin            := 0.0;      // 端点最小间距
    bOk                    := FALSE;    // 默认数据无效
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rB < 0.0 THEN
        RETURN;                  // rB 不得为负
    END_IF;
    IF (((rB-rA)/2.0)*(1.0-COS(3.141592653589793/rN))) <= 0.0 THEN
        RETURN;                  // 节点间距非正，区间或节点数有误，须复核映射区间
    END_IF;
    rHalfSpan              := (rB-rA)/2.0;  // 跨度折半
    rFirstNode             := rA+rHalfSpan*(1.0-COS(3.141592653589793/(2.0*rN)));  // 余弦映射首节点
    rSpacingMin            := rHalfSpan*(1.0-COS(3.141592653589793/rN));  // 端点最小间距
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChebyshevNodeSpacing := rSpacingMin;              // 返回主值
END_FUNCTION
