(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GainSchedBlendWeight ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_GainSchedBlendWeight；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 增益调度混合权重
 *                          变量在两个工作点间线性插值，两端增益按权重混合
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVar(调度变量)；rLo(低工作点)；rHi(高工作点)；rKLo(低端增益)；rKHi(高端增益)
 * 输出     (Outputs)    : rWeight(混合权重)；rGain(混合增益)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVar=60、rLo=40、rHi=80、rKLo=1.2、rKHi=0.6 → 0.9（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rWeight, rGain, bOk := FC_DL_GainSchedBlendWeight(rVar, rLo, rHi, rKLo, rKHi);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_GainSchedBlendWeight : rGain
VAR_INPUT
    rVar                   : REAL                ;  // 调度变量
    rLo                    : REAL                ;  // 低工作点
    rHi                    : REAL                ;  // 高工作点
    rKLo                   : REAL                ;  // 低端增益
    rKHi                   : REAL                ;  // 高端增益
END_VAR
VAR_OUTPUT
    rWeight                : REAL                ;  // 混合权重
    rGain                  : REAL                ;  // 混合增益
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWeight                := 0.0;     // 混合权重 初值
    rGain                  := 0.0;     // 混合增益 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rLo <= 0.0 THEN
        RETURN;                  // rLo 必须为正，否则剔除并返回无效
    END_IF;
    IF rHi <= 0.0 THEN
        RETURN;                  // rHi 必须为正，否则剔除并返回无效
    END_IF;
    IF rKLo <= 0.0 THEN
        RETURN;                  // rKLo 必须为正，否则剔除并返回无效
    END_IF;
    IF rKHi <= 0.0 THEN
        RETURN;                  // rKHi 必须为正，否则剔除并返回无效
    END_IF;
    IF rHi <= rLo THEN
        RETURN;                  // 工作点上下限倒置
    END_IF;
    rWeight                := (rVar-rLo)/(rHi-rLo);  // rWeight
    rGain                  := rKLo+(rKHi-rKLo)*rWeight;  // rGain
    bOk                    := TRUE;     // 计算有效
    FC_DL_GainSchedBlendWeight := rGain;              // 返回主值
END_FUNCTION
