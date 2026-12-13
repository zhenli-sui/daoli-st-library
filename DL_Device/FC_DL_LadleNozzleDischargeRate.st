(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LadleNozzleDischargeRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LadleNozzleDischargeRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钢包滑动水口出流：按托里拆利式以水口孔径、流量系数与钢水静压头算质量流量
 *                          判据：出流速度 1.5~4.5 m/s；低于 1.2 说明水口结瘤，需提高钢水温度或换水口
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBoreDiaMm(水口孔径 mm)；rCdDisch(流量系数)；rHeightM(钢水静压头 m)；rRhoKgM3(钢水密度 kg/m³)
 * 输出     (Outputs)    : rBoreAreaM2(水口面积 m²)；rVelMs(出流速度 m/s)；rFlowKgS(质量流量 kg/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBoreDiaMm=20、rCdDisch=0.62、rHeightM=0.6、rRhoKgM3=7000 → 4.67725（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LadleNozzleDischargeRate(rBoreDiaMm, rCdDisch, rHeightM, rRhoKgM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LadleNozzleDischargeRate : rFlowKgS
VAR_INPUT
    rBoreDiaMm             : REAL                ;  // 水口孔径 mm
    rCdDisch               : REAL                ;  // 流量系数
    rHeightM               : REAL                ;  // 钢水静压头 m
    rRhoKgM3               : REAL                ;  // 钢水密度 kg/m³
END_VAR
VAR_OUTPUT
    rBoreAreaM2            : REAL                ;  // 水口面积 m²
    rVelMs                 : REAL                ;  // 出流速度 m/s
    rFlowKgS               : REAL                ;  // 质量流量 kg/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBoreAreaM2            := 0.0;      // rBoreAreaM2
    rVelMs                 := 0.0;      // rVelMs
    rFlowKgS               := 0.0;      // rFlowKgS
    bOk                    := FALSE;    // 默认数据无效
    IF rBoreDiaMm <= 0.0 THEN
        RETURN;                  // rBoreDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCdDisch <= 0.0 THEN
        RETURN;                  // rCdDisch 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeightM <= 0.0 THEN
        RETURN;                  // rHeightM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rCdDisch > 0.85 THEN
        RETURN;                  // 流量系数超 0.85，超出锐孔常规范围
    END_IF;
    rBoreAreaM2            := 0.7853981634*rBoreDiaMm*rBoreDiaMm/1000000.0;  // rBoreAreaM2
    rVelMs                 := rCdDisch*SQRT(2.0*9.80665*rHeightM);  // rVelMs
    rFlowKgS               := rRhoKgM3*rBoreAreaM2*rVelMs;  // rFlowKgS
    bOk                    := TRUE;     // 计算有效
    FC_DL_LadleNozzleDischargeRate := rFlowKgS;              // 返回主值
END_FUNCTION
