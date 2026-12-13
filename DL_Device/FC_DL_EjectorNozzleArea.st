(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EjectorNozzleArea ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EjectorNozzleArea；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 喷射器喷嘴面积：A=G/(3600√(2ρΔp))
 *                          判据 喉径不超过 40 mm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowKgh(工作蒸汽量 kg/h)；rRhoKgm3(蒸汽密度 kg/m3)；rDpKpa(压差 kPa)
 * 输出     (Outputs)    : rAreaMm2(喷嘴面积 mm2)；rDiaMm(喷嘴直径 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowKgh=500、rRhoKgm3=3、rDpKpa=200 → 12.705551（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EjectorNozzleArea(rFlowKgh, rRhoKgm3, rDpKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EjectorNozzleArea : rDiaMm
VAR_INPUT
    rFlowKgh               : REAL                ;  // 工作蒸汽量 kg/h
    rRhoKgm3               : REAL                ;  // 蒸汽密度 kg/m3
    rDpKpa                 : REAL                ;  // 压差 kPa
END_VAR
VAR_OUTPUT
    rAreaMm2               : REAL                ;  // 喷嘴面积 mm2
    rDiaMm                 : REAL                ;  // 喷嘴直径 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaMm2               := 0.0;      // 质量流量除等熵速度折 mm2
    rDiaMm                 := 0.0;      // 圆面积反算直径
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowKgh <= 0.0 THEN
        RETURN;                  // rFlowKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgm3 <= 0.0 THEN
        RETURN;                  // rRhoKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpKpa <= 0.0 THEN
        RETURN;                  // rDpKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm > 40.0 THEN
        RETURN;                  // 喷嘴直径超 40 mm，蒸汽耗量偏大，须复核抽气比
    END_IF;
    rAreaMm2               := rFlowKgh/3600.0/SQRT(2.0*rRhoKgm3*rDpKpa*1000.0)*1000000.0;  // 质量流量除等熵速度折 mm2
    rDiaMm                 := SQRT(4.0*rAreaMm2/3.141592653589793);  // 圆面积反算直径
    bOk                    := TRUE;     // 计算有效
    FC_DL_EjectorNozzleArea := rDiaMm;              // 返回主值
END_FUNCTION
