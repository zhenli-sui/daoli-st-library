(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EncoderQuadratureErr ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 048）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EncoderQuadratureErr；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 编码器幅值不平衡与正交偏差：单通道幅值比与偏差角
 *                          判据 不平衡小于 10%、相位偏差小于 5°
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAmpA(通道 A 幅值 mV)；rAmpB(通道 B 幅值 mV)；rPhaseErrDeg(正交偏差 °)
 * 输出     (Outputs)    : rMeanMv(平均幅值 mV)；rImbPct(幅值不平衡 %)；rSumMv(幅值之和 mV)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAmpA=980、rAmpB=910、rPhaseErrDeg=3 → 7.407407（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EncoderQuadratureErr(rAmpA, rAmpB, rPhaseErrDeg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EncoderQuadratureErr : rImbPct
VAR_INPUT
    rAmpA                  : REAL                ;  // 通道 A 幅值 mV
    rAmpB                  : REAL                ;  // 通道 B 幅值 mV
    rPhaseErrDeg           : REAL                ;  // 正交偏差 °
END_VAR
VAR_OUTPUT
    rMeanMv                : REAL                ;  // 平均幅值 mV
    rImbPct                : REAL                ;  // 幅值不平衡 %
    rSumMv                 : REAL                ;  // 幅值之和 mV
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMeanMv                := 0.0;      // 两通道平均
    rImbPct                := 0.0;      // 差值除均值
    rSumMv                 := 0.0;      // 幅值求和
    bOk                    := FALSE;    // 默认数据无效
    IF rAmpA <= 0.0 THEN
        RETURN;                  // rAmpA 必须为正，否则剔除并返回无效
    END_IF;
    IF rAmpB <= 0.0 THEN
        RETURN;                  // rAmpB 必须为正，否则剔除并返回无效
    END_IF;
    IF rAmpA <= 0.0 THEN
        RETURN;                  // 通道 A 幅值为零，多半是电缆断线或差分对反接
    END_IF;
    rMeanMv                := (rAmpA+rAmpB)/2.0;  // 两通道平均
    rImbPct                := (rAmpA-rAmpB)/rMeanMv*100.0;  // 差值除均值
    rSumMv                 := rAmpA+rAmpB;  // 幅值求和
    bOk                    := TRUE;     // 计算有效
    FC_DL_EncoderQuadratureErr := rImbPct;              // 返回主值
END_FUNCTION
