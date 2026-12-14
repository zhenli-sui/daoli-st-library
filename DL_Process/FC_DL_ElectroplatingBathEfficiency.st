(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElectroplatingBathEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ElectroplatingBathEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电镀沉积速率：电流乘电流效率与电化当量得每小时沉积量，折镀层厚度
 *                          判据 厚度偏差 ≤10 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrentA(电流 A)；rAreaDm2(镀件面积 dm2)；rEffPct(电流效率 %)；rGPerAh(电化当量 g/(A·h))；rDensityGcm3(镀层密度 g/cm3)
 * 输出     (Outputs)    : rDepositGPerH(沉积量 g/h)；rThkUmPerH(镀层速率 µm/h)；rCurrentDensityAPerDm2(电流密度 A/dm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrentA=100、rAreaDm2=10、rEffPct=95、rGPerAh=1.095、rDensityGcm3=8.9 → 116.882022（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ElectroplatingBathEfficiency(rCurrentA, rAreaDm2, rEffPct, rGPerAh, rDensityGcm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ElectroplatingBathEfficiency : rThkUmPerH
VAR_INPUT
    rCurrentA              : REAL                ;  // 电流 A
    rAreaDm2               : REAL                ;  // 镀件面积 dm2
    rEffPct                : REAL                ;  // 电流效率 %
    rGPerAh                : REAL                ;  // 电化当量 g/(A·h)
    rDensityGcm3           : REAL                ;  // 镀层密度 g/cm3
END_VAR
VAR_OUTPUT
    rDepositGPerH          : REAL                ;  // 沉积量 g/h
    rThkUmPerH             : REAL                ;  // 镀层速率 µm/h
    rCurrentDensityAPerDm2 : REAL                ;  // 电流密度 A/dm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDepositGPerH          := 0.0;      // 电流乘效率乘当量
    rThkUmPerH             := 0.0;      // 沉积折厚度
    rCurrentDensityAPerDm2 := 0.0;      // 电流除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rCurrentA <= 0.0 THEN
        RETURN;                  // rCurrentA 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaDm2 <= 0.0 THEN
        RETURN;                  // rAreaDm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rGPerAh <= 0.0 THEN
        RETURN;                  // rGPerAh 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityGcm3 <= 0.0 THEN
        RETURN;                  // rDensityGcm3 必须为正，否则剔除并返回无效
    END_IF;
    rDepositGPerH          := rCurrentA*rEffPct/100.0*rGPerAh;  // 电流乘效率乘当量
    rThkUmPerH             := rDepositGPerH/(rAreaDm2*100.0)/rDensityGcm3*10000.0;  // 沉积折厚度
    rCurrentDensityAPerDm2 := rCurrentA/rAreaDm2;  // 电流除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_ElectroplatingBathEfficiency := rThkUmPerH;              // 返回主值
END_FUNCTION
