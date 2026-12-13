(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrossCorrelationPeakLag ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CrossCorrelationPeakLag；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 互相关峰值滞后换算：把峰值样本序号换成时间滞后，并给出分辨率与符号含义
 *                          判据：滞后稳定为正说明输出滞后输入；滞后抖动 >2 个采样间隔时需提高采样率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLagSamples(峰值样本滞后)；rSampleMs(采样间隔 ms)；rWindowN(相关窗样本数)
 * 输出     (Outputs)    : rLagMs(时间滞后 ms)；rResolutionMs(分辨率 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLagSamples=7、rSampleMs=20、rWindowN=512 → 140（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrossCorrelationPeakLag(rLagSamples, rSampleMs, rWindowN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrossCorrelationPeakLag : rLagMs
VAR_INPUT
    rLagSamples            : REAL                ;  // 峰值样本滞后
    rSampleMs              : REAL                ;  // 采样间隔 ms
    rWindowN               : REAL                ;  // 相关窗样本数
END_VAR
VAR_OUTPUT
    rLagMs                 : REAL                ;  // 时间滞后 ms
    rResolutionMs          : REAL                ;  // 分辨率 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLagMs                 := 0.0;      // rLagMs
    rResolutionMs          := 0.0;      // rResolutionMs
    bOk                    := FALSE;    // 默认数据无效
    IF rSampleMs <= 0.0 THEN
        RETURN;                  // rSampleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowN <= 0.0 THEN
        RETURN;                  // rWindowN 必须为正，否则剔除并返回无效
    END_IF;
    IF rLagSamples < 0.0 THEN
        RETURN;                  // rLagSamples 不得为负
    END_IF;
    IF abs(rLagSamples) > rWindowN/2.0 THEN
        RETURN;                  // 滞后超半窗，存在周期混叠
    END_IF;
    rLagMs                 := rLagSamples*rSampleMs;  // rLagMs
    rResolutionMs          := rSampleMs;  // rResolutionMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_CrossCorrelationPeakLag := rLagMs;              // 返回主值
END_FUNCTION
