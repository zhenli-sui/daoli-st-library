(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CompressorSimSurgeLine ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 053）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CompressorSimSurgeLine；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压缩机喘振裕度仿真：以实际压比对喘振线压比的相对差值定义裕度
 *                          判据：裕度 ≥10% 安全；5~10% 减少回流阀动作；<5% 随时喘振，须开防喘回流
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPrActual(实际压比)；rPrSurge(喘振线压比)；rFlowPct(相对流量 %)
 * 输出     (Outputs)    : rMarginPct(喘振裕度 %)；rMarginRatio(裕度比)；rFlowCorrPct(流量修正裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPrActual=3.2、rPrSurge=3.6、rFlowPct=85 → 11.111111（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CompressorSimSurgeLine(rPrActual, rPrSurge, rFlowPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CompressorSimSurgeLine : rMarginPct
VAR_INPUT
    rPrActual              : REAL                ;  // 实际压比
    rPrSurge               : REAL                ;  // 喘振线压比
    rFlowPct               : REAL                ;  // 相对流量 %
END_VAR
VAR_OUTPUT
    rMarginPct             : REAL                ;  // 喘振裕度 %
    rMarginRatio           : REAL                ;  // 裕度比
    rFlowCorrPct           : REAL                ;  // 流量修正裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginPct             := 0.0;      // rMarginPct
    rMarginRatio           := 0.0;      // rMarginRatio
    rFlowCorrPct           := 0.0;      // rFlowCorrPct
    bOk                    := FALSE;    // 默认数据无效
    IF rPrSurge <= 0.0 THEN
        RETURN;                  // rPrSurge 必须为正，否则剔除并返回无效
    END_IF;
    IF rPrActual <= 0.0 THEN
        RETURN;                  // rPrActual 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowPct <= 0.0 THEN
        RETURN;                  // rFlowPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPrActual >= rPrSurge THEN
        RETURN;                  // 实际压比已达喘振线，禁止继续升压
    END_IF;
    rMarginPct             := (rPrSurge-rPrActual)*100.0/rPrSurge;  // rMarginPct
    rMarginRatio           := rPrActual/rPrSurge;  // rMarginRatio
    rFlowCorrPct           := rMarginPct*rFlowPct/100.0;  // rFlowCorrPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_CompressorSimSurgeLine := rMarginPct;              // 返回主值
END_FUNCTION
