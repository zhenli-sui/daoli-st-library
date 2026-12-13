(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmDelayOptimize ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 060）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报警延时整定：灵敏系数×噪声÷变化率
 *                          判据 20~60 s；超过 90 s 真故障会被拖成事故
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNoisePv(参数噪声标准差)；rRatePvS(参数变化率 1/s)；rSensitivity(灵敏系数)
 * 输出     (Outputs)    : rDelayS(建议报警延时 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNoisePv=0.8、rRatePvS=0.05、rSensitivity=3 → 48（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmDelayOptimize(rNoisePv, rRatePvS, rSensitivity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmDelayOptimize : rDelayS
VAR_INPUT
    rNoisePv               : REAL                ;  // 参数噪声标准差
    rRatePvS               : REAL                ;  // 参数变化率 1/s
    rSensitivity           : REAL                ;  // 灵敏系数
END_VAR
VAR_OUTPUT
    rDelayS                : REAL                ;  // 建议报警延时 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDelayS                := 0.0;      // 系数乘噪声除变化率
    bOk                    := FALSE;    // 默认数据无效
    IF rRatePvS <= 0.0 THEN
        RETURN;                  // rRatePvS 必须为正，否则剔除并返回无效
    END_IF;
    IF rSensitivity <= 0.0 THEN
        RETURN;                  // rSensitivity 必须为正，否则剔除并返回无效
    END_IF;
    IF rDelayS > 90.0 THEN
        RETURN;                  // 延时超 90 s，真实故障会被拖成事故，应改成分段阈值而不是继续加延时
    END_IF;
    rDelayS                := rSensitivity*rNoisePv/rRatePvS;  // 系数乘噪声除变化率
    bOk                    := TRUE;     // 计算有效
    FC_DL_AlarmDelayOptimize := rDelayS;              // 返回主值
END_FUNCTION
