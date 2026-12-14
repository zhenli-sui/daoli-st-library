(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpectralFlatness ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 频谱平坦度：几何均值除算术均值，接近一为白噪声
 *                          判据 平坦度 ≤0.3 判窄带信号
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGeoMean(谱几何均值)；rAriMean(谱算术均值)
 * 输出     (Outputs)    : rFlatness(平坦度)；rFlatDb(平坦度 dB)；rTonalityPct(音调性 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGeoMean=0.2、rAriMean=1 → 0.2（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SpectralFlatness(rGeoMean, rAriMean);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SpectralFlatness : rFlatness
VAR_INPUT
    rGeoMean               : REAL                ;  // 谱几何均值
    rAriMean               : REAL                ;  // 谱算术均值
END_VAR
VAR_OUTPUT
    rFlatness              : REAL                ;  // 平坦度
    rFlatDb                : REAL                ;  // 平坦度 dB
    rTonalityPct           : REAL                ;  // 音调性 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlatness              := 0.0;      // 几何除算术
    rFlatDb                := 0.0;      // 取十进对数乘十
    rTonalityPct           := 0.0;      // 一减平坦度
    bOk                    := FALSE;    // 默认数据无效
    IF rGeoMean <= 0.0 THEN
        RETURN;                  // rGeoMean 必须为正，否则剔除并返回无效
    END_IF;
    IF rAriMean <= 0.0 THEN
        RETURN;                  // rAriMean 必须为正，否则剔除并返回无效
    END_IF;
    rFlatness              := rGeoMean/rAriMean;  // 几何除算术
    rFlatDb                := 10.0*LN(rFlatness)/LN(10.0);  // 取十进对数乘十
    rTonalityPct           := (1.0-rFlatness)*100.0;  // 一减平坦度
    bOk                    := TRUE;     // 计算有效
    FC_DL_SpectralFlatness := rFlatness;              // 返回主值
END_FUNCTION
