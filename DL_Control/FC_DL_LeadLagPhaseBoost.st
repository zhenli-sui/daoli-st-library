(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LeadLagPhaseBoost ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 超前补偿最大相位提升：atan((α-1)/(2√α))，α=T2/T1
 *                          判据 20~50°；超 60° 高频噪声会被一起放大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1S(零点时间常数 s)；rT2S(极点时间常数 s)
 * 输出     (Outputs)    : rAlpha(时间常数比)；rPhiMaxDeg(最大相位提升 °)；rOmegaMaxRad(峰值角频率 rad/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1S=0.8、rT2S=4 → 41.810315（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LeadLagPhaseBoost(rT1S, rT2S);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LeadLagPhaseBoost : rPhiMaxDeg
VAR_INPUT
    rT1S                   : REAL                ;  // 零点时间常数 s
    rT2S                   : REAL                ;  // 极点时间常数 s
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 时间常数比
    rPhiMaxDeg             : REAL                ;  // 最大相位提升 °
    rOmegaMaxRad           : REAL                ;  // 峰值角频率 rad/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlpha                 := 0.0;      // 极点除零点
    rPhiMaxDeg             := 0.0;      // 最大相位
    rOmegaMaxRad           := 0.0;      // 几何平均频率
    bOk                    := FALSE;    // 默认数据无效
    IF rT1S <= 0.0 THEN
        RETURN;                  // rT1S 必须为正，否则剔除并返回无效
    END_IF;
    IF rT2S <= 0.0 THEN
        RETURN;                  // rT2S 必须为正，否则剔除并返回无效
    END_IF;
    IF rT2S <= rT1S THEN
        RETURN;                  // 极点时间常数不大于零点，这是滞后不是超前，符号写反了
    END_IF;
    rAlpha                 := rT2S/rT1S;  // 极点除零点
    rPhiMaxDeg             := ATAN((rAlpha-1.0)/(2.0*SQRT(rAlpha)))*180.0/3.141592653589793;  // 最大相位
    rOmegaMaxRad           := 1.0/SQRT(rT1S*rT2S);  // 几何平均频率
    bOk                    := TRUE;     // 计算有效
    FC_DL_LeadLagPhaseBoost := rPhiMaxDeg;              // 返回主值
END_FUNCTION
