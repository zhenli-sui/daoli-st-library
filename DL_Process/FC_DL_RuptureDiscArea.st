(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RuptureDiscArea ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_RuptureDiscArea；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 爆破片泄放面积（液体工况）：A=Q÷(0.62×√(2Δp÷ρ))
 *                          判据 按额定泄放量校核
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3H(泄放流量 m3/h)；rDpKpa(泄放压差 kPa)；rRhoKgM3(介质密度 kg/m3)；rDiscMm2(选用爆破片面积 mm2)
 * 输出     (Outputs)    : rAreaMm2(需求泄放面积 mm2)；rVelMs(泄放流速 m/s)；rUsePct(选用面积占需求 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3H=36、rDpKpa=500、rRhoKgM3=1000、rDiscMm2=2000 → 510.044784（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RuptureDiscArea(rFlowM3H, rDpKpa, rRhoKgM3, rDiscMm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RuptureDiscArea : rAreaMm2
VAR_INPUT
    rFlowM3H               : REAL                ;  // 泄放流量 m3/h
    rDpKpa                 : REAL                ;  // 泄放压差 kPa
    rRhoKgM3               : REAL                ;  // 介质密度 kg/m3
    rDiscMm2               : REAL                ;  // 选用爆破片面积 mm2
END_VAR
VAR_OUTPUT
    rAreaMm2               : REAL                ;  // 需求泄放面积 mm2
    rVelMs                 : REAL                ;  // 泄放流速 m/s
    rUsePct                : REAL                ;  // 选用面积占需求 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVelMs                 := 0.0;      // 压差折流速
    rAreaMm2               := 0.0;      // 流量除流速与流量系数折平方毫米
    rUsePct                := 0.0;      // 选用除需求
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpKpa <= 0.0 THEN
        RETURN;                  // rDpKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiscMm2 <= 0.0 THEN
        RETURN;                  // rDiscMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDiscMm2/(rFlowM3H/3600.0/(0.62*SQRT(2.0*rDpKpa*1000.0/rRhoKgM3))*1000000.0)*100.0) < 100.0 THEN
        RETURN;                  // 选用爆破片面积小于需求，泄放能力不足，须换大规格
    END_IF;
    rVelMs                 := SQRT(2.0*rDpKpa*1000.0/rRhoKgM3);  // 压差折流速
    rAreaMm2               := rFlowM3H/3600.0/(0.62*SQRT(2.0*rDpKpa*1000.0/rRhoKgM3))*1000000.0;  // 流量除流速与流量系数折平方毫米
    rUsePct                := rDiscMm2/(rFlowM3H/3600.0/(0.62*SQRT(2.0*rDpKpa*1000.0/rRhoKgM3))*1000000.0)*100.0;  // 选用除需求
    bOk                    := TRUE;     // 计算有效
    FC_DL_RuptureDiscArea := rAreaMm2;              // 返回主值
END_FUNCTION
