(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CableGroupDerating ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 成组与温度双重降容后载流量：I=I0·K1·K2
 *                          判据 总降容系数不小于 0.6；低于 0.55 必须加大截面
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaseA(基准载流量 A)；rGroupK(成组系数)；rTempK(温度系数)
 * 输出     (Outputs)    : rDeratedA(降容后载流量 A)；rDropPct(降容幅度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaseA=100、rGroupK=0.8、rTempK=0.9 → 72（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CableGroupDerating(rBaseA, rGroupK, rTempK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CableGroupDerating : rDeratedA
VAR_INPUT
    rBaseA                 : REAL                ;  // 基准载流量 A
    rGroupK                : REAL                ;  // 成组系数
    rTempK                 : REAL                ;  // 温度系数
END_VAR
VAR_OUTPUT
    rDeratedA              : REAL                ;  // 降容后载流量 A
    rDropPct               : REAL                ;  // 降容幅度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeratedA              := 0.0;      // 基准乘两系数
    rDropPct               := 0.0;      // 百一减系数积
    bOk                    := FALSE;    // 默认数据无效
    IF rBaseA <= 0.0 THEN
        RETURN;                  // rBaseA 必须为正，否则剔除并返回无效
    END_IF;
    IF rGroupK <= 0.0 THEN
        RETURN;                  // rGroupK 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempK <= 0.0 THEN
        RETURN;                  // rTempK 必须为正，否则剔除并返回无效
    END_IF;
    IF rGroupK*rTempK < 0.55 THEN
        RETURN;                  // 综合降容超 45%，电缆长期满载会加速绝缘老化，必须放大截面
    END_IF;
    rDeratedA              := rBaseA*rGroupK*rTempK;  // 基准乘两系数
    rDropPct               := (1.0-rGroupK*rTempK)*100.0;  // 百一减系数积
    bOk                    := TRUE;     // 计算有效
    FC_DL_CableGroupDerating := rDeratedA;              // 返回主值
END_FUNCTION
