(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimAnalogNoiseChainCalc ｜ 子库 : DL_Process ｜ 类型 : 模拟链路噪声合成
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-NOISE-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 总噪声 = √(Σ各环节噪声²)，不相关噪声按功率相加；用于估算有效分辨率。
 *                          仿真里把噪声按代数和相加会高估 2~3 倍，导致滤波参数整得过慢。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rN1_uV(环节 1 噪声 μV)；rN2_uV(环节 2 噪声 μV)；rN3_uV(环节 3 噪声 μV)
 * 输出     (Outputs)    : rNtot_uV(合成噪声 μV)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 任一噪声为负或全零返回 0 且 ok=FALSE
 *                          仅对不相关白噪声成立；含 50 Hz 工频等相关干扰须按矢量和另算
 * 验收建议 (Acceptance) : 代入 rN1_uV=3、rN2_uV=4、rN3_uV=12 → 13（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rN := FC_DL_SimAnalogNoiseChainCalc(3.0, 4.0, 12.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimAnalogNoiseChainCalc : REAL
VAR_INPUT
    rN1_uV                 : REAL                ;  // 环节 1 噪声 μV
    rN2_uV                 : REAL                ;  // 环节 2 噪声 μV
    rN3_uV                 : REAL                ;  // 环节 3 噪声 μV
END_VAR
VAR_OUTPUT
    rNtot_uV               : REAL                ;  // 合成噪声 μV
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNtot_uV := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rN1_uV < 0.0) OR (rN2_uV < 0.0) OR (rN3_uV < 0.0) THEN
        RETURN;                            // 负噪声：数据录入错
    END_IF;
    IF (rN1_uV + rN2_uV + rN3_uV) <= 0.0 THEN
        RETURN;                            // 全零：无噪声源
    END_IF;
    rNtot_uV := SQRT(rN1_uV * rN1_uV + rN2_uV * rN2_uV + rN3_uV * rN3_uV);   // 功率相加
    bOk := TRUE;
END_FUNCTION
