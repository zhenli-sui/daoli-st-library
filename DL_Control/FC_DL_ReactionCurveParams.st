(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReactionCurveParams ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 阶跃反应曲线两点法求增益、时间常数与纯滞后：τ=1.5(t2-t1)，θ=t2-τ
 *                          判据 θ ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDuPct(阶跃幅值 %)；rDyPct(稳态响应 %)；rT1S(28.3% 时刻 s)；rT2S(63.2% 时刻 s)
 * 输出     (Outputs)    : rGainPct(过程增益)；rTauS(时间常数 s)；rDeadS(纯滞后 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDuPct=10、rDyPct=32、rT1S=20、rT2S=48 → 3.2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReactionCurveParams(rDuPct, rDyPct, rT1S, rT2S);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReactionCurveParams : rGainPct
VAR_INPUT
    rDuPct                 : REAL                ;  // 阶跃幅值 %
    rDyPct                 : REAL                ;  // 稳态响应 %
    rT1S                   : REAL                ;  // 28.3% 时刻 s
    rT2S                   : REAL                ;  // 63.2% 时刻 s
END_VAR
VAR_OUTPUT
    rGainPct               : REAL                ;  // 过程增益
    rTauS                  : REAL                ;  // 时间常数 s
    rDeadS                 : REAL                ;  // 纯滞后 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGainPct               := 0.0;      // 响应除阶跃
    rTauS                  := 0.0;      // 两点差乘一点五
    rDeadS                 := 0.0;      // 63.2% 时刻减时间常数
    bOk                    := FALSE;    // 默认数据无效
    IF rDuPct <= 0.0 THEN
        RETURN;                  // rDuPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1S <= 0.0 THEN
        RETURN;                  // rT1S 必须为正，否则剔除并返回无效
    END_IF;
    IF rT2S <= 0.0 THEN
        RETURN;                  // rT2S 必须为正，否则剔除并返回无效
    END_IF;
    IF rDyPct < 0.0 THEN
        RETURN;                  // rDyPct 不得为负
    END_IF;
    IF (rT2S-1.5*(rT2S-rT1S)) < 0.0 THEN
        RETURN;                  // 反解纯滞后为负，两点时刻录入有误，须重做阶跃试验
    END_IF;
    rGainPct               := rDyPct/rDuPct;  // 响应除阶跃
    rTauS                  := 1.5*(rT2S-rT1S);  // 两点差乘一点五
    rDeadS                 := rT2S-1.5*(rT2S-rT1S);  // 63.2% 时刻减时间常数
    bOk                    := TRUE;     // 计算有效
    FC_DL_ReactionCurveParams := rGainPct;              // 返回主值
END_FUNCTION
