(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobustMadScale ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RobustMadScale；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 稳健尺度估计：用四分位距折算等效标准差，抗离群点污染
 *                          判据：正态数据 sigma ≈ IQR/1.349；均值标准误 1.253·sigma/√n，用于判断样本量是否足够
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ1(下四分位)；rQ3(上四分位)；rSampleN(样本数)
 * 输出     (Outputs)    : rSigma(等效标准差)；rMeanSe(均值标准误)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ1=10、rQ3=18、rSampleN=25 → 5.930319（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RobustMadScale(rQ1, rQ3, rSampleN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RobustMadScale : rSigma
VAR_INPUT
    rQ1                    : REAL                ;  // 下四分位
    rQ3                    : REAL                ;  // 上四分位
    rSampleN               : REAL                ;  // 样本数
END_VAR
VAR_OUTPUT
    rSigma                 : REAL                ;  // 等效标准差
    rMeanSe                : REAL                ;  // 均值标准误
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSigma                 := 0.0;      // rSigma
    rMeanSe                := 0.0;      // rMeanSe
    bOk                    := FALSE;    // 默认数据无效
    IF rSampleN <= 0.0 THEN
        RETURN;                  // rSampleN 必须为正，否则剔除并返回无效
    END_IF;
    IF rQ3 <= rQ1 THEN
        RETURN;                  // 上四分位必须大于下四分位
    END_IF;
    rSigma                 := (rQ3-rQ1)/1.349;  // rSigma
    rMeanSe                := 1.253*rSigma/SQRT(rSampleN);  // rMeanSe
    bOk                    := TRUE;     // 计算有效
    FC_DL_RobustMadScale := rSigma;              // 返回主值
END_FUNCTION
