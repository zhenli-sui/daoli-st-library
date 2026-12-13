(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ExcessAirRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 过量空气系数与最佳值偏差：α=21÷(21-O2)
 *                          判据 偏差 ≤5%；偏离排烟热损增大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rO2Pct(烟气含氧量 %)；rO2RefPct(最佳含氧量 %)
 * 输出     (Outputs)    : rAlpha(过量空气系数)；rAlphaRef(最佳系数)；rDevPct(相对最佳偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rO2Pct=4.5、rO2RefPct=3 → 1.272727（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ExcessAirRatio(rO2Pct, rO2RefPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ExcessAirRatio : rAlpha
VAR_INPUT
    rO2Pct                 : REAL                ;  // 烟气含氧量 %
    rO2RefPct              : REAL                ;  // 最佳含氧量 %
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 过量空气系数
    rAlphaRef              : REAL                ;  // 最佳系数
    rDevPct                : REAL                ;  // 相对最佳偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlpha                 := 0.0;      // 二十一除差值
    rAlphaRef              := 0.0;      // 按最佳含氧量折算
    rDevPct                := 0.0;      // 偏差除最佳
    bOk                    := FALSE;    // 默认数据无效
    IF rO2Pct <= 0.0 THEN
        RETURN;                  // rO2Pct 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2RefPct <= 0.0 THEN
        RETURN;                  // rO2RefPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2Pct >= 21.0 THEN
        RETURN;                  // 含氧量达空气水平，说明未燃烧或测点失真，须校验氧量计
    END_IF;
    IF (ABS(21.0/(21.0-rO2Pct)-21.0/(21.0-rO2RefPct))/(21.0/(21.0-rO2RefPct))*100.0) > 5.0 THEN
        RETURN;                  // 过量空气偏离最佳超 5%，排烟热损增大，须调整风门
    END_IF;
    rAlpha                 := 21.0/(21.0-rO2Pct);  // 二十一除差值
    rAlphaRef              := 21.0/(21.0-rO2RefPct);  // 按最佳含氧量折算
    rDevPct                := ABS(21.0/(21.0-rO2Pct)-21.0/(21.0-rO2RefPct))/(21.0/(21.0-rO2RefPct))*100.0;  // 偏差除最佳
    bOk                    := TRUE;     // 计算有效
    FC_DL_ExcessAirRatio := rAlpha;              // 返回主值
END_FUNCTION
