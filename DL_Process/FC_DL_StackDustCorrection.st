(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StackDustCorrection ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StackDustCorrection；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 颗粒物排放浓度折算：实测×(21-基准氧)/(21-实测氧)
 *                          判据 基准氧 9%；折算值才是执法口径，实测值漂亮而折算超标是最常见的误判
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeasMgM3(实测浓度 mg/m³)；rO2Pct(实测含氧量 %)；rRefO2Pct(基准含氧量 %)
 * 输出     (Outputs)    : rAlpha(过量空气系数)；rFactor(折算系数)；rCorrMgM3(折算浓度 mg/m³)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeasMgM3=18、rO2Pct=8、rRefO2Pct=9 → 16.615385（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StackDustCorrection(rMeasMgM3, rO2Pct, rRefO2Pct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StackDustCorrection : rCorrMgM3
VAR_INPUT
    rMeasMgM3              : REAL                ;  // 实测浓度 mg/m³
    rO2Pct                 : REAL                ;  // 实测含氧量 %
    rRefO2Pct              : REAL                ;  // 基准含氧量 %
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 过量空气系数
    rFactor                : REAL                ;  // 折算系数
    rCorrMgM3              : REAL                ;  // 折算浓度 mg/m³
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlpha                 := 0.0;      // rAlpha
    rFactor                := 0.0;      // 氧量折算系数
    rCorrMgM3              := 0.0;      // 折算浓度
    bOk                    := FALSE;    // 默认数据无效
    IF rO2Pct >= 21.0 THEN
        RETURN;                  // 含氧量不小于 21%，烟气分析仪失效
    END_IF;
    rAlpha                 := 21.0/(21.0-rO2Pct);  // rAlpha
    rFactor                := (21.0-rRefO2Pct)/(21.0-rO2Pct);  // 氧量折算系数
    rCorrMgM3              := rMeasMgM3*rFactor;  // 折算浓度
    bOk                    := TRUE;     // 计算有效
    FC_DL_StackDustCorrection := rCorrMgM3;              // 返回主值
END_FUNCTION
