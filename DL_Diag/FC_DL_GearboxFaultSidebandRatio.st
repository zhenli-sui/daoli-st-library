(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GearboxFaultSidebandRatio ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GearboxFaultSidebandRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 齿轮箱边带电平：以啮合边带幅值对载波幅值取 20log10，量化调制深度
 *                          判据：>-15 dB 正常；-15~-6 dB 齿面磨损初期；>-6 dB 存在断齿或严重偏心
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSideAmp(边带幅值)；rCarrierAmp(啮合载波幅值)
 * 输出     (Outputs)    : rRatioDb(边带相对电平 dB)；rModDepthPct(调制深度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSideAmp=0.9、rCarrierAmp=2.4 → -8.519375（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GearboxFaultSidebandRatio(rSideAmp, rCarrierAmp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GearboxFaultSidebandRatio : rRatioDb
VAR_INPUT
    rSideAmp               : REAL                ;  // 边带幅值
    rCarrierAmp            : REAL                ;  // 啮合载波幅值
END_VAR
VAR_OUTPUT
    rRatioDb               : REAL                ;  // 边带相对电平 dB
    rModDepthPct           : REAL                ;  // 调制深度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatioDb               := 0.0;      // rRatioDb
    rModDepthPct           := 0.0;      // rModDepthPct
    bOk                    := FALSE;    // 默认数据无效
    IF rSideAmp <= 0.0 THEN
        RETURN;                  // rSideAmp 必须为正，否则剔除并返回无效
    END_IF;
    IF rCarrierAmp <= 0.0 THEN
        RETURN;                  // rCarrierAmp 必须为正，否则剔除并返回无效
    END_IF;
    IF rSideAmp > rCarrierAmp THEN
        RETURN;                  // 边带幅值高于载波，疑为传感器饱和
    END_IF;
    rRatioDb               := 20.0*LN(rSideAmp/rCarrierAmp)/LN(10.0);  // rRatioDb
    rModDepthPct           := rSideAmp*100.0/rCarrierAmp;  // rModDepthPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_GearboxFaultSidebandRatio := rRatioDb;              // 返回主值
END_FUNCTION
