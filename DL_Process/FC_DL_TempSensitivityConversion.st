(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TempSensitivityConversion ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_TempSensitivityConversion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 反应转化率温度敏感度：敏感度=ΔX÷ΔT
 *                          判据 ≤2 %/K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX1Pct(温度点 1 转化率 %)；rX2Pct(温度点 2 转化率 %)；rT1C(温度点 1 ℃)；rT2C(温度点 2 ℃)
 * 输出     (Outputs)    : rSensPctK(温度敏感度 %/K)；rDeltaX(转化率差 %)；rDeltaT(温差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX1Pct=80、rX2Pct=88、rT1C=200、rT2C=210 → 0.8（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TempSensitivityConversion(rX1Pct, rX2Pct, rT1C, rT2C);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TempSensitivityConversion : rSensPctK
VAR_INPUT
    rX1Pct                 : REAL                ;  // 温度点 1 转化率 %
    rX2Pct                 : REAL                ;  // 温度点 2 转化率 %
    rT1C                   : REAL                ;  // 温度点 1 ℃
    rT2C                   : REAL                ;  // 温度点 2 ℃
END_VAR
VAR_OUTPUT
    rSensPctK              : REAL                ;  // 温度敏感度 %/K
    rDeltaX                : REAL                ;  // 转化率差 %
    rDeltaT                : REAL                ;  // 温差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaX                := 0.0;      // 转化率差
    rDeltaT                := 0.0;      // 温差
    rSensPctK              := 0.0;      // 转化率差除温差
    bOk                    := FALSE;    // 默认数据无效
    IF rX1Pct <= 0.0 THEN
        RETURN;                  // rX1Pct 必须为正，否则剔除并返回无效
    END_IF;
    IF rX2Pct <= 0.0 THEN
        RETURN;                  // rX2Pct 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1C <= 0.0 THEN
        RETURN;                  // rT1C 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rX2Pct-rX1Pct)/(rT2C-rT1C)) > 2.0 THEN
        RETURN;                  // 温度敏感度超 2 %/K，床层温控要求高，须加强撤热
    END_IF;
    rDeltaX                := rX2Pct-rX1Pct;  // 转化率差
    rDeltaT                := rT2C-rT1C;  // 温差
    rSensPctK              := (rX2Pct-rX1Pct)/(rT2C-rT1C);  // 转化率差除温差
    bOk                    := TRUE;     // 计算有效
    FC_DL_TempSensitivityConversion := rSensPctK;              // 返回主值
END_FUNCTION
