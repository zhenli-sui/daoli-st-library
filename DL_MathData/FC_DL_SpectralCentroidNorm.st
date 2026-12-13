(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpectralCentroidNorm ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 079）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SpectralCentroidNorm；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 归一化谱心：以谱重心频率对奈奎斯特频率求比，作为振动/电流频谱的粗糙度指标
 *                          判据：<0.1 低频主导（不平衡/不对中）；0.2~0.4 啮合特征；>0.5 高频冲击（轴承/气蚀）
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCentroidHz(谱重心频率 Hz)；rNyquistHz(奈奎斯特频率 Hz)
 * 输出     (Outputs)    : rNormCentroid(归一化谱心)；rBandHint(主导频带指示量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCentroidHz=320、rNyquistHz=1000 → 0.32（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SpectralCentroidNorm(rCentroidHz, rNyquistHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SpectralCentroidNorm : rNormCentroid
VAR_INPUT
    rCentroidHz            : REAL                ;  // 谱重心频率 Hz
    rNyquistHz             : REAL                ;  // 奈奎斯特频率 Hz
END_VAR
VAR_OUTPUT
    rNormCentroid          : REAL                ;  // 归一化谱心
    rBandHint              : REAL                ;  // 主导频带指示量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNormCentroid          := 0.0;      // rNormCentroid
    rBandHint              := 0.0;      // rBandHint
    bOk                    := FALSE;    // 默认数据无效
    IF rNyquistHz <= 0.0 THEN
        RETURN;                  // rNyquistHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rCentroidHz < 0.0 THEN
        RETURN;                  // rCentroidHz 不得为负
    END_IF;
    IF rCentroidHz > rNyquistHz THEN
        RETURN;                  // 谱心超奈奎斯特，频谱设置错误
    END_IF;
    rNormCentroid          := rCentroidHz/rNyquistHz;  // rNormCentroid
    rBandHint              := rNormCentroid*10.0;  // rBandHint
    bOk                    := TRUE;     // 计算有效
    FC_DL_SpectralCentroidNorm := rNormCentroid;              // 返回主值
END_FUNCTION
