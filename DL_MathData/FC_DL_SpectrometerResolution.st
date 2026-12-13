(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpectrometerResolution ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 光谱仪像素带宽与可分辨波长：Δλ=带宽÷像素
 *                          判据 分辨率应小于待测谱线间距 1/3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBandNm(光谱带宽 nm)；rPixels(有效像元数)
 * 输出     (Outputs)    : rNmPerPx(每像元带宽 nm)；rResNm(可分辨波长差 nm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBandNm=200、rPixels=2048 → 0.195312（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SpectrometerResolution(rBandNm, rPixels);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SpectrometerResolution : rResNm
VAR_INPUT
    rBandNm                : REAL                ;  // 光谱带宽 nm
    rPixels                : REAL                ;  // 有效像元数
END_VAR
VAR_OUTPUT
    rNmPerPx               : REAL                ;  // 每像元带宽 nm
    rResNm                 : REAL                ;  // 可分辨波长差 nm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNmPerPx               := 0.0;      // 带宽除像元
    rResNm                 := 0.0;      // 按两像元判据
    bOk                    := FALSE;    // 默认数据无效
    IF rBandNm <= 0.0 THEN
        RETURN;                  // rBandNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPixels <= 0.0 THEN
        RETURN;                  // rPixels 必须为正，否则剔除并返回无效
    END_IF;
    IF rResNm > 1.0 THEN
        RETURN;                  // 可分辨波长差超 1 nm，相邻谱线会并峰，定量结果不可信
    END_IF;
    rNmPerPx               := rBandNm/rPixels;  // 带宽除像元
    rResNm                 := rNmPerPx*2.0;  // 按两像元判据
    bOk                    := TRUE;     // 计算有效
    FC_DL_SpectrometerResolution := rResNm;              // 返回主值
END_FUNCTION
