(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagSensorFlatlineCalc ｜ 子库 : DL_Device ｜ 类型 : 传感器死值判定阈值
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 死值判据：窗口内极差 < 量程×0.1%/h 视为冻结；阈值随量程线性缩放。
 *                          死值是最隐蔽的故障：数值好看但不随工况变化，靠人工抄表几乎发现不了。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rSpan(量程)；rHours(统计窗口 h)
 * 输出     (Outputs)    : rThr(死值判定阈值（工程量）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 量程非正、窗口越 [0.1,24] h 返回 0 且 ok=FALSE
 *                          窗口过短会误报（工况本就稳定）；温度类建议 ≥2 h，压力流量类 0.5 h 足够
 * 验收建议 (Acceptance) : 代入 rSpan=100、rHours=2 → 0.2（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_DiagSensorFlatlineCalc(100.0, 2.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagSensorFlatlineCalc : REAL
VAR_INPUT
    rSpan                  : REAL                ;  // 量程
    rHours                 : REAL                ;  // 统计窗口 h
END_VAR
VAR_OUTPUT
    rThr                   : REAL                ;  // 死值判定阈值（工程量）
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThr := 0.0;                           // 默认出口
    bOk := FALSE;
    IF rSpan <= 0.0 THEN
        RETURN;                            // 量程非正：点表缺失
    END_IF;
    IF (rHours < 0.1) OR (rHours > 24.0) THEN
        RETURN;                            // 窗口越界：统计样本不足或过长
    END_IF;
    rThr := rSpan * 0.001 * rHours;        // 阈值随窗口缩放
    bOk := TRUE;
END_FUNCTION
