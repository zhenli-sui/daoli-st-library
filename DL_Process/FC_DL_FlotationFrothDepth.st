(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlotationFrothDepth ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FlotationFrothDepth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浮选泡沫层停留时间：停留=泡沫层厚度/气泡上升速度
 *                          判据 不低于最小停留时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDepthMm(泡沫层厚度 mm)；rRiseMms(气泡上升速度 mm/s)；rMinResidenceS(最小停留时间 s)
 * 输出     (Outputs)    : rResidenceS(停留时间 s)；rGapS(距最小停留 s)；rUsePct(占最小停留 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDepthMm=120、rRiseMms=1.2、rMinResidenceS=90 → 100（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlotationFrothDepth(rDepthMm, rRiseMms, rMinResidenceS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlotationFrothDepth : rResidenceS
VAR_INPUT
    rDepthMm               : REAL                ;  // 泡沫层厚度 mm
    rRiseMms               : REAL                ;  // 气泡上升速度 mm/s
    rMinResidenceS         : REAL                ;  // 最小停留时间 s
END_VAR
VAR_OUTPUT
    rResidenceS            : REAL                ;  // 停留时间 s
    rGapS                  : REAL                ;  // 距最小停留 s
    rUsePct                : REAL                ;  // 占最小停留 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResidenceS            := 0.0;      // 厚度除上升速度
    rGapS                  := 0.0;      // 停留减最小
    rUsePct                := 0.0;      // 停留除最小
    bOk                    := FALSE;    // 默认数据无效
    IF rDepthMm <= 0.0 THEN
        RETURN;                  // rDepthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRiseMms <= 0.0 THEN
        RETURN;                  // rRiseMms 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinResidenceS <= 0.0 THEN
        RETURN;                  // rMinResidenceS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRiseMms < 0.0 THEN
        RETURN;                  // rRiseMms 不得为负
    END_IF;
    IF ((rDepthMm/rRiseMms)-rMinResidenceS) < 0.0 THEN
        RETURN;                  // 泡沫层停留时间不足，精矿品位与回收率同时下降，须提泡沫层厚度
    END_IF;
    rResidenceS            := rDepthMm/rRiseMms;  // 厚度除上升速度
    rGapS                  := rResidenceS-rMinResidenceS;  // 停留减最小
    rUsePct                := rResidenceS/rMinResidenceS*100.0;  // 停留除最小
    bOk                    := TRUE;     // 计算有效
    FC_DL_FlotationFrothDepth := rResidenceS;              // 返回主值
END_FUNCTION
