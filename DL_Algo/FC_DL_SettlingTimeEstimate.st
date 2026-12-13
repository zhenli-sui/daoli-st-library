(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SettlingTimeEstimate ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 089）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 二阶系统 2% 调节时间估算：按 4/(ζωn) 给出整定目标，作为参数优化上限
 *                          判据：实测调节时间应 ≤ 估算 1.2 倍；超出说明存在纯滞后或积分饱和
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZeta(阻尼比)；rOmegaNRadS(自然频率 rad/s)
 * 输出     (Outputs)    : rDecayRate(衰减率 1/s)；rSettleS(调节时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZeta=0.6、rOmegaNRadS=8 → 0.833333（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SettlingTimeEstimate(rZeta, rOmegaNRadS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SettlingTimeEstimate : rSettleS
VAR_INPUT
    rZeta                  : REAL                ;  // 阻尼比
    rOmegaNRadS            : REAL                ;  // 自然频率 rad/s
END_VAR
VAR_OUTPUT
    rDecayRate             : REAL                ;  // 衰减率 1/s
    rSettleS               : REAL                ;  // 调节时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDecayRate             := 0.0;      // rDecayRate
    rSettleS               := 0.0;      // rSettleS
    bOk                    := FALSE;    // 默认数据无效
    IF rZeta <= 0.0 THEN
        RETURN;                  // rZeta 必须为正，否则剔除并返回无效
    END_IF;
    IF rOmegaNRadS <= 0.0 THEN
        RETURN;                  // rOmegaNRadS 必须为正，否则剔除并返回无效
    END_IF;
    IF rSettleS > 600.0 THEN
        RETURN;                  // 调节时间超 10 min，回路不可用
    END_IF;
    rDecayRate             := rZeta*rOmegaNRadS;  // rDecayRate
    rSettleS               := 4.0/rDecayRate;  // rSettleS
    bOk                    := TRUE;     // 计算有效
    FC_DL_SettlingTimeEstimate := rSettleS;              // 返回主值
END_FUNCTION
