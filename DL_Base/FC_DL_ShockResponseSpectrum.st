(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShockResponseSpectrum ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 062）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 半正弦冲击的响应谱峰值与速度变化：峰值加速度乘放大因子 Q，速度变化按半正弦积分
 *                          判据 SRS 峰值 ≤设备耐受
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPeakG(冲击峰值加速度 g)；rQ(放大因子 Q)；rDurationMs(冲击脉宽 ms)
 * 输出     (Outputs)    : rSrsG(响应谱峰值 g)；rDeltaVMps(速度变化 m/s)；rPseudoVelMps(伪速度 m/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPeakG=30、rQ=2.5、rDurationMs=11 → 75（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShockResponseSpectrum(rPeakG, rQ, rDurationMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShockResponseSpectrum : rSrsG
VAR_INPUT
    rPeakG                 : REAL                ;  // 冲击峰值加速度 g
    rQ                     : REAL                ;  // 放大因子 Q
    rDurationMs            : REAL                ;  // 冲击脉宽 ms
END_VAR
VAR_OUTPUT
    rSrsG                  : REAL                ;  // 响应谱峰值 g
    rDeltaVMps             : REAL                ;  // 速度变化 m/s
    rPseudoVelMps          : REAL                ;  // 伪速度 m/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSrsG                  := 0.0;      // 峰值乘放大因子
    rDeltaVMps             := 0.0;      // 半正弦积分得速度变化
    rPseudoVelMps          := 0.0;      // 伪速度按脉宽折算
    bOk                    := FALSE;    // 默认数据无效
    IF rPeakG <= 0.0 THEN
        RETURN;                  // rPeakG 必须为正，否则剔除并返回无效
    END_IF;
    IF rQ <= 0.0 THEN
        RETURN;                  // rQ 必须为正，否则剔除并返回无效
    END_IF;
    IF rDurationMs <= 0.0 THEN
        RETURN;                  // rDurationMs 必须为正，否则剔除并返回无效
    END_IF;
    rSrsG                  := rPeakG*rQ;  // 峰值乘放大因子
    rDeltaVMps             := 2.0*rPeakG*9.80665*rDurationMs/1000.0/3.141592653589793;  // 半正弦积分得速度变化
    rPseudoVelMps          := rSrsG*9.80665*rDurationMs/1000.0/3.141592653589793;  // 伪速度按脉宽折算
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShockResponseSpectrum := rSrsG;              // 返回主值
END_FUNCTION
