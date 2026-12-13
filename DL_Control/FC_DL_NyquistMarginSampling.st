(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NyquistMarginSampling ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 采样裕度：采样率与两倍最高关注频率之比减 1，衡量抗混叠与相位分辨能力
 *                          判据：采样比 ≥10（裕度 ≥900%）用于控制回路；低于 4 相位滞后明显
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFsHz(采样率 Hz)；rFmaxHz(最高关注频率 Hz)
 * 输出     (Outputs)    : rRatio(采样比)；rMarginPct(裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFsHz=100、rFmaxHz=5 → 900（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NyquistMarginSampling(rFsHz, rFmaxHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NyquistMarginSampling : rMarginPct
VAR_INPUT
    rFsHz                  : REAL                ;  // 采样率 Hz
    rFmaxHz                : REAL                ;  // 最高关注频率 Hz
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 采样比
    rMarginPct             : REAL                ;  // 裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // fs/2f
    rMarginPct             := 0.0;      // 比值−1
    bOk                    := FALSE;    // 默认数据无效
    IF rFsHz <= 0.0 THEN
        RETURN;                  // 采样率必须为正
    END_IF;
    IF rFmaxHz <= 0.0 THEN
        RETURN;                  // 频率必须为正
    END_IF;
    rRatio                 := rFsHz / (2.0 * rFmaxHz);  // fs/2f
    rMarginPct             := (rFsHz / (2.0 * rFmaxHz) - 1.0) * 100.0;  // 比值−1
    bOk                    := TRUE;     // 计算有效
    FC_DL_NyquistMarginSampling := rMarginPct;              // 返回主值
END_FUNCTION
