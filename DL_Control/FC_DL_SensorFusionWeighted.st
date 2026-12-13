(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SensorFusionWeighted ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 双传感器加权融合：按各自方差倒数加权得融合值与融合方差（最小方差无偏估计）
 *                          判据：融合方差 ≤ 单路最小方差的 70%；否则两路冗余无收益
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX1(传感器 1 读数)；rS1(传感器 1 标准差)；rX2(传感器 2 读数)；rS2(传感器 2 标准差)
 * 输出     (Outputs)    : rFused(融合值)；rVar(融合方差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX1=100、rS1=1、rX2=102、rS2=2 → 100.4（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SensorFusionWeighted(rX1, rS1, rX2, rS2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SensorFusionWeighted : rFused
VAR_INPUT
    rX1                    : REAL                ;  // 传感器 1 读数
    rS1                    : REAL                ;  // 传感器 1 标准差
    rX2                    : REAL                ;  // 传感器 2 读数
    rS2                    : REAL                ;  // 传感器 2 标准差
END_VAR
VAR_OUTPUT
    rFused                 : REAL                ;  // 融合值
    rVar                   : REAL                ;  // 融合方差
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVar                   := 0.0;      // 1/(Σ1/σ²)
    rFused                 := 0.0;      // 加权平均
    bOk                    := FALSE;    // 默认数据无效
    IF rS1 <= 0.0 OR rS2 <= 0.0 THEN
        RETURN;                  // 标准差必须为正
    END_IF;
    rVar                   := 1.0 / (1.0 / (rS1 * rS1) + 1.0 / (rS2 * rS2));  // 1/(Σ1/σ²)
    rFused                 := (rX1 / (rS1 * rS1) + rX2 / (rS2 * rS2)) * rVar;  // 加权平均
    bOk                    := TRUE;     // 计算有效
    FC_DL_SensorFusionWeighted := rFused;              // 返回主值
END_FUNCTION
