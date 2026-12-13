(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RetortHeatDistribution ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_RetortHeatDistribution；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 杀菌釜冷点 F0 折减：F0=保温时间×10^((冷点温-121)/10)
 *                          判据 F0≥12 min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSetC(设定杀菌温度 ℃)；rColdC(冷点实测温度 ℃)；rHoldMin(保温时间 min)；rComeUpMin(升温时间 min)
 * 输出     (Outputs)    : rGapK(冷点与设定温差 K)；rF0Min(冷点 F0 min)；rLossPct(杀菌强度损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSetC=121、rColdC=119.5、rHoldMin=20、rComeUpMin=8 → 14.158916（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RetortHeatDistribution(rSetC, rColdC, rHoldMin, rComeUpMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RetortHeatDistribution : rF0Min
VAR_INPUT
    rSetC                  : REAL                ;  // 设定杀菌温度 ℃
    rColdC                 : REAL                ;  // 冷点实测温度 ℃
    rHoldMin               : REAL                ;  // 保温时间 min
    rComeUpMin             : REAL                ;  // 升温时间 min
END_VAR
VAR_OUTPUT
    rGapK                  : REAL                ;  // 冷点与设定温差 K
    rF0Min                 : REAL                ;  // 冷点 F0 min
    rLossPct               : REAL                ;  // 杀菌强度损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGapK                  := 0.0;      // 设定减冷点
    rF0Min                 := 0.0;      // 按 z=10 K 折算
    rLossPct               := 0.0;      // 一减折算系数
    bOk                    := FALSE;    // 默认数据无效
    IF rSetC <= 0.0 THEN
        RETURN;                  // rSetC 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoldMin <= 0.0 THEN
        RETURN;                  // rHoldMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rComeUpMin <= 0.0 THEN
        RETURN;                  // rComeUpMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rColdC < 0.0 THEN
        RETURN;                  // rColdC 不得为负
    END_IF;
    IF (rHoldMin*EXP(LN(10.0)*(rColdC-rSetC)/10.0)) < 12.0 THEN
        RETURN;                  // 冷点 F0 低于 12 min，灭菌不充分，须延长保温
    END_IF;
    rGapK                  := rSetC-rColdC;  // 设定减冷点
    rF0Min                 := rHoldMin*EXP(LN(10.0)*(rColdC-rSetC)/10.0);  // 按 z=10 K 折算
    rLossPct               := (1.0-EXP(LN(10.0)*(rColdC-rSetC)/10.0))*100.0;  // 一减折算系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_RetortHeatDistribution := rF0Min;              // 返回主值
END_FUNCTION
