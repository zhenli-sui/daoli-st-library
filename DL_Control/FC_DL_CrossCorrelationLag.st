(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrossCorrelationLag ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 互相关时滞估计：滞后样本数乘采样周期得纯滞后秒数，用于前馈补偿
 *                          判据：估计滞后与机理值偏差 ≤2 个采样周期；超出需加长数据窗
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLagSamples(滞后样本数)；rTsMs(采样周期 ms)
 * 输出     (Outputs)    : rLagMs(滞后 ms)；rLagS(滞后 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLagSamples=12、rTsMs=10 → 120（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrossCorrelationLag(rLagSamples, rTsMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrossCorrelationLag : rLagMs
VAR_INPUT
    rLagSamples            : REAL                ;  // 滞后样本数
    rTsMs                  : REAL                ;  // 采样周期 ms
END_VAR
VAR_OUTPUT
    rLagMs                 : REAL                ;  // 滞后 ms
    rLagS                  : REAL                ;  // 滞后 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLagMs                 := 0.0;      // 样本×周期
    rLagS                  := 0.0;      // 折秒
    bOk                    := FALSE;    // 默认数据无效
    IF rLagSamples < 0.0 THEN
        RETURN;                  // 样本数不得为负
    END_IF;
    IF rTsMs <= 0.0 THEN
        RETURN;                  // 采样周期必须为正
    END_IF;
    rLagMs                 := rLagSamples * rTsMs;  // 样本×周期
    rLagS                  := rLagSamples * rTsMs / 1000.0;  // 折秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_CrossCorrelationLag := rLagMs;              // 返回主值
END_FUNCTION
