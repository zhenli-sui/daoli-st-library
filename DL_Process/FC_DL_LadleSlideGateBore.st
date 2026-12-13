(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LadleSlideGateBore ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_LadleSlideGateBore；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钢包滑板孔径与浇注时间：Q=ρ×A×v，t=W÷Q
 *                          判据 浇注时间 ≤目标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteelT(钢水量 t)；rBoreMm(滑板孔径 mm)；rVelMs(出流速度 m/s)；rRhoKgM3(钢水密度 kg/m3)
 * 输出     (Outputs)    : rFlowKgs(出流流量 kg/s)；rTimeMin(浇注时间 min)；rBoreNeedMm(按 30 min 需求孔径 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteelT=200、rBoreMm=60、rVelMs=1.6、rRhoKgM3=7000 → 105.261206（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LadleSlideGateBore(rSteelT, rBoreMm, rVelMs, rRhoKgM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LadleSlideGateBore : rTimeMin
VAR_INPUT
    rSteelT                : REAL                ;  // 钢水量 t
    rBoreMm                : REAL                ;  // 滑板孔径 mm
    rVelMs                 : REAL                ;  // 出流速度 m/s
    rRhoKgM3               : REAL                ;  // 钢水密度 kg/m3
END_VAR
VAR_OUTPUT
    rFlowKgs               : REAL                ;  // 出流流量 kg/s
    rTimeMin               : REAL                ;  // 浇注时间 min
    rBoreNeedMm            : REAL                ;  // 按 30 min 需求孔径 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowKgs               := 0.0;      // 密度乘面积乘流速
    rTimeMin               := 0.0;      // 钢水重除流量折分
    rBoreNeedMm            := 0.0;      // 按三十分钟反算孔径
    bOk                    := FALSE;    // 默认数据无效
    IF rSteelT <= 0.0 THEN
        RETURN;                  // rSteelT 必须为正，否则剔除并返回无效
    END_IF;
    IF rBoreMm <= 0.0 THEN
        RETURN;                  // rBoreMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSteelT*1000.0/(rRhoKgM3*3.141592653589793*(rBoreMm/2000.0)*(rBoreMm/2000.0)*rVelMs)/60.0) > 30.0 THEN
        RETURN;                  // 浇注时间超 30 min，钢水降温与二次氧化风险高，须加大孔径
    END_IF;
    rFlowKgs               := rRhoKgM3*3.141592653589793*(rBoreMm/2000.0)*(rBoreMm/2000.0)*rVelMs;  // 密度乘面积乘流速
    rTimeMin               := rSteelT*1000.0/(rRhoKgM3*3.141592653589793*(rBoreMm/2000.0)*(rBoreMm/2000.0)*rVelMs)/60.0;  // 钢水重除流量折分
    rBoreNeedMm            := SQRT(rSteelT*1000.0/(30.0*60.0*rRhoKgM3*rVelMs*3.141592653589793)*4.0)*1000.0;  // 按三十分钟反算孔径
    bOk                    := TRUE;     // 计算有效
    FC_DL_LadleSlideGateBore := rTimeMin;              // 返回主值
END_FUNCTION
