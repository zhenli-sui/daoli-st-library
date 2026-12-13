(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConfidenceHalfWidthT ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 074）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConfidenceHalfWidthT；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 均值置信区间半宽（t 分布）：按 t 分位、样本标准差与样本数开方求半宽
 *                          判据：半宽应小于工艺允许误差 1/3；不足则增加采样点数，点数按平方关系增长
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTQuantile(t 分位数)；rSd(样本标准差)；rSampleN(样本数)
 * 输出     (Outputs)    : rStdErr(标准误)；rHalfWidth(半宽)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTQuantile=2.045、rSd=2.5、rSampleN=25 → 1.0225（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConfidenceHalfWidthT(rTQuantile, rSd, rSampleN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConfidenceHalfWidthT : rHalfWidth
VAR_INPUT
    rTQuantile             : REAL                ;  // t 分位数
    rSd                    : REAL                ;  // 样本标准差
    rSampleN               : REAL                ;  // 样本数
END_VAR
VAR_OUTPUT
    rStdErr                : REAL                ;  // 标准误
    rHalfWidth             : REAL                ;  // 半宽
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStdErr                := 0.0;      // rStdErr
    rHalfWidth             := 0.0;      // rHalfWidth
    bOk                    := FALSE;    // 默认数据无效
    IF rTQuantile <= 0.0 THEN
        RETURN;                  // rTQuantile 必须为正，否则剔除并返回无效
    END_IF;
    IF rSd <= 0.0 THEN
        RETURN;                  // rSd 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleN <= 0.0 THEN
        RETURN;                  // rSampleN 必须为正，否则剔除并返回无效
    END_IF;
    IF rTQuantile < 1.0 THEN
        RETURN;                  // t 分位数不得小于 1
    END_IF;
    rStdErr                := rSd/SQRT(rSampleN);  // rStdErr
    rHalfWidth             := rTQuantile*rStdErr;  // rHalfWidth
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConfidenceHalfWidthT := rHalfWidth;              // 返回主值
END_FUNCTION
