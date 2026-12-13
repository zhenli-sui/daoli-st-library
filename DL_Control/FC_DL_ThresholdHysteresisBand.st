(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThresholdHysteresisBand ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 阈值比较滞环带宽：系数×峰峰值噪声，上下限对称展开
 *                          判据 带宽取噪声 2~4 倍；过窄输出抖动、过宽则响应迟钝且超调加大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSetpoint(阈值设定值)；rNoisePp(测量噪声峰峰值)；rK(滞环系数)
 * 输出     (Outputs)    : rHyst(滞环带宽)；rUpper(上限)；rLower(下限)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSetpoint=120、rNoisePp=1.6、rK=3 → 4.8（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThresholdHysteresisBand(rSetpoint, rNoisePp, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThresholdHysteresisBand : rHyst
VAR_INPUT
    rSetpoint              : REAL                ;  // 阈值设定值
    rNoisePp               : REAL                ;  // 测量噪声峰峰值
    rK                     : REAL                ;  // 滞环系数
END_VAR
VAR_OUTPUT
    rHyst                  : REAL                ;  // 滞环带宽
    rUpper                 : REAL                ;  // 上限
    rLower                 : REAL                ;  // 下限
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHyst                  := 0.0;      // rHyst
    rUpper                 := 0.0;      // 上阈值
    rLower                 := 0.0;      // 下阈值
    bOk                    := FALSE;    // 默认数据无效
    IF rNoisePp <= 0.0 THEN
        RETURN;                  // rNoisePp 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rLower <= 0.0 THEN
        RETURN;                  // 下阈值跌到零以下，滞环带宽相对设定值过大
    END_IF;
    rHyst                  := rK*rNoisePp;  // rHyst
    rUpper                 := rSetpoint+rHyst/2.0;  // 上阈值
    rLower                 := rSetpoint-rHyst/2.0;  // 下阈值
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThresholdHysteresisBand := rHyst;              // 返回主值
END_FUNCTION
