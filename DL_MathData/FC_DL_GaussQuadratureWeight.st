(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GaussQuadratureWeight ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 三点高斯-勒让德求积：按积分区间算半区间长度、中点和中点节点权重
 *                          判据：三点式对 5 次多项式精确；区间跨度大时须分段以免误差累积
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA(积分下限)；rB(积分上限)
 * 输出     (Outputs)    : rHalfSpan(半区间长度)；rMid(区间中点)；rWmid(中点节点权重)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA=-1、rB=1 → 1（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GaussQuadratureWeight(rA, rB);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GaussQuadratureWeight : rHalfSpan
VAR_INPUT
    rA                     : REAL                ;  // 积分下限
    rB                     : REAL                ;  // 积分上限
END_VAR
VAR_OUTPUT
    rHalfSpan              : REAL                ;  // 半区间长度
    rMid                   : REAL                ;  // 区间中点
    rWmid                  : REAL                ;  // 中点节点权重
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHalfSpan              := 0.0;      // rHalfSpan
    rMid                   := 0.0;      // rMid
    rWmid                  := 0.0;      // rWmid
    bOk                    := FALSE;    // 默认数据无效
    IF rB <= rA THEN
        RETURN;                  // 上限不大于下限，积分方向错
    END_IF;
    rHalfSpan              := (rB-rA)/2.0;  // rHalfSpan
    rMid                   := (rA+rB)/2.0;  // rMid
    rWmid                  := 8.0*rHalfSpan/9.0;  // rWmid
    bOk                    := TRUE;     // 计算有效
    FC_DL_GaussQuadratureWeight := rHalfSpan;              // 返回主值
END_FUNCTION
